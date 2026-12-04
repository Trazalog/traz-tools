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

-- 3. Casilla del equipo que recibe los avisos de pedidos de plan.
--    Vacía = solo se avisa a los superusuarios.
insert into core.tablas (tabl_id, tabla, valor, descripcion, fec_alta, usuario, eliminado, empr_id)
select 'correo_pedidos_plan', 'correo_pedidos_plan', '', 'Casilla del equipo para los avisos de pedidos de plan (vacía = solo superusuarios)', now(), 'migracion', false, null
where not exists (select 1 from core.tablas where tabla = 'correo_pedidos_plan');

commit;
