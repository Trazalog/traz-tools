-- Rollback de v2.8.1.10/kpi_tablero_indicadores.sql.
--
-- Borra la galería, la elección de cada empresa y sus funciones: el Tablero vuelve a usar la
-- lista fija de application/config/dashboard.php (hay que volver también la versión de Tools).
--
-- ⚠️ La columna kpi.objetivos.periodo_dias queda: borrarla perdería el período de las metas
-- cargadas después. Si de verdad se quiere sacar:
--   ALTER TABLE kpi.objetivos DROP COLUMN periodo_dias;

DROP FUNCTION IF EXISTS kpi.tablero_aplicar_entrevista(integer, varchar, varchar);
DROP FUNCTION IF EXISTS kpi.tablero_guardar(integer, varchar, varchar);
DROP FUNCTION IF EXISTS kpi.tablero_de_empresa(integer, varchar);
DROP TABLE IF EXISTS kpi.tablero_empresa;
DROP TABLE IF EXISTS kpi.tablero_config;
DROP TABLE IF EXISTS kpi.tablero_catalogo;
