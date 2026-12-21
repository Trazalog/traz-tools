-- =============================================================================
-- 038 - Lo que Quirqui y Kuntur aprenden de cada empresa (D-106, ADR-017)
-- =============================================================================
-- Idempotente. Rollback: 038-aprendizajes-empresa.rollback.sql
--
-- Decisión del PM (2026-12-07): cuando un usuario cuenta cómo opera su empresa
-- (una corrección, una aclaración), el agente lo anota SIEMPRE:
--   * entra al momento a la memoria privada de esa empresa (agente.memoria,
--     origen 'aprendizaje') y desde ahí lo usan Quirqui y Kuntur, citándolo;
--   * a la vez queda como candidato a la curaduría (origen 'aprendizaje').
--     Si el curador lo rechaza como conocimiento general, en la empresa sigue.
--   * Si el usuario después dice lo contrario y confirma cuál vale, el viejo
--     queda 'desechado' (no se borra: es evidencia) y apunta al que lo reemplazó.
--   * El administrador ve lo anotado y puede desecharlo.
--
-- La tool agente_anotar_aprendizaje es del motor (agente/aprendizajes.py):
-- escribe solo en la base del agente, nunca en Tools.
-- =============================================================================

\set ON_ERROR_STOP on

-- ---------------------------------------------------------------- memoria
ALTER TABLE agente.memoria DROP CONSTRAINT IF EXISTS memoria_origen_ck;
ALTER TABLE agente.memoria ADD CONSTRAINT memoria_origen_ck
    CHECK (origen IN ('consulta', 'hallazgo', 'entrevista', 'ingesta', 'manual', 'aprendizaje'));

ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS estado          text NOT NULL DEFAULT 'vigente';
ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS registrado_por  text;
ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS agente          text;
ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS candidato_id    bigint;
ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS reemplazada_por bigint;
ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS baja_por        text;
ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS motivo_baja     text;
ALTER TABLE agente.memoria ADD COLUMN IF NOT EXISTS fec_baja        timestamptz;

ALTER TABLE agente.memoria DROP CONSTRAINT IF EXISTS memoria_estado_ck;
ALTER TABLE agente.memoria ADD CONSTRAINT memoria_estado_ck
    CHECK (estado IN ('vigente', 'desechado'));
-- Lo desechado dice quién, cuándo y por qué: es la evidencia.
ALTER TABLE agente.memoria DROP CONSTRAINT IF EXISTS memoria_baja_ck;
ALTER TABLE agente.memoria ADD CONSTRAINT memoria_baja_ck
    CHECK (estado = 'vigente' OR (baja_por IS NOT NULL AND fec_baja IS NOT NULL AND motivo_baja IS NOT NULL));

COMMENT ON COLUMN agente.memoria.estado          IS 'vigente = los agentes lo usan; desechado = quedó como evidencia (lo contradijo el usuario o lo desechó el administrador). Nunca se borra.';
COMMENT ON COLUMN agente.memoria.registrado_por  IS 'Usuario que lo contó (nick). Solo para aprendizajes.';
COMMENT ON COLUMN agente.memoria.agente          IS 'Agente que lo anotó (quirqui, kuntur).';
COMMENT ON COLUMN agente.memoria.candidato_id    IS 'Candidato a la curaduría que se generó con este aprendizaje.';
COMMENT ON COLUMN agente.memoria.reemplazada_por IS 'Aprendizaje que lo reemplazó, si el usuario dijo lo contrario y confirmó cuál vale.';
COMMENT ON COLUMN agente.memoria.motivo_baja     IS 'contradicho (lo reemplazó otro) o el texto del administrador.';

CREATE INDEX IF NOT EXISTS memoria_aprendizaje_ix
    ON agente.memoria (empr_id, fec_alta DESC) WHERE origen = 'aprendizaje';

-- ---------------------------------------------------------------- curaduría
ALTER TABLE agente.candidato DROP CONSTRAINT IF EXISTS candidato_origen_ck;
ALTER TABLE agente.candidato ADD CONSTRAINT candidato_origen_ck
    CHECK (origen IN ('patron_operativo', 'entrevista', 'documento', 'feedback', 'plan_accion', 'aprendizaje'));

-- Cuando la empresa corrige o desecha lo que contó, el candidato pendiente se
-- retira (no tiene sentido hacer general algo que la empresa dice que no vale).
-- Solo esas columnas: el motor no aprueba nada.
GRANT UPDATE (estado, curador, comentario, fec_revision) ON agente.candidato TO agente_app;

-- ---------------------------------------------------------------- la tool
INSERT INTO agente.tool (nombre, modulo, clase, riesgo, reversible, descripcion)
VALUES ('agente_anotar_aprendizaje', 'core', 'generacion', 'bajo', true,
        'Anota en la memoria de la empresa lo que el usuario contó de cómo opera (D-106)')
ON CONFLICT (nombre) DO UPDATE SET
    modulo      = EXCLUDED.modulo,
    clase       = EXCLUDED.clase,
    riesgo      = EXCLUDED.riesgo,
    reversible  = EXCLUDED.reversible,
    descripcion = EXCLUDED.descripcion,
    fec_mod     = now();

UPDATE agente.agente
   SET tools_permitidas = CASE WHEN 'agente_anotar_aprendizaje' = ANY (tools_permitidas) THEN tools_permitidas
                               ELSE tools_permitidas || 'agente_anotar_aprendizaje'::text END,
       fec_mod = now()
 WHERE clave IN ('quirqui', 'kuntur');

INSERT INTO agente.schema_version (script, descripcion)
VALUES ('038-aprendizajes-empresa', 'Aprendizajes de cada empresa: memoria vigente/desechada, candidato y tool agente_anotar_aprendizaje')
ON CONFLICT (script) DO UPDATE SET aplicado_en = now();
