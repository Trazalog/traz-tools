-- REQ-011 · Módulo Administración — Cuota del agente de IA
-- Tarea 2 del plan: script de base ADITIVO (columnas que faltan + funciones + índices).
--
-- Dónde se ejecuta: en DEV dentro de una transacción. NUNCA en producción sin aprobación.
-- Idempotente: se puede correr más de una vez sin efecto adicional.
-- Vuelta atrás: REQ-011-cuota-agente-vuelta-atras.sql
--
-- Decisión aprobada (2026-12-04): ADITIVO. REQ-004 ya creó seg.cuota_periodos y
-- seg.consumos_mcp en DEV, pero con otras columnas. NO se renombra ni se borra nada:
--   - la persona sigue en seg.consumos_mcp.usuario (no se crea "email");
--   - se agregan las columnas que faltan (ver sección 1);
--   - aviso_umbral/aviso_total reemplazan al `avisos_enviados` de REQ-004, que queda
--     sin uso (no se borra).
--
-- Ejecución (psql, un solo archivo):
--   psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-011-cuota-agente.sql

BEGIN;

-- ============================================================================
-- 1. COLUMNAS QUE FALTAN (solo agrega)
-- ============================================================================
ALTER TABLE seg.cuota_periodos
    ADD COLUMN IF NOT EXISTS plan_id      integer,
    ADD COLUMN IF NOT EXISTS aviso_umbral varchar(20) NOT NULL DEFAULT 'no',
    ADD COLUMN IF NOT EXISTS aviso_total  varchar(20) NOT NULL DEFAULT 'no';

COMMENT ON COLUMN seg.cuota_periodos.plan_id      IS 'Plan con que se abrió o al que se recalculó el período.';
COMMENT ON COLUMN seg.cuota_periodos.aviso_umbral IS 'no / pendiente / enviado (aviso al 80 %).';
COMMENT ON COLUMN seg.cuota_periodos.aviso_total  IS 'no / pendiente / enviado (aviso al 100 %).';

ALTER TABLE seg.consumos_mcp
    ADD COLUMN IF NOT EXISTS periodo_id integer;

COMMENT ON COLUMN seg.consumos_mcp.periodo_id IS 'Período al que pertenece el intento; NULL si se rechazó antes de abrir período.';

-- REQ-004 dejó `cuota NOT NULL DEFAULT 0`, pero la semántica del requerimiento es
-- "NULL = ilimitado". Se relaja la restricción (no toca datos).
ALTER TABLE seg.cuota_periodos ALTER COLUMN cuota DROP NOT NULL;

-- ============================================================================
-- 2. ÍNDICES DEL DETALLE DE CONSUMO
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_consumos_mcp_empr_fecha ON seg.consumos_mcp (empr_id, fecha);
CREATE INDEX IF NOT EXISTS idx_consumos_mcp_periodo    ON seg.consumos_mcp (periodo_id);

-- ============================================================================
-- 3. FUNCIONES
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 3.1 seg.periodo_de — tramo (inicio, fin) que corresponde a un momento, en UTC.
--     Sigue el plan (semana desde el día de renovación; mes desde el día N) en la
--     zona horaria de la variable `zona_horaria_cuotas`.
--     Supuestos: dia_renovacion usa ISO (1 = lunes … 7 = domingo) para semana y
--     1..31 para mes; sin plan se toma semanal desde el lunes.
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS seg.periodo_de(integer, timestamp);
DROP FUNCTION IF EXISTS seg.periodo_de(integer, timestamp, integer);
CREATE OR REPLACE FUNCTION seg.periodo_de(p_empr_id integer, p_momento timestamp DEFAULT (now() AT TIME ZONE 'UTC'), p_plan_id integer DEFAULT NULL)
RETURNS TABLE (inicio timestamp, fin timestamp)
LANGUAGE plpgsql
AS $$
DECLARE
    v_plan_id      integer;
    v_periodo      varchar(20);
    v_dia          integer;
    v_tz           text;
    v_local        timestamp;
    v_inicio_local timestamp;
    v_fin_local    timestamp;
    v_mes          date;
    v_dia_mes      integer;
BEGIN
    IF p_plan_id IS NOT NULL THEN
        v_plan_id := p_plan_id;
    ELSE
        SELECT e.plan_id INTO v_plan_id
          FROM core.empresas e
         WHERE e.empr_id = p_empr_id AND e.eliminado = false;
    END IF;

    SELECT pl.periodo, pl.dia_renovacion INTO v_periodo, v_dia
      FROM seg.planes pl
     WHERE pl.plan_id = v_plan_id;

    SELECT coalesce(max(valor), 'America/Argentina/San_Juan') INTO v_tz
      FROM core.tablas
     WHERE tabla = 'zona_horaria_cuotas' AND empr_id IS NULL;

    IF coalesce(v_periodo, '') NOT IN ('semana', 'mes') THEN
        v_periodo := 'semana';
        v_dia := 1;
    END IF;
    IF v_periodo = 'semana' AND (v_dia IS NULL OR v_dia < 1 OR v_dia > 7) THEN
        v_dia := 1;
    END IF;
    IF v_periodo = 'mes' AND (v_dia IS NULL OR v_dia < 1 OR v_dia > 31) THEN
        v_dia := 1;
    END IF;

    -- p_momento viene en UTC: se lleva a hora local de la zona.
    v_local := (p_momento AT TIME ZONE 'UTC') AT TIME ZONE v_tz;

    IF v_periodo = 'semana' THEN
        v_inicio_local := (v_local::date - ((extract(isodow FROM v_local)::int - v_dia + 7) % 7))::timestamp;
        v_fin_local    := v_inicio_local + interval '7 days';
    ELSE
        v_mes := date_trunc('month', v_local)::date;
        v_dia_mes := least(v_dia, extract(day FROM (v_mes + interval '1 month' - interval '1 day'))::int);
        IF v_local::date >= (v_mes + (v_dia_mes - 1)) THEN
            v_inicio_local := (v_mes + (v_dia_mes - 1))::timestamp;
        ELSE
            v_mes := (v_mes - interval '1 month')::date;
            v_dia_mes := least(v_dia, extract(day FROM (v_mes + interval '1 month' - interval '1 day'))::int);
            v_inicio_local := (v_mes + (v_dia_mes - 1))::timestamp;
        END IF;
        v_fin_local := v_inicio_local + interval '1 month';
    END IF;

    inicio := (v_inicio_local AT TIME ZONE v_tz) AT TIME ZONE 'UTC';
    fin    := (v_fin_local    AT TIME ZONE v_tz) AT TIME ZONE 'UTC';
    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- 3.2 seg.consumir_cuota — R5 completo, atómico.
--     Devuelve un solo resultado; registra el intento en seg.consumos_mcp y marca
--     los avisos del período. Orden: acceso → plan vencido → plan → IA → cuota.
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS seg.consumir_cuota(integer, varchar, varchar);
CREATE OR REPLACE FUNCTION seg.consumir_cuota(p_empr_id integer, p_email varchar, p_herramienta varchar)
RETURNS TABLE (resultado varchar, codigo_http integer, mensaje text, restantes integer, fin_periodo timestamp)
LANGUAGE plpgsql
AS $$
DECLARE
    v_nombre        text;
    v_tz            text;
    v_es_miembro    boolean;
    v_plan_id       integer;
    v_estado        varchar;
    v_estado_plan   varchar;
    v_plan          text;
    v_plan_incluye  text;
    v_cuota_plan    integer;
    v_periodo       varchar;
    v_periodo_id    integer;
    v_cuota         integer;
    v_bonificacion  integer;
    v_consumidas    integer;
    v_aviso_umbral  varchar;
    v_aviso_total   varchar;
    v_per_fin       timestamp;
    v_membresia     varchar;
    v_ban           text;
    v_en_plan       boolean;
    v_activa        boolean;
    v_con_acceso    boolean;
    v_pct           integer;
    v_umbral        integer;
    v_restantes     integer;
    v_periodo_txt   text;
    v_local_fin     timestamp;
    v_dia_txt       text;
    v_ahora         timestamp;
BEGIN
    v_ahora := now() AT TIME ZONE 'UTC';

    SELECT coalesce(max(valor), 'America/Argentina/San_Juan') INTO v_tz
      FROM core.tablas
     WHERE tabla = 'zona_horaria_cuotas' AND empr_id IS NULL;

    -- 1. Empresa (existe, no eliminada, no suspendida)
    SELECT e.nombre, e.plan_id, coalesce(e.estado, ''), coalesce(e.estado_plan, '')
      INTO v_nombre, v_plan_id, v_estado, v_estado_plan
      FROM core.empresas e
     WHERE e.empr_id = p_empr_id AND e.eliminado = false;

    IF NOT FOUND OR v_estado = 'suspendida' THEN
        INSERT INTO seg.consumos_mcp (empr_id, usuario, herramienta, resultado)
        VALUES (p_empr_id, p_email, p_herramienta, 'sin_acceso');
        resultado := 'sin_acceso'; codigo_http := 401;
        mensaje := 'No tenés acceso a ' || coalesce(v_nombre, 'esta empresa') || '. Comunicate con el administrador de tu empresa.';
        restantes := NULL; fin_periodo := NULL;
        RETURN NEXT; RETURN;
    END IF;

    -- 1b. Membresía activa y sin ban global
    SELECT true, coalesce(me.estado, 'activo') INTO v_es_miembro, v_membresia
      FROM seg.memberships_users mu
      LEFT JOIN seg.membresias_estado me ON me.email = mu.email AND me."group" = mu."group"
     WHERE lower(mu.email) = lower(p_email) AND upper(trim(mu."group")) = upper(trim(v_nombre))
     LIMIT 1;

    SELECT coalesce(banned_users, '') INTO v_ban
      FROM seg.users WHERE lower(email) = lower(p_email);

    IF NOT coalesce(v_es_miembro, false) OR coalesce(v_membresia, '') <> 'activo' OR coalesce(v_ban, '') = 'ban' THEN
        INSERT INTO seg.consumos_mcp (empr_id, usuario, herramienta, resultado)
        VALUES (p_empr_id, p_email, p_herramienta, 'sin_acceso');
        resultado := 'sin_acceso'; codigo_http := 401;
        mensaje := 'No tenés acceso a ' || v_nombre || '. Comunicate con el administrador de tu empresa.';
        restantes := NULL; fin_periodo := NULL;
        RETURN NEXT; RETURN;
    END IF;

    -- 2. Plan vencido
    IF v_estado_plan = 'vencido' THEN
        INSERT INTO seg.consumos_mcp (empr_id, usuario, herramienta, resultado)
        VALUES (p_empr_id, p_email, p_herramienta, 'plan_vencido');
        resultado := 'plan_vencido'; codigo_http := 403;
        mensaje := 'El período de prueba de tu empresa terminó. Tu administrador puede pedir un plan desde Mi empresa → Plan';
        restantes := NULL; fin_periodo := NULL;
        RETURN NEXT; RETURN;
    END IF;

    -- 3. Herramienta publicada en el catálogo de IA
    IF NOT EXISTS (SELECT 1 FROM seg.menues m
                    WHERE m.modulo = 'MCP' AND m.opcion = p_herramienta
                      AND m.publicacion = 'publicada' AND m.tipo = 'tool_mcp') THEN
        INSERT INTO seg.consumos_mcp (empr_id, usuario, herramienta, resultado)
        VALUES (p_empr_id, p_email, p_herramienta, 'fuera_plan');
        resultado := 'fuera_plan'; codigo_http := 403;
        mensaje := 'La herramienta ' || p_herramienta || ' no está activa para tu empresa.';
        restantes := NULL; fin_periodo := NULL;
        RETURN NEXT; RETURN;
    END IF;

    -- 3b. Con plan: la herramienta tiene que estar en el plan, activa para la
    --     empresa y con acceso para el rol. Sin plan = ilimitado (duda de ADM-UC-170).
    IF v_plan_id IS NOT NULL THEN
        SELECT pl.nombre INTO v_plan
          FROM seg.planes pl WHERE pl.plan_id = v_plan_id;

        SELECT pl.nombre INTO v_plan_incluye
          FROM seg.planes pl
          JOIN seg.planes_funcionalidades pf ON pf.plan_id = pl.plan_id
         WHERE pf.modulo = 'MCP' AND pf.opcion = p_herramienta
         ORDER BY pl.orden LIMIT 1;

        SELECT true INTO v_en_plan
          FROM seg.planes_funcionalidades pf
         WHERE pf.plan_id = v_plan_id AND pf.modulo = 'MCP' AND pf.opcion = p_herramienta;

        IF NOT FOUND THEN
            INSERT INTO seg.consumos_mcp (empr_id, usuario, herramienta, resultado)
            VALUES (p_empr_id, p_email, p_herramienta, 'fuera_plan');
            resultado := 'fuera_plan'; codigo_http := 403;
            mensaje := 'La herramienta ' || p_herramienta || ' no está activa para tu empresa. Está incluida en el plan ' || coalesce(v_plan_incluye, '');
            restantes := NULL; fin_periodo := NULL;
            RETURN NEXT; RETURN;
        END IF;

        -- Supuesto (regla R1/R2): sin fila en empresas_funcionalidades, o con activa = false,
        -- la herramienta está "sin activar" para la empresa → fuera_plan. Se confirma en DEV.
        SELECT ef.activa INTO v_activa
          FROM seg.empresas_funcionalidades ef
         WHERE ef.empr_id = p_empr_id AND ef.modulo = 'MCP' AND ef.opcion = p_herramienta;

        SELECT true INTO v_con_acceso
          FROM seg.memberships_menues mm
         WHERE mm.modulo = 'MCP' AND mm.opcion = p_herramienta AND mm."group" = v_nombre AND mm.eliminado = 0
           AND mm.role IN (SELECT mu.role FROM seg.memberships_users mu
                            WHERE lower(mu.email) = lower(p_email) AND mu."group" = v_nombre)
         LIMIT 1;

        IF NOT coalesce(v_activa, false) OR NOT coalesce(v_con_acceso, false) THEN
            INSERT INTO seg.consumos_mcp (empr_id, usuario, herramienta, resultado)
            VALUES (p_empr_id, p_email, p_herramienta, 'fuera_plan');
            resultado := 'fuera_plan'; codigo_http := 403;
            mensaje := 'La herramienta ' || p_herramienta || ' no está activa para tu empresa.';
            restantes := NULL; fin_periodo := NULL;
            RETURN NEXT; RETURN;
        END IF;

        -- 4. Sin IA (cuota 0); NULL = ilimitado
        SELECT pl.cuota_mcp, pl.periodo INTO v_cuota_plan, v_periodo
          FROM seg.planes pl WHERE pl.plan_id = v_plan_id;

        IF v_cuota_plan = 0 THEN
            INSERT INTO seg.consumos_mcp (empr_id, usuario, herramienta, resultado)
            VALUES (p_empr_id, p_email, p_herramienta, 'sin_ia');
            resultado := 'sin_ia'; codigo_http := 403;
            mensaje := 'Tu plan no incluye IA';
            restantes := NULL; fin_periodo := NULL;
            RETURN NEXT; RETURN;
        END IF;
    ELSE
        -- Sin plan: ilimitado, período semanal por defecto.
        v_cuota_plan := NULL;
        v_periodo := 'semana';
    END IF;

    -- 5. Período en curso (si no hay, se abre al vuelo)
    SELECT cp.periodo_id, cp.cuota, cp.bonificacion, cp.aviso_umbral, cp.aviso_total, cp.fin
      INTO v_periodo_id, v_cuota, v_bonificacion, v_aviso_umbral, v_aviso_total, v_per_fin
      FROM seg.cuota_periodos cp
     WHERE cp.empr_id = p_empr_id AND cp.inicio <= v_ahora AND cp.fin > v_ahora
     LIMIT 1;

    IF NOT FOUND THEN
        -- No hay período en curso (el proceso diario no corrió): se abre al vuelo.
        INSERT INTO seg.cuota_periodos (empr_id, plan_id, inicio, fin, cuota, bonificacion, consumidas, aviso_umbral, aviso_total)
        SELECT p_empr_id, v_plan_id, p.inicio, p.fin, v_cuota_plan, 0, 0, 'no', 'no'
          FROM seg.periodo_de(p_empr_id, v_ahora) p
        ON CONFLICT (empr_id, inicio) DO UPDATE SET plan_id = excluded.plan_id
        RETURNING periodo_id, cuota, bonificacion, aviso_umbral, aviso_total, fin
        INTO v_periodo_id, v_cuota, v_bonificacion, v_aviso_umbral, v_aviso_total, v_per_fin;
    END IF;

    -- 6. Descuento atómico: "sumar 1 si cabe" en una sola sentencia.
    UPDATE seg.cuota_periodos
       SET consumidas = consumidas + 1
     WHERE periodo_id = v_periodo_id
       AND (cuota IS NULL OR consumidas < cuota + bonificacion)
    RETURNING consumidas, cuota, bonificacion INTO v_consumidas, v_cuota, v_bonificacion;

    IF NOT FOUND THEN
        -- El UPDATE que no devolvió fila dejó v_cuota/v_bonificacion en NULL:
        -- se releen de la fila para armar el mensaje.
        SELECT cuota, bonificacion INTO v_cuota, v_bonificacion
          FROM seg.cuota_periodos WHERE periodo_id = v_periodo_id;

        v_periodo_txt := CASE WHEN v_periodo = 'semana' THEN 'esta semana' ELSE 'este mes' END;
        v_local_fin := (v_per_fin AT TIME ZONE 'UTC') AT TIME ZONE v_tz;
        v_dia_txt := CASE extract(isodow FROM v_local_fin)
            WHEN 1 THEN 'lunes' WHEN 2 THEN 'martes' WHEN 3 THEN 'miércoles' WHEN 4 THEN 'jueves'
            WHEN 5 THEN 'viernes' WHEN 6 THEN 'sábado' ELSE 'domingo' END;

        INSERT INTO seg.consumos_mcp (empr_id, periodo_id, usuario, herramienta, resultado)
        VALUES (p_empr_id, v_periodo_id, p_email, p_herramienta, 'sin_cuota');
        resultado := 'sin_cuota'; codigo_http := 429;
        mensaje := 'Tu empresa usó las ' || (v_cuota + v_bonificacion)::text || ' consultas de IA de ' || v_periodo_txt
                || ' del plan ' || coalesce(v_plan, '') || '. Se renueva el ' || v_dia_txt || ' '
                || to_char(v_local_fin, 'DD/MM') || ' a las 00:00. Tu administrador puede pedir un cambio de plan desde Mi empresa → Uso de IA';
        restantes := 0; fin_periodo := v_per_fin;
        RETURN NEXT; RETURN;
    END IF;

    -- 7. Intento ok: registrar el consumo
    INSERT INTO seg.consumos_mcp (empr_id, periodo_id, usuario, herramienta, resultado)
    VALUES (p_empr_id, v_periodo_id, p_email, p_herramienta, 'ok');

    -- 8. Marcar avisos (una vez por período y por tipo)
    IF v_cuota IS NOT NULL THEN
        SELECT coalesce(max(valor), '80')::int INTO v_pct
          FROM core.tablas WHERE tabla = 'aviso_cuota_porcentaje' AND empr_id IS NULL;
        v_umbral := ceil(v_cuota * v_pct / 100.0);

        IF v_consumidas >= v_umbral AND v_aviso_umbral = 'no' THEN
            UPDATE seg.cuota_periodos SET aviso_umbral = 'pendiente' WHERE periodo_id = v_periodo_id;
        END IF;
        IF v_consumidas >= v_cuota + v_bonificacion AND v_aviso_total = 'no' THEN
            UPDATE seg.cuota_periodos SET aviso_total = 'pendiente' WHERE periodo_id = v_periodo_id;
        END IF;
    END IF;

    v_restantes := CASE WHEN v_cuota IS NULL THEN NULL ELSE v_cuota + v_bonificacion - v_consumidas END;

    resultado := 'ok'; codigo_http := 200; mensaje := '';
    restantes := v_restantes; fin_periodo := v_per_fin;
    RETURN NEXT;
END;
$$;

-- ---------------------------------------------------------------------------
-- 3.3 seg.renovar_cuotas — proceso diario: abre los períodos que faltan para las
--     empresas con plan con IA. Correrlo dos veces no duplica (ON CONFLICT).
--     Devuelve cuántos períodos abrió.
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS seg.renovar_cuotas(timestamp);
CREATE OR REPLACE FUNCTION seg.renovar_cuotas(p_momento timestamp DEFAULT (now() AT TIME ZONE 'UTC'))
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    v_abiertos integer := 0;
    v_emp      record;
    v_ini      timestamp;
    v_fin      timestamp;
BEGIN
    FOR v_emp IN
        SELECT e.empr_id, e.plan_id, pl.cuota_mcp
          FROM core.empresas e
          JOIN seg.planes pl ON pl.plan_id = e.plan_id
         WHERE e.eliminado = false
           AND (pl.cuota_mcp IS NULL OR pl.cuota_mcp > 0)
    LOOP
        SELECT p.inicio, p.fin INTO v_ini, v_fin
          FROM seg.periodo_de(v_emp.empr_id, p_momento) p;

        INSERT INTO seg.cuota_periodos (empr_id, plan_id, inicio, fin, cuota, bonificacion, consumidas, aviso_umbral, aviso_total)
        VALUES (v_emp.empr_id, v_emp.plan_id, v_ini, v_fin, v_emp.cuota_mcp, 0, 0, 'no', 'no')
        ON CONFLICT (empr_id, inicio) DO NOTHING;

        IF FOUND THEN
            v_abiertos := v_abiertos + 1;
        END IF;
    END LOOP;

    RETURN v_abiertos;
END;
$$;

-- ---------------------------------------------------------------------------
-- 3.4 seg.recalcular_periodo — R6 al cambiar de plan: el período en curso toma la
--     cuota y el fin del plan nuevo, sin tocar lo consumido. Si no hay período, lo abre.
--     p_plan_id = NULL ⇒ toma el plan actual de la empresa.
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS seg.recalcular_periodo(integer);
DROP FUNCTION IF EXISTS seg.recalcular_periodo(integer, integer);
CREATE OR REPLACE FUNCTION seg.recalcular_periodo(p_empr_id integer, p_plan_id integer DEFAULT NULL)
RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_plan_id  integer;
    v_cuota    integer;
    v_periodo_id integer;
    v_ini      timestamp;
    v_fin      timestamp;
    v_ahora    timestamp;
BEGIN
    v_ahora := now() AT TIME ZONE 'UTC';

    IF p_plan_id IS NOT NULL THEN
        v_plan_id := p_plan_id;
    ELSE
        SELECT e.plan_id INTO v_plan_id
          FROM core.empresas e WHERE e.empr_id = p_empr_id AND e.eliminado = false;
    END IF;

    SELECT pl.cuota_mcp INTO v_cuota
      FROM seg.planes pl WHERE pl.plan_id = v_plan_id;

    SELECT cp.periodo_id INTO v_periodo_id
      FROM seg.cuota_periodos cp
     WHERE cp.empr_id = p_empr_id AND cp.inicio <= v_ahora AND cp.fin > v_ahora
     LIMIT 1;

    IF NOT FOUND THEN
        SELECT p.inicio, p.fin INTO v_ini, v_fin
          FROM seg.periodo_de(p_empr_id, v_ahora, v_plan_id) p;
        INSERT INTO seg.cuota_periodos (empr_id, plan_id, inicio, fin, cuota, bonificacion, consumidas, aviso_umbral, aviso_total)
        VALUES (p_empr_id, v_plan_id, v_ini, v_fin, v_cuota, 0, 0, 'no', 'no')
        ON CONFLICT (empr_id, inicio) DO UPDATE SET plan_id = excluded.plan_id, cuota = excluded.cuota, fin = excluded.fin;
    ELSE
        SELECT p.fin INTO v_fin FROM seg.periodo_de(p_empr_id, v_ahora, v_plan_id) p;
        UPDATE seg.cuota_periodos
           SET plan_id = v_plan_id, cuota = v_cuota, fin = v_fin
         WHERE periodo_id = v_periodo_id;
    END IF;

    RETURN 'ok';
END;
$$;

-- ---------------------------------------------------------------------------
-- 3.5 seg.bonificar_cuota — el superusuario suma consultas al período en curso
--     (si no hay, lo abre) y deja la auditoría cuota.bonificar, en una transacción.
-- ---------------------------------------------------------------------------
DROP FUNCTION IF EXISTS seg.bonificar_cuota(integer, integer, text, varchar);
CREATE OR REPLACE FUNCTION seg.bonificar_cuota(p_empr_id integer, p_cantidad integer, p_motivo text, p_quien varchar)
RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_plan_id    integer;
    v_cuota      integer;
    v_periodo_id integer;
    v_ini        timestamp;
    v_fin        timestamp;
    v_ahora      timestamp;
BEGIN
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        RAISE EXCEPTION 'cantidad_invalida';
    END IF;

    v_ahora := now() AT TIME ZONE 'UTC';

    SELECT e.plan_id INTO v_plan_id
      FROM core.empresas e WHERE e.empr_id = p_empr_id AND e.eliminado = false;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'empresa_no_existe';
    END IF;

    SELECT pl.cuota_mcp INTO v_cuota FROM seg.planes pl WHERE pl.plan_id = v_plan_id;
    IF v_cuota IS NULL THEN
        RAISE EXCEPTION 'ilimitado';
    END IF;
    IF v_cuota = 0 THEN
        RAISE EXCEPTION 'sin_ia';
    END IF;

    SELECT cp.periodo_id INTO v_periodo_id
      FROM seg.cuota_periodos cp
     WHERE cp.empr_id = p_empr_id AND cp.inicio <= v_ahora AND cp.fin > v_ahora
     LIMIT 1;

    IF NOT FOUND THEN
        SELECT p.inicio, p.fin INTO v_ini, v_fin FROM seg.periodo_de(p_empr_id, v_ahora) p;
        INSERT INTO seg.cuota_periodos (empr_id, plan_id, inicio, fin, cuota, bonificacion, consumidas, aviso_umbral, aviso_total)
        VALUES (p_empr_id, v_plan_id, v_ini, v_fin, v_cuota, p_cantidad, 0, 'no', 'no')
        ON CONFLICT (empr_id, inicio) DO UPDATE
            SET bonificacion = seg.cuota_periodos.bonificacion + excluded.bonificacion
        RETURNING periodo_id INTO v_periodo_id;
    ELSE
        UPDATE seg.cuota_periodos SET bonificacion = bonificacion + p_cantidad WHERE periodo_id = v_periodo_id;
    END IF;

    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, 'cuota.bonificar', 'seg.cuota_periodos', v_periodo_id::text,
            jsonb_build_object('cantidad', p_cantidad, 'motivo', p_motivo, 'periodo_id', v_periodo_id));

    RETURN 'ok';
END;
$$;

-- ============================================================================
-- 4. PERMISOS (segunda capa; el nombre del rol lo define cada ambiente)
--    El rol de WSO2 solo puede ejecutar las funciones e insertar en consumos_mcp.
-- ============================================================================
-- REVOKE UPDATE, DELETE ON seg.consumos_mcp FROM <rol_wso2>;
-- GRANT EXECUTE ON FUNCTION seg.consumir_cuota(integer, varchar, varchar) TO <rol_wso2>;
-- GRANT EXECUTE ON FUNCTION seg.periodo_de(integer, timestamp) TO <rol_wso2>;
-- GRANT EXECUTE ON FUNCTION seg.renovar_cuotas(timestamp) TO <rol_wso2>;
-- GRANT EXECUTE ON FUNCTION seg.recalcular_periodo(integer) TO <rol_wso2>;
-- GRANT INSERT ON seg.consumos_mcp TO <rol_wso2>;
-- GRANT SELECT, UPDATE ON seg.cuota_periodos TO <rol_wso2>;
-- GRANT USAGE ON SEQUENCE seg.consumos_mcp_consumo_id_seq TO <rol_wso2>;

COMMIT;
