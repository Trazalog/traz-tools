-- Vuelve atras 041: los datos no cambian.
\set ON_ERROR_STOP on
DROP TRIGGER IF EXISTS chunk_del_sistema_no_se_edita ON agente.chunk;
DROP FUNCTION IF EXISTS agente.tg_conocimiento_del_sistema();
