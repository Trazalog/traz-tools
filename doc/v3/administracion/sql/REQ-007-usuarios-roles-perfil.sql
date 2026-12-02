--
-- REQ-007 · Usuarios, roles y perfil
-- Columnas optativas en tablas existentes. Aditivo: no cambia ni borra nada,
-- y DNATO sigue leyendo las tablas igual (las columnas nuevas quedan nulas).
--

-- Invitaciones: la fila del enlace en seg.tokens.
alter table seg.tokens add column if not exists tipo varchar(20);
alter table seg.tokens add column if not exists vence timestamp without time zone;
alter table seg.tokens add column if not exists usado timestamp without time zone;
alter table seg.tokens add column if not exists empr_id integer;

-- Perfil de la persona.
alter table seg.users add column if not exists idioma varchar(10);
alter table seg.users add column if not exists zona_horaria varchar(60);
