-- Rollback de 037. Borra los documentos subidos y sus piezas pendientes; lo ya
-- aprobado queda en agente.chunk (con su fuente), porque ya es conocimiento.
\set ON_ERROR_STOP on
BEGIN;
DROP POLICY IF EXISTS interaccion_curador_lee ON agente.interaccion;
DROP POLICY IF EXISTS feedback_curador_lee ON agente.feedback;
ALTER TABLE agente.hecho DROP COLUMN IF EXISTS fec_revision;
ALTER TABLE agente.hecho DROP COLUMN IF EXISTS curador;
DELETE FROM agente.candidato WHERE documento_id IS NOT NULL AND estado = 'pendiente';
ALTER TABLE agente.candidato DROP COLUMN IF EXISTS propuesto_por;
ALTER TABLE agente.candidato DROP COLUMN IF EXISTS documento_id;
DROP TABLE IF EXISTS agente.documento;
DROP INDEX IF EXISTS agente.tema_orden_ix;
ALTER TABLE agente.tema DROP COLUMN IF EXISTS modificado_por;
ALTER TABLE agente.tema DROP COLUMN IF EXISTS creado_por;
ALTER TABLE agente.tema DROP COLUMN IF EXISTS prioridad_manual;
DELETE FROM agente.schema_version WHERE script = '037-consola-trazalog';
COMMIT;
