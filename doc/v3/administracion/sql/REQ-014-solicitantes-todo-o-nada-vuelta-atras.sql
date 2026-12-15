-- =============================================================================
-- REQ-014 · Vuelta atrás de "Solicitantes de Transporte: todo o nada"
-- =============================================================================
-- Restaura la definición que estaba en la base antes del cambio del 2026-12-12
-- (la misma que quedó retratada en database/sta/sta_procedimientos_demo_2026-12-09.sql).
-- Se aplica solo si hay que volver al comportamiento anterior, fila por fila.
-- =============================================================================
CREATE OR REPLACE FUNCTION sta.bulkload_solicitantes_transporte(p_archivo character varying, p_empr_id integer)
 RETURNS text
 LANGUAGE plpgsql
AS $function$
	declare
	v_sotr_ids integer[] := '{}';
	v_sotr_id_aux int;
	v_evaluador_aux int;
	v_razon_social_aux varchar;
	v_num_registro_aux varchar;
	v_expediente_num_aux varchar;
	v_cuit_aux varchar;
	v_domicilio_aux varchar;
	v_actividad_aux varchar;
	v_tipo_res_1_aux varchar;
	v_tipo_res_2_aux varchar;
	v_tipo_res_3_aux varchar;
	v_tipo_res_4_aux varchar;
	v_tipo_res_5_aux varchar;
	v_rubr_id_aux varchar;
	v_tist_id_aux varchar;
	v_zona_id_aux int;
	v_depa_id_aux int;
	v_prov_id_aux int;
	v_user_id_aux varchar;
	v_info_id_aux int;
	v_registros_procesados INTEGER := 0;
	v_registros_exitosos INTEGER := 0;
	v_registros_fallidos INTEGER := 0;
	v_errores TEXT := '';
	cur_solicitantes_csv CURSOR FOR SELECT
						ltrim(rtrim(st.evaluador))
						, ltrim(rtrim(st.razon_social))
						, ltrim(rtrim(st.num_registro))
						, ltrim(rtrim(st.expediente_num))
						, ltrim(rtrim(st.cuit))
						, ltrim(rtrim(st.domicilio))
						, ltrim(rtrim(st.actividad))
						, ltrim(rtrim(st.tipo_res_1))
						, ltrim(rtrim(st.tipo_res_2))
						, ltrim(rtrim(st.tipo_res_3))
						, ltrim(rtrim(st.tipo_res_4))
						, ltrim(rtrim(st.tipo_res_5))
						FROM sta.solicitantes_transporte st
						WHERE st.procesado = FALSE;
 	BEGIN
		
		/* 
		 * Carga de un archivo csv con solicitantes de transporte
		 * Columnas: EVALUADOR,GRANDES GENERADOR DE RSU,NÂº DE REGISTRO,AÃ‘O,EXPEDIENTE NÂº,NÂº DE CUIT,DOMICILIO,ACTIVIDAD,tipo res 1,tipo res 2,tipo res 3,tipo res 4,tipo res 5
		 * Los datos se insertan en log.solicitantes_transporte
		 * La primer fila del csv debe tener estos nombres no importa el orden
		 */
		
		-- La tabla temporal se crea automÃ¡ticamente en sta.insert_log_message
		
		PERFORM sta.insert_log_message('INFO', 'Cargando archivo de solicitantes transporte ' || p_archivo || ' con empresa ' || p_empr_id, 'bulkload_solicitantes_transporte');

		begin
			PERFORM sta.insert_log_message('INFO', 'Iniciando carga de archivo CSV', 'bulkload_solicitantes_transporte');

		   EXECUTE 
			FORMAT('COPY sta.solicitantes_transporte (evaluador,razon_social,num_registro,expediente_num,cuit,domicilio,actividad,tipo_res_1,tipo_res_2,tipo_res_3,tipo_res_4,tipo_res_5) FROM %L WITH CSV HEADER'
		    ,p_archivo);
	       
			PERFORM sta.insert_log_message('INFO', 'Archivo CSV cargado exitosamente', 'bulkload_solicitantes_transporte');
       
			PERFORM sta.insert_log_message('INFO', 'Eliminando registros sin datos obligatorios', 'bulkload_solicitantes_transporte');

			-- Eliminar registros sin datos obligatorios
			DELETE FROM sta.solicitantes_transporte st 
			WHERE st.razon_social IS NULL OR TRIM(st.razon_social) = ''
			OR st.cuit IS NULL OR TRIM(st.cuit) = ''
			OR st.domicilio IS NULL OR TRIM(st.domicilio) = '';

			PERFORM sta.insert_log_message('INFO', 'Iniciando procesamiento de registros', 'bulkload_solicitantes_transporte');
			
			open cur_solicitantes_csv;
			loop
				fetch cur_solicitantes_csv into v_evaluador_aux,v_razon_social_aux,v_num_registro_aux,v_expediente_num_aux,v_cuit_aux,v_domicilio_aux,v_actividad_aux,v_tipo_res_1_aux,v_tipo_res_2_aux,v_tipo_res_3_aux,v_tipo_res_4_aux,v_tipo_res_5_aux;
				exit when NOT FOUND;
	    		
	    			v_registros_procesados := v_registros_procesados + 1;
	    		
	    		begin
		    		
	    			-- Determinar rubro basado en la actividad
	    			v_rubr_id_aux := sta.determinar_rubro_por_actividad(v_actividad_aux);
	    			
	    			-- Determinar tipo de solicitante basado en los tipos de residuo
	    			v_tist_id_aux := 'tipo_generadorPrivado'; --sta.determinar_tipo_solicitante();
	    			
	    			-- Obtener zona por defecto (puede ser NULL)
	    			v_zona_id_aux := null;
	    			
	    			-- Obtener departamento por domicilio (puede ser NULL)
	    			v_depa_id_aux := sta.obtener_departamento_por_domicilio(v_domicilio_aux);
	    			
	    			-- Obtener provincia (San Juan por defecto)
	    			v_prov_id_aux := sta.obtener_provincia_san_juan();
	    			
	    			-- Usuario por defecto
	    			v_user_id_aux := 'BULKLOAD';
	    			
	    			-- Guarda el formulario dinamico y devuelve el info_id para guardarlo en solicitantes_transporte
	    			v_info_id_aux := sta.guarda_formulario_dinamico(v_evaluador_aux, v_expediente_num_aux);
	    		
	    			RAISE NOTICE 'Insertando: razon_social=%,cuit=%, domicilio=% , registro=%, depa_id=%, prov_id=%, info_id=%',
        			v_razon_social_aux, v_cuit_aux, v_domicilio_aux ,v_num_registro_aux ,v_depa_id_aux, v_prov_id_aux, v_info_id_aux;
	    			
	    			-- Insertar en la tabla final
	    			INSERT INTO log.solicitantes_transporte 
	    			(razon_social, cuit, domicilio, num_registro, usuario_app, zona_id, rubr_id, tist_id, 
	    			 eliminado, depa_id, prov_id, user_id, empr_id, info_id)
	    			VALUES 
	    			(v_razon_social_aux, v_cuit_aux, v_domicilio_aux, v_num_registro_aux, 'rnstransportista@residuos.com', 
	    			 v_zona_id_aux, v_rubr_id_aux, v_tist_id_aux, 0, v_depa_id_aux, v_prov_id_aux, 
	    			 'rnstransportista@residuos.com', p_empr_id, v_info_id_aux)
	    			  RETURNING sotr_id INTO v_sotr_id_aux;
	    			
	    			if(v_sotr_id_aux IS NOT NULL) then
	    			  v_registros_exitosos := v_registros_exitosos + 1;
	    			
	    		
		    		   --Guardado tipo de residuo seleccionado
			    		 IF lower(v_tipo_res_1_aux) = 'x' THEN
				            INSERT INTO log.tipos_carga_generadores (tica_id, sotr_id)
				            VALUES ('tipo_cargaRSU', v_sotr_id_aux);
				        END IF;
				
				        IF lower(v_tipo_res_2_aux) = 'x' THEN
				            INSERT INTO log.tipos_carga_generadores (tica_id, sotr_id)
				            VALUES ('tipo_cargaRCD-Escombros', v_sotr_id_aux);
				        END IF;
				
				        IF lower(v_tipo_res_3_aux) = 'x' THEN
				            INSERT INTO log.tipos_carga_generadores (tica_id, sotr_id)
				            VALUES ('tipo_cargaRVO Valorizable Organico', v_sotr_id_aux);
				        END IF;
				
				        IF lower(v_tipo_res_4_aux) = 'x' THEN
				            INSERT INTO log.tipos_carga_generadores (tica_id, sotr_id)
				            VALUES ('tipo_cargaRR Reciclable', v_sotr_id_aux);
				        END IF;
				
				        IF lower(v_tipo_res_5_aux) = 'x' THEN
				            INSERT INTO log.tipos_carga_generadores (tica_id, sotr_id)
				            VALUES ('NFU-NeumÃ¡ticos', v_sotr_id_aux);
				        END IF;
				       
				       -- almaceno los sotr_id para despues pegarle el empr_id despues de crear la empresa
    					v_sotr_ids := array_append(v_sotr_ids, v_sotr_id_aux);
   
	    			 end if;
	    			
	    		exception
	    			when others then
	    				v_registros_fallidos := v_registros_fallidos + 1;
	    				v_errores := v_errores || 'Error en CUIT ' || v_cuit_aux || ': ' || SQLERRM || '; ';
	    				
	    				PERFORM sta.insert_log_message('ERROR', 'Error insertando solicitante ' || v_cuit_aux || ': ' || SQLERRM, 'bulkload_solicitantes_transporte');
	    		end;
	    		
	    		-- Marcar como procesado
	    		UPDATE sta.solicitantes_transporte 
	    		SET procesado = TRUE, fec_proceso = NOW()
	    		WHERE cuit = v_cuit_aux; --AND razon_social = v_razon_social_aux;
	    		
			end loop;
			close cur_solicitantes_csv;
			
			PERFORM sta.insert_log_message('SUCCESS', 'Procesamiento completado. Procesados: ' || v_registros_procesados || 
				', Exitosos: ' || v_registros_exitosos || ', Fallidos: ' || v_registros_fallidos, 'bulkload_solicitantes_transporte');
			
		exception
			when others then
				PERFORM sta.insert_log_message('ERROR', 'Error general: ' || SQLERRM, 'bulkload_solicitantes_transporte');
				RAISE;
		end;
		
		-- Retornar solo el resultado del procesamiento (sin logs)
		-- Los logs los maneja el procedimiento padre
		RETURN 'Procesados: ' || v_registros_procesados || 
			' | Exitosos: ' || v_registros_exitosos || ' | Fallidos: ' || v_registros_fallidos || 
			' | Errores: ' || COALESCE(v_errores, 'Ninguno') ||
			' | SOTR_IDs: ' || array_to_string(v_sotr_ids, ', ');
		
	END;
$function$

