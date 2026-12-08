-- REQ-012 · Vuelta atrás del script de base
--
-- Borra SOLO el índice que agrega REQ-012-visibilidad.sql. No toca filas ni
-- columnas: seg.intereses queda como la creó REQ-004.
--
--   psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-012-visibilidad-vuelta-atras.sql

BEGIN;

DROP INDEX IF EXISTS seg.intereses_unico_persona_funcionalidad;

COMMIT;
