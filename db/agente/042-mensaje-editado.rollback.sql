-- Vuelve atras 042: los mensajes editados vuelven a verse en el historial.
\set ON_ERROR_STOP on
ALTER TABLE agente.interaccion DROP COLUMN IF EXISTS reemplazada;
