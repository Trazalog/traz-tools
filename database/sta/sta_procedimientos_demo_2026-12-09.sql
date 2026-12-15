-- REQ-014 · Retrato de los procedimientos y funciones de carga masiva que valen
-- Fuente: PostgreSQL 11.18, base tools_prod_t, host 10.142.0.13:5432 (DEMO/DEV)
-- Leído en modo solo lectura el 2026-12-09 (18:06 UTC) por el agente de la Tarea 1.
--
-- QUÉ ES ESTE ARCHIVO: la definición tal cual está hoy en la base de DEMO, para
-- versionarla en el repositorio. NO es una migración y NO se debe ejecutar a ciegas:
-- los objetos ya existen en la base. Si se aplica, reemplaza las funciones por las
-- mismas que ya están (idempotente en esa base), pero no crea tablas ni datos.
--
-- Orden: helpers sin dependencias primero, procedimientos de carga después y
-- sta.ejecutar_carga_masiva al final. Se incluyen las dos sobrecargas de
-- calcula_tipo_articulo, calcula_unidad_medida y bulkload_alm_lotes porque existen
-- en la base; la de un argumento de bulkload_alm_lotes es legacy y está rota
-- (usa p_archivo sin declararlo), pero se versiona para que el retrato sea fiel.
--
-- Revisión y veredicto todo-o-nada: doc/v3/administracion/REQ-014-REVISION-PROCEDIMIENTOS.md
-- Generado con pg_get_functiondef() sin editar el cuerpo.
-- ===== sta.insert_log_message(p_level character varying, p_message text, p_procedure_name character varying) =====
CREATE OR REPLACE FUNCTION sta.insert_log_message(p_level character varying, p_message text, p_procedure_name character varying)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
BEGIN
    -- Crear tabla temporal si no existe (mismo nombre en toda la sesión)
    CREATE TEMP TABLE IF NOT EXISTS temp_log_messages (
        id SERIAL PRIMARY KEY,
        timestamp TIMESTAMP DEFAULT NOW(),
        level VARCHAR(10),
        message TEXT,
        procedure_name VARCHAR(100)
    );
    
    -- Insertar el mensaje de log
    INSERT INTO temp_log_messages (level, message, procedure_name) 
    VALUES (p_level, p_message, p_procedure_name);
    
    -- También mostrar en consola (equivalente a RAISE INFO)
    RAISE INFO '%: %', p_procedure_name, p_message;
END;
$function$

-- ===== sta.calcula_tipo_articulo(p_codigo character varying) =====
CREATE OR REPLACE FUNCTION sta.calcula_tipo_articulo(p_codigo character varying)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
	DECLARE 
		v_tipo varchar;
	BEGIN
		/** Calcula de acuerdo al codigo el id 
		 *  de tipo de articulo
		 *  @author rruiz
		 */
		
		SELECT t.tabl_id
		INTO STRICT v_tipo
		FROM core.tablas t 
		WHERE t.tabla = 'tipo_articulo'
		AND upper(t.valor) = upper(p_codigo);
	
		RETURN v_tipo;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			RAISE INFO 'CALCTIPO: El tipo de articulo no se puede calcular para el codigo % ',p_codigo;
			RETURN 'ERROR';
       
	END;
$function$

-- ===== sta.calcula_tipo_articulo(p_codigo character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.calcula_tipo_articulo(p_codigo character varying, p_empr_id integer)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
	DECLARE 
		v_tipo varchar;
	BEGIN
		/** Calcula de acuerdo al codigo el id 
		 *  de tipo de articulo
		 *  @author rruiz
		 */
		
		SELECT t.tabl_id
		INTO STRICT v_tipo
		FROM core.tablas t 
		WHERE t.tabla = p_empr_id||'-tipo_articulo'
		AND upper(t.valor) = upper(p_codigo)
		and t.empr_id = p_empr_id;
	
		RETURN v_tipo;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			RAISE INFO 'CALCTIPO: El tipo de articulo no se puede calcular para el codigo % ',p_codigo;
			RETURN 'ERROR';
       
	END;
$function$

-- ===== sta.calcula_unidad_medida(p_umed character varying) =====
CREATE OR REPLACE FUNCTION sta.calcula_unidad_medida(p_umed character varying)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
	DECLARE 
		v_tipo varchar;
	BEGIN
		/** Calcula de acuerdo al codigo el id 
		 *  de unidad medida
		 *  @author rruiz
		 */
		
		SELECT t.tabl_id
		INTO STRICT v_tipo
		FROM core.tablas t 
		WHERE t.tabla = 'unidades_medida'
		AND upper(t.valor) = upper(p_umed);
	
		RETURN v_tipo;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			RAISE INFO 'CALCUMED: La unidad de medidano se puede calcular para el valor % - ',p_codigo;
			RETURN 'ERROR';
       
	END;
$function$

-- ===== sta.calcula_unidad_medida(p_umed character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.calcula_unidad_medida(p_umed character varying, p_empr_id integer DEFAULT 1)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
	DECLARE 
		v_tipo varchar;
	BEGIN
		SELECT t.tabl_id
		INTO v_tipo
		FROM core.tablas t 
		WHERE t.tabla = 'unidades_medida'
		AND upper(t.valor) = upper(p_umed)
		LIMIT 1;
	
		RETURN v_tipo;
	EXCEPTION
		WHEN OTHERS THEN
			RETURN NULL;
	END;
$function$

-- ===== sta.calcula_marca_herramienta(p_codigo character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.calcula_marca_herramienta(p_codigo character varying, p_empr_id integer)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
    DECLARE 
        v_tipo varchar;
    BEGIN
        SELECT t.tabl_id
        INTO STRICT v_tipo
        FROM core.tablas t 
        WHERE t.tabla = p_empr_id||'-marcas_herramientas'
        AND upper(t.valor) = upper(p_codigo)
        AND t.empr_id = p_empr_id;

        RETURN v_tipo;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE INFO 'CALCTIPO: La marca de herramienta no se puede calcular para el codigo % ',p_codigo;
            RETURN NULL;  
    END;
$function$

-- ===== sta.calcula_panol(p_codigo character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.calcula_panol(p_codigo character varying, p_empr_id integer)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
    DECLARE 
        v_id_pano int;
    BEGIN
        RAISE INFO 'CALCPAÑOL: calculando deposito % ',p_codigo;

        SELECT pa.pano_id 
        INTO STRICT v_id_pano
        FROM pan.panol pa  
        WHERE pa.empr_id= p_empr_id
        AND upper(pa.nombre) = upper(p_codigo);

        RETURN v_id_pano;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE INFO 'CALCPAÑOL: El pañol no se puede calcular % ',p_codigo;
            RETURN NULL;  
    END;
$function$

-- ===== sta.determinar_rubro_por_actividad(p_actividad character varying) =====
CREATE OR REPLACE FUNCTION sta.determinar_rubro_por_actividad(p_actividad character varying)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- Mapeo de actividades a rubros
    -- Estos valores deben existir en core.tablas con tabl_tipo = 'RUBRO'
    
    IF p_actividad IS NULL OR TRIM(p_actividad) = '' THEN
        RETURN 'rubro_generadorGeneral'; -- Rubro por defecto
    END IF;
    
    p_actividad := UPPER(TRIM(p_actividad));
    
    -- Mapeo de actividades específicas
    IF p_actividad LIKE '%MINERA%' OR p_actividad LIKE '%EXPLOTACION%' OR p_actividad LIKE '%PROSPECCION%' THEN
        RETURN 'rubro_generadorMinero';
    ELSIF p_actividad LIKE '%ALIMENTARIA%' OR p_actividad LIKE '%ALIMENTACION%' OR p_actividad LIKE '%DULCES%' OR p_actividad LIKE '%CONSERVAS%' THEN
        RETURN 'rubro_generadorAlimentario';
    ELSIF p_actividad LIKE '%CONSTRUCCION%' OR p_actividad LIKE '%CONSTRUCTORA%' THEN
        RETURN 'rubro_generadorConstruccion';
    ELSIF p_actividad LIKE '%COMERCIAL%' OR p_actividad LIKE '%CENTRO DE COMPRAS%' THEN
        RETURN 'rubro_generadorComercial';
    ELSIF p_actividad LIKE '%INDUSTRIAL%' OR p_actividad LIKE '%FABRICA%' OR p_actividad LIKE '%PLANTA%' THEN
        RETURN 'rubro_generadorIndustrial';
    ELSIF p_actividad LIKE '%HOTELERIA%' OR p_actividad LIKE '%HOTEL%' THEN
        RETURN 'rubro_generadorHotelero';
    ELSIF p_actividad LIKE '%AGRICOLA%' OR p_actividad LIKE '%AGRO%' OR p_actividad LIKE '%EMPAQUE%' THEN
        RETURN 'rubro_generadorAgricola';
    ELSE
        RETURN 'rubro_generadorGeneral'; -- Rubro por defecto
    END IF;
END;
$function$

-- ===== sta.determinar_tipo_solicitante(p_tipo_res_1 character varying, p_tipo_res_2 character varying, p_tipo_res_3 character varying, p_tipo_res_4 character varying, p_tipo_res_5 character varying) =====
CREATE OR REPLACE FUNCTION sta.determinar_tipo_solicitante(p_tipo_res_1 character varying, p_tipo_res_2 character varying, p_tipo_res_3 character varying, p_tipo_res_4 character varying, p_tipo_res_5 character varying)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_tipos_activos INTEGER := 0;
BEGIN
    -- Contar cuántos tipos de residuo están marcados (x)
    v_tipos_activos := 0;
    
    IF p_tipo_res_1 = 'x' OR p_tipo_res_1 = 'X' THEN
        v_tipos_activos := v_tipos_activos + 1;
    END IF;
    
    IF p_tipo_res_2 = 'x' OR p_tipo_res_2 = 'X' THEN
        v_tipos_activos := v_tipos_activos + 1;
    END IF;
    
    IF p_tipo_res_3 = 'x' OR p_tipo_res_3 = 'X' THEN
        v_tipos_activos := v_tipos_activos + 1;
    END IF;
    
    IF p_tipo_res_4 = 'x' OR p_tipo_res_4 = 'X' THEN
        v_tipos_activos := v_tipos_activos + 1;
    END IF;
    
    IF p_tipo_res_5 = 'x' OR p_tipo_res_5 = 'X' THEN
        v_tipos_activos := v_tipos_activos + 1;
    END IF;
    
    -- Determinar tipo basado en cantidad de residuos
    -- Estos valores deben existir en core.tablas con tabl_tipo = 'TIPO_SOLICITANTE'
    
    IF v_tipos_activos = 0 THEN
        RETURN 'TIPO_SOLICITANTE_GENERAL';
    ELSIF v_tipos_activos = 1 THEN
        RETURN 'TIPO_SOLICITANTE_ESPECIFICO';
    ELSIF v_tipos_activos <= 3 THEN
        RETURN 'TIPO_SOLICITANTE_MULTIPLE';
    ELSE
        RETURN 'TIPO_SOLICITANTE_COMPLEJO';
    END IF;
END;
$function$

-- ===== sta.obtener_departamento_por_domicilio(p_domicilio character varying) =====
CREATE OR REPLACE FUNCTION sta.obtener_departamento_por_domicilio(p_domicilio character varying)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- Mapeo básico de departamentos de San Juan por palabras clave en el domicilio
    -- Estos valores deben existir en core.departamentos
    
    IF p_domicilio IS NULL OR TRIM(p_domicilio) = '' THEN
        RETURN 1;
    END IF;
    
    p_domicilio := UPPER(TRIM(p_domicilio));
    
    -- Mapeo de departamentos
    IF p_domicilio LIKE '%CAPITAL%' OR p_domicilio LIKE '%SAN JUAN%' THEN
        RETURN 1; -- Capital (asumiendo que el ID 1 es Capital)
    ELSIF p_domicilio LIKE '%RAWSON%' THEN
        RETURN 2; -- Rawson
    ELSIF p_domicilio LIKE '%RIVADAVIA%' THEN
        RETURN 3; -- Rivadavia
    ELSIF p_domicilio LIKE '%POCITO%' THEN
        RETURN 4; -- Pocito
    ELSIF p_domicilio LIKE '%CHIMBAS%' THEN
        RETURN 5; -- Chimbas
    ELSIF p_domicilio LIKE '%SARMIENTO%' THEN
        RETURN 6; -- Sarmiento
    ELSE
        RETURN 1; -- Capital por defecto
    END IF;
END;
$function$

-- ===== sta.obtener_provincia_san_juan() =====
CREATE OR REPLACE FUNCTION sta.obtener_provincia_san_juan()
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
BEGIN
    -- Retorna el ID de la provincia de San Juan
    -- Este valor debe existir en alm.alm_proveedores
    RETURN 1; -- Asumiendo que el ID 1 corresponde a San Juan
END;
$function$

-- ===== sta.guarda_formulario_dinamico(evaluador integer, expediente character varying) =====
CREATE OR REPLACE FUNCTION sta.guarda_formulario_dinamico(evaluador integer, expediente character varying)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_form_id int4;
    v_info_id int4;
    v_new_info_id int4;
    v_evaluador_id int;
BEGIN
    -- Comprueba que existe el evaluador
    select e.dni
    INTO v_evaluador_id
    FROM log.evaluadores e
    WHERE e.dni = evaluador
    LIMIT 1;

    -- Si no se encontró ningún evaluador, generar error y abortar
    IF v_evaluador_id IS NULL THEN
        RAISE EXCEPTION 'No se encontró el evaluador con dni: %', evaluador;
    END IF;

    -- Obtener el form_id del formulario
    SELECT f.form_id
    INTO v_form_id
    FROM frm.formularios f
    WHERE LOWER(f.nombre) LIKE LOWER('Formulario Generador')
    LIMIT 1;

    IF v_form_id IS NULL THEN
        RAISE EXCEPTION 'No se encontró el formulario "Formulario Generador"';
    END IF;

    -- Obtener el último info_id existente
    SELECT i.info_id
    INTO v_info_id
    FROM frm.instancias_formularios i
    ORDER BY i.inst_id DESC
    LIMIT 1;

    IF v_info_id IS NULL THEN
        v_info_id := 0;
    END IF;

    -- Calcular nuevo info_id
    v_new_info_id := v_info_id + 1;

    RAISE NOTICE 'Insertando con info_id=% y form_id=%', v_new_info_id, v_form_id;

    -- Insert Expediente
    INSERT INTO frm.instancias_formularios (
        label, name, valor, tipo_dato, requerido, valo_id, info_id, form_id,
        orden, variable, fec_alta, eliminado, valor4_base64, columna, multiple
    ) VALUES (
        'Expediente', 'expediente', expediente, 'input', false, '', 
        v_new_info_id, v_form_id, 1, NULL, CURRENT_TIMESTAMP, false, NULL,
        'col-sm-6 col-md-6', false
    );

    -- Insert Evaluador
    INSERT INTO frm.instancias_formularios (
        label, name, valor, tipo_dato, requerido, valo_id, info_id, form_id,
        orden, variable, fec_alta, eliminado, valor4_base64, columna, multiple
    ) VALUES (
        'Evaluador', 'evaluadores_resi', v_evaluador_id, 'select', true, 'evaluadores_resi',
        v_new_info_id, v_form_id, 2, NULL, CURRENT_TIMESTAMP, false, NULL,
        'col-sm-6 col-md-6', false
    );


    RAISE NOTICE 'Formulario % insertado con info_id % y evaluador %', v_form_id, v_new_info_id, v_evaluador_id;

    RETURN v_new_info_id;
END;
$function$

-- ===== sta.bulkload_articulos(p_archivo character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.bulkload_articulos(p_archivo character varying, p_empr_id integer)
 RETURNS text
 LANGUAGE plpgsql
AS $function$
	DECLARE 
	v_codigo_raw varchar;
	v_descripcion_raw varchar;
	v_umedida_raw varchar;
	v_tipo_raw varchar;
	v_umedida_id varchar;
	v_tipo_id varchar;
	v_punto_pedido_raw int;
	v_registros_procesados INTEGER := 0;
	v_registros_exitosos INTEGER := 0;
	v_registros_fallidos INTEGER := 0;
	v_errores TEXT := '';
	
	cur_articsv CURSOR FOR SELECT
						ltrim(rtrim(upper(ar.codigo)))
						, ltrim(rtrim(ar.descripcion))
						, ltrim(rtrim(ar.unidad_medida))
						, ltrim(rtrim(ar.tipo))
						, ar.punto_pedido
						FROM sta.articulos ar
						WHERE ar.procesado = FALSE;
 	BEGIN
		PERFORM sta.insert_log_message('INFO', 'Cargando archivo ' || p_archivo || ' con empresa ' || p_empr_id, 'bulkload_articulos');

		BEGIN
		   	EXECUTE FORMAT('COPY sta.articulos (codigo,descripcion,unidad_medida,tipo, punto_pedido) FROM %L WITH CSV HEADER', p_archivo);
	       
			DELETE FROM sta.articulos ar 
			WHERE ar.codigo IS NULL OR ar.codigo = ''
			OR ar.descripcion IS NULL OR ar.descripcion = '';

			OPEN cur_articsv;
			LOOP
				FETCH cur_articsv INTO v_codigo_raw, v_descripcion_raw, v_umedida_raw, v_tipo_raw, v_punto_pedido_raw;
				EXIT WHEN NOT FOUND;

				-- Validar que exista el código del artículo
				IF v_codigo_raw IS NULL OR v_codigo_raw = '' THEN
					RAISE EXCEPTION 'Existe un registro sin código/barcode en el archivo.';
				END IF;

				-- Validar que exista la descripción
				IF v_descripcion_raw IS NULL OR v_descripcion_raw = '' THEN
					RAISE EXCEPTION 'El artículo [%] no posee una descripción válida.', v_codigo_raw;
				END IF;

				-- Validar la unidad de medida y mostrar el BARCODE si falla
				v_umedida_id := sta.calcula_unidad_medida(v_umedida_raw, p_empr_id);

				IF v_umedida_id IS NULL OR v_umedida_id = '' OR v_umedida_id = 'ERROR' THEN
					RAISE EXCEPTION 'El artículo [%] tiene una Unidad de Medida no válida o no registrada en el sistema ("%").', v_codigo_raw, COALESCE(v_umedida_raw, 'SIN ESPECIFICAR');
				END IF;

				-- Validar tipo de artículo y mostrar el BARCODE si falla
				v_tipo_id := sta.calcula_tipo_articulo(v_tipo_raw, p_empr_id);

				IF v_tipo_id IS NULL OR v_tipo_id = '' OR v_tipo_id = 'ERROR' THEN
					RAISE EXCEPTION 'El artículo [%] tiene un Tipo de Artículo no válido o no registrado en el sistema ("%").', v_codigo_raw, COALESCE(v_tipo_raw, 'SIN ESPECIFICAR');
				END IF;

				-- Validar si el barcode ya existe en la base de datos para esta empresa
				IF EXISTS (
				    SELECT 1 
				    FROM alm.alm_articulos 
				    WHERE upper(barcode) = upper(v_codigo_raw) 
				    AND empr_id = p_empr_id
				) THEN
				    RAISE EXCEPTION 'El artículo [%] ya se encuentra registrado en el sistema.', v_codigo_raw;
				END IF;

	    		v_registros_procesados := v_registros_procesados + 1;
				
				INSERT INTO alm.alm_articulos (
				    barcode, descripcion, costo, es_caja, cantidad_caja, punto_pedido, estado, unme_id, empr_id, es_loteado, tiar_id, inte_id
				) VALUES (
					v_codigo_raw, v_descripcion_raw, 0, FALSE, 0, v_punto_pedido_raw, 'AC', v_umedida_id, p_empr_id, FALSE, v_tipo_id, NULL
				);
	    			
	    		v_registros_exitosos := v_registros_exitosos + 1;
 	 		END LOOP;
	    				    		
			UPDATE sta.articulos
			SET procesado = TRUE, fec_proceso = now()
			WHERE procesado = FALSE;
	    		
			CLOSE cur_articsv;
			
		EXCEPTION
			WHEN OTHERS THEN
				DELETE FROM sta.articulos ar WHERE ar.procesado = FALSE;
				RAISE EXCEPTION '%', SQLERRM;
		END;
		
		RETURN 'Procesados: ' || v_registros_procesados || 
			' | Exitosos: ' || v_registros_exitosos || ' | Fallidos: ' || v_registros_fallidos || 
			' | Errores: ' || COALESCE(v_errores, 'Ninguno');
		
	END;
$function$

-- ===== sta.bulkload_articulos_etapas(p_archivo character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.bulkload_articulos_etapas(p_archivo character varying, p_empr_id integer)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
	DECLARE 
	v_etapa_aux varchar;
	v_entrada_aux varchar;
 	v_salida_aux varchar;
 	v_producto_aux varchar;
 	v_etap_id int4;
	cur_artietapcsv CURSOR FOR SELECT
						ltrim(rtrim(upper(ae."Etapa")))
						, ltrim(rtrim(upper(ae."Entrada"))) 
						, ltrim(rtrim(upper(ae."Producto"))) 
						, ltrim(rtrim(upper(ae."Salida"))) 
						FROM sta.articulos_etapas ae 
						WHERE ae.procesado = FALSE;

 	BEGIN
		/**
		 * Carga de un archivo csv
		 * 	con columnas "Etapa","Entrada", "Producto","Salida"
		 * los datos en prd.etapas_materiales (entrada), prd.etapas_productos y prd.etapas_salidas
		 * la primer fila de csv debe tener estos nombres no importa el orden
		 */
	    RAISE INFO 'BULKARET: Cargando archivo % con empresa %',p_archivo, p_empr_id;

		BEGIN

		   EXECUTE 
			FORMAT('COPY sta.articulos_etapas ("Etapa","Entrada","Producto","Salida") FROM %s WITH CSV HEADER'
		    ,p_archivo);
	       
		    RAISE INFO 'BULKARET: Archivo cargado';
       
		    RAISE INFO 'BULKARET: Eliminando registros invalidos  %',p_empr_id;

			DELETE FROM sta.articulos_etapas ar 
			WHERE ar."Etapa" IS  NULL
			OR (ar."Entrada" = '0' AND ar."Producto" = '0'AND ar."Salida" ='0')
			OR (ar."Entrada" IS NULL AND ar."Producto" IS NULL AND ar."Salida" IS NULL);

			RAISE INFO 'BULKARET: Insertando registros';
			open cur_artietapcsv;
			loop
				fetch cur_artietapcsv into v_etapa_aux,v_entrada_aux,v_producto_aux,v_salida_aux;
				exit when NOT FOUND;
	    		
				RAISE INFO 'BULKARET: Obtengo etapa %',v_etapa_aux;
	
				SELECT etap_id 
				INTO STRICT v_etap_id
				FROM prd.etapas e 
				WHERE UPPER(E.nombre )= v_etapa_aux
				AND e.empr_id = p_empr_id;
			
				RAISE INFO 'BULKARET: Procesando registro  %(%)-%-%-%<<',v_etapa_aux,v_etap_id,v_entrada_aux,v_producto_aux,v_salida_aux;      		


				IF v_entrada_aux IS NOT NULL AND v_entrada_aux != '' AND v_entrada_aux !='0' THEN 
				
					RAISE INFO 'BULKARET: Insertando en etapas_materiales  %(%)-%<<',v_etapa_aux,v_etap_id,v_entrada_aux;      		
					BEGIN
						
						INSERT INTO prd.etapas_materiales
						(arti_id 
						,etap_id )
						SELECT a.arti_id
						,v_etap_id
						FROM alm.alm_articulos a 
						WHERE a.barcode = v_entrada_aux
						AND a.empr_id =p_empr_id;
					EXCEPTION
						WHEN unique_violation THEN
							RAISE INFO 'BULKARET: Registro existente, obviando';      		
					END;
				
					END IF;
			
				IF v_producto_aux IS NOT NULL AND v_producto_aux != '' AND v_producto_aux !='0' THEN 
				
					BEGIN 
						RAISE INFO 'BULKARET: Insertando en etapas_productos  %(%)-%<<',v_etapa_aux,v_etap_id,v_producto_aux;      		
						INSERT INTO prd.etapas_productos
						(arti_id 
						,etap_id )
						SELECT a.arti_id
						,v_etap_id
						FROM alm.alm_articulos a 
						WHERE a.barcode = v_producto_aux
						AND a.empr_id =p_empr_id;

					EXCEPTION
						WHEN unique_violation THEN
							RAISE INFO 'BULKARET: Registro existente, obviando';      		
					END;

				END IF;
			
				IF v_salida_aux IS NOT NULL AND v_salida_aux != '' AND v_salida_aux !='0' THEN 

					BEGIN 
						RAISE INFO 'BULKARET: Insertando en etapas_salidas  %(%)-%<<',v_etapa_aux,v_etap_id,v_salida_aux;      		
						INSERT INTO prd.etapas_salidas 
						(arti_id 
						,etap_id )
						SELECT a.arti_id
						,v_etap_id
						FROM alm.alm_articulos a 
						WHERE a.barcode = v_salida_aux
						AND a.empr_id =p_empr_id;
					EXCEPTION
						WHEN unique_violation THEN
							RAISE INFO 'BULKARET: Registro existente, obviando';      		
					END;

				END IF;
		
	
			end loop;
			CLOSE cur_artietapcsv;
			RAISE INFO 'BULKARET: Registros cargados, marcando batch como procesado';

			UPDATE
				sta.articulos_etapas 
			SET
				procesado = TRUE
				, fec_proceso = now()
			WHERE
				procesado = FALSE;

			RAISE INFO 'BULKARET: Carga bulk terminada exitosamente';
	EXCEPTION	
		when others then
			/* Borro el actual CSV con error*/
			DELETE FROM sta.articulos_etapas ar 
			WHERE ar.procesado = FALSE;
			raise EXCEPTION 'BULKARET: error al cargar batch de articulos %: %', sqlstate,sqlerrm;

	END;

	RETURN TRUE;
END;
$function$

-- ===== sta.bulkload_herramientas(p_archivo character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.bulkload_herramientas(p_archivo character varying, p_empr_id integer)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
    DECLARE 
        v_codigo_aux varchar;
        v_marca_aux varchar;
        v_modelo_aux varchar;
        v_tipo_aux varchar;
        v_descripcion_aux varchar;
        v_panol_aux int;
        v_invalidos int;
        v_detalle_invalidos text := '';

        cur_herrcsv CURSOR FOR SELECT
                            ltrim(rtrim(upper(he.codigo)))
                            , sta.calcula_marca_herramienta(ltrim(rtrim(he.marca)), p_empr_id)
                            , ltrim(rtrim(he.modelo))
                            , ltrim(rtrim(he.tipo))
                            , ltrim(rtrim(he.descripcion))
                            , sta.calcula_panol(ltrim(rtrim(he.panol)), p_empr_id)
                            FROM sta.herramientas he
                            WHERE he.procesado = FALSE;
    BEGIN
        RAISE INFO 'BULHERR: Cargando archivo % con empresa %', p_archivo, p_empr_id;

        BEGIN
            EXECUTE FORMAT(
                'COPY sta.herramientas (codigo, marca, modelo, tipo, descripcion, panol) FROM %L WITH CSV HEADER',
                p_archivo
            );

            RAISE INFO 'BULHERR: Archivo cargado';

            -- Contar registros con algún campo obligatorio vacío
            SELECT COUNT(*) INTO v_invalidos
            FROM sta.herramientas he
            WHERE he.procesado = FALSE
              AND (
                  he.codigo      IS NULL OR trim(he.codigo)      = ''
               OR he.descripcion IS NULL OR trim(he.descripcion) = ''
               OR he.marca       IS NULL OR trim(he.marca)       = ''
               OR he.panol       IS NULL OR trim(he.panol)       = ''
              );

            IF v_invalidos > 0 THEN
                -- Armar detalle de qué campos fallan usando un único SELECT con CASE
                SELECT string_agg(campo, ', ' ORDER BY ord) INTO v_detalle_invalidos
                FROM (
                    SELECT 1 AS ord, 'codigo'      AS campo WHERE EXISTS (SELECT 1 FROM sta.herramientas WHERE procesado = FALSE AND (codigo      IS NULL OR trim(codigo)      = ''))
                    UNION ALL
                    SELECT 2,        'descripcion'          WHERE EXISTS (SELECT 1 FROM sta.herramientas WHERE procesado = FALSE AND (descripcion IS NULL OR trim(descripcion) = ''))
                    UNION ALL
                    SELECT 3,        'marca'                WHERE EXISTS (SELECT 1 FROM sta.herramientas WHERE procesado = FALSE AND (marca       IS NULL OR trim(marca)       = ''))
                    UNION ALL
                    SELECT 4,        'panol'                WHERE EXISTS (SELECT 1 FROM sta.herramientas WHERE procesado = FALSE AND (panol       IS NULL OR trim(panol)       = ''))
                ) campos_invalidos;

                RAISE EXCEPTION 'BULHERR: El archivo contiene % registro(s) con campos obligatorios vacíos: [%]. No se realizó ninguna carga.',
                    v_invalidos, v_detalle_invalidos;
            END IF;

            RAISE INFO 'BULHERR: Validación OK — todos los registros tienen los campos requeridos';
            RAISE INFO 'BULHERR: Insertando registros';

            OPEN cur_herrcsv;
            LOOP
                FETCH cur_herrcsv INTO v_codigo_aux, v_marca_aux, v_modelo_aux, v_tipo_aux, v_descripcion_aux, v_panol_aux;
                EXIT WHEN NOT FOUND;

                RAISE INFO 'BULHERR: Procesando registro  %-%-%-%-%-%', v_codigo_aux, v_marca_aux, v_modelo_aux, v_tipo_aux, v_descripcion_aux, v_panol_aux;

                INSERT INTO pan.herramientas
                    (codigo, marca, modelo, tipo, descripcion, pano_id, empr_id, usuario_app)
                VALUES
                    (v_codigo_aux, v_marca_aux, v_modelo_aux, v_tipo_aux, v_descripcion_aux,
                     v_panol_aux, p_empr_id, 'sta.bulkload_herramientas');

            END LOOP;
            CLOSE cur_herrcsv;

            RAISE INFO 'BULHERR: Registros cargados, marcando batch como procesado';

            UPDATE sta.herramientas
            SET procesado = TRUE, fec_proceso = now()
            WHERE procesado = FALSE;

            RAISE INFO 'BULHERR: Carga bulk terminada exitosamente';

        EXCEPTION
            WHEN others THEN
                DELETE FROM sta.herramientas WHERE procesado = FALSE;
                RAISE EXCEPTION 'BULHERR: error al cargar batch de articulos %: %', sqlstate, sqlerrm;
        END;

    RETURN TRUE;
END;
$function$

-- ===== sta.bulkload_solicitantes_transporte(p_archivo character varying, p_empr_id integer) =====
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
		 * Columnas: EVALUADOR,GRANDES GENERADOR DE RSU,Nº DE REGISTRO,AÑO,EXPEDIENTE Nº,Nº DE CUIT,DOMICILIO,ACTIVIDAD,tipo res 1,tipo res 2,tipo res 3,tipo res 4,tipo res 5
		 * Los datos se insertan en log.solicitantes_transporte
		 * La primer fila del csv debe tener estos nombres no importa el orden
		 */
		
		-- La tabla temporal se crea automáticamente en sta.insert_log_message
		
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
				            VALUES ('NFU-Neumáticos', v_sotr_id_aux);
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

-- ===== sta.bulkload_alm_lotes(p_archivo character varying, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.bulkload_alm_lotes(p_archivo character varying, p_empr_id integer)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
	DECLARE
	v_cod_articulo_aux varchar;
	v_arti_id          int;
	v_prov_id          int := 999999;
	v_deposito_aux     varchar;
	v_depo_id          int;
	v_cantidad_aux     int4;
	v_p_pesos_aux      float8;
	v_p_dolar_aux      float8;
	v_existe_lote      boolean := false;

	cur_alm_lotecsv CURSOR FOR SELECT
						ltrim(rtrim(upper(al."codArticulo")))
						,ltrim(rtrim(al.deposito))
						,al.cantidad
						,al."Ppesos"
						,al."Pdolar"
						FROM sta.alm_lotes al
						WHERE al.procesado = FALSE;
	BEGIN
		RAISE INFO 'BULKARLOT: Cargando archivo con empresa %', p_empr_id;

		BEGIN
			EXECUTE FORMAT('COPY sta.alm_lotes ("codArticulo", deposito, cantidad, "Ppesos", "Pdolar") FROM %L WITH CSV HEADER', p_archivo);

			RAISE INFO 'BULKARLOT: Archivo cargado';

			DELETE FROM sta.alm_lotes al
			WHERE al."codArticulo" IS NULL
			OR (COALESCE(btrim(al.deposito), '') = '' AND (al.cantidad IS NULL OR al.cantidad = 0));

			RAISE INFO 'BULKARLOT: Insertando registros';
			OPEN cur_alm_lotecsv;
			LOOP
				FETCH cur_alm_lotecsv INTO v_cod_articulo_aux, v_deposito_aux, v_cantidad_aux, v_p_pesos_aux, v_p_dolar_aux;
				EXIT WHEN NOT FOUND;

				v_arti_id := NULL;
				v_depo_id := NULL;
				v_prov_id := 999999;

				-- Busco el id del articulo por barcode
				SELECT arti_id
				INTO v_arti_id
				FROM alm.alm_articulos aa
				WHERE UPPER(aa.barcode) = v_cod_articulo_aux
				AND aa.empr_id = p_empr_id;

				IF v_arti_id IS NULL THEN
					RAISE EXCEPTION 'Artículo [%] no encontrado en el sistema.', v_cod_articulo_aux;
				END IF;

				-- Busco el id del deposito por descripcion o ID
				SELECT depo_id
				INTO v_depo_id
				FROM alm.alm_depositos ad
				WHERE (UPPER(btrim(ad.descripcion)) = UPPER(v_deposito_aux) OR ad.depo_id::text = v_deposito_aux)
				AND ad.empr_id = p_empr_id
				LIMIT 1;

				IF v_depo_id IS NULL THEN
					RAISE EXCEPTION 'Depósito "%" no encontrado para el artículo [%].', v_deposito_aux, v_cod_articulo_aux;
				END IF;

				-- -------------------------------------------------------------
				-- VALIDACIÓN DE DUPLICADO: Lanza excepción si ya existe
				-- -------------------------------------------------------------
				SELECT EXISTS (
					SELECT 1 
					FROM alm.alm_lotes al
					WHERE al.arti_id = v_arti_id
					AND al.depo_id = v_depo_id
					AND al.empr_id = p_empr_id
					AND (al.eliminado IS FALSE OR al.eliminado IS NULL)
				) INTO v_existe_lote;

				IF v_existe_lote THEN
					RAISE EXCEPTION 'El artículo [%] ya posee stock registrado en el depósito "%".', v_cod_articulo_aux, v_deposito_aux;
				END IF;

				RAISE INFO 'BULKARLOT: Insertando en alm_lotes %', v_cod_articulo_aux;

				INSERT INTO alm.alm_lotes (
				    prov_id
				    ,arti_id
				    ,depo_id
				    ,codigo
				    ,fec_vencimiento
				    ,cantidad
				    ,empr_id
				    ,user_id
				    ,estado
				    ,eliminado
				    ,batch_id
				    ,p_pesos
				    ,p_dolar
				) VALUES (
					v_prov_id
					,v_arti_id
					,v_depo_id
					,1
					,'3000-01-01'
					,v_cantidad_aux
					,p_empr_id
					,1
					,'AC'
					,FALSE
					,null
					,v_p_pesos_aux
					,v_p_dolar_aux
				);

			END LOOP;

			CLOSE cur_alm_lotecsv;
			RAISE INFO 'BULKARLOT: Registros cargados, marcando como procesado';

			UPDATE sta.alm_lotes
			SET procesado = TRUE, fec_proceso = now()
			WHERE procesado = FALSE;

			RAISE INFO 'BULKARLOT: Carga bulk terminada exitosamente';
		EXCEPTION
			WHEN OTHERS THEN
				-- Se eliminan los datos cargados en la tabla temporal sta.alm_lotes
				DELETE FROM sta.alm_lotes al
				WHERE al.procesado = FALSE;
				
				RAISE EXCEPTION 'BULKARLOT: Error en la carga masiva: %', SQLERRM;
		END;
		RETURN TRUE;
	END;
$function$

-- ===== sta.bulkload_alm_lotes(p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.bulkload_alm_lotes(p_empr_id integer)
 RETURNS boolean
 LANGUAGE plpgsql
AS $function$
	DECLARE 
	v_cod_articulo_aux varchar;
	v_arti_id int;
	v_numero_proveedor_aux int4; 
	v_numero_deposito_aux int4;
	v_cantidad_aux int4;
	v_p_pesos_aux float8;
	v_p_dolar_aux float8;
	cur_alm_lotecsv CURSOR FOR SELECT
						ltrim(rtrim(upper(al."cod_articulo")))
						--, ltrim(rtrim(ae."numero_proveedor")) 
						,al."numero_proveedor"
						,al."numero_deposito"
						,al."cantidad"
						,al."p_pesos" 
						,al."p_dolar" 
						--, ltrim(rtrim(ae."numero_deposito")) 
						--, ltrim(rtrim(ae."cantidad")) 
						FROM sta.alm_lotes al 
						WHERE al.procesado = FALSE;
	begin
		/**
		 * Carga de un archivo csv
		 * 	con columnas "cod_articulo","numero_deposito", "numero_proveedor", "cantidad"
		 * los datos en alm.alm_lotes
		 * la primer fila de csv debe tener estos nombres no importa el orden
		 */
 	RAISE INFO 'BULKALLO: Cargando archivo con empresa %', p_empr_id;
 
 begin
	 
	  EXECUTE 
			FORMAT('COPY sta.alm_lotes ("cod_articulo","numero_proveedor","numero_deposito","cantidad","p_pesos","p_dolar") FROM %s WITH CSV HEADER'
		    ,p_archivo);
	 
	 --elimino de la tabla si estan vacio los datos
	 DELETE FROM sta.alm_lotes al 
			WHERE al."cod_articulo" IS  null
			OR (al."numero_proveedor" = '0' AND al."numero_deposito"  = '0' AND al."cantidad"  ='0')
			OR (al."numero_proveedor" IS NULL AND al."numero_deposito" IS NULL AND al."cantidad"  IS NULL);
		
 	OPEN cur_alm_lotecsv;
 		loop 
 			fetch cur_alm_lotecsv into v_cod_articulo_aux, v_numero_proveedor_aux, v_numero_deposito_aux, v_cantidad_aux, v_p_pesos_aux, v_p_dolar_aux;
			exit when NOT FOUND;
		
		begin
		--Busco el id del articulo
			SELECT arti_id 
				INTO STRICT v_arti_id
				FROM alm.alm_articulos aa 
				WHERE UPPER(aa.barcode) = v_cod_articulo_aux
				and aa.empr_id = p_empr_id;
		
			RAISE INFO 'BULKALLO: Obtengo id del articulo %',v_arti_id;
				
			RAISE INFO 'BULKARET: Procesando registro  %(%)-%-%-%-%-%<<',v_cod_articulo_aux, v_arti_id ,v_numero_proveedor_aux,v_numero_deposito_aux,v_cantidad_aux,v_p_pesos_aux, v_p_dolar_aux;      		
	
			if v_arti_id IS NOT NULL /*AND v_arti_id != '' AND v_arti_id !='0'*/ THEN
				RAISE INFO 'BULKALLO: Insertando en alm_lotes  %',v_cod_articulo_aux;
		
				INSERT INTO
					alm.alm_lotes (
					    prov_id 
					    ,arti_id 
					    ,depo_id 
					    ,codigo 
					    ,fec_vencimiento 
					    ,cantidad 
					    ,empr_id 
					    ,user_id  
					    ,estado 
					    ,eliminado
					    ,batch_id
					    ,p_pesos
					    ,p_dolar)
				 VALUES(
						v_numero_proveedor_aux
						,v_arti_id
						,v_numero_deposito_aux
						,1
						,'3000-01-01'
						,v_cantidad_aux
						,p_empr_id
						,1
						,'AC'
						,FALSE
						,null
						,v_p_pesos_aux
						,v_p_dolar_aux);

			end if;
		
		exception
		WHEN NO_DATA_FOUND then 
		RAISE INFO 'BULKALLO: Error articulo % no encontrado', v_cod_articulo_aux ;
	end;
			
 		end loop;
 		
 	CLOSE cur_alm_lotecsv;
 	RAISE INFO 'BULKALLO: Registros cargados, marcando como procesado';

			UPDATE
				sta.alm_lotes 
			SET
				procesado = TRUE
				, fec_proceso = now()
			WHERE
				procesado = FALSE;

			RAISE INFO 'BULKALLO: Carga bulk terminada exitosamente';
	EXCEPTION	
		when others then
			/* Borro el actual CSV con error*/
			DELETE FROM sta.alm_lotes al 
			WHERE al.procesado = FALSE;
			raise EXCEPTION 'BULKALLO: error al cargar stock de articulos %: %', sqlstate,sqlerrm;
 end;
 	RETURN TRUE;
	END;
$function$

-- ===== sta.ejecutar_carga_masiva(p_stored_procedure character varying, p_url_archivo text, p_empr_id integer) =====
CREATE OR REPLACE FUNCTION sta.ejecutar_carga_masiva(p_stored_procedure character varying, p_url_archivo text, p_empr_id integer)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
DECLARE
    v_sql TEXT;
    v_result TEXT;
    v_success BOOLEAN := FALSE;
    v_message TEXT := '';
    v_log_messages TEXT := '';
    v_procedure_name TEXT;
BEGIN
    DROP TABLE IF EXISTS temp_log_messages;
    
    PERFORM sta.insert_log_message('INFO', 'Iniciando carga masiva: ' || p_stored_procedure || ' con archivo: ' || p_url_archivo || ' para empresa: ' || p_empr_id, 'ejecutar_carga_masiva');
    
    IF p_stored_procedure LIKE 'sta.%' THEN
        v_procedure_name := split_part(p_stored_procedure, '.', 2);
    ELSE
        v_procedure_name := p_stored_procedure;
    END IF;
    
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'sta' 
        AND routine_name = v_procedure_name
        AND routine_type = 'FUNCTION'
    ) THEN
        v_message := 'Stored procedure no encontrado: ' || v_procedure_name;
        RETURN 'ERROR: ' || v_message;
    END IF;
    
    v_sql := 'SELECT sta.' || v_procedure_name || '($1, $2)';
    
    BEGIN
        EXECUTE v_sql INTO v_result USING p_url_archivo, p_empr_id;
        v_success := TRUE;
        v_message := 'Carga masiva ejecutada exitosamente';
        PERFORM sta.insert_log_message('SUCCESS', v_message, 'ejecutar_carga_masiva');
    EXCEPTION
        WHEN OTHERS THEN
            v_success := FALSE;
            v_message := SQLERRM;
    END;
    
    -- Corregido: ORDER BY dentro de string_agg
    SELECT string_agg(level || ': ' || message, ' | ' ORDER BY timestamp) 
    INTO v_log_messages
    FROM temp_log_messages;
    
    IF v_success THEN
        RETURN 'SUCCESS: ' || v_message || ' | RESULT: ' || COALESCE(v_result, '') || ' | LOGS: ' || COALESCE(v_log_messages, '');
    ELSE
        RETURN 'ERROR: ' || v_message || COALESCE(' | LOGS: ' || v_log_messages, '');
    END IF;
END;
$function$
