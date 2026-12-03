--
-- REQ-009 · Vuelta atrás del script de base.
--
-- Borra solo lo que agregó REQ-009-menus.sql:
--   - las funciones nuevas;
--   - las columnas e índices nuevos de las tablas que ya existían (REQ-004);
--   - la variable menu_resuelto_en_tools y su historial.
-- No borra las tablas seg.menus_* (las creó REQ-004) ni ningún dato existente.
--

BEGIN;

DROP FUNCTION IF EXISTS seg.menu_resuelto(varchar, integer, varchar, boolean, boolean);
DROP FUNCTION IF EXISTS seg.menu_resuelto(varchar, integer, varchar, boolean);
DROP FUNCTION IF EXISTS seg.menu_resuelto(varchar, integer, varchar);
DROP FUNCTION IF EXISTS seg.menu_quitar_asignacion(integer, integer, varchar, varchar);
DROP FUNCTION IF EXISTS seg.menu_asignar(integer, integer, varchar, varchar, varchar, varchar);
DROP FUNCTION IF EXISTS seg.menu_baja(integer, integer, varchar);
DROP FUNCTION IF EXISTS seg.menu_copiar(integer, integer, varchar);
DROP FUNCTION IF EXISTS seg.menu_guardar(integer, integer, varchar, text, jsonb, varchar);

DROP INDEX IF EXISTS seg.menus_asignaciones_persona_uq;
DROP INDEX IF EXISTS seg.menus_asignaciones_rol_uq;
DROP INDEX IF EXISTS seg.menus_asignaciones_menu_idx;
DROP INDEX IF EXISTS seg.menus_custom_items_padre_idx;

ALTER TABLE seg.menus_custom_items DROP COLUMN IF EXISTS padre_id;
ALTER TABLE seg.menus_asignaciones DROP COLUMN IF EXISTS usuario;
ALTER TABLE seg.empresas_funcionalidades DROP COLUMN IF EXISTS origen;
ALTER TABLE seg.menus_custom
    DROP COLUMN IF EXISTS usuario,
    DROP COLUMN IF EXISTS fec_alta,
    DROP COLUMN IF EXISTS eliminado;

DELETE FROM seg.variables_historial WHERE clave = 'menu_resuelto_en_tools';
DELETE FROM core.tablas WHERE tabla = 'menu_resuelto_en_tools' AND empr_id IS NULL;

DROP FUNCTION IF EXISTS seg.menu_guardar(integer, integer, varchar, text, text, varchar);
DROP FUNCTION IF EXISTS seg.auditoria_agregar(varchar, integer, varchar, varchar, varchar, text);
DROP FUNCTION IF EXISTS seg.menu_guardar(integer, integer, varchar, text, varchar, varchar);
DROP FUNCTION IF EXISTS seg.auditoria_agregar(varchar, integer, varchar, varchar, varchar, varchar);

COMMIT;
