-- =============================================================================
-- REQ-009 · Vuelta atrás de los índices de seg.memberships_menues
-- =============================================================================
-- Borra solo los dos índices que agrega `REQ-009-indice-memberships-menues.sql`.
-- No toca filas, columnas, funciones ni otras tablas.
-- Idempotente: `DROP INDEX IF EXISTS` no falla si el índice ya no está.
-- =============================================================================

BEGIN;

DROP INDEX IF EXISTS seg.memberships_menues_rol_idx;
DROP INDEX IF EXISTS seg.memberships_menues_busqueda_idx;

COMMIT;
