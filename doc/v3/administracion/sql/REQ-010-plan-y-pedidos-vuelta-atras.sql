-- REQ-010 · Plan y pedidos — vuelta atrás del script de base
--
-- Deshace lo agregado por REQ-010-plan-y-pedidos.sql. La columna origen y el
-- índice son nuevos, así que se pueden quitar sin tocar datos de REQ-004.

begin;

drop index if exists seg.pedidos_plan_un_pendiente_por_empresa;

alter table seg.pedidos_plan
	drop column if exists origen;

commit;
