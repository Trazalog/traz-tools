--
-- REQ-009 · Menús por rol o por persona · script de base (aditivo)
--
-- Qué hace:
--   1. Completa las tablas de menús que creó REQ-004 con lo que necesita REQ-009:
--      baja lógica y auditoría del menú, jerarquía grupo → opción y usuario de la
--      asignación. No cambia ninguna columna ni fila existente.
--   2. Deja una sola asignación por rol y por persona en la empresa.
--   3. Agrega la variable de sistema menu_resuelto_en_tools = 'no' (sin empresa).
--   4. Crea las funciones que resuelven las operaciones del módulo y la regla R3.
--
-- Vuelta atrás: REQ-009-menus-vuelta-atras.sql
--

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Columnas e índices que faltan (aditivo)
-- ---------------------------------------------------------------------------
ALTER TABLE seg.menus_custom
    ADD COLUMN IF NOT EXISTS eliminado boolean NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS fec_alta timestamp NOT NULL DEFAULT now(),
    ADD COLUMN IF NOT EXISTS usuario varchar(100);

ALTER TABLE seg.menus_custom_items
    ADD COLUMN IF NOT EXISTS padre_id integer
        REFERENCES seg.menus_custom_items(item_id) ON DELETE CASCADE;

ALTER TABLE seg.menus_asignaciones
    ADD COLUMN IF NOT EXISTS usuario varchar(100);

-- Marca de origen para que la carga M-4 pueda volver atrás solo lo que cargó.
ALTER TABLE seg.empresas_funcionalidades
    ADD COLUMN IF NOT EXISTS origen varchar(50);

CREATE INDEX IF NOT EXISTS menus_custom_items_padre_idx
    ON seg.menus_custom_items (menu_id, padre_id, orden);

CREATE INDEX IF NOT EXISTS menus_asignaciones_menu_idx
    ON seg.menus_asignaciones (menu_id);

-- Un rol tiene a lo sumo un menú en la empresa; una persona también.
CREATE UNIQUE INDEX IF NOT EXISTS menus_asignaciones_rol_uq
    ON seg.menus_asignaciones (empr_id, "group", role)
    WHERE email IS NULL AND role IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS menus_asignaciones_persona_uq
    ON seg.menus_asignaciones (empr_id, lower(email))
    WHERE email IS NOT NULL;

-- ---------------------------------------------------------------------------
-- 2. Variable de sistema por ambiente (misma forma que REQ-004)
-- ---------------------------------------------------------------------------
INSERT INTO core.tablas (tabla, valor, descripcion, empr_id)
SELECT 'menu_resuelto_en_tools', 'no', 'Menú de Tools', NULL
 WHERE NOT EXISTS (
        SELECT 1 FROM core.tablas t
         WHERE t.tabla = 'menu_resuelto_en_tools' AND t.empr_id IS NULL);

-- ---------------------------------------------------------------------------
-- 3. Funciones de escritura de menús (validan y auditan en la misma operación)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION seg.menu_guardar(
    p_menu_id integer,
    p_empr_id integer,
    p_nombre varchar,
    p_descripcion text,
    p_items jsonb,
    p_quien varchar
) RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_menu_id integer;
    v_nombre text;
    v_grupo jsonb;
    v_opcion jsonb;
    v_grupo_id integer;
    v_orden_grupo integer := 0;
    v_orden_opcion integer;
    v_total integer := 0;
    v_accion text;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM core.empresas e WHERE e.empr_id = p_empr_id AND e.eliminado = false) THEN
        RETURN json_build_object('ok', false, 'error', 'empresa_no_existe')::text;
    END IF;

    v_nombre := btrim(coalesce(p_nombre, ''));
    IF v_nombre = '' THEN
        RETURN json_build_object('ok', false, 'error', 'nombre_vacio')::text;
    END IF;

    IF p_menu_id IS NOT NULL THEN
        SELECT mc.menu_id INTO v_menu_id
          FROM seg.menus_custom mc
         WHERE mc.menu_id = p_menu_id AND mc.empr_id = p_empr_id AND mc.eliminado = false;
        IF v_menu_id IS NULL THEN
            RETURN json_build_object('ok', false, 'error', 'no_existe')::text;
        END IF;
    END IF;

    IF EXISTS (
        SELECT 1 FROM seg.menus_custom mc
         WHERE mc.empr_id = p_empr_id
           AND mc.eliminado = false
           AND lower(btrim(mc.nombre)) = lower(v_nombre)
           AND (p_menu_id IS NULL OR mc.menu_id <> p_menu_id)
    ) THEN
        RETURN json_build_object('ok', false, 'error', 'nombre_repetido')::text;
    END IF;

    IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN
        RETURN json_build_object('ok', false, 'error', 'sin_opciones')::text;
    END IF;

    IF EXISTS (
        SELECT 1 FROM jsonb_array_elements(p_items) g
         WHERE btrim(coalesce(g->>'etiqueta', '')) = ''
    ) THEN
        RETURN json_build_object('ok', false, 'error', 'grupo_sin_etiqueta')::text;
    END IF;

    SELECT coalesce(sum(jsonb_array_length(coalesce(g->'opciones', '[]'::jsonb))), 0)
      INTO v_total
      FROM jsonb_array_elements(p_items) g;
    IF v_total = 0 THEN
        RETURN json_build_object('ok', false, 'error', 'sin_opciones')::text;
    END IF;

    -- Toda opción tiene que existir, estar publicada, ser pantalla/acción, estar
    -- activa para la empresa y pertenecer a su plan. Nunca una herramienta de IA.
    IF EXISTS (
        SELECT 1
          FROM jsonb_array_elements(p_items) g
          CROSS JOIN LATERAL jsonb_array_elements(coalesce(g->'opciones', '[]'::jsonb)) o
          LEFT JOIN seg.menues m
            ON m.modulo = o->>'modulo' AND m.opcion = o->>'opcion' AND m.eliminado = 0
         WHERE m.modulo IS NULL
            OR m.publicacion <> 'publicada'
            OR m.tipo NOT IN ('pantalla', 'accion')
            OR coalesce(m.url, '') = ''
            OR NOT EXISTS (
                SELECT 1 FROM core.empresas e
                 WHERE e.empr_id = p_empr_id
                   AND (e.plan_id IS NULL OR EXISTS (
                        SELECT 1 FROM seg.planes_funcionalidades pf
                         WHERE pf.plan_id = e.plan_id
                           AND pf.modulo = m.modulo AND pf.opcion = m.opcion)))
            OR NOT EXISTS (
                SELECT 1 FROM seg.empresas_funcionalidades ef
                 WHERE ef.empr_id = p_empr_id
                   AND ef.modulo = m.modulo AND ef.opcion = m.opcion AND ef.activa = true)
    ) THEN
        RETURN json_build_object('ok', false, 'error', 'opcion_invalida')::text;
    END IF;

    IF EXISTS (
        SELECT 1
          FROM (
            SELECT o->>'modulo' AS modulo, o->>'opcion' AS opcion, count(*) AS n
              FROM jsonb_array_elements(p_items) g
              CROSS JOIN LATERAL jsonb_array_elements(coalesce(g->'opciones', '[]'::jsonb)) o
             GROUP BY 1, 2
            HAVING count(*) > 1
          ) d
    ) THEN
        RETURN json_build_object('ok', false, 'error', 'opcion_repetida')::text;
    END IF;

    IF p_menu_id IS NULL THEN
        INSERT INTO seg.menus_custom (empr_id, nombre, descripcion, usuario)
        VALUES (p_empr_id, v_nombre, nullif(btrim(coalesce(p_descripcion, '')), ''), p_quien)
        RETURNING menu_id INTO v_menu_id;
        v_accion := 'menu.crear';
    ELSE
        UPDATE seg.menus_custom
           SET nombre = v_nombre,
               descripcion = nullif(btrim(coalesce(p_descripcion, '')), ''),
               usuario = p_quien
         WHERE menu_id = v_menu_id;
        DELETE FROM seg.menus_custom_items WHERE menu_id = v_menu_id;
        v_accion := 'menu.editar';
    END IF;

    FOR v_grupo IN SELECT value FROM jsonb_array_elements(p_items) LOOP
        v_orden_grupo := v_orden_grupo + 1;
        INSERT INTO seg.menus_custom_items
            (menu_id, tipo, etiqueta, etiqueta_icono, orden)
        VALUES
            (v_menu_id, 'grupo', btrim(v_grupo->>'etiqueta'),
             nullif(btrim(coalesce(v_grupo->>'icono', '')), ''), v_orden_grupo)
        RETURNING item_id INTO v_grupo_id;

        v_orden_opcion := 0;
        FOR v_opcion IN SELECT value FROM jsonb_array_elements(coalesce(v_grupo->'opciones', '[]'::jsonb)) LOOP
            v_orden_opcion := v_orden_opcion + 1;
            INSERT INTO seg.menus_custom_items
                (menu_id, tipo, padre_id, modulo, opcion, etiqueta, orden)
            VALUES
                (v_menu_id, 'opcion', v_grupo_id, v_opcion->>'modulo', v_opcion->>'opcion',
                 nullif(btrim(coalesce(v_opcion->>'etiqueta', '')), ''), v_orden_opcion);
        END LOOP;
    END LOOP;

    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, v_accion, 'menu', v_menu_id::text,
            jsonb_build_object('nombre', v_nombre, 'grupos', jsonb_array_length(p_items)));

    RETURN json_build_object('ok', true, 'menu_id', v_menu_id, 'nombre', v_nombre)::text;
EXCEPTION
    WHEN unique_violation THEN
        RETURN json_build_object('ok', false, 'error', 'nombre_repetido')::text;
END;
$$;

CREATE OR REPLACE FUNCTION seg.menu_copiar(
    p_menu_id integer,
    p_empr_id integer,
    p_quien varchar
) RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_origen seg.menus_custom%ROWTYPE;
    v_menu_id integer;
    v_nombre text;
    v_base text;
    v_n integer := 2;
    v_grupo record;
    v_opcion record;
    v_grupo_id integer;
    v_grupo_nuevo integer;
BEGIN
    SELECT * INTO v_origen
      FROM seg.menus_custom mc
     WHERE mc.menu_id = p_menu_id AND mc.empr_id = p_empr_id AND mc.eliminado = false;
    IF NOT FOUND THEN
        RETURN json_build_object('ok', false, 'error', 'no_existe')::text;
    END IF;

    v_base := v_origen.nombre || ' (copia)';
    v_nombre := v_base;
    WHILE EXISTS (
        SELECT 1 FROM seg.menus_custom mc
         WHERE mc.empr_id = p_empr_id AND lower(btrim(mc.nombre)) = lower(v_nombre)
    ) LOOP
        v_nombre := v_base || ' ' || v_n;
        v_n := v_n + 1;
    END LOOP;

    INSERT INTO seg.menus_custom (empr_id, nombre, descripcion, usuario)
    VALUES (p_empr_id, v_nombre, v_origen.descripcion, p_quien)
    RETURNING menu_id INTO v_menu_id;

    FOR v_grupo IN
        SELECT * FROM seg.menus_custom_items i
         WHERE i.menu_id = p_menu_id AND i.tipo = 'grupo'
         ORDER BY i.orden, i.item_id
    LOOP
        INSERT INTO seg.menus_custom_items (menu_id, tipo, etiqueta, etiqueta_icono, orden)
        VALUES (v_menu_id, 'grupo', v_grupo.etiqueta, v_grupo.etiqueta_icono, v_grupo.orden)
        RETURNING item_id INTO v_grupo_id;

        v_grupo_nuevo := v_grupo_id;

        FOR v_opcion IN
            SELECT * FROM seg.menus_custom_items i
             WHERE i.menu_id = p_menu_id AND i.tipo = 'opcion' AND i.padre_id = v_grupo.item_id
             ORDER BY i.orden, i.item_id
        LOOP
            INSERT INTO seg.menus_custom_items
                (menu_id, tipo, padre_id, modulo, opcion, etiqueta, orden)
            VALUES
                (v_menu_id, 'opcion', v_grupo_nuevo, v_opcion.modulo, v_opcion.opcion,
                 v_opcion.etiqueta, v_opcion.orden);
        END LOOP;
    END LOOP;

    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, 'menu.duplicar', 'menu', v_menu_id::text,
            jsonb_build_object('origen', p_menu_id, 'nombre', v_nombre));

    RETURN json_build_object('ok', true, 'menu_id', v_menu_id, 'nombre', v_nombre)::text;
END;
$$;

CREATE OR REPLACE FUNCTION seg.menu_baja(
    p_menu_id integer,
    p_empr_id integer,
    p_quien varchar
) RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_nombre text;
    v_personas integer;
BEGIN
    SELECT mc.nombre INTO v_nombre
      FROM seg.menus_custom mc
     WHERE mc.menu_id = p_menu_id AND mc.empr_id = p_empr_id AND mc.eliminado = false;
    IF NOT FOUND THEN
        RETURN json_build_object('ok', false, 'error', 'no_existe')::text;
    END IF;

    SELECT count(DISTINCT a.email) INTO v_personas
      FROM seg.menus_asignaciones a
     WHERE a.menu_id = p_menu_id AND a.email IS NOT NULL;

    DELETE FROM seg.menus_asignaciones WHERE menu_id = p_menu_id AND empr_id = p_empr_id;

    UPDATE seg.menus_custom
       SET eliminado = true, usuario = p_quien
     WHERE menu_id = p_menu_id;

    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, 'menu.baja', 'menu', p_menu_id::text,
            jsonb_build_object('nombre', v_nombre, 'personas_directas', v_personas));

    RETURN json_build_object('ok', true, 'nombre', v_nombre, 'personas', v_personas)::text;
END;
$$;

CREATE OR REPLACE FUNCTION seg.menu_asignar(
    p_menu_id integer,
    p_empr_id integer,
    p_grupo varchar,
    p_role varchar,
    p_email varchar,
    p_quien varchar
) RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_menu text;
    v_anterior text;
    v_email text;
    v_role text;
    v_nombre text;
BEGIN
    SELECT mc.nombre INTO v_menu
      FROM seg.menus_custom mc
     WHERE mc.menu_id = p_menu_id AND mc.empr_id = p_empr_id AND mc.eliminado = false;
    IF NOT FOUND THEN
        RETURN json_build_object('ok', false, 'error', 'no_existe')::text;
    END IF;

    v_email := nullif(btrim(coalesce(p_email, '')), '');
    v_role := nullif(btrim(coalesce(p_role, '')), '');

    IF (v_email IS NULL AND v_role IS NULL) OR (v_email IS NOT NULL AND v_role IS NOT NULL) THEN
        RETURN json_build_object('ok', false, 'error', 'destino_invalido')::text;
    END IF;

    IF v_email IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1
              FROM seg.memberships_users mu
              JOIN core.empresas e ON e.nombre = mu."group" AND e.empr_id = p_empr_id AND e.eliminado = false
              LEFT JOIN seg.membresias_estado me ON me.email = mu.email AND me."group" = mu."group"
             WHERE lower(mu.email) = lower(v_email)
               AND coalesce(me.estado, 'activo') <> 'baja'
        ) THEN
            RETURN json_build_object('ok', false, 'error', 'persona_ajena')::text;
        END IF;

        SELECT mc.nombre INTO v_anterior
          FROM seg.menus_asignaciones a
          JOIN seg.menus_custom mc ON mc.menu_id = a.menu_id
         WHERE a.empr_id = p_empr_id AND a.email IS NOT NULL AND lower(a.email) = lower(v_email)
         LIMIT 1;

        DELETE FROM seg.menus_asignaciones
         WHERE empr_id = p_empr_id AND email IS NOT NULL AND lower(email) = lower(v_email);
    ELSE
        IF NOT EXISTS (
            SELECT 1
              FROM seg.memberships_users mu
              JOIN core.empresas e ON e.nombre = mu."group" AND e.empr_id = p_empr_id AND e.eliminado = false
             WHERE mu.role = v_role
        ) THEN
            RETURN json_build_object('ok', false, 'error', 'rol_ajeno')::text;
        END IF;

        SELECT mc.nombre INTO v_anterior
          FROM seg.menus_asignaciones a
          JOIN seg.menus_custom mc ON mc.menu_id = a.menu_id
         WHERE a.empr_id = p_empr_id AND a.role = v_role AND a.email IS NULL
         LIMIT 1;

        DELETE FROM seg.menus_asignaciones
         WHERE empr_id = p_empr_id AND email IS NULL AND role = v_role;
    END IF;

    INSERT INTO seg.menus_asignaciones (menu_id, empr_id, "group", role, email, usuario)
    VALUES (p_menu_id, p_empr_id, p_grupo, v_role, v_email, p_quien);

    SELECT coalesce(nullif(btrim(p_grupo), ''), e.nombre) INTO v_nombre
      FROM core.empresas e WHERE e.empr_id = p_empr_id;

    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, 'menu.asignar', 'menu', p_menu_id::text,
            jsonb_build_object('menu', v_menu, 'rol', v_role, 'persona', v_email,
                               'anterior', v_anterior, 'grupo', v_nombre));

    RETURN json_build_object('ok', true, 'menu', v_menu, 'anterior', v_anterior)::text;
END;
$$;

CREATE OR REPLACE FUNCTION seg.menu_quitar_asignacion(
    p_menu_id integer,
    p_empr_id integer,
    p_email varchar,
    p_quien varchar
) RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
    v_email text;
    v_borradas integer;
BEGIN
    v_email := nullif(btrim(coalesce(p_email, '')), '');
    IF v_email IS NULL THEN
        RETURN json_build_object('ok', false, 'error', 'persona_invalida')::text;
    END IF;

    DELETE FROM seg.menus_asignaciones
     WHERE menu_id = p_menu_id AND empr_id = p_empr_id
       AND email IS NOT NULL AND lower(email) = lower(v_email);
    GET DIAGNOSTICS v_borradas = ROW_COUNT;

    IF v_borradas = 0 THEN
        RETURN json_build_object('ok', false, 'error', 'no_existe')::text;
    END IF;

    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, 'menu.quitar_asignacion', 'menu', p_menu_id::text,
            jsonb_build_object('persona', v_email));

    RETURN json_build_object('ok', true)::text;
END;
$$;

-- ---------------------------------------------------------------------------
-- 4. Regla R3 · menú resuelto (persona → rol → predeterminado)
--
-- Devuelve una fila por opción. Las claves grupo/opción van planas para que el
-- DataService las devuelva sin JSON anidado; el módulo y Tools arman el árbol.
-- ---------------------------------------------------------------------------
-- La firma de 3 argumentos queda reemplazada por la de 5 con valores por defecto.
DROP FUNCTION IF EXISTS seg.menu_resuelto(varchar, integer, varchar, boolean);
DROP FUNCTION IF EXISTS seg.menu_resuelto(varchar, integer, varchar);

CREATE OR REPLACE FUNCTION seg.menu_resuelto(
    p_email varchar,
    p_empr_id integer,
    p_rol varchar,
    p_todos boolean DEFAULT false,
    p_predeterminado boolean DEFAULT false
) RETURNS TABLE (
    menu_nombre varchar,
    origen varchar,
    orden_grupo integer,
    grupo varchar,
    grupo_icono varchar,
    orden_opcion integer,
    modulo varchar,
    opcion varchar,
    etiqueta varchar,
    icono varchar,
    url varchar,
    estado varchar,
    plan_codigo varchar,
    plan_nombre varchar,
    plan_icono varchar,
    url_presentacion varchar
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_nombre_empresa varchar;
    v_plan_id integer;
    v_estado varchar;
    v_estado_plan varchar;
    v_email varchar;
    v_rol varchar;
    v_menu_id integer;
    v_menu_nombre varchar;
    v_origen varchar;
BEGIN
    SELECT e.nombre, e.plan_id, coalesce(e.estado, ''), coalesce(e.estado_plan, '')
      INTO v_nombre_empresa, v_plan_id, v_estado, v_estado_plan
      FROM core.empresas e
     WHERE e.empr_id = p_empr_id AND e.eliminado = false;

    IF NOT FOUND OR v_estado = 'suspendida' THEN
        RETURN;
    END IF;

    v_email := nullif(btrim(coalesce(p_email, '')), '');
    v_rol := nullif(btrim(coalesce(p_rol, '')), '');

    IF v_email IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1 FROM seg.memberships_users mu
              LEFT JOIN seg.membresias_estado me
                     ON me.email = mu.email AND me."group" = mu."group"
             WHERE lower(mu.email) = lower(v_email)
               AND mu."group" = v_nombre_empresa
               AND coalesce(me.estado, 'activo') = 'activo'
        ) THEN
            RETURN;
        END IF;
    END IF;

    -- "Predeterminado" del constructor: sin resolver asignaciones y sin filtrar
    -- por rol (el administrador quiere ver el menú base completo).
    IF p_todos THEN
        v_email := NULL;
        v_rol := NULL;
        v_menu_id := NULL;
        v_menu_nombre := NULL;
        v_origen := 'predeterminado';
    ELSIF p_predeterminado THEN
        v_menu_id := NULL;
        v_menu_nombre := NULL;
        v_origen := 'predeterminado';
    END IF;

    -- Resolución del menú: persona, después el primer rol con menú, después
    -- el predeterminado. Para "Ver como rol" se usa el rol pedido.
    IF NOT p_todos AND NOT p_predeterminado AND v_email IS NOT NULL THEN
        SELECT a.menu_id, mc.nombre INTO v_menu_id, v_menu_nombre
          FROM seg.menus_asignaciones a
          JOIN seg.menus_custom mc ON mc.menu_id = a.menu_id AND mc.eliminado = false
         WHERE a.empr_id = p_empr_id AND a.email IS NOT NULL AND lower(a.email) = lower(v_email)
         ORDER BY a.fecha DESC
         LIMIT 1;
        IF FOUND THEN
            v_origen := 'persona';
        END IF;
    END IF;

    IF v_menu_id IS NULL AND NOT p_predeterminado THEN
        IF v_email IS NOT NULL AND v_rol IS NULL THEN
            SELECT a.menu_id, mc.nombre, a.role INTO v_menu_id, v_menu_nombre, v_rol
              FROM seg.menus_asignaciones a
              JOIN seg.menus_custom mc ON mc.menu_id = a.menu_id AND mc.eliminado = false
              JOIN seg.memberships_users mu
                ON mu."group" = v_nombre_empresa AND mu.role = a.role
               AND lower(mu.email) = lower(v_email)
             WHERE a.empr_id = p_empr_id AND a.role IS NOT NULL AND a.email IS NULL
             ORDER BY a.role
             LIMIT 1;
        ELSE
            SELECT a.menu_id, mc.nombre INTO v_menu_id, v_menu_nombre
              FROM seg.menus_asignaciones a
              JOIN seg.menus_custom mc ON mc.menu_id = a.menu_id AND mc.eliminado = false
             WHERE a.empr_id = p_empr_id AND a.role = v_rol AND a.email IS NULL
             ORDER BY a.fecha DESC
             LIMIT 1;
        END IF;

        IF v_menu_id IS NOT NULL THEN
            v_origen := 'rol';
        END IF;
    END IF;

    IF v_menu_id IS NULL THEN
        v_origen := 'predeterminado';

        RETURN QUERY
        WITH raiz AS (
            SELECT m.modulo, m.opcion, m.texto, m.url, m.url_icono, m.orden
              FROM seg.menues m
             WHERE m.eliminado = 0
               AND m.publicacion = 'publicada'
               AND (m.opcion_padre IS NULL OR m.opcion_padre = '')
        ),
        hojas AS (
            SELECT r.modulo, r.opcion AS raiz_opcion, r.texto AS grupo, r.url_icono AS grupo_icono,
                   r.orden AS orden_grupo,
                   r.modulo AS op_modulo, r.opcion AS op_opcion, r.texto AS op_texto,
                   r.url AS op_url, r.url_icono AS op_icono, 0 AS orden_opcion
              FROM raiz r
             WHERE coalesce(r.url, '') <> ''
        ),
        opciones AS (
            SELECT r.modulo, r.opcion AS raiz_opcion, r.texto AS grupo, r.url_icono AS grupo_icono,
                   r.orden AS orden_grupo,
                   m.modulo AS op_modulo, m.opcion AS op_opcion, m.texto AS op_texto,
                   m.url AS op_url, m.url_icono AS op_icono, m.orden AS orden_opcion
              FROM raiz r
              JOIN seg.menues m
                ON m.modulo = r.modulo AND m.opcion_padre = r.opcion AND m.eliminado = 0
             WHERE m.publicacion = 'publicada'
            UNION ALL
            SELECT * FROM hojas
        ),
        calculado AS (
            SELECT o.*,
                   CASE WHEN p_todos THEN true
                        WHEN v_email IS NOT NULL THEN
                       EXISTS (
                           SELECT 1 FROM seg.memberships_menues mm
                            WHERE mm.modulo = o.op_modulo AND mm.opcion = o.op_opcion
                              AND mm."group" = v_nombre_empresa AND mm.eliminado = 0
                              AND mm.role IN (
                                  SELECT mu.role FROM seg.memberships_users mu
                                   WHERE lower(mu.email) = lower(v_email)
                                     AND mu."group" = v_nombre_empresa))
                       OR (
                           (SELECT m2.opcion_padre FROM seg.menues m2
                             WHERE m2.modulo = o.op_modulo AND m2.opcion = o.op_opcion) IS NOT NULL
                           AND EXISTS (
                               SELECT 1 FROM seg.memberships_menues mp
                                WHERE mp.modulo = o.op_modulo
                                  AND mp.opcion = (SELECT m2.opcion_padre FROM seg.menues m2
                                                    WHERE m2.modulo = o.op_modulo AND m2.opcion = o.op_opcion)
                                  AND mp."group" = v_nombre_empresa AND mp.eliminado = 0
                                  AND mp.role IN (
                                      SELECT mu.role FROM seg.memberships_users mu
                                       WHERE lower(mu.email) = lower(v_email)
                                         AND mu."group" = v_nombre_empresa))
                           AND NOT EXISTS (
                               SELECT 1 FROM seg.memberships_menues mh
                                JOIN seg.menues h ON h.modulo = mh.modulo AND h.opcion = mh.opcion
                                WHERE h.modulo = o.op_modulo
                                  AND h.opcion_padre = (SELECT m2.opcion_padre FROM seg.menues m2
                                                         WHERE m2.modulo = o.op_modulo AND m2.opcion = o.op_opcion)
                                  AND mh."group" = v_nombre_empresa AND mh.eliminado = 0
                                  AND mh.role IN (
                                      SELECT mu.role FROM seg.memberships_users mu
                                       WHERE lower(mu.email) = lower(v_email)
                                         AND mu."group" = v_nombre_empresa))
                       )
                   ELSE
                       EXISTS (
                           SELECT 1 FROM seg.memberships_menues mm
                            WHERE mm.modulo = o.op_modulo AND mm.opcion = o.op_opcion
                              AND mm."group" = v_nombre_empresa AND mm.eliminado = 0
                              AND mm.role = v_rol)
                       OR (
                           EXISTS (
                               SELECT 1 FROM seg.memberships_menues mp
                                WHERE mp.modulo = o.op_modulo
                                  AND mp.opcion = (SELECT m2.opcion_padre FROM seg.menues m2
                                                    WHERE m2.modulo = o.op_modulo AND m2.opcion = o.op_opcion)
                                  AND mp."group" = v_nombre_empresa AND mp.eliminado = 0
                                  AND mp.role = v_rol)
                           AND NOT EXISTS (
                               SELECT 1 FROM seg.memberships_menues mh
                                JOIN seg.menues h ON h.modulo = mh.modulo AND h.opcion = mh.opcion
                                WHERE h.modulo = o.op_modulo
                                  AND h.opcion_padre = (SELECT m2.opcion_padre FROM seg.menues m2
                                                         WHERE m2.modulo = o.op_modulo AND m2.opcion = o.op_opcion)
                                  AND mh."group" = v_nombre_empresa AND mh.eliminado = 0
                                  AND mh.role = v_rol))
                   END AS permiso,
                   CASE WHEN v_plan_id IS NULL THEN true
                        ELSE EXISTS (SELECT 1 FROM seg.planes_funcionalidades pf
                                      WHERE pf.plan_id = v_plan_id
                                        AND pf.modulo = o.op_modulo AND pf.opcion = o.op_opcion)
                   END AS en_plan,
                   coalesce((SELECT ef.activa FROM seg.empresas_funcionalidades ef
                              WHERE ef.empr_id = p_empr_id
                                AND ef.modulo = o.op_modulo AND ef.opcion = o.op_opcion), false) AS activa
              FROM opciones o
        )
        SELECT v_menu_nombre::varchar, v_origen::varchar,
               c.orden_grupo, c.grupo::varchar, coalesce(nullif(c.grupo_icono, ''), '')::varchar,
               c.orden_opcion, c.op_modulo::varchar, c.op_opcion::varchar,
               c.op_texto::varchar, coalesce(nullif(c.op_icono, ''), 'fa fa-circle-o')::varchar,
               c.op_url::varchar,
               (CASE WHEN (v_estado_plan <> 'vencido' AND c.en_plan AND c.activa) THEN 'visible'
                     WHEN (v_estado_plan = 'vencido' OR NOT c.en_plan) THEN 'otro_plan'
                     ELSE NULL END)::varchar,
               pmin.codigo::varchar, pmin.nombre::varchar, pmin.icono::varchar,
               ('traz-comp-adm/presentacion/' || c.op_modulo || '/' || c.op_opcion)::varchar
          FROM calculado c
          LEFT JOIN LATERAL (
              SELECT p.codigo, p.nombre, p.icono
                FROM seg.planes p
                JOIN seg.planes_funcionalidades pf
                  ON pf.plan_id = p.plan_id
                 AND pf.modulo = c.op_modulo AND pf.opcion = c.op_opcion
               WHERE p.activo = true
                 AND (v_estado_plan <> 'vencido' OR p.gratuito = false)
               ORDER BY p.orden, p.plan_id
               LIMIT 1
          ) pmin ON true
         WHERE (p_todos OR c.permiso)
           AND (v_estado_plan = 'vencido' OR NOT c.en_plan OR c.activa)
         ORDER BY c.orden_grupo,
                  CASE WHEN (v_estado_plan <> 'vencido' AND c.en_plan AND c.activa) THEN 0 ELSE 1 END,
                  c.orden_opcion, c.op_opcion;
        RETURN;
    END IF;

    -- Menú custom: los grupos y opciones tal como los armó el administrador.
    RETURN QUERY
    SELECT v_menu_nombre::varchar, v_origen::varchar,
           g.orden, g.etiqueta::varchar, coalesce(nullif(g.etiqueta_icono, ''), '')::varchar,
           o.orden, m.modulo::varchar, m.opcion::varchar,
           coalesce(nullif(o.etiqueta, ''), m.texto)::varchar,
           coalesce(nullif(m.url_icono, ''), 'fa fa-circle-o')::varchar,
           m.url::varchar,
           (CASE WHEN (v_estado_plan <> 'vencido' AND c.en_plan AND c.activa) THEN 'visible'
                 WHEN (v_estado_plan = 'vencido' OR NOT c.en_plan) THEN 'otro_plan'
                 ELSE NULL END)::varchar,
           pmin.codigo::varchar, pmin.nombre::varchar, pmin.icono::varchar,
           ('traz-comp-adm/presentacion/' || m.modulo || '/' || m.opcion)::varchar
      FROM seg.menus_custom_items g
      JOIN seg.menus_custom_items o
        ON o.menu_id = g.menu_id AND o.padre_id = g.item_id AND o.tipo = 'opcion'
      JOIN seg.menues m
        ON m.modulo = o.modulo AND m.opcion = o.opcion AND m.eliminado = 0
      CROSS JOIN LATERAL (
          SELECT CASE WHEN v_plan_id IS NULL THEN true
                      ELSE EXISTS (SELECT 1 FROM seg.planes_funcionalidades pf
                                    WHERE pf.plan_id = v_plan_id
                                      AND pf.modulo = m.modulo AND pf.opcion = m.opcion)
                 END AS en_plan,
                 coalesce((SELECT ef.activa FROM seg.empresas_funcionalidades ef
                            WHERE ef.empr_id = p_empr_id
                              AND ef.modulo = m.modulo AND ef.opcion = m.opcion), false) AS activa,
                 (CASE WHEN v_email IS NOT NULL THEN
                      EXISTS (
                          SELECT 1 FROM seg.memberships_menues mm
                           WHERE mm.modulo = m.modulo AND mm.opcion = m.opcion
                             AND mm."group" = v_nombre_empresa AND mm.eliminado = 0
                             AND mm.role IN (
                                 SELECT mu.role FROM seg.memberships_users mu
                                  WHERE lower(mu.email) = lower(v_email)
                                    AND mu."group" = v_nombre_empresa))
                      OR (
                          coalesce(m.opcion_padre, '') <> ''
                          AND EXISTS (
                              SELECT 1 FROM seg.memberships_menues mp
                               WHERE mp.modulo = m.modulo AND mp.opcion = m.opcion_padre
                                 AND mp."group" = v_nombre_empresa AND mp.eliminado = 0
                                 AND mp.role IN (
                                     SELECT mu.role FROM seg.memberships_users mu
                                      WHERE lower(mu.email) = lower(v_email)
                                        AND mu."group" = v_nombre_empresa))
                          AND NOT EXISTS (
                              SELECT 1 FROM seg.memberships_menues mh
                               JOIN seg.menues h ON h.modulo = mh.modulo AND h.opcion = mh.opcion
                               WHERE h.modulo = m.modulo AND h.opcion_padre = m.opcion_padre
                                 AND mh."group" = v_nombre_empresa AND mh.eliminado = 0
                                 AND mh.role IN (
                                     SELECT mu.role FROM seg.memberships_users mu
                                      WHERE lower(mu.email) = lower(v_email)
                                        AND mu."group" = v_nombre_empresa))
                      )
                  ELSE
                      EXISTS (
                          SELECT 1 FROM seg.memberships_menues mm
                           WHERE mm.modulo = m.modulo AND mm.opcion = m.opcion
                             AND mm."group" = v_nombre_empresa AND mm.eliminado = 0
                             AND mm.role = v_rol)
                      OR (
                          coalesce(m.opcion_padre, '') <> ''
                          AND EXISTS (
                              SELECT 1 FROM seg.memberships_menues mp
                               WHERE mp.modulo = m.modulo AND mp.opcion = m.opcion_padre
                                 AND mp."group" = v_nombre_empresa AND mp.eliminado = 0
                                 AND mp.role = v_rol)
                          AND NOT EXISTS (
                              SELECT 1 FROM seg.memberships_menues mh
                               JOIN seg.menues h ON h.modulo = mh.modulo AND h.opcion = mh.opcion
                               WHERE h.modulo = m.modulo AND h.opcion_padre = m.opcion_padre
                                 AND mh."group" = v_nombre_empresa AND mh.eliminado = 0
                                 AND mh.role = v_rol))
                  END) AS permiso
      ) c
      LEFT JOIN LATERAL (
          SELECT p.codigo, p.nombre, p.icono
            FROM seg.planes p
            JOIN seg.planes_funcionalidades pf
              ON pf.plan_id = p.plan_id AND pf.modulo = m.modulo AND pf.opcion = m.opcion
           WHERE p.activo = true
             AND (v_estado_plan <> 'vencido' OR p.gratuito = false)
           ORDER BY p.orden, p.plan_id
           LIMIT 1
      ) pmin ON true
     WHERE g.menu_id = v_menu_id AND g.tipo = 'grupo'
       AND m.publicacion = 'publicada'
       AND m.tipo IN ('pantalla', 'accion')
       AND coalesce(m.url, '') <> ''
       AND (p_todos OR c.permiso)
       AND (v_estado_plan = 'vencido' OR NOT c.en_plan OR c.activa)
     ORDER BY g.orden, o.orden, o.item_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- 5. Envoltorios de texto para WSO2 EI 6.5 / DSS
--
-- EI 6.5 lanza NullPointerException al bindear un parametro usado en un
-- cast(:param as jsonb). Las funciones reciben texto y castean adentro.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION seg.menu_guardar(
    p_menu_id integer,
    p_empr_id integer,
    p_nombre varchar,
    p_descripcion text,
    p_items text,
    p_quien varchar
) RETURNS text
LANGUAGE sql
AS $$
    SELECT seg.menu_guardar($1, $2, $3, $4, $5::jsonb, $6);
$$;

CREATE OR REPLACE FUNCTION seg.auditoria_agregar(
    p_quien varchar,
    p_empr_id integer,
    p_accion varchar,
    p_entidad varchar,
    p_identificador varchar,
    p_detalle text
) RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, p_accion, p_entidad, p_identificador,
            CASE WHEN p_detalle IS NULL OR btrim(p_detalle) = '' THEN NULL
                 ELSE p_detalle::jsonb END);
    RETURN 'ok';
END;
$$;


CREATE OR REPLACE FUNCTION seg.menu_guardar(
    p_menu_id integer,
    p_empr_id integer,
    p_nombre varchar,
    p_descripcion text,
    p_items varchar,
    p_quien varchar
) RETURNS text
LANGUAGE sql
AS $$
    SELECT seg.menu_guardar($1, $2, $3, $4, $5::jsonb, $6);
$$;

CREATE OR REPLACE FUNCTION seg.auditoria_agregar(
    p_quien varchar,
    p_empr_id integer,
    p_accion varchar,
    p_entidad varchar,
    p_identificador varchar,
    p_detalle varchar
) RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, p_accion, p_entidad, p_identificador,
            CASE WHEN p_detalle IS NULL OR btrim(p_detalle) = '' THEN NULL
                 ELSE p_detalle::jsonb END);
    RETURN 'ok';
END;
$$;

COMMIT;
