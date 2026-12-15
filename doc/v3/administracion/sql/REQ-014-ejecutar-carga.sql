-- =============================================================================
-- REQ-014 · Tarea 2 — Función seg.ejecutar_carga (cambio aditivo)
-- =============================================================================
-- Qué hace: envuelve la carga masiva de Tools en UNA sola sesión de base:
--   1. busca el procedimiento en sta.entidades_negocio por el nombre de la
--      entidad y el motor postgresql (nunca llega un procedimiento del navegador);
--   2. si la entidad no está en el catálogo devuelve "entidad desconocida" sin
--      ejecutar nada;
--   3. llama a sta.ejecutar_carga_masiva tal como está en la base, sin cambiar
--      lo que hace con una fila con error;
--   4. lee temp_log_messages para armar el detalle por fila;
--   5. guarda la fila en seg.cargas_resultados;
--   6. limpia temp_log_messages y devuelve el resumen y el detalle en JSON.
--
-- No modifica tablas, procedimientos ni funciones existentes. La vuelta atrás
-- está en REQ-014-ejecutar-carga-vuelta-atras.sql.
--
-- Contrato de salida (texto JSON):
--   {
--     "estado": "ok" | "error" | "parcial" | "entidad_desconocida",
--     "mensaje": "<texto para mostrar>",
--     "carga_id": <id de seg.cargas_resultados o null>,
--     "filas_bien": <entero>,
--     "filas_error": <entero>,
--     "detalle": [ { "fila": <orden>, "nivel": "<nivel>", "mensaje": "<texto>" } ],
--     "sotr_ids": "<ids separados por coma, o vacío>"
--   }
--
-- `sotr_ids` lo usa la Tarea 6 para el paso de solicitantes de transporte
-- (crear una empresa por solicitante y actualizar su empr_id).
--
-- Decisiones menores de la tarea (para revisión de Pablo):
--   * Devuelve texto JSON (no TABLE) para que el DataService lo exponga como un
--     escalar, igual que las demás funciones de seg.* que usa ADMDataService.
--   * "fila" es el orden del mensaje en temp_log_messages, NO el número de fila
--     de la planilla: los procedimientos de la base no informan ese número.
--   * Si el procedimiento devuelve "Fallidos > 0" y aun así termina bien, el
--     estado es "parcial". Es el caso de Solicitantes de Transporte detectado
--     en la Tarea 1; se informa para que no se confunda con una carga total.
-- =============================================================================

CREATE OR REPLACE FUNCTION seg.ejecutar_carga(
    p_entidad character varying,
    p_archivo text,
    p_empr_id integer,
    p_email character varying
)
RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_entidad        character varying(200);
    v_procedimiento  character varying(200);
    v_resultado      text;
    v_error          text;
    v_exitosos       integer;
    v_fallidos       integer;
    v_filas_bien     integer := 0;
    v_filas_error    integer := 0;
    v_error_logs     integer := 0;
    v_ultimo_log     integer := 0;
    v_estado         text;
    v_mensaje        text;
    v_detalle        jsonb := '[]'::jsonb;
    v_sotr_ids       text;
    v_log_existe     boolean;
    v_carga_id       bigint;
    v_filas_archivo  integer;
    v_contenido      text;
BEGIN
    p_entidad := btrim(coalesce(p_entidad, ''));
    p_archivo := btrim(coalesce(p_archivo, ''));
    p_email   := btrim(coalesce(p_email, ''));

    -- 1. El procedimiento sale del catálogo, nunca del navegador.
    SELECT en.nombre, en.stored_procedure
      INTO v_entidad, v_procedimiento
      FROM sta.entidades_negocio en
     WHERE lower(btrim(en.nombre)) = lower(p_entidad)
       AND lower(btrim(en.motor_bd)) = 'postgresql'
     LIMIT 1;

    IF v_procedimiento IS NULL OR btrim(v_procedimiento) = '' THEN
        RETURN jsonb_build_object(
            'estado', 'entidad_desconocida',
            'mensaje', 'Esa entidad no se puede cargar.',
            'carga_id', NULL,
            'filas_bien', 0,
            'filas_error', 0,
            'detalle', '[]'::jsonb
        )::text;
    END IF;

    -- 2. Archivo y empresa obligatorios. Se registra el intento fallido en el
    --    historial, porque es una carga de una entidad válida.
    IF p_archivo = '' OR p_empr_id IS NULL THEN
        v_estado := 'error';
        v_filas_error := 1;
        v_detalle := jsonb_build_array(
            jsonb_build_object(
                'fila', 1,
                'nivel', 'ERROR',
                'mensaje', 'Falta el archivo o la empresa de la carga.'
            )
        );
        v_mensaje := 'No se cargó ninguna fila: 1 con error. Corregí la planilla y volvé a cargarla.';
    ELSE
        -- 3. Se llama a la función existente sin tocarla. Si lanza una excepción
        --    (por ejemplo, el archivo no se puede leer), se toma como error de
        --    la carga y se sigue con el guardado del resultado.
        BEGIN
            v_resultado := sta.ejecutar_carga_masiva(v_procedimiento, p_archivo, p_empr_id);
        EXCEPTION
            WHEN OTHERS THEN
                v_resultado := 'ERROR: ' || SQLERRM;
        END;

        -- 3-bis. Solicitantes de Transporte: el procedimiento devuelve los
        --        SOTR_IDs al final del texto. El módulo los necesita para
        --        crear una empresa por solicitante y pegarle el empr_id
        --        (Tarea 6). Se devuelven aparte; no se guardan en el historial.
        v_sotr_ids := btrim(substring(v_resultado FROM 'SOTR_IDs:[[:space:]]*([0-9,[:space:]]+)'));

        -- 4. Detalle: la tabla temporal existe solo en esta sesión de base.
        v_log_existe := to_regclass('pg_temp.temp_log_messages') IS NOT NULL;
        IF v_log_existe THEN
            SELECT jsonb_agg(
                       jsonb_build_object(
                           'fila', l.id,
                           'nivel', l.level,
                           'mensaje', l.message
                       )
                       ORDER BY l.id
                   ),
                   count(*) FILTER (
                       WHERE upper(coalesce(l.level, '')) IN ('ERROR', 'FATAL')
                   ),
                   coalesce(max(l.id), 0)
              INTO v_detalle, v_error_logs, v_ultimo_log
              FROM pg_temp.temp_log_messages l;

            v_detalle := coalesce(v_detalle, '[]'::jsonb);
            v_error_logs := coalesce(v_error_logs, 0);
            v_ultimo_log := coalesce(v_ultimo_log, 0);
        END IF;

        -- 5. Se interpreta el texto que devuelve sta.ejecutar_carga_masiva:
        --    "SUCCESS: ... | RESULT: Procesados: N | Exitosos: N | Fallidos: N ...
        v_exitosos := nullif(substring(v_resultado FROM 'Exitosos:\s*([0-9]+)'), '')::integer;
        v_fallidos := nullif(substring(v_resultado FROM 'Fallidos:\s*([0-9]+)'), '')::integer;

        IF v_resultado LIKE 'SUCCESS:%' THEN
            IF coalesce(v_fallidos, 0) > 0 THEN
                -- Procedimiento que carga fila por fila (Tarea 1: Solicitantes
                -- de Transporte). No se puede presentar como todo o nada.
                v_estado := 'parcial';
                v_filas_bien := coalesce(v_exitosos, 0);
                v_filas_error := v_fallidos;
                v_mensaje := 'La carga quedó incompleta: ' || v_filas_bien ||
                             ' filas cargadas y ' || v_filas_error || ' con error.';
            ELSE
                v_estado := 'ok';
                v_filas_bien := coalesce(v_exitosos, 0);
                v_filas_error := 0;

                -- Procedimientos que devuelven boolean (herramientas, stock):
                -- no informan cantidades. Se cuentan las filas de datos del
                -- archivo (menos el encabezado) como respaldo.
                IF v_exitosos IS NULL THEN
                    BEGIN
                        v_contenido := pg_read_file(p_archivo);
                        v_contenido := replace(v_contenido, E'\r\n', E'\n');
                        v_filas_archivo := coalesce(array_length(string_to_array(v_contenido, E'\n'), 1), 0);
                        v_filas_archivo := greatest(v_filas_archivo - 1, 0); -- encabezado
                        IF right(v_contenido, 1) = E'\n' THEN
                            v_filas_archivo := greatest(v_filas_archivo - 1, 0);
                        END IF;
                        v_filas_bien := v_filas_archivo;
                    EXCEPTION
                        WHEN OTHERS THEN
                            v_filas_bien := 0;
                    END;
                END IF;

                v_mensaje := 'Listo: se cargaron ' || v_filas_bien || ' filas.';
            END IF;
        ELSE
            v_estado := 'error';
            v_filas_bien := 0;
            v_filas_error := greatest(v_error_logs, 1);
            v_error := regexp_replace(v_resultado, '^ERROR:\s*', '');
            v_error := regexp_replace(v_error, '\s*\| LOGS:.*$', '', 's');
            v_error := btrim(v_error);

            -- El mensaje de la excepción no siempre queda en temp_log_messages.
            -- Se agrega al detalle para no perder el motivo real del rechazo.
            v_detalle := v_detalle || jsonb_build_array(
                jsonb_build_object(
                    'fila', v_ultimo_log + 1,
                    'nivel', 'ERROR',
                    'mensaje', v_error
                )
            );

            v_mensaje := 'No se cargó ninguna fila: ' || v_filas_error ||
                         ' con error. Corregí la planilla y volvé a cargarla.';
        END IF;
    END IF;

    -- 6. Historial: una fila por carga, con el detalle como JSON en texto.
    INSERT INTO seg.cargas_resultados (
        empr_id,
        usuario,
        entidad,
        fecha,
        filas_bien,
        filas_error,
        detalle
    ) VALUES (
        p_empr_id,
        coalesce(nullif(p_email, ''), 'desconocido'),
        coalesce(v_entidad, p_entidad),
        now(),
        v_filas_bien,
        v_filas_error,
        v_detalle::text
    )
    RETURNING carga_id INTO v_carga_id;

    -- 7. Limpieza de la tabla temporal de esta sesión.
    DROP TABLE IF EXISTS pg_temp.temp_log_messages;

    RETURN jsonb_build_object(
        'estado', v_estado,
        'mensaje', v_mensaje,
        'carga_id', v_carga_id,
        'filas_bien', v_filas_bien,
        'filas_error', v_filas_error,
        'detalle', v_detalle,
        'sotr_ids', coalesce(v_sotr_ids, '')
    )::text;
END;
$function$;

COMMENT ON FUNCTION seg.ejecutar_carga(character varying, text, integer, character varying)
    IS 'REQ-014 T2: ejecuta una carga masiva de Tools por nombre de entidad, guarda el resultado en seg.cargas_resultados y devuelve el resumen en JSON.';
