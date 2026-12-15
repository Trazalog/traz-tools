-- v2.8.1.8 — el alta de empresa deja de clonar el formulario "Entrega Materiales" de la empresa
-- plantilla 9000 y apunta la configuración de cada punto de uso a su "Global al alta" (REQ-017).
-- Parte de v2.8.1.7 (roles, menú de Mantenimiento, pantallas de Tareas y PROCESO-STANDAR) y cambia
-- SOLO el bloque del clonado "Entrega Materiales": ya no crea formularios ni ítems ni listas; en su
-- lugar escribe core.tablas configuraciones/formulario_<clave> apuntando, por referencia, al
-- formulario global elegido como "Global al alta" de cada punto en seg.formularios_puntos_uso
-- (form_id_alta cargado, global, no eliminado y publicado). Si un punto no tiene "Global al alta",
-- la empresa queda sin fila para ese punto (como hoy cuando no había formulario).
-- Análisis de impacto: requerimiento REQ-017, sección "Análisis de impacto en Tools" (lo aprueba
-- Rodolfo antes de desplegar).
-- Idempotente (CREATE OR REPLACE). Requiere v2.8.1.7 y el script de base de REQ-015 (columna
-- frm.formularios.estado y tabla seg.formularios_puntos_uso con su carga inicial).
-- Se despliega JUNTO con formularios_globales_pase_minimo.sql, en la MISMA transacción: el
-- disparador nuevo depende de que "Entrega Materiales" sea global, y el pase mínimo de que el
-- disparador nuevo apunte al global. Nunca uno sin el otro.
-- Rollback (junto con formularios_globales_pase_minimo.rollback.sql, en una transacción):
-- reaplicar v2.8.1.7/configuracion_inicial_empresa_trg_func.sql y devolver la fila a la 9000.
CREATE OR REPLACE FUNCTION core.configuracion_inicial_empresa_trg()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
  declare
  	v_mensaje varchar;
  	v_superadmin varchar;
  begin

	begin
		/** Calculo el super admin */
		select t.descripcion superadmin
		into strict v_superadmin	
		from core.tablas t
		where t.tabl_id  ='coresuper_admin';

	exception
		when no_data_found then
			/** Si no esta configurado, usamos el usuario default */
			v_superadmin = 'jperez@prueba.com';
		when others then
	    	raise warning 'CONFINICEMP: error calculando superadmin  %: %', sqlstate,sqlerrm;
	end;

	/** Menues
	 *  Genero menues para los roles de la empresa 
     */
	begin
		
		insert into seg.memberships_menues ("group","role",modulo,opcion,usuario_app)
		values 
		(new.nombre,'Administrador '||new.nombre,'CORE','core','core'),
		(new.nombre,'Responsable de Almacén '||new.nombre,'ALM','almacenes','core'),
		(new.nombre,'Solicitante de Almacén '||new.nombre,'ALM','almacenes_solicitante','core'),
		(new.nombre,'Responsable de Producción '||new.nombre,'LOG','logistica','core'),
		(new.nombre,'Responsable de Producción '||new.nombre,'PRD','produccion','core'),
		(new.nombre,'Responsable de Producción '||new.nombre,'PRD','reportes','core'),
		(new.nombre,'Responsable de Producción '||new.nombre,'CORE','core','core'),
		(new.nombre,'Responsable de Lote '||new.nombre,'PRD','lotes_operarios','core'),
		(new.nombre,'Responsable de Pañol '||new.nombre,'PAN','panol','core'),
		(new.nombre,'Planificador de Tareas '||new.nombre,'TAR','tareas','core'),
		/* La opción "tareas" no tiene pantallas colgando: las de Tareas cuelgan de "tareas_grupo".
		 * Sin "pedidotrabajo", que apunta al proceso de un cliente (la Planificación usa el estándar). */
		(new.nombre,'Planificador de Tareas '||new.nombre,'TAR','tareas_grupo','core'),
		(new.nombre,'Planificador de Tareas '||new.nombre,'TAR','planificacion_tarea','core'),
		(new.nombre,'Planificador de Tareas '||new.nombre,'TAR','tareas_std','core'),
		(new.nombre,'Planificador de Tareas '||new.nombre,'TAR','indicador_eficiencia','core'),
		(new.nombre,'Responsable Procesos '||new.nombre,'PRO','procesos','core'),
		(new.nombre,'Transportista '||new.nombre,'RESI','residuos_transportista','core'),
		(new.nombre,'Generador '||new.nombre,'RESI','residuos','core'),
		(new.nombre,'Operario Descarga '||new.nombre,'RESI','residuos_transportista','core'),
		(new.nombre,'Operador de Bascula '||new.nombre,'RESI','residuos_transportista','core');
	exception
		when others then
	    	raise warning 'CONFINICEMP: error generando roles %: %', sqlstate,sqlerrm;

	end;

	/** Menu de Mantenimiento (MAN), en su propio bloque: si en un ambiente faltan las opciones MAN en
	 *  seg.menues, el error no se lleva puesto el resto de los menues de la empresa.
	 *  Las opciones salen de lo que cada rol ve en asset (ver toolsAssetUserEmpresa). Dar solo la opcion
	 *  padre habilita todas sus hijas, por eso el Administrador lleva dos filas. */
	begin
		insert into seg.memberships_menues ("group","role",modulo,opcion,usuario_app)
		select new.nombre, r.rol||' '||new.nombre, 'MAN', o.opcion, 'core'
		from unnest(array['Administrador']) r(rol)
		cross join unnest(array['mantenimiento','abm_man']) o(opcion)
		union all
		select new.nombre, r.rol||' '||new.nombre, 'MAN', o.opcion, 'core'
		from unnest(array['Supervisor de Mantenimiento','Planificador de Mantenimiento']) r(rol)
		cross join unnest(array['equipos','bandeja','componentes','solicitud_servicio','informe_servicios','preventivo','backlog',
			            'ordenes_trabajo','plan_mantenimiento','rep_equipo','rep_informe_servicios','rep_ordenes_trabajo',
			            'mantenimiento','abm_man','abm_area','abm_grupo','abm_clientes','abm_sector','abm_criticidad',
			            'abm_proceso','abm_tarea_estandar','abm_marca','abm_sistemas']) o(opcion)
		union all
		select new.nombre, 'Solicitante de Mantenimiento '||new.nombre, 'MAN', o.opcion, 'core'
		from unnest(array['mantenimiento','bandeja','equipos','solicitud_servicio','informe_servicios','preventivo','backlog']) o(opcion);
	exception
		when others then
	    	raise warning 'CONFINICEMP: error generando menu de Mantenimiento %: %', sqlstate,sqlerrm;
	end;


	begin
		/* Doy permiso al superadmin para crear usuarios en la empresa*/
		insert into seg.users_business (busines, email)
		values (new.nombre,v_superadmin);
	
		/* Doy rol de Administrador al super usuario */
		insert into seg.memberships_users ("group","role",email,usuario_app) 
		values (new.nombre,'Administrador '||new.nombre,v_superadmin,'core');
	exception
		when others then
	    	raise warning 'CONFINICEMP: error asignando permisos a superadmin  %: %', sqlstate,sqlerrm;
	end;

	
	begin
		/** Genero listas de valores por default en empresa */
		INSERT INTO core.tablas
		(tabla, valor, valor2, valor3, descripcion, empr_id)
		VALUES
		('sectores', 'fabrica', NULL, NULL, 'Fábrica', new.empr_id),
		('sectores', 'galpon', NULL, NULL, 'Galpón',  new.empr_id),
		( 'ticl_id', 'Propio', '', '', 'Propio ',  new.empr_id),
		( 'tipo_articulo', 'Insumo ', '', '', 'Insumo ',  new.empr_id),
		('tipo_articulo', 'Materia prima', '', '', 'Materia prima',  new.empr_id),
		('tipo_articulo', 'Producto en proceso', '', '', 'Producto en proceso',  new.empr_id),
		('tipo_articulo', 'Producto final', '', '', 'Producto final',  new.empr_id),
		('tipos_transportistas', 'Externo', '', '', 'Externo',  new.empr_id),
		('tipos_transportistas', 'Propio', '', '', 'Propio',  new.empr_id),
		('unidades_medida', 'lt', '', '', 'Litros',  new.empr_id),
		('unidades_medida', 'm', '', '', 'Metros',  new.empr_id),
		('unidades_medida', 'mm', '', '', 'Milímetros',  new.empr_id),
		('unidades_medida', 'un', '', '', 'Unidades',  new.empr_id);
	exception
		when others then
	    	raise warning 'CONFINICEMP: error creando valores por defecto en core.tablas  %: %', sqlstate,sqlerrm;
	end;


	begin
		/** El alta ya no clona el formulario "Entrega Materiales" de la 9000: apunta la configuración
		 *  de cada punto de uso a su "Global al alta" (REQ-015), por referencia. No crea formularios,
		 *  ítems ni listas. Si un punto no tiene "Global al alta", o el global no existe / no es global /
		 *  no está publicado, la empresa queda sin fila para ese punto (como hoy cuando no había
		 *  formulario). */
		insert into core.tablas (tabla, valor, descripcion, empr_id)
		select 'configuraciones', p.clave, p.form_id_alta::text, new.empr_id
		from seg.formularios_puntos_uso p
		join frm.formularios f on f.form_id = p.form_id_alta
		where p.form_id_alta is not null
		  and f.empr_id is null
		  and coalesce(f.eliminado, 0) <> 1
		  and coalesce(f.estado, 'publicado') = 'publicado';
	exception
		when others then
	    	raise warning 'CONFINICEMP: error apuntando formularios globales al alta %: %', sqlstate,sqlerrm;
	end;

	begin
		/** Proceso estándar de pedidos de trabajo: sin caso propio del pedido, las tareas lanzan
		 *  TST001. Sin formulario: si la empresa quiere uno, lo asocia por Lista de Valores
		 *  (configuraciones/formulario_pedido_trabajo). El estado inicial es de la lista general. */
		insert into pro.procesos (proc_id, nombre, descripcion, lanzar_bpm, planificar_tareas, nombre_bpm,
			esin_id, empr_id, form_id, usuario_app)
		select 'PROCESO-STANDAR', 'Proceso Estándar', 'Pedido de trabajo con planificación de tareas',
			false, true, null, 'estados_procesosPROC_EN_CURSO', new.empr_id, null, 'core'
		where not exists (
			select 1 from pro.procesos p
			where p.proc_id = 'PROCESO-STANDAR' and p.empr_id = new.empr_id and not p.eliminado);

		/** El alta de pedido pide un tipo de trabajo y el listado no muestra pedidos sin tipo */
		insert into core.tablas (tabla, valor, descripcion, empr_id)
		values ('tipos_pedidos_trabajo', 'General', 'General', new.empr_id);
	exception
		when others then
	    	raise warning 'CONFINICEMP: error creando el proceso estándar de pedidos de trabajo %: %', sqlstate,sqlerrm;
	end;

	return new;

exception
	when others then
	    /** capturo cualquier posible excepcion y la retorno como respuesta **/
	    raise warning 'CONFINICEMP: error habilitando superadmin %: %', sqlstate,sqlerrm;

		v_mensaje=sqlerrm;
		if v_mensaje is null or v_mensaje = '' then	
	    	raise '>>TOOLSERROR:ERROR_INTERNO<<';
	    else
	    	raise '>>TOOLSERROR:%<<',v_mensaje;
	    end if;
end;

$function$
;
