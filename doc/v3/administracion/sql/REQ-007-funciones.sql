--
-- REQ-007 · Acceso de un rol a una funcionalidad (crea la fila o la da de baja).
-- Núcleo: escribe seg.memberships_menues (de ahí sale el menú de Tools).
--
create or replace function seg.rol_acceso(
	p_modulo text,
	p_opcion text,
	p_grupo text,
	p_rol text,
	p_marcar boolean
) returns text as $$
begin
	if exists (
		select 1 from seg.memberships_menues mm
		where mm.modulo = p_modulo and mm.opcion = p_opcion
		  and mm."group" = p_grupo and mm.role = p_rol
	) then
		update seg.memberships_menues
		   set eliminado = case when p_marcar then 0 else 1 end
		 where modulo = p_modulo and opcion = p_opcion
		   and "group" = p_grupo and role = p_rol;
	else
		insert into seg.memberships_menues (modulo, opcion, "group", role, eliminado, fec_alta, usuario, usuario_app)
		values (p_modulo, p_opcion, p_grupo, p_rol, case when p_marcar then 0 else 1 end, current_date, 'adm', 'adm');
	end if;

	return 'ok';
end;
$$ language plpgsql;
