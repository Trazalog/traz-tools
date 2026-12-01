--
-- REQ-006 · M-4: carga inicial de funcionalidades por empresa.
--
-- Para cada empresa, activa toda opción que hoy tenga asignada algún rol en
-- seg.memberships_menues, en el orden del catálogo (02_MODELO_Y_REGLAS.md, M-4).
--
-- Aditivo: solo inserta filas en seg.empresas_funcionalidades (tabla nueva de REQ-004).
-- No toca seg.memberships_menues ni ningún permiso. Idempotente (no duplica).
--

insert into seg.empresas_funcionalidades (empr_id, modulo, opcion, activa, orden)
select empr_id, modulo, opcion, true,
       row_number() over (partition by empr_id order by orden_catalogo, modulo, opcion)
from (
	select distinct
	       e.empr_id, mm.modulo, mm.opcion,
	       coalesce(m.orden, 999999) as orden_catalogo
	from core.empresas e
	join seg.memberships_users mu
	  on mu."group" = e.nombre
	join seg.memberships_menues mm
	  on mm."group" = e.nombre and mm.role = mu.role and mm.eliminado = 0
	left join seg.menues m
	  on m.modulo = mm.modulo and m.opcion = mm.opcion
	where e.eliminado = false
	  and not exists (
		select 1 from seg.empresas_funcionalidades ef
		 where ef.empr_id = e.empr_id and ef.modulo = mm.modulo and ef.opcion = mm.opcion
	  )
) s;
