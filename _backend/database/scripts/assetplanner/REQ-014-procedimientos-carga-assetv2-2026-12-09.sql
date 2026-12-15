-- REQ-014 · Retrato de los procedimientos de carga de AssetPlanner (MariaDB)
-- Fuente: MariaDB 10.1.48, base assetv2, host 10.142.0.13:3306
-- Leído en modo solo lectura el 2026-12-09 (15:09 hora del servidor) por el agente de la Tarea 1.
--
-- QUÉ ES ESTE ARCHIVO: la definición tal cual está hoy en la base, para versionarla.
-- NO es una migración y NO se debe ejecutar a ciegas. El plan REQ-014 dice que estos
-- procedimientos viven en el repositorio de AssetPlanner; ese repositorio no está
-- montado en este workspace, así que el retrato se guarda acá como evidencia y queda
-- pendiente copiarlo/commitearlo en el repositorio que corresponda.
--
-- Veredicto todo-o-nada y diferencias: doc/v3/administracion/REQ-014-REVISION-PROCEDIMIENTOS.md
-- Generado con SHOW CREATE PROCEDURE, sin editar el cuerpo.
-- ===== assetv2.bulkload_articulos =====
CREATE DEFINER=`root`@`%` PROCEDURE `bulkload_articulos`(p_id_empresa int)
BEGIN
	DECLARE codigo_aux varchar(255);
	DECLARE descripcion_aux varchar(255);
	DECLARE u_medida_aux varchar(255);
	DECLARE done boolean DEFAULT FALSE;

	DECLARE cur_ar CURSOR FOR SELECT
						ltrim(rtrim(upper(ar.codigo))) codigo
						, ar.descripcion
						, ltrim(rtrim(upper( ar.u_medida))) u_medida
						FROM sta_articulos ar
						WHERE ar.procesado = 0;
 
					
	DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;                          
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN
			GET DIAGNOSTICS CONDITION 1 @sqlstate = RETURNED_SQLSTATE, 
			@errno = MYSQL_ERRNO, @text = MESSAGE_TEXT;
			SET @full_error = CONCAT("ERROR ", @errno, " (", @sqlstate, "): ", @text);
			
		    ROLLBACK;
			
		    DELETE FROM sta_equipos
 			WHERE procesado = 0;

 			SELECT concat('BULKAR:ERROR al cargar articulos: ',@full_error);

    END;
   
   		SET @@SQL_MODE = REPLACE(@@SQL_MODE, 'STRICT_TRANS_TABLES', '');
		SELECT 'BULKAR:Insertando registros';
		START TRANSACTION;
		open cur_ar;
		lp: loop

			fetch cur_ar into codigo_aux,descripcion_aux,u_medida_aux; 


			if done then
					SELECT 'BULKAR:No hay más registros';
                	leave lp;
    		end if;
			
    		SELECT CONCAT('BULKAR:Procesando registro ',codigo_aux,'-',descripcion_aux,'-',u_medida_aux); 

	
			INSERT
				INTO
				assetv2.alm_articulos(barcode
				,descripcion
				,unidad_medida
				,empr_id)
				VALUES
				(codigo_aux,
				descripcion_aux,
				u_medida_aux,
			    p_id_empresa);
						
		end loop lp;
	
		CLOSE cur_ar;
		SELECT 'BULKAR:Registros cargados, marcando batch como procesado';

		UPDATE
			sta_articulos
		SET
			procesado = TRUE
			, fec_proceso = current_timestamp()
		WHERE
			procesado = FALSE;

		COMMIT;
		SELECT 'BULKAR:Carga bulk terminada exitosamente';
END;

-- ===== assetv2.bulkload_equipos =====
CREATE DEFINER=`root`@`%` PROCEDURE `bulkload_equipos`(p_id_empresa int)
BEGIN
	DECLARE descripcion_aux varchar(255);
	DECLARE fecha_ingreso_aux varchar(255);
	DECLARE fecha_garantia_aux varchar(255);
	DECLARE marca_aux varchar(255);
	DECLARE codigo_aux varchar(255);
	DECLARE sector_aux varchar(255);
	DECLARE grupo_aux varchar(255);
	DECLARE criticidad_aux varchar(255);
	DECLARE estado_aux varchar(255);
	DECLARE fecha_ultimalectura_aux varchar(255);
	DECLARE ultima_lectura_aux varchar(255);
	DECLARE descrip_tecnica_aux varchar(255);
	DECLARE unidad_aux varchar(255);
	DECLARE area_aux varchar(255);
	DECLARE proceso_aux varchar(255);
	DECLARE numero_serie_aux varchar(255);
	DECLARE meta_disponibilidad_aux varchar(255);
	DECLARE id_marca_aux int(11);
	DECLARE id_sector_aux int(11);
	DECLARE id_grupo_aux int(11);
	DECLARE id_criticidad_aux int(11);
	DECLARE id_area_aux int(11);
	DECLARE id_proceso_aux int(11);	
	DECLARE done INT DEFAULT FALSE;

	DECLARE cur_eq CURSOR FOR SELECT descripcion
									,fecha_ingreso
									,fecha_garantia
									,marca
									,codigo
									,sector
									,grupo
									,criticidad
									,estado
									,fecha_ultimalectura
									,ultima_lectura
									,descrip_tecnica
									,area
									,proceso
									,numero_serie
									,meta_disponibilidad
                               from sta_equipos eq
			      			   WHERE procesado = 0;
 
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;                          
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
	BEGIN
			GET DIAGNOSTICS CONDITION 1 @sqlstate = RETURNED_SQLSTATE, 
			@errno = MYSQL_ERRNO, @text = MESSAGE_TEXT;
			SET @full_error = CONCAT("ERROR ", @errno, " (", @sqlstate, "): ", @text);
			
		    ROLLBACK;
			
		    DELETE FROM sta_equipos
 			WHERE procesado = 0;

 			SELECT concat('BULKEQ:ERROR al cargar equipos: ',@full_error);

    END;

   		SET @@SQL_MODE = REPLACE(@@SQL_MODE, 'STRICT_TRANS_TABLES', '');
		SELECT 'BULKEQ:Insertando registros';
		START TRANSACTION;
		open cur_eq;
		lp: loop
			fetch cur_eq into descripcion_aux,fecha_ingreso_aux,fecha_garantia_aux,marca_aux,codigo_aux,sector_aux,grupo_aux,criticidad_aux,estado_aux,fecha_ultimalectura_aux,ultima_lectura_aux
			                 ,descrip_tecnica_aux,area_aux,proceso_aux,numero_serie_aux,meta_disponibilidad_aux; 


			if done then
					SELECT 'BULKEQ:No hay más registros';
                	leave lp;
    		end if;
			
    		SELECT CONCAT('BULKEQ:Procesando registro ',descripcion_aux,'-',marca_aux,'-',numero_serie_aux,'-',sector_aux,'-',grupo_aux,'-',criticidad_aux,'-',unidad_aux,'-',area_aux,'-',proceso_aux); 

			BEGIN
				DECLARE EXIT HANDLER FOR NOT FOUND
				BEGIN
						GET DIAGNOSTICS CONDITION 1 @sqlstate = RETURNED_SQLSTATE, 
						@errno = MYSQL_ERRNO, @text = MESSAGE_TEXT;
						SET @full_error = CONCAT("ERROR ", @errno, " (", @sqlstate, "): ", @text);															
			 			SELECT concat('BULKEQ:ERROR al traducir datos de equipos: ',@full_error);
			 			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hay datos que no pueden ser traducidos, abortando...';
			    END;

				select m2.marcaid 
				into id_marca_aux
				from marcasequipos m2 
				where m2.marcadescrip = marca_aux
				and m2.id_empresa = p_id_empresa;
	
				select CONCAT('BULKEQ:MARCA ',cast(id_marca_aux AS CHAR));
			
				select s2.id_sector 
				into id_sector_aux
				from sector s2 
				where s2.descripcion = sector_aux
				and s2.id_empresa  = p_id_empresa
				limit 1;
		
				select CONCAT('BULKEQ:SECTOR :',cast(id_sector_aux AS CHAR));
			
				select g2.id_grupo 
				into id_grupo_aux
				from grupo g2 
				where g2.descripcion = grupo_aux
				and g2.id_empresa  = p_id_empresa;
	
				select CONCAT('BULKEQ:GRUPO ',cast(id_grupo_aux AS CHAR));
			
				select c.id_criti 
				into id_criticidad_aux
				from criticidad c  
				where c.descripcion  = criticidad_aux
				and c.id_empresa  = p_id_empresa;
				
				select CONCAT('BULKEQ:CRITICIDAD ',cast(id_criticidad_aux AS CHAR));
			
			
			   	select a2.id_area 
				into id_area_aux 
				from area a2 				 
				where a2.descripcion = area_aux
				and a2.id_empresa  = p_id_empresa;
	
				select CONCAT('BULKEQ:AREA ',cast(id_area_aux AS CHAR));
			
				select p2.id_proceso 
				into id_proceso_aux
				from proceso p2  				 
				where p2.descripcion = proceso_aux
				and p2.id_empresa  = p_id_empresa;
	
				select CONCAT('BULKEQ:PROCESO ',cast(id_proceso_aux AS CHAR));
			END;
		
			SELECT CONCAT('BULKEQ:Datos traducidos, insertando: ',descripcion_aux,'-',fecha_ingreso_aux,'-',fecha_garantia_aux,'-',codigo_aux,'-',estado_aux,'-',fecha_ultimalectura_aux,'-',ultima_lectura_aux,'-',descrip_tecnica_aux,'-',numero_serie_aux,'-',meta_disponibilidad_aux);

			INSERT
				INTO
				assetv2.equipos (descripcion,
				fecha_ingreso,
				fecha_garantia,
				marca,
				codigo,
				id_empresa,
				id_sector,
				id_hubicacion,
				id_grupo,
				id_customer,
				id_criticidad,
				estado,
				fecha_ultimalectura,
				ultima_lectura,
				tipo_horas,
				`id-centrodecosto`,
				valor_reposicion,
				fecha_reposicion,
				id_proveedor,
				valor,
				comprobante,
				descrip_tecnica,
				id_unidad,
				id_area,
				id_proceso,
				numero_serie,
				meta_disponibilidad 
				)
			VALUES(descripcion_aux,
			str_to_date(fecha_ingreso_aux,'%d-%m-%Y %H:%i'),
			str_to_date(fecha_garantia_aux,'%d-%m-%Y %H:%i'),
			id_marca_aux,
			codigo_aux,
			p_id_empresa,
			id_sector_aux,
			0,
			id_grupo_aux,
			1,
			id_criticidad_aux,
			estado_aux,
			str_to_date(fecha_ultimalectura_aux,'%d-%m-%Y %H:%i'),
			cast(ultima_lectura_aux as double),
			'a',
			0,
			0,
			'',
			0,
			0,
			'a',
			descrip_tecnica_aux,
			1,
			id_area_aux,
			id_proceso_aux,
			cast(numero_serie_aux as double),
			cast(meta_disponibilidad_aux as integer));
						

		end loop lp;
	
		CLOSE cur_eq;
		SELECT 'BULKEQ:Registros cargados, marcando batch como procesado';

		UPDATE
			sta_equipos
		SET
			procesado = TRUE
			, fec_proceso = current_timestamp()
		WHERE
			procesado = FALSE;

		COMMIT;
		SELECT 'BULKEQ:Carga bulk terminada exitosamente';
END;
