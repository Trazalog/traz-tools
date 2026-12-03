-- REQ-010 · Plan y pedidos — script de base (aditivo)
--
-- La tabla seg.pedidos_plan ya existe (REQ-004). Este script solo agrega:
--   1. La columna origen ('portal' / 'registro'), que hoy no está.
--   2. El índice único parcial: un solo pedido 'pendiente' por empresa.
--
-- No cambia ninguna columna ni fila existente. No hay carga de datos.

begin;

-- 1. Origen del pedido.
alter table seg.pedidos_plan
	add column if not exists origen character varying(20);

-- 2. Un pendiente por empresa.
create unique index if not exists pedidos_plan_un_pendiente_por_empresa
	on seg.pedidos_plan (empr_id)
	where estado = 'pendiente';

commit;
