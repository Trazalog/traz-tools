-- =============================================================================
-- v2.8.1.8 · Formularios globales — pase mínimo de la 9000 (REQ-017 / ADM-UC-292)
-- =============================================================================
-- Qué hace:
--   * Identifica el formulario "Entrega Materiales" de la empresa plantilla 9000
--     con la MISMA consulta que usa hoy el disparador (empr_id = 9000, nombre
--     'Entrega Materiales', no eliminado, el form_id más alto) y guarda su form_id.
--   * Lo pasa a global (`update frm.formularios set empr_id = null`) y lo deja
--     `publicado` (la columna `estado` de REQ-015 ya trae ese valor por defecto).
--   * Lo carga como `form_id_alta` de `formulario_entrega_materiales` en
--     `seg.formularios_puntos_uso` (el "Global al alta").
--
-- Qué NO hace:
--   * No toca sus ítems, listas en core.tablas, respuestas ni ningún otro formulario
--     de la 9000. Cambia UNA sola fila existente de frm.formularios.
--
-- Idempotente: si `formulario_entrega_materiales` ya tiene `form_id_alta`, no hace
-- nada y lo informa.
--
-- Requiere: el script de base de REQ-015 (columna frm.formularios.estado y tabla
-- seg.formularios_puntos_uso) ya aplicado.
--
-- Se despliega JUNTO con configuracion_inicial_empresa_trg_func.sql (v2.8.1.8), en
-- la MISMA transacción: el disparador nuevo depende de que "Entrega Materiales" sea
-- global, y el pase mínimo de que el disparador nuevo apunte al global. Nunca uno
-- sin el otro.
--
-- Vuelta atrás: formularios_globales_pase_minimo.rollback.sql (devolver la fila a la
-- 9000 y vaciar el form_id_alta), junto con reaplicar
-- v2.8.1.7/configuracion_inicial_empresa_trg_func.sql, en una transacción.
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_form_id integer;
BEGIN
    -- Idempotente: si ya se aplicó, no se hace nada.
    IF EXISTS (
        SELECT 1 FROM seg.formularios_puntos_uso
        WHERE clave = 'formulario_entrega_materiales'
          AND form_id_alta IS NOT NULL
    ) THEN
        RAISE NOTICE 'REQ-017: pase mínimo ya aplicado (formulario_entrega_materiales ya tiene form_id_alta). Nada que hacer.';
        RETURN;
    END IF;

    -- Misma consulta que usa hoy el disparador para encontrar el formulario a clonar.
    SELECT f.form_id INTO v_form_id
    FROM frm.formularios f
    WHERE f.empr_id = 9000
      AND f.nombre = 'Entrega Materiales'
      AND coalesce(f.eliminado, 0) <> 1
    ORDER BY f.form_id DESC
    LIMIT 1;

    IF v_form_id IS NULL THEN
        RAISE EXCEPTION 'REQ-017: no se encontró el formulario "Entrega Materiales" de la empresa 9000. No se aplicó el pase mínimo.';
    END IF;

    -- Pasa a global y queda publicado.
    UPDATE frm.formularios
       SET empr_id = NULL,
           estado = 'publicado'
     WHERE form_id = v_form_id;

    -- Lo marca como "Global al alta" del punto de uso entrega de materiales.
    UPDATE seg.formularios_puntos_uso
       SET form_id_alta = v_form_id
     WHERE clave = 'formulario_entrega_materiales';

    RAISE NOTICE 'REQ-017: pase mínimo aplicado. form_id % ("Entrega Materiales" de la 9000) pasó a global y quedó como "Global al alta" de formulario_entrega_materiales.', v_form_id;
END;
$$;

COMMIT;
