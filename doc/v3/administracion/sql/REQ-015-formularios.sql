-- =============================================================================
-- REQ-015 · Formularios de la empresa — script ADITIVO de base
-- =============================================================================
-- Qué hace (todo aditivo; no cambia ninguna fila existente de una columna
-- existente):
--   1. Agrega a frm.formularios las columnas `estado` (borrador/publicado/
--      inactivo, default publicado) y `copiado_de` (form_id de origen).
--   2. Crea seg.formularios_puntos_uso con la carga inicial de las TRES claves
--      que hoy leen las pantallas de Tools (salida y recepción de pañol
--      comparten `formulario_salida_herramientas`).
--   3. Crea las funciones de negocio en seg:
--        seg.guardar_formulario(...)
--        seg.cambiar_estado_formulario(...)
--        seg.copiar_formulario(...)
--        seg.guardar_uso_formulario(...)
--        seg.guardar_punto_uso(...)
--      Cada una hace su operación en UNA transacción (la de la llamada),
--      valida y deja la auditoría en seg.auditoria.
--
-- Qué NO hace:
--   - No toca filas existentes de frm.formularios / frm.items salvo las que
--     edite el usuario por las funciones nuevas.
--   - No toca traz-comp-formularios, FRMDataService ni el disparador de alta.
--   - No borra nada: la baja es lógica (`estado = 'inactivo'`), y "Ninguno" en
--     un punto de uso da de baja la fila de configuración (`eliminado = true`).
--
-- Requiere PostgreSQL 11 (el de TEST/DEV y producción).
-- Idempotente: se puede correr más de una vez (CREATE IF NOT EXISTS / OR REPLACE).
-- Vuelta atrás: REQ-015-formularios-vuelta-atras.sql.
--
-- Orden de despliegue: este script ANTES de ADMDataService.dbs.
-- Antes de aplicarlo en DEMO/producción: repetir B1 y B8 de
-- REQ-015-consultas-lectura.sql (freno F-01 de REQ-015-SEGUIMIENTO.md).
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Columnas nuevas en frm.formularios
-- -----------------------------------------------------------------------------

ALTER TABLE frm.formularios
    ADD COLUMN IF NOT EXISTS estado varchar(20) NOT NULL DEFAULT 'publicado';
ALTER TABLE frm.formularios
    ADD COLUMN IF NOT EXISTS copiado_de integer;

-- El estado solo puede tomar los tres valores del requerimiento. Se agrega con
-- un nombre propio para poder quitarla en la vuelta atrás.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'formularios_estado_chk'
          AND conrelid = 'frm.formularios'::regclass
    ) THEN
        ALTER TABLE frm.formularios
            ADD CONSTRAINT formularios_estado_chk
            CHECK (estado IN ('borrador', 'publicado', 'inactivo'));
    END IF;
END;
$$;

COMMENT ON COLUMN frm.formularios.estado IS
    'Estado del formulario en el ABM: borrador / publicado / inactivo (REQ-015, RF-128). Default publicado para no cambiar lo que ya existe.';
COMMENT ON COLUMN frm.formularios.copiado_de IS
    'form_id del formulario del que se copió (duplicar o usar como base). Nulo si no es copia (REQ-015, RF-125).';

-- Índice para el listado por empresa y estado (el ABM filtra siempre por uno de
-- los dos). No es único: los nombres repetidos viejos se conservan.
CREATE INDEX IF NOT EXISTS formularios_empr_estado_idx
    ON frm.formularios (empr_id, estado);

-- -----------------------------------------------------------------------------
-- 2. Catálogo de puntos de uso
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS seg.formularios_puntos_uso (
    clave          varchar(80)  PRIMARY KEY,
    pantalla       varchar(120) NOT NULL,
    modulo         varchar(60)  NOT NULL,
    form_id_alta   integer,
    orden          integer      NOT NULL DEFAULT 0,
    fec_alta       timestamp    NOT NULL DEFAULT now(),
    usuario        varchar(100) NOT NULL DEFAULT CURRENT_USER
);

COMMENT ON TABLE seg.formularios_puntos_uso IS
    'Catálogo de puntos donde una pantalla de Tools usa un formulario (REQ-015). La configuración elegida por cada empresa sigue en core.tablas (configuraciones/formulario_<clave>).';
COMMENT ON COLUMN seg.formularios_puntos_uso.form_id_alta IS
    'Formulario global que se va a usar al dar de alta una empresa. Hasta REQ-017 no lo lee nadie (el alta sigue clonando desde la 9000).';

-- Carga inicial: las claves reales que leen las pantallas de Tools.
--   formulario_entrega_materiales    Almacenes (Entrega_Material.php:50)
--   formulario_salida_herramientas   Pañol, salida Y recepción
--                                    (Order.php:31, Movimientoherramientas.php:32)
--   formulario_checklist_herramientas Pañol (Herramienta.php:56)
-- `formulario_recepcion_herramientas` no la lee nadie: no se siembra (F-04).
INSERT INTO seg.formularios_puntos_uso (clave, pantalla, modulo, orden)
VALUES
    ('formulario_entrega_materiales',    'Entrega de materiales',        'Almacenes', 1),
    ('formulario_salida_herramientas',   'Salida y recepción de pañol',  'Pañol',     2),
    ('formulario_checklist_herramientas','Checklist de herramientas',    'Pañol',     3)
ON CONFLICT (clave) DO NOTHING;

-- -----------------------------------------------------------------------------
-- 3. Funciones de negocio
-- -----------------------------------------------------------------------------

-- 3.1 Guardar un formulario (cabecera + ítems + listas nuevas + auditoría).
--
-- p_form_id  : NULL para crear; el número para editar.
-- p_items    : JSON [{"item_id":123,"label":"...","name":"...","tipo_dato":"input",
--               "valo_id":null,"orden":1,"requerido":false,"valor":"",
--               "columna":"col-md-12","multiple":false,"eliminado":false}, ...]
-- p_listas   : JSON [{"nombre":"...","valores":["a","b"]}] (valores también
--               acepta un texto con uno por línea).
-- p_empr_id  : empresa de la sesión; NULL en la Consola (global).
-- p_es_super : TRUE si la sesión es superusuario.
CREATE OR REPLACE FUNCTION seg.guardar_formulario(
    p_form_id   integer,
    p_nombre    text,
    p_descripcion text,
    p_estado    text,
    p_items     text,
    p_listas    text,
    p_empr_id   integer,
    p_usuario   text,
    p_es_super  boolean
) RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_form_id       integer := p_form_id;
    v_nombre        text := btrim(coalesce(p_nombre, ''));
    v_descripcion   text := nullif(btrim(coalesce(p_descripcion, '')), '');
    v_estado        text := coalesce(nullif(btrim(p_estado), ''), 'publicado');
    v_items         jsonb;
    v_listas        jsonb;
    v_item          jsonb;
    v_lista         jsonb;
    v_item_id       integer;
    v_existente     frm.formularios%ROWTYPE;
    v_item_existente frm.items%ROWTYPE;
    v_respuestas    integer := 0;
    v_nombres       text[] := '{}';
    v_nombre_int    text;
    v_tipo          text;
    v_orden         integer := 0;
    v_hay_campos    integer := 0;
    v_accion        text;
    v_estado_prev   text;
    v_es_global     boolean := (p_empr_id IS NULL);
    v_lista_existe  integer;
    v_lista_nombre  text;
    v_valores       text[];
    v_valor         text;
    v_lista_origen  text;
    v_copiadas      integer := 0;
BEGIN
    IF v_es_global AND NOT coalesce(p_es_super, false) THEN
        RAISE EXCEPTION 'Solo el superusuario puede administrar formularios globales.';
    END IF;
    IF v_nombre = '' THEN
        RAISE EXCEPTION 'El nombre del formulario es obligatorio.';
    END IF;
    IF length(v_nombre) > 45 THEN
        RAISE EXCEPTION 'El nombre del formulario no puede superar los 45 caracteres.';
    END IF;
    IF v_estado NOT IN ('borrador', 'publicado', 'inactivo') THEN
        RAISE EXCEPTION 'El estado del formulario no es válido.';
    END IF;

    BEGIN
        v_items := coalesce(nullif(btrim(coalesce(p_items, '')), ''), '[]')::jsonb;
    EXCEPTION WHEN others THEN
        RAISE EXCEPTION 'Los campos del formulario no tienen un formato válido.';
    END;
    BEGIN
        v_listas := coalesce(nullif(btrim(coalesce(p_listas, '')), ''), '[]')::jsonb;
    EXCEPTION WHEN others THEN
        RAISE EXCEPTION 'Las listas del formulario no tienen un formato válido.';
    END;
    IF jsonb_typeof(v_items) <> 'array' OR jsonb_typeof(v_listas) <> 'array' THEN
        RAISE EXCEPTION 'Los campos y las listas deben ser arreglos.';
    END IF;

    -- Edición: el formulario tiene que existir y ser del ámbito de la sesión.
    IF v_form_id IS NOT NULL THEN
        SELECT * INTO v_existente
        FROM frm.formularios
        WHERE form_id = v_form_id
        FOR UPDATE;
        IF NOT FOUND OR coalesce(v_existente.eliminado, 0) <> 0 THEN
            RAISE EXCEPTION 'Ese formulario no existe.';
        END IF;
        IF v_existente.empr_id IS DISTINCT FROM p_empr_id THEN
            RAISE EXCEPTION 'Ese formulario no es de tu empresa.';
        END IF;
        v_estado_prev := v_existente.estado;

        -- La unicidad no se exige si el formulario conserva el nombre que ya
        -- tenía: hay datos viejos con nombres repetidos que no se corrigen.
        IF lower(btrim(coalesce(v_existente.nombre, ''))) <> lower(v_nombre) THEN
            SELECT count(*) INTO v_hay_campos
            FROM frm.formularios f
            WHERE coalesce(f.eliminado, 0) = 0
              AND f.empr_id IS NOT DISTINCT FROM p_empr_id
              AND f.form_id <> v_form_id
              AND lower(btrim(f.nombre)) = lower(v_nombre);
            IF v_hay_campos > 0 THEN
                RAISE EXCEPTION 'Ya hay un formulario con ese nombre.';
            END IF;
        END IF;

        -- Con respuestas cargadas, nombre interno y tipo de los ítems existentes
        -- no cambian (regla 5). Se controla ítem por ítem más abajo.
        SELECT count(DISTINCT x.info_id) INTO v_respuestas
        FROM frm.instancias_formularios x
        WHERE x.form_id = v_form_id
          AND coalesce(x.eliminado, false) = false;
    ELSE
        SELECT count(*) INTO v_hay_campos
        FROM frm.formularios f
        WHERE coalesce(f.eliminado, 0) = 0
          AND f.empr_id IS NOT DISTINCT FROM p_empr_id
          AND lower(btrim(f.nombre)) = lower(v_nombre);
        IF v_hay_campos > 0 THEN
            RAISE EXCEPTION 'Ya hay un formulario con ese nombre.';
        END IF;
    END IF;

    -- Listas nuevas primero: los ítems pueden referenciarlas.
    FOR v_lista IN SELECT * FROM jsonb_array_elements(v_listas) LOOP
        v_lista_nombre := btrim(coalesce(v_lista->>'nombre', ''));
        IF v_lista_nombre = '' THEN
            RAISE EXCEPTION 'La lista nueva necesita un nombre.';
        END IF;
        IF length(v_lista_nombre) > 50 THEN
            RAISE EXCEPTION 'El nombre de la lista no puede superar los 50 caracteres.';
        END IF;

        SELECT count(*) INTO v_lista_existe
        FROM core.tablas t
        WHERE t.empr_id IS NOT DISTINCT FROM p_empr_id
          AND t.tabla = CASE WHEN p_empr_id IS NULL THEN v_lista_nombre
                             ELSE p_empr_id::text || '-' || v_lista_nombre END
          AND coalesce(t.eliminado, false) = false;
        IF v_lista_existe > 0 THEN
            RAISE EXCEPTION 'Ya hay una lista con ese nombre.';
        END IF;

        IF jsonb_typeof(v_lista->'valores') = 'array' THEN
            SELECT array_agg(btrim(x)) INTO v_valores
            FROM jsonb_array_elements_text(v_lista->'valores') AS x
            WHERE btrim(x) <> '';
        ELSE
            SELECT array_agg(btrim(x)) INTO v_valores
            FROM unnest(string_to_array(coalesce(v_lista->>'valores', ''), E'\n')) AS x
            WHERE btrim(x) <> '';
        END IF;
        IF v_valores IS NULL OR array_length(v_valores, 1) IS NULL THEN
            RAISE EXCEPTION 'La lista "%" necesita al menos un valor.', v_lista_nombre;
        END IF;

        FOREACH v_valor IN ARRAY v_valores LOOP
            INSERT INTO core.tablas (empr_id, tabla, valor, descripcion, usuario)
            VALUES (p_empr_id, v_lista_nombre, v_valor, v_valor, p_usuario);
        END LOOP;

        PERFORM seg.auditoria_agregar(
            p_usuario, p_empr_id, 'lista.crear', 'lista', v_lista_nombre,
            json_build_object('form_id', v_form_id, 'valores', to_jsonb(v_valores))::text
        );
        v_copiadas := v_copiadas + 1;
    END LOOP;

    -- Cabecera.
    IF v_form_id IS NULL THEN
        INSERT INTO frm.formularios (nombre, descripcion, empr_id, usuario, estado)
        VALUES (v_nombre, v_descripcion, p_empr_id, p_usuario, v_estado)
        RETURNING form_id INTO v_form_id;
        v_accion := 'formulario.crear';
    ELSE
        UPDATE frm.formularios
        SET nombre = v_nombre,
            descripcion = v_descripcion,
            estado = v_estado,
            usuario = p_usuario
        WHERE form_id = v_form_id;
        IF v_estado = 'publicado' AND coalesce(v_estado_prev, '') <> 'publicado' THEN
            v_accion := 'formulario.publicar';
        ELSE
            v_accion := 'formulario.editar';
        END IF;
    END IF;

    -- Nombres internos que ya existen y NO vienen en el pedido: se siembran
    -- para que un campo nuevo no los repita. Los que vienen en el pedido se
    -- controlan al procesarse (así un ítem no choca consigo mismo).
    IF v_form_id IS NOT NULL THEN
        SELECT array_agg(lower(btrim(i.name))) INTO v_nombres
        FROM frm.items i
        WHERE i.form_id = v_form_id
          AND coalesce(i.eliminado, false) = false
          AND nullif(btrim(coalesce(i.name, '')), '') IS NOT NULL
          AND NOT EXISTS (
              SELECT 1 FROM jsonb_array_elements(v_items) e
              WHERE nullif(btrim(coalesce(e->>'item_id', '')), '')::integer = i.item_id
          );
        v_nombres := coalesce(v_nombres, '{}');
    END IF;

    -- Ítems.
    FOR v_item IN SELECT * FROM jsonb_array_elements(v_items) LOOP
        v_item_id := nullif(btrim(coalesce(v_item->>'item_id', '')), '')::integer;
        v_orden := v_orden + 1;
        v_tipo := nullif(btrim(coalesce(v_item->>'tipo_dato', '')), '');
        IF v_item_id IS NULL AND v_tipo IS NULL THEN
            RAISE EXCEPTION 'Cada campo nuevo necesita un tipo.';
        END IF;

        IF v_tipo IN ('service', 'urlConsultor', 'urlEvaluador') THEN
            IF NOT coalesce(p_es_super, false) THEN
                -- Un tipo avanzado que ya existía y se conserva no se rechaza.
                IF v_item_id IS NULL OR NOT EXISTS (
                    SELECT 1 FROM frm.items i
                    WHERE i.item_id = v_item_id
                      AND i.form_id = v_form_id
                      AND i.tipo_dato = v_tipo
                ) THEN
                    RAISE EXCEPTION 'Los tipos avanzados solo los configura Trazalog.';
                END IF;
            END IF;
        END IF;

        IF v_item_id IS NULL THEN
            v_nombre_int := nullif(btrim(coalesce(v_item->>'name', '')), '');
            IF v_nombre_int IS NOT NULL AND lower(v_nombre_int) = ANY (v_nombres) THEN
                RAISE EXCEPTION 'Ya hay un campo con ese nombre.';
            END IF;
            INSERT INTO frm.items (
                label, name, tipo_dato, valo_id, orden, form_id, requerido,
                valor, columna, multiple, eliminado
            ) VALUES (
                nullif(btrim(coalesce(v_item->>'label', '')), ''),
                v_nombre_int,
                v_tipo,
                nullif(btrim(coalesce(v_item->>'valo_id', '')), ''),
                coalesce(nullif(btrim(coalesce(v_item->>'orden', '')), '')::integer, v_orden),
                v_form_id,
                coalesce((v_item->>'requerido')::boolean, false),
                nullif(btrim(coalesce(v_item->>'valor', '')), ''),
                nullif(btrim(coalesce(v_item->>'columna', '')), ''),
                coalesce((v_item->>'multiple')::boolean, false),
                coalesce((v_item->>'eliminado')::boolean, false)
            );
            IF v_nombre_int IS NOT NULL THEN
                v_nombres := v_nombres || lower(v_nombre_int);
            END IF;
        ELSE
            SELECT * INTO v_item_existente FROM frm.items WHERE item_id = v_item_id FOR UPDATE;
            IF NOT FOUND OR v_item_existente.form_id IS DISTINCT FROM v_form_id THEN
                RAISE EXCEPTION 'Ese campo no pertenece al formulario.';
            END IF;

            v_nombre_int := coalesce(nullif(btrim(coalesce(v_item->>'name', '')), ''), v_item_existente.name);
            IF v_respuestas > 0 THEN
                IF lower(btrim(coalesce(v_nombre_int, ''))) <> lower(btrim(coalesce(v_item_existente.name, ''))) THEN
                    RAISE EXCEPTION 'Este formulario ya tiene respuestas: no se puede cambiar el nombre interno.';
                END IF;
                IF coalesce(v_tipo, v_item_existente.tipo_dato) <> v_item_existente.tipo_dato THEN
                    RAISE EXCEPTION 'Este formulario ya tiene respuestas: no se puede cambiar el tipo de un campo.';
                END IF;
            END IF;

            IF v_nombre_int IS NOT NULL AND lower(v_nombre_int) = ANY (v_nombres) THEN
                RAISE EXCEPTION 'Ya hay un campo con ese nombre.';
            END IF;

            UPDATE frm.items SET
                label = coalesce(nullif(btrim(coalesce(v_item->>'label', '')), ''), label),
                name = v_nombre_int,
                tipo_dato = coalesce(v_tipo, tipo_dato),
                valo_id = CASE WHEN v_item ? 'valo_id'
                               THEN nullif(btrim(coalesce(v_item->>'valo_id', '')), '')
                               ELSE valo_id END,
                orden = coalesce(nullif(btrim(coalesce(v_item->>'orden', '')), '')::integer, v_orden),
                requerido = coalesce((v_item->>'requerido')::boolean, requerido),
                valor = CASE WHEN v_item ? 'valor'
                             THEN nullif(btrim(coalesce(v_item->>'valor', '')), '')
                             ELSE valor END,
                columna = CASE WHEN v_item ? 'columna'
                               THEN nullif(btrim(coalesce(v_item->>'columna', '')), '')
                               ELSE columna END,
                multiple = coalesce((v_item->>'multiple')::boolean, multiple),
                eliminado = coalesce((v_item->>'eliminado')::boolean, eliminado)
            WHERE item_id = v_item_id;
            IF v_nombre_int IS NOT NULL AND coalesce((v_item->>'eliminado')::boolean, false) = false THEN
                v_nombres := v_nombres || lower(v_nombre_int);
            END IF;
        END IF;
    END LOOP;

    -- Publicar exige al menos un campo con nombre (los títulos y comentarios no
    -- cuentan). Se mira la base porque puede haber ítems viejos no enviados.
    IF v_estado = 'publicado' THEN
        SELECT count(*) INTO v_hay_campos
        FROM frm.items i
        WHERE i.form_id = v_form_id
          AND coalesce(i.eliminado, false) = false
          AND nullif(btrim(coalesce(i.name, '')), '') IS NOT NULL;
        IF v_hay_campos = 0 THEN
            RAISE EXCEPTION 'Agregá al menos un campo.';
        END IF;
    END IF;

    PERFORM seg.auditoria_agregar(
        p_usuario, p_empr_id, v_accion, 'formulario', v_form_id::text,
        json_build_object(
            'nombre', v_nombre,
            'estado', v_estado,
            'campos', (SELECT count(*) FROM frm.items i
                       WHERE i.form_id = v_form_id AND coalesce(i.eliminado, false) = false),
            'listas_nuevas', v_copiadas
        )::text
    );

    RETURN json_build_object(
        'form_id', v_form_id,
        'estado', v_estado,
        'accion', v_accion
    )::text;
END;
$function$;


-- 3.2 Cambiar el estado (publicar / inactivar / activar). Si se inactiva un
-- formulario en uso, deja "Ninguno" en las configuraciones afectadas EN LA
-- MISMA transacción y devuelve las empresas y pantallas para el correo.
CREATE OR REPLACE FUNCTION seg.cambiar_estado_formulario(
    p_form_id   integer,
    p_estado    text,
    p_empr_id   integer,
    p_usuario   text,
    p_es_super  boolean
) RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_estado        text := btrim(coalesce(p_estado, ''));
    v_form          frm.formularios%ROWTYPE;
    v_accion        text;
    v_afectadas     jsonb := '[]'::jsonb;
    v_cantidad      integer := 0;
    v_pantallas     jsonb := '[]'::jsonb;
    v_tabla         text;
BEGIN
    IF v_estado NOT IN ('borrador', 'publicado', 'inactivo') THEN
        RAISE EXCEPTION 'El estado del formulario no es válido.';
    END IF;

    SELECT * INTO v_form FROM frm.formularios WHERE form_id = p_form_id FOR UPDATE;
    IF NOT FOUND OR coalesce(v_form.eliminado, 0) <> 0 THEN
        RAISE EXCEPTION 'Ese formulario no existe.';
    END IF;
    IF v_form.empr_id IS NULL AND NOT coalesce(p_es_super, false) THEN
        RAISE EXCEPTION 'Solo el superusuario puede cambiar un formulario global.';
    END IF;
    IF v_form.empr_id IS NOT NULL AND v_form.empr_id IS DISTINCT FROM p_empr_id THEN
        RAISE EXCEPTION 'Ese formulario no es de tu empresa.';
    END IF;

    UPDATE frm.formularios SET estado = v_estado, usuario = p_usuario
    WHERE form_id = p_form_id;

    IF v_estado = 'inactivo' THEN
        -- Portal: solo la empresa de la sesión. Consola: todas las empresas.
        -- Se dan de baja las filas de configuración de los puntos del catálogo
        -- que apuntan a este formulario.
        IF p_empr_id IS NOT NULL THEN
            v_tabla := p_empr_id::text || '-configuraciones';
            WITH bajas AS (
                UPDATE core.tablas t
                SET eliminado = true,
                    usuario = p_usuario
                WHERE t.empr_id = p_empr_id
                  AND t.tabla = v_tabla
                  AND t.valor IN (SELECT clave FROM seg.formularios_puntos_uso)
                  AND btrim(t.descripcion) = p_form_id::text
                  AND coalesce(t.eliminado, false) = false
                RETURNING t.empr_id, t.valor
            )
            SELECT coalesce(jsonb_agg(jsonb_build_object('empr_id', empr_id, 'pantalla', valor)), '[]'::jsonb)
              INTO v_afectadas
              FROM bajas;
        ELSE
            WITH bajas AS (
                UPDATE core.tablas t
                SET eliminado = true,
                    usuario = p_usuario
                WHERE t.empr_id IS NOT NULL
                  AND t.tabla = t.empr_id::text || '-configuraciones'
                  AND t.valor IN (SELECT clave FROM seg.formularios_puntos_uso)
                  AND btrim(t.descripcion) = p_form_id::text
                  AND coalesce(t.eliminado, false) = false
                RETURNING t.empr_id, t.valor
            )
            SELECT coalesce(jsonb_agg(jsonb_build_object('empr_id', empr_id, 'pantalla', valor)), '[]'::jsonb)
              INTO v_afectadas
              FROM bajas;
        END IF;
        v_cantidad := jsonb_array_length(v_afectadas);
        SELECT coalesce(jsonb_agg(DISTINCT value->>'pantalla'), '[]'::jsonb)
          INTO v_pantallas
          FROM jsonb_array_elements(v_afectadas);
        v_accion := 'formulario.inactivar';
    ELSIF v_estado = 'publicado' THEN
        v_accion := 'formulario.publicar';
    ELSE
        v_accion := 'formulario.activar';
    END IF;

    PERFORM seg.auditoria_agregar(
        p_usuario, v_form.empr_id, v_accion, 'formulario', p_form_id::text,
        json_build_object(
            'estado', v_estado,
            'afectadas', v_afectadas
        )::text
    );

    RETURN json_build_object(
        'form_id', p_form_id,
        'estado', v_estado,
        'accion', v_accion,
        'afectadas', v_afectadas,
        'cantidad_afectadas', v_cantidad,
        'pantallas', v_pantallas
    )::text;
END;
$function$;


-- 3.3 Copiar un formulario (duplicar un propio o "usar como base" un global).
-- Copia cabecera, ítems y listas de opciones. La copia queda en borrador y no
-- se asigna sola a ninguna pantalla.
CREATE OR REPLACE FUNCTION seg.copiar_formulario(
    p_origen_id integer,
    p_nombre    text,
    p_empr_id   integer,
    p_usuario   text,
    p_es_super  boolean
) RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_origen        frm.formularios%ROWTYPE;
    v_nombre        text := btrim(coalesce(p_nombre, ''));
    v_nuevo_id      integer;
    v_item          frm.items%ROWTYPE;
    v_lista_nombre  text;
    v_lista_origen  text;
    v_lista_destino text;
    v_existe        integer;
    v_copiadas      integer := 0;
    v_reusadas      integer := 0;
    v_accion        text;
BEGIN
    IF p_empr_id IS NULL AND NOT coalesce(p_es_super, false) THEN
        RAISE EXCEPTION 'Solo el superusuario puede crear formularios globales.';
    END IF;
    IF v_nombre = '' THEN
        RAISE EXCEPTION 'El nombre de la copia es obligatorio.';
    END IF;
    IF length(v_nombre) > 45 THEN
        RAISE EXCEPTION 'El nombre de la copia no puede superar los 45 caracteres.';
    END IF;

    SELECT * INTO v_origen FROM frm.formularios WHERE form_id = p_origen_id;
    IF NOT FOUND OR coalesce(v_origen.eliminado, 0) <> 0 THEN
        RAISE EXCEPTION 'Ese formulario no existe.';
    END IF;
    IF v_origen.empr_id IS NULL THEN
        IF v_origen.estado <> 'publicado' THEN
            RAISE EXCEPTION 'Ese formulario global no está publicado.';
        END IF;
        v_accion := 'formulario.copiar';
    ELSE
        IF v_origen.empr_id IS DISTINCT FROM p_empr_id THEN
            RAISE EXCEPTION 'Ese formulario no es de tu empresa.';
        END IF;
        v_accion := 'formulario.duplicar';
    END IF;

    SELECT count(*) INTO v_existe
    FROM frm.formularios f
    WHERE coalesce(f.eliminado, 0) = 0
      AND f.empr_id IS NOT DISTINCT FROM p_empr_id
      AND lower(btrim(f.nombre)) = lower(v_nombre);
    IF v_existe > 0 THEN
        RAISE EXCEPTION 'Ya hay un formulario con ese nombre.';
    END IF;

    INSERT INTO frm.formularios (nombre, descripcion, empr_id, usuario, estado, copiado_de)
    VALUES (v_nombre, v_origen.descripcion, p_empr_id, p_usuario, 'borrador', p_origen_id)
    RETURNING form_id INTO v_nuevo_id;

    -- Ítems activos, en el mismo orden.
    FOR v_item IN
        SELECT * FROM frm.items
        WHERE form_id = p_origen_id AND coalesce(eliminado, false) = false
        ORDER BY orden, item_id
    LOOP
        INSERT INTO frm.items (
            label, name, tipo_dato, valo_id, orden, form_id, requerido,
            valor, columna, multiple, eliminado
        ) VALUES (
            v_item.label, v_item.name, v_item.tipo_dato, v_item.valo_id, v_item.orden,
            v_nuevo_id, v_item.requerido, v_item.valor, v_item.columna,
            v_item.multiple, false
        );
    END LOOP;

    -- Listas de opciones referenciadas por los ítems copiados.
    FOR v_lista_nombre IN
        SELECT DISTINCT i.valo_id
        FROM frm.items i
        WHERE i.form_id = v_nuevo_id
          AND i.tipo_dato IN ('select', 'check', 'radio')
          AND nullif(btrim(coalesce(i.valo_id, '')), '') IS NOT NULL
    LOOP
        v_lista_origen := CASE WHEN v_origen.empr_id IS NULL THEN v_lista_nombre
                               ELSE v_origen.empr_id::text || '-' || v_lista_nombre END;
        v_lista_destino := CASE WHEN p_empr_id IS NULL THEN v_lista_nombre
                                ELSE p_empr_id::text || '-' || v_lista_nombre END;

        SELECT count(*) INTO v_existe
        FROM core.tablas t
        WHERE t.tabla = v_lista_destino
          AND t.empr_id IS NOT DISTINCT FROM p_empr_id
          AND coalesce(t.eliminado, false) = false;

        IF v_existe > 0 THEN
            v_reusadas := v_reusadas + 1;
        ELSE
            INSERT INTO core.tablas (empr_id, tabla, valor, descripcion, usuario)
            SELECT p_empr_id, v_lista_nombre, t.valor, t.descripcion, p_usuario
            FROM core.tablas t
            WHERE t.tabla = v_lista_origen
              AND coalesce(t.eliminado, false) = false
              AND t.valor NOT IN (
                  SELECT t2.valor FROM core.tablas t2
                  WHERE t2.tabla = v_lista_destino
                    AND t2.empr_id IS NOT DISTINCT FROM p_empr_id
                    AND coalesce(t2.eliminado, false) = false
              );
            IF FOUND THEN
                v_copiadas := v_copiadas + 1;
                PERFORM seg.auditoria_agregar(
                    p_usuario, p_empr_id, 'lista.crear', 'lista', v_lista_nombre,
                    json_build_object('form_id', v_nuevo_id, 'origen', p_origen_id)::text
                );
            END IF;
        END IF;
    END LOOP;

    PERFORM seg.auditoria_agregar(
        p_usuario, p_empr_id, v_accion, 'formulario', v_nuevo_id::text,
        json_build_object(
            'origen', p_origen_id,
            'nombre', v_nombre,
            'listas_copiadas', v_copiadas,
            'listas_reusadas', v_reusadas
        )::text
    );

    RETURN json_build_object(
        'form_id', v_nuevo_id,
        'origen_id', p_origen_id,
        'estado', 'borrador',
        'accion', v_accion,
        'listas_copiadas', v_copiadas,
        'listas_reusadas', v_reusadas
    )::text;
END;
$function$;


-- 3.4 Guardar "Dónde se usan": escribe o da de baja la fila
-- configuraciones/formulario_<punto> de la empresa. p_form_id NULL = "Ninguno".
CREATE OR REPLACE FUNCTION seg.guardar_uso_formulario(
    p_empr_id   integer,
    p_punto     text,
    p_form_id   integer,
    p_usuario   text
) RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_punto     text := btrim(coalesce(p_punto, ''));
    v_form      frm.formularios%ROWTYPE;
    v_tabla     text;
    v_existe    integer := 0;
    v_accion    text;
BEGIN
    IF p_empr_id IS NULL THEN
        RAISE EXCEPTION 'El punto de uso necesita una empresa.';
    END IF;
    IF v_punto = '' THEN
        RAISE EXCEPTION 'El punto de uso es obligatorio.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM seg.formularios_puntos_uso WHERE clave = v_punto) THEN
        RAISE EXCEPTION 'Ese punto de uso no existe.';
    END IF;

    v_tabla := p_empr_id::text || '-configuraciones';

    IF p_form_id IS NULL THEN
        UPDATE core.tablas
        SET eliminado = true, usuario = p_usuario
        WHERE empr_id = p_empr_id
          AND tabla = v_tabla
          AND valor = v_punto
          AND coalesce(eliminado, false) = false;
        v_accion := 'formulario.punto_uso';
        PERFORM seg.auditoria_agregar(
            p_usuario, p_empr_id, v_accion, 'formulario_punto_uso', v_punto,
            json_build_object('form_id', NULL, 'accion', 'ninguno')::text
        );
        RETURN json_build_object('punto', v_punto, 'form_id', NULL, 'accion', 'ninguno')::text;
    END IF;

    SELECT * INTO v_form FROM frm.formularios WHERE form_id = p_form_id;
    IF NOT FOUND OR coalesce(v_form.eliminado, 0) <> 0 THEN
        RAISE EXCEPTION 'Ese formulario no existe.';
    END IF;
    IF v_form.empr_id IS NOT NULL AND v_form.empr_id IS DISTINCT FROM p_empr_id THEN
        RAISE EXCEPTION 'Ese formulario no es de tu empresa.';
    END IF;
    IF v_form.empr_id = 9000 THEN
        RAISE EXCEPTION 'Ese formulario no se puede asignar.';
    END IF;
    IF v_form.estado <> 'publicado' THEN
        RAISE EXCEPTION 'Solo se pueden elegir formularios publicados.';
    END IF;

    SELECT count(*) INTO v_existe
    FROM core.tablas
    WHERE empr_id = p_empr_id
      AND tabla = v_tabla
      AND valor = v_punto;

    IF v_existe > 0 THEN
        UPDATE core.tablas
        SET descripcion = p_form_id::text,
            eliminado = false,
            usuario = p_usuario
        WHERE empr_id = p_empr_id
          AND tabla = v_tabla
          AND valor = v_punto;
    ELSE
        -- El disparador core.set_tabla_id_trg antepone el empr_id a `tabla`.
        INSERT INTO core.tablas (empr_id, tabla, valor, descripcion, usuario)
        VALUES (p_empr_id, 'configuraciones', v_punto, p_form_id::text, p_usuario);
    END IF;

    PERFORM seg.auditoria_agregar(
        p_usuario, p_empr_id, 'formulario.punto_uso', 'formulario_punto_uso', v_punto,
        json_build_object('form_id', p_form_id)::text
    );

    RETURN json_build_object(
        'punto', v_punto,
        'form_id', p_form_id,
        'accion', 'guardar'
    )::text;
END;
$function$;


-- 3.5 Alta y edición de un punto de uso del catálogo (solo Consola).
CREATE OR REPLACE FUNCTION seg.guardar_punto_uso(
    p_clave         text,
    p_pantalla      text,
    p_modulo        text,
    p_form_id_alta  integer,
    p_orden         integer,
    p_usuario       text,
    p_es_super      boolean
) RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_clave     text := btrim(coalesce(p_clave, ''));
    v_pantalla  text := btrim(coalesce(p_pantalla, ''));
    v_modulo    text := btrim(coalesce(p_modulo, ''));
    v_form      frm.formularios%ROWTYPE;
    v_accion    text;
BEGIN
    IF NOT coalesce(p_es_super, false) THEN
        RAISE EXCEPTION 'Solo el superusuario puede administrar los puntos de uso.';
    END IF;
    IF v_clave = '' OR v_pantalla = '' OR v_modulo = '' THEN
        RAISE EXCEPTION 'La clave, la pantalla y el módulo son obligatorios.';
    END IF;
    IF length(v_clave) > 80 OR length(v_pantalla) > 120 OR length(v_modulo) > 60 THEN
        RAISE EXCEPTION 'Alguno de los datos del punto de uso es demasiado largo.';
    END IF;

    IF p_form_id_alta IS NOT NULL THEN
        SELECT * INTO v_form FROM frm.formularios WHERE form_id = p_form_id_alta;
        IF NOT FOUND OR coalesce(v_form.eliminado, 0) <> 0 THEN
            RAISE EXCEPTION 'El formulario global elegido no existe.';
        END IF;
        IF v_form.empr_id IS NOT NULL THEN
            RAISE EXCEPTION 'El formulario elegido no es global.';
        END IF;
    END IF;

    IF EXISTS (SELECT 1 FROM seg.formularios_puntos_uso WHERE clave = v_clave) THEN
        UPDATE seg.formularios_puntos_uso
        SET pantalla = v_pantalla,
            modulo = v_modulo,
            form_id_alta = p_form_id_alta,
            orden = coalesce(p_orden, orden),
            usuario = p_usuario
        WHERE clave = v_clave;
        v_accion := 'punto_uso.editar';
    ELSE
        INSERT INTO seg.formularios_puntos_uso
            (clave, pantalla, modulo, form_id_alta, orden, usuario)
        VALUES
            (v_clave, v_pantalla, v_modulo, p_form_id_alta, coalesce(p_orden, 0), p_usuario);
        v_accion := 'punto_uso.editar';
    END IF;

    PERFORM seg.auditoria_agregar(
        p_usuario, NULL, v_accion, 'punto_uso', v_clave,
        json_build_object('pantalla', v_pantalla, 'modulo', v_modulo,
                          'form_id_alta', p_form_id_alta)::text
    );

    RETURN json_build_object('clave', v_clave, 'accion', v_accion)::text;
END;
$function$;


COMMIT;
