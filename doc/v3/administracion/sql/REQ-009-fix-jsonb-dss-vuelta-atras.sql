--
-- REQ-009 · Vuelta atrás de la corrección jsonb para WSO2 EI 6.5
--
-- Borra la sobrecarga de texto de menu_guardar y la función auditoria_agregar.
-- No toca las funciones jsonb originales ni datos.
--

BEGIN;

DROP FUNCTION IF EXISTS seg.menu_guardar(integer, integer, varchar, text, text, varchar);
DROP FUNCTION IF EXISTS seg.auditoria_agregar(varchar, integer, varchar, varchar, varchar, text);
DROP FUNCTION IF EXISTS seg.menu_guardar(integer, integer, varchar, text, varchar, varchar);
DROP FUNCTION IF EXISTS seg.auditoria_agregar(varchar, integer, varchar, varchar, varchar, varchar);

COMMIT;
