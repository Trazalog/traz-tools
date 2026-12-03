--
-- REQ-008 · Consola de empresas
-- Cambio aditivo: columnas optativas, columnas del registro de eventos, variables
-- nuevas (filas en core.tablas) y una función que garantiza "al menos un superusuario".
--

-- Moneda e idioma de la empresa (optativas; nadie las lee todavía).
alter table core.empresas add column if not exists moneda varchar(3);
alter table core.empresas add column if not exists idioma varchar(10);

-- Atributos del registro de eventos que pide REQ-008 (REQ-004 creó la tabla con
-- los básicos; estas completan el pedido de plan, su resolución y el envío).
alter table seg.eventos_registro add column if not exists plan_pedido_id integer;
alter table seg.eventos_registro add column if not exists motivo_resolucion text;
alter table seg.eventos_registro add column if not exists resuelto_por varchar(100);
alter table seg.eventos_registro add column if not exists resuelto_en timestamp;
alter table seg.eventos_registro add column if not exists detalle_envio text;

-- Variables del proceso de vencimiento y de "Notificar a infra".
insert into core.tablas (tabl_id, tabla, valor, descripcion, fec_alta, usuario, eliminado, empr_id)
select 'aviso_vencimiento_dias', 'aviso_vencimiento_dias', '7', 'Días de aviso antes del vencimiento del plan', now(), 'migracion', false, null
where not exists (select 1 from core.tablas where tabla = 'aviso_vencimiento_dias');

insert into core.tablas (tabl_id, tabla, valor, descripcion, fec_alta, usuario, eliminado, empr_id)
select 'notificacion_infra_url', 'notificacion_infra_url', '', 'Dirección del servicio de infraestructura (vacía = sin canal)', now(), 'migracion', false, null
where not exists (select 1 from core.tablas where tabla = 'notificacion_infra_url');

insert into core.tablas (tabl_id, tabla, valor, descripcion, fec_alta, usuario, eliminado, empr_id)
select 'notificacion_infra_email', 'notificacion_infra_email', '', 'Correo del equipo de infraestructura para los avisos (vacío = sin canal)', now(), 'migracion', false, null
where not exists (select 1 from core.tablas where tabla = 'notificacion_infra_email');

-- Marcar o desmarcar superusuario. Garantiza que quede al menos uno (con bloqueo).
create or replace function seg.superusuario_cambiar(
	p_email text,
	p_marcar boolean,
	p_quien text
) returns text as $$
declare
	v_total integer;
begin
	-- Serializa las dos bajas simultáneas: la segunda espera y ve el conteo nuevo.
	perform 1 from seg.users where superusuario = true for update;

	if not p_marcar then
		select count(*) into v_total from seg.users where superusuario = true;
		if v_total <= 1 then
			return 'ultimo';
		end if;
	end if;

	update seg.users set superusuario = p_marcar where lower(email) = lower(p_email);

	insert into seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
	values (
		p_quien,
		null,
		case when p_marcar then 'superusuario.marcar' else 'superusuario.desmarcar' end,
		'seg.users',
		p_email,
		jsonb_build_object('superusuario', p_marcar)
	);

	return 'ok';
end;
$$ language plpgsql;
