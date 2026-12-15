-- =============================================================================
-- REQ-015 · Vuelta atrás del script aditivo de base
-- =============================================================================
-- Deshace REQ-015-formularios.sql:
--   - borra las cinco funciones nuevas de seg;
--   - borra la tabla seg.formularios_puntos_uso;
--   - borra las columnas estado y copiado_de de frm.formularios y sus índices.
--
-- NO borra:
--   - los formularios, ítems, listas y configuraciones que se hayan creado o
--     editado con las funciones: son datos de negocio. Si además hay que
--     deshacerlos, se restauran desde el respaldo de la base.
--   - la auditoría de esos cambios (seg.auditoria solo se agrega).
--
-- Se corre con la base sin uso (mantenimiento). Después de ejecutarlo, el
-- ABM de formularios deja de funcionar hasta volver a aplicar el script.
-- =============================================================================

BEGIN;

DROP FUNCTION IF EXISTS seg.guardar_formulario(integer, text, text, text, text, text, integer, text, boolean);
DROP FUNCTION IF EXISTS seg.cambiar_estado_formulario(integer, text, integer, text, boolean);
DROP FUNCTION IF EXISTS seg.copiar_formulario(integer, text, integer, text, boolean);
DROP FUNCTION IF EXISTS seg.guardar_uso_formulario(integer, text, integer, text);
DROP FUNCTION IF EXISTS seg.guardar_punto_uso(text, text, text, integer, integer, text, boolean);

DROP TABLE IF EXISTS seg.formularios_puntos_uso;

DROP INDEX IF EXISTS frm.formularios_empr_estado_idx;

ALTER TABLE frm.formularios DROP CONSTRAINT IF EXISTS formularios_estado_chk;
ALTER TABLE frm.formularios DROP COLUMN IF EXISTS copiado_de;
ALTER TABLE frm.formularios DROP COLUMN IF EXISTS estado;

COMMIT;
