--
-- REQ-007 · Vuelta atrás de la función de acceso por rol.
--
drop function if exists seg.rol_acceso(text, text, text, text, boolean);
