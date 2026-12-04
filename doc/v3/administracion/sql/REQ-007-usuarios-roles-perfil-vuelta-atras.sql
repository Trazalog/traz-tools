--
-- REQ-007 · Vuelta atrás de las columnas optativas.
--
alter table seg.tokens drop column if exists empr_id;
alter table seg.tokens drop column if exists usado;
alter table seg.tokens drop column if exists vence;
alter table seg.tokens drop column if exists tipo;
alter table seg.users drop column if exists zona_horaria;
alter table seg.users drop column if exists idioma;
