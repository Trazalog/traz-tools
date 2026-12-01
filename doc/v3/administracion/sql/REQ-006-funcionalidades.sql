--
-- REQ-006 · Funcionalidades de la empresa
-- Funciones atómicas de escritura (cambio + auditoría en una sola operación).
-- Aditivo: no cambia tablas ni columnas. Solo agrega dos funciones.
-- Destino: PHP 5.6 / PostgreSQL 11 (DEV).
--

-- Activar o desactivar una funcionalidad de una empresa.
-- Crea la fila si no existe (al final del orden) y nunca la borra.
-- Audita "funcionalidad.activar" / "funcionalidad.desactivar".
create or replace function seg.funcionalidad_empresa(
	p_empr_id integer,
	p_modulo text,
	p_opcion text,
	p_activa boolean,
	p_quien text
) returns text as $$
begin
	insert into seg.empresas_funcionalidades (empr_id, modulo, opcion, activa, orden)
	values (
		p_empr_id,
		p_modulo,
		p_opcion,
		coalesce(p_activa, false),
		coalesce((select max(ef.orden) + 1 from seg.empresas_funcionalidades ef where ef.empr_id = p_empr_id), 1)
	)
	on conflict (empr_id, modulo, opcion) do update set activa = excluded.activa;

	insert into seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
	values (
		p_quien,
		p_empr_id,
		case when coalesce(p_activa, false) then 'funcionalidad.activar' else 'funcionalidad.desactivar' end,
		'seg.empresas_funcionalidades',
		p_modulo || '/' || p_opcion,
		jsonb_build_object('activa', coalesce(p_activa, false))
	);

	return 'ok';
end;
$$ language plpgsql;

-- Guardar el orden de las activas de una empresa.
-- p_opciones: lista separada por comas de "modulo/opcion", en el orden nuevo.
-- No audita cada cambio de orden (duda 7, validada por Pablo).
create or replace function seg.funcionalidad_orden(
	p_empr_id integer,
	p_opciones text,
	p_quien text
) returns text as $$
declare
	v_mod text;
	v_opc text;
	v_idx integer;
begin
	for v_mod, v_opc, v_idx in
		select split_part(t, '/', 1), split_part(t, '/', 2), rn
		from (
			select t, row_number() over () as rn
			from regexp_split_to_table(coalesce(p_opciones, ''), ',') as t
		) s
	loop
		update seg.empresas_funcionalidades
		   set orden = v_idx
		 where empr_id = p_empr_id
		   and modulo = v_mod
		   and opcion = v_opc;
	end loop;

	return 'ok';
end;
$$ language plpgsql;
