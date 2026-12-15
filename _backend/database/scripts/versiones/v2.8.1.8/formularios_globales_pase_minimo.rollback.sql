-- =============================================================================
-- v2.8.1.8 · Vuelta atrás del pase mínimo de la 9000 (REQ-017 / ADM-UC-292)
-- =============================================================================
-- Deshace formularios_globales_pase_minimo.sql:
--   * devuelve el formulario "Entrega Materiales" a la empresa 9000
--     (`update frm.formularios set empr_id = 9000`), solo si sigue siendo global y
--     con el nombre original;
--   * vacía el `form_id_alta` de `formulario_entrega_materiales` en
--     `seg.formularios_puntos_uso`.
--
-- El form_id se toma de `seg.formularios_puntos_uso.form_id_alta` (el que cargó el
-- script del pase). ATENCIÓN: si después del pase el superusuario cambió el "Global
-- al alta" a otro formulario, esta vuelta atrás devolvería ESE formulario a la 9000;
-- está pensada para correrse enseguida, junto con reaplicar
-- v2.8.1.7/configuracion_inicial_empresa_trg_func.sql (el disparador viejo busca en
-- la 9000), en la misma transacción.
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_form_id integer;
BEGIN
    SELECT form_id_alta INTO v_form_id
    FROM seg.formularios_puntos_uso
    WHERE clave = 'formulario_entrega_materiales';

    IF v_form_id IS NULL THEN
        RAISE NOTICE 'REQ-017: no hay "Global al alta" para formulario_entrega_materiales. Nada que deshacer.';
        RETURN;
    END IF;

    -- Devuelve la fila a la 9000 (solo si sigue siendo global y con el nombre original).
    UPDATE frm.formularios
       SET empr_id = 9000
     WHERE form_id = v_form_id
       AND empr_id IS NULL
       AND nombre = 'Entrega Materiales';

    UPDATE seg.formularios_puntos_uso
       SET form_id_alta = NULL
     WHERE clave = 'formulario_entrega_materiales';

    RAISE NOTICE 'REQ-017: vuelta atrás aplicada. form_id % volvió a la empresa 9000 y se vació form_id_alta.', v_form_id;
END;
$$;

COMMIT;
