-- REQ-013 · Módulo Administración — Vuelta atrás de la Tarea 2.
--
-- Qué hace:
--   1. Borra los cuatro índices nuevos de seg.auditoria.
--   2. Borra la tabla seg.accesos (con sus dos índices, que caen con la tabla).
--
-- Qué NO hace:
--   - No toca las filas de seg.auditoria (siguen todas).
--   - No toca ninguna otra tabla ni columna.
--
-- ⚠️ Borrar seg.accesos elimina los accesos registrados desde que se aplicó el
--    script. Antes de correrlo en un ambiente con uso real, guardar una copia:
--      CREATE TABLE seg.accesos_respaldo_req013 AS TABLE seg.accesos;
--    En DEV, con la tabla recién creada y sin datos, no hace falta.
--
-- Idempotente: se puede correr más de una vez sin error.
-- Se ejecuta dentro de una transacción, igual que el script de ida.

BEGIN;

DROP INDEX IF EXISTS seg.auditoria_quien_fecha_idx;
DROP INDEX IF EXISTS seg.auditoria_accion_fecha_idx;
DROP INDEX IF EXISTS seg.auditoria_empr_id_fecha_idx;
DROP INDEX IF EXISTS seg.auditoria_fecha_idx;

DROP TABLE IF EXISTS seg.accesos;

COMMIT;
