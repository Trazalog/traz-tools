--
-- REQ-006 · Vuelta atrás de las funciones de funcionalidades de la empresa.
-- Deja la base como estaba antes del script principal.
--
drop function if exists seg.funcionalidad_orden(integer, text, text);
drop function if exists seg.funcionalidad_empresa(integer, text, text, boolean, text);
