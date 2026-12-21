-- Rollback de kpi-tablero-assetplanner.sql (KPI-DISP-01). Se ejecuta en la base de AssetPlanner.
--
-- 1. Vuelve a habilitar la fórmula vieja del Tablero y deshabilita la nueva.
-- 2. Devuelve man_mttr, man_mttf, man_mtbf y man_confiabilidad a su versión anterior: volver a correr
--    _backend/database/scripts/assetplanner/kpi-mantenimiento.sql (es idempotente).
-- 3. Borra las funciones y procedimientos nuevos. Antes, volver MANDataService.dbs y
--    ToolsKPIDataService.dbs a la versión anterior: las dos llaman a man_kpi_periodo y man_kpi_serie.

UPDATE kpi_queries_a_cachear SET habilitado = 1 WHERE nombre = 'getDisponibilidad';
UPDATE kpi_queries_a_cachear SET habilitado = 0 WHERE nombre = 'man_disponibilidad';
-- (paso 2: correr kpi-mantenimiento.sql)

DROP PROCEDURE IF EXISTS man_kpi_serie;
DROP PROCEDURE IF EXISTS man_kpi_mes;
DROP FUNCTION IF EXISTS man_kpi_periodo;
DROP FUNCTION IF EXISTS man_kpi_redondeo;
DROP FUNCTION IF EXISTS man_kpi_mas_meses;
DROP FUNCTION IF EXISTS man_kpi_fecha_alta_equipo;
DROP FUNCTION IF EXISTS man_kpi_cant_equipos;
DROP FUNCTION IF EXISTS man_kpi_fallas_equipo;
DROP FUNCTION IF EXISTS man_kpi_fallas;
DROP FUNCTION IF EXISTS man_kpi_tiempo_reparacion_equipo;
DROP FUNCTION IF EXISTS man_kpi_tiempo_reparacion;
DROP FUNCTION IF EXISTS man_kpi_tiempo_total;
