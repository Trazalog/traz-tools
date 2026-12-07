-- Rollback de 038-aprendizajes-empresa.sql: los agentes dejan de anotar.
-- Lo ya anotado se BORRA de la memoria (origen 'aprendizaje'), porque el
-- constraint viejo no lo admite. Los candidatos con ese origen también.
\set ON_ERROR_STOP on
UPDATE agente.agente
   SET tools_permitidas = array_remove(tools_permitidas, 'agente_anotar_aprendizaje'),
       fec_mod = now()
 WHERE clave IN ('quirqui', 'kuntur');
DELETE FROM agente.tool WHERE nombre = 'agente_anotar_aprendizaje';
REVOKE UPDATE (estado, curador, comentario, fec_revision) ON agente.candidato FROM agente_app;

DELETE FROM agente.candidato WHERE origen = 'aprendizaje';
ALTER TABLE agente.candidato DROP CONSTRAINT IF EXISTS candidato_origen_ck;
ALTER TABLE agente.candidato ADD CONSTRAINT candidato_origen_ck
    CHECK (origen IN ('patron_operativo', 'entrevista', 'documento', 'feedback', 'plan_accion'));

DROP INDEX IF EXISTS agente.memoria_aprendizaje_ix;
DELETE FROM agente.memoria WHERE origen = 'aprendizaje';
ALTER TABLE agente.memoria DROP CONSTRAINT IF EXISTS memoria_baja_ck;
ALTER TABLE agente.memoria DROP CONSTRAINT IF EXISTS memoria_estado_ck;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS fec_baja;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS motivo_baja;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS baja_por;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS reemplazada_por;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS candidato_id;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS agente;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS registrado_por;
ALTER TABLE agente.memoria DROP COLUMN IF EXISTS estado;
ALTER TABLE agente.memoria DROP CONSTRAINT IF EXISTS memoria_origen_ck;
ALTER TABLE agente.memoria ADD CONSTRAINT memoria_origen_ck
    CHECK (origen IN ('consulta', 'hallazgo', 'entrevista', 'ingesta', 'manual'));
DELETE FROM agente.schema_version WHERE script = '038-aprendizajes-empresa';
