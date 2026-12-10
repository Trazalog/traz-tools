-- REQ-014 · Vuelta atrás de la etiqueta "Artículos" con acento
--
-- Deja el catálogo exactamente como estaba antes de
-- REQ-014-catalogo-articulos-acento.sql: los tres nombres vuelven a escribirse
-- sin acento. No toca ninguna otra fila ni columna.
--
-- Idempotente: si ya están sin acento, no actualiza ninguna fila.
--
-- Dónde se ejecuta: en DEV, dentro de una transacción.

BEGIN;

UPDATE sta.entidades_negocio
   SET nombre = 'Articulos'
 WHERE nombre = 'Artículos';

UPDATE sta.entidades_negocio
   SET nombre = 'Mantenimiento Articulos'
 WHERE nombre = 'Mantenimiento Artículos';

UPDATE sta.entidades_negocio
   SET nombre = 'Stock Articulos'
 WHERE nombre = 'Stock Artículos';

COMMIT;
