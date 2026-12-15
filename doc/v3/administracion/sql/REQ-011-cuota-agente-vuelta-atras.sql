-- REQ-011 · Módulo Administración — Cuota del agente de IA
-- VUELTA ATRÁS del script REQ-011-cuota-agente.sql (Tarea 2 del plan).
--
-- Solo para una copia de DEV: borra las funciones, los índices y las columnas que
-- agregó el script. NO toca nada de lo que creó REQ-004. Si ya hay consumos o
-- períodos en las tablas, las columnas agregadas se borran con sus datos.
--
-- Ejecución (psql):
--   psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-011-cuota-agente-vuelta-atras.sql

BEGIN;

-- 1. Funciones (primero las que dependen de las otras)
DROP FUNCTION IF EXISTS seg.recalcular_periodo(integer);
DROP FUNCTION IF EXISTS seg.renovar_cuotas(timestamp);
DROP FUNCTION IF EXISTS seg.consumir_cuota(integer, varchar, varchar);
DROP FUNCTION IF EXISTS seg.periodo_de(integer, timestamp);

-- 2. Índices
DROP INDEX IF EXISTS seg.idx_consumos_mcp_periodo;
DROP INDEX IF EXISTS seg.idx_consumos_mcp_empr_fecha;

-- 3. Columnas agregadas
ALTER TABLE seg.consumos_mcp DROP COLUMN IF EXISTS periodo_id;

ALTER TABLE seg.cuota_periodos
    DROP COLUMN IF EXISTS aviso_total,
    DROP COLUMN IF EXISTS aviso_umbral,
    DROP COLUMN IF EXISTS plan_id;

-- Restaura el NOT NULL original de REQ-004. OJO: falla si quedan períodos con
-- cuota NULL (ilimitado); en una copia de DEV limpiar esos períodos antes.
ALTER TABLE seg.cuota_periodos ALTER COLUMN cuota SET NOT NULL;

COMMIT;
