-- REQ-014 · Catálogo de Cargas masivas — etiqueta "Artículos" con acento
--
-- Qué hace:
--   Corrige el nombre visible de las tres entidades del catálogo que hoy dicen
--   "Articulos" sin acento. La maqueta del Portal y las pruebas de DocTest usan
--   "Artículos" (con acento). El nombre es solo la etiqueta que se muestra y la
--   clave con la que el navegador pide la carga; el procedimiento guardado en
--   `stored_procedure` NO cambia.
--
-- Filas que toca (3):
--   Articulos               -> Artículos
--   Mantenimiento Articulos -> Mantenimiento Artículos
--   Stock Articulos         -> Stock Artículos
--
-- Qué NO hace:
--   - No toca procedimientos, plantillas, motor de base ni ninguna otra columna.
--   - No toca otras entidades del catálogo.
--
-- Idempotente: si ya están con acento, no actualiza ninguna fila.
-- Vuelta atrás: REQ-014-catalogo-articulos-acento-vuelta-atras.sql
--
-- Dónde se ejecuta: en DEV, dentro de una transacción. No se aplicó en DEMO ni
-- en producción (decisión de Pablo, 2026-12-10: la demo se prueba solo local).

BEGIN;

UPDATE sta.entidades_negocio
   SET nombre = 'Artículos'
 WHERE nombre = 'Articulos';

UPDATE sta.entidades_negocio
   SET nombre = 'Mantenimiento Artículos'
 WHERE nombre = 'Mantenimiento Articulos';

UPDATE sta.entidades_negocio
   SET nombre = 'Stock Artículos'
 WHERE nombre = 'Stock Articulos';

COMMIT;
