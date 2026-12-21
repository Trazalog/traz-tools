-- v2.8.1.10 — Indicadores del Tablero por empresa: galería, elección del administrador y
-- conjunto por defecto que arma la entrevista de Kuntur (KPI-DISP-01, partes C y E).
--
-- Análisis de impacto: doc/historial/agente/analisis-impacto-disponibilidad-unica.md
-- (decisiones del PM del 2026-12-21: todo en una entrega; la entrevista no pisa lo que eligió el
-- administrador; por módulo hay un conjunto por defecto y el resto queda en la galería).
--
-- Qué NO cambia: kpi.definiciones, kpi.cache, kpi.correr() y los valores de los indicadores.
-- Una empresa sin fila en kpi.tablero_config ve el conjunto por defecto de sus módulos activos.
--
-- Requiere v2.8.1.9. Idempotente. Probado en PostgreSQL 11.
-- Rollback: kpi_tablero_indicadores.rollback.sql.

-- ---------------------------------------------------------------------------
-- Galería: todos los indicadores que se pueden poner en el Tablero.
--   fuente  'tools'     un KPI de kpi.definiciones (Dash/kpi)
--           'man_serie' la serie mes a mes de AssetPlanner (man_kpi_serie, Dash/kpiManSerie)
--           'man'       un valor de Mantenimiento que no es serie (Dash/kpiManDato)
--   serie   para 'man_serie', qué columna de la serie dibuja
--   grafico 'bar' | 'doughnut' | 'line' | 'numero' | 'barras_mes' | 'linea_mes'
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS kpi.tablero_catalogo (
    kpi_id        varchar(64)   PRIMARY KEY,
    modulo        varchar(16)   NOT NULL,
    titulo        varchar(120)  NOT NULL,
    descripcion   varchar(400)  NOT NULL DEFAULT '',
    fuente        varchar(16)   NOT NULL,
    kpi_nombre    varchar(64)   NOT NULL,
    serie         varchar(32),
    grafico       varchar(16)   NOT NULL,
    color         varchar(16)   NOT NULL DEFAULT '#2b6cb0',
    ancho         smallint      NOT NULL DEFAULT 6,
    alto          smallint      NOT NULL DEFAULT 260,
    refresh_seg   integer       NOT NULL DEFAULT 600,
    por_defecto   boolean       NOT NULL DEFAULT false,
    orden         smallint      NOT NULL DEFAULT 100,
    activo        boolean       NOT NULL DEFAULT true,
    CONSTRAINT tablero_catalogo_modulo_ck CHECK (modulo IN ('MAN', 'ALM', 'HER', 'TAR')),
    CONSTRAINT tablero_catalogo_fuente_ck CHECK (fuente IN ('tools', 'man', 'man_serie')),
    CONSTRAINT tablero_catalogo_ancho_ck  CHECK (ancho BETWEEN 3 AND 12)
);

COMMENT ON TABLE kpi.tablero_catalogo IS
    'Galeria de indicadores del Tablero. por_defecto = entra en el conjunto inicial de su modulo (KPI-DISP-01).';

-- Los de Mantenimiento son los siete gráficos del escritorio de AssetPlanner (otrabajos/dashOriginal.php),
-- con su misma forma. Los de Almacenes y Herramientas son los que el Tablero ya mostraba.
INSERT INTO kpi.tablero_catalogo
    (kpi_id, modulo, titulo, descripcion, fuente, kpi_nombre, serie, grafico, color, ancho, alto, refresh_seg, por_defecto, orden)
VALUES
    ('man_disponibilidad', 'MAN', 'Disponibilidad [%]',
     'Horas laborales en que los equipos no estuvieron en reparación, mes a mes. La línea es la meta.',
     'man_serie', 'man_kpi_serie', 'disponibilidad', 'barras_mes', '#2b6cb0', 12, 300, 600, true, 10),
    ('man_mttr', 'MAN', 'MTTR (tiempo medio de reparación)',
     'Horas de reparación dividido cantidad de fallas, mes a mes.',
     'man_serie', 'man_kpi_serie', 'mttr', 'barras_mes', '#c53030', 6, 260, 600, true, 20),
    ('man_ot_tipo', 'MAN', 'Mantenimiento [%]',
     'Órdenes de trabajo cerradas, por tipo (correctivo, preventivo, predictivo, backlog).',
     'man', 'man_ot_tipo', NULL, 'doughnut', '#dd1100', 6, 260, 600, true, 30),
    ('man_mtbf', 'MAN', 'MTBF (tiempo medio entre fallas)',
     'MTTR más MTTF, mes a mes.',
     'man_serie', 'man_kpi_serie', 'mtbf', 'barras_mes', '#6b46c1', 6, 260, 600, false, 40),
    ('man_mttf', 'MAN', 'MTTF (tiempo medio hasta la falla)',
     'Horas activas dividido cantidad de fallas, mes a mes.',
     'man_serie', 'man_kpi_serie', 'mttf', 'barras_mes', '#2f855a', 6, 260, 600, false, 50),
    ('man_confiabilidad', 'MAN', 'Índice de confiabilidad',
     'MTBF dividido (MTBF + MTTR), mes a mes.',
     'man_serie', 'man_kpi_serie', 'confiabilidad', 'linea_mes', '#b7791f', 6, 260, 600, false, 60),
    ('man_equipos_operativos', 'MAN', 'Equipos operativos [%]',
     'Equipos activos contra equipos en reparación, hoy.',
     'man', 'man_equipos_operativos', NULL, 'doughnut', '#008d4c', 6, 260, 600, false, 70),
    ('alm_reorder', 'ALM', 'Artículos por debajo del punto de pedido',
     'Artículos críticos por depósito.',
     'tools', 'alm_reorder', NULL, 'bar', '#2f855a', 6, 260, 600, true, 110),
    ('alm_mov_sin_entregar', 'ALM', 'Movimientos sin entregar',
     'Movimientos de almacén pendientes de entrega.',
     'tools', 'alm_mov_sin_entregar', NULL, 'doughnut', '#2f855a', 6, 260, 600, true, 120),
    ('her_transito', 'HER', 'Herramientas en tránsito vs total',
     'Herramientas fuera del pañol sobre el total.',
     'tools', 'her_transito', NULL, 'doughnut', '#c05621', 6, 260, 600, true, 210)
ON CONFLICT (kpi_id) DO UPDATE SET
    modulo = EXCLUDED.modulo, titulo = EXCLUDED.titulo, descripcion = EXCLUDED.descripcion,
    fuente = EXCLUDED.fuente, kpi_nombre = EXCLUDED.kpi_nombre, serie = EXCLUDED.serie,
    grafico = EXCLUDED.grafico, color = EXCLUDED.color, ancho = EXCLUDED.ancho, alto = EXCLUDED.alto,
    refresh_seg = EXCLUDED.refresh_seg, por_defecto = EXCLUDED.por_defecto, orden = EXCLUDED.orden;

-- ---------------------------------------------------------------------------
-- Lo elegido por cada empresa. Sin filas, la empresa ve el conjunto por defecto.
--   origen 'entrevista' lo armó la entrevista de Kuntur; 'admin' lo eligió el administrador.
--   Lo que eligió el administrador no lo pisa una entrevista nueva (decisión del PM, 2026-12-21).
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS kpi.tablero_config (
    empr_id         integer       PRIMARY KEY,
    origen          varchar(16)   NOT NULL,
    usuario         varchar(255)  NOT NULL,
    actualizado_en  timestamp     NOT NULL DEFAULT now(),
    CONSTRAINT tablero_config_origen_ck CHECK (origen IN ('entrevista', 'admin'))
);

CREATE TABLE IF NOT EXISTS kpi.tablero_empresa (
    empr_id   integer      NOT NULL REFERENCES kpi.tablero_config (empr_id) ON DELETE CASCADE,
    kpi_id    varchar(64)  NOT NULL REFERENCES kpi.tablero_catalogo (kpi_id),
    orden     smallint     NOT NULL,
    PRIMARY KEY (empr_id, kpi_id)
);

COMMENT ON TABLE kpi.tablero_empresa IS
    'Indicadores elegidos por empresa y su orden. Sin fila en tablero_config: conjunto por defecto.';

-- ---------------------------------------------------------------------------
-- Los indicadores que ve una empresa, en orden, con todo lo que necesita la caja.
-- p_modulos: códigos de los módulos activos de la empresa ('MAN,ALM,...'); solo se usa cuando la
-- empresa todavía no tiene elección guardada (conjunto por defecto).
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION kpi.tablero_de_empresa(p_empr_id integer, p_modulos varchar)
RETURNS TABLE (kpi_id varchar, modulo varchar, titulo varchar, descripcion varchar, fuente varchar,
               kpi_nombre varchar, serie varchar, grafico varchar, color varchar, ancho smallint,
               alto smallint, refresh_seg integer, orden integer, origen varchar)
LANGUAGE sql STABLE
AS $function$
    SELECT c.kpi_id, c.modulo, c.titulo, c.descripcion, c.fuente, c.kpi_nombre, c.serie, c.grafico,
           c.color, c.ancho, c.alto, c.refresh_seg, e.orden::integer, t.origen
      FROM kpi.tablero_config t
      JOIN kpi.tablero_empresa e ON e.empr_id = t.empr_id
      JOIN kpi.tablero_catalogo c ON c.kpi_id = e.kpi_id AND c.activo
     WHERE t.empr_id = p_empr_id
    UNION ALL
    SELECT c.kpi_id, c.modulo, c.titulo, c.descripcion, c.fuente, c.kpi_nombre, c.serie, c.grafico,
           c.color, c.ancho, c.alto, c.refresh_seg, c.orden::integer, 'defecto'::varchar
      FROM kpi.tablero_catalogo c
     WHERE c.activo AND c.por_defecto
       AND c.modulo = ANY (string_to_array(upper(coalesce(p_modulos, '')), ','))
       AND NOT EXISTS (SELECT 1 FROM kpi.tablero_config t WHERE t.empr_id = p_empr_id)
     ORDER BY 13, 1;
$function$;

-- ---------------------------------------------------------------------------
-- El administrador guarda su elección (lista ordenada de kpi_id separada por comas).
-- Ignora los que no están en la galería. Una lista vacía deja el Tablero sin indicadores.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION kpi.tablero_guardar(p_empr_id integer, p_kpis varchar, p_usuario varchar)
RETURNS integer
LANGUAGE plpgsql
AS $function$
DECLARE
    v_cant integer;
BEGIN
    INSERT INTO kpi.tablero_config (empr_id, origen, usuario, actualizado_en)
    VALUES (p_empr_id, 'admin', p_usuario, now())
    ON CONFLICT (empr_id) DO UPDATE SET origen = 'admin', usuario = EXCLUDED.usuario, actualizado_en = now();

    DELETE FROM kpi.tablero_empresa WHERE empr_id = p_empr_id;

    INSERT INTO kpi.tablero_empresa (empr_id, kpi_id, orden)
    SELECT p_empr_id, c.kpi_id, min(k.pos)::smallint
      FROM unnest(string_to_array(coalesce(p_kpis, ''), ',')) WITH ORDINALITY AS k(kpi_id, pos)
      JOIN kpi.tablero_catalogo c ON c.kpi_id = trim(k.kpi_id) AND c.activo
     GROUP BY c.kpi_id;

    GET DIAGNOSTICS v_cant = ROW_COUNT;
    RETURN v_cant;
END;
$function$;

-- ---------------------------------------------------------------------------
-- La entrevista de Kuntur arma el conjunto: los por defecto de cada módulo que la empresa dijo usar
-- (p_modulos: 'mantenimiento,almacenes,...', las claves de la entrevista). Si el administrador ya
-- eligió a mano, no toca nada y devuelve -1: Kuntur se lo propone y él decide.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION kpi.tablero_aplicar_entrevista(p_empr_id integer, p_modulos varchar, p_usuario varchar)
RETURNS integer
LANGUAGE plpgsql
AS $function$
DECLARE
    v_cant integer;
    v_codigos varchar[];
BEGIN
    IF EXISTS (SELECT 1 FROM kpi.tablero_config WHERE empr_id = p_empr_id AND origen = 'admin') THEN
        RETURN -1;
    END IF;

    SELECT array_agg(CASE trim(m)
                         WHEN 'mantenimiento' THEN 'MAN'
                         WHEN 'almacenes'     THEN 'ALM'
                         WHEN 'herramientas'  THEN 'HER'
                         WHEN 'tareas'        THEN 'TAR'
                     END)
      INTO v_codigos
      FROM unnest(string_to_array(lower(coalesce(p_modulos, '')), ',')) AS m;

    INSERT INTO kpi.tablero_config (empr_id, origen, usuario, actualizado_en)
    VALUES (p_empr_id, 'entrevista', p_usuario, now())
    ON CONFLICT (empr_id) DO UPDATE SET origen = 'entrevista', usuario = EXCLUDED.usuario, actualizado_en = now();

    DELETE FROM kpi.tablero_empresa WHERE empr_id = p_empr_id;

    INSERT INTO kpi.tablero_empresa (empr_id, kpi_id, orden)
    SELECT p_empr_id, c.kpi_id, c.orden
      FROM kpi.tablero_catalogo c
     WHERE c.activo AND c.por_defecto AND c.modulo = ANY (coalesce(v_codigos, '{}'));

    GET DIAGNOSTICS v_cant = ROW_COUNT;
    RETURN v_cant;
END;
$function$;

-- ---------------------------------------------------------------------------
-- Parte C: cada meta guarda su período (Kuntur mide hoy los últimos 30 días).
-- ---------------------------------------------------------------------------
ALTER TABLE kpi.objetivos ADD COLUMN IF NOT EXISTS periodo_dias integer NOT NULL DEFAULT 30;
COMMENT ON COLUMN kpi.objetivos.periodo_dias IS
    'Dias hacia atras sobre los que se mide la meta (KPI-DISP-01). 30 = lo que media Kuntur antes de la columna.';
