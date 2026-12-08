-- Vuelve atras 039-entrevista-inicial.sql. Se pierden las preguntas editadas
-- y las respuestas completas (el perfil de 024 queda como estaba).
\set ON_ERROR_STOP on
ALTER TABLE agente.perfil_empresa DROP COLUMN IF EXISTS respuestas;
DROP TABLE IF EXISTS agente.entrevista_pregunta;
