-- =============================================================================
-- 042 - Un mensaje editado reemplaza al anterior (H-92, PM 2026-12-16)
-- =============================================================================
-- Idempotente. Rollback: 042-mensaje-editado.rollback.sql
--
-- Al editar el último mensaje del panel, la vuelta vieja deja de verse en el
-- historial y el agente deja de leerla. No se borra: la traza queda (R8).
-- Aplicar ANTES de subir el motor: el historial y la charla leen esta columna.
-- =============================================================================
\set ON_ERROR_STOP on
ALTER TABLE agente.interaccion ADD COLUMN IF NOT EXISTS reemplazada boolean NOT NULL DEFAULT false;
COMMENT ON COLUMN agente.interaccion.reemplazada IS
    'La persona editó este mensaje: no se muestra en el historial ni lo lee el agente.';
