-- =============================================================================
-- REQ-009 · Índices de seg.memberships_menues para el menú resuelto
-- =============================================================================
-- Qué hace:
--   Crea dos índices nuevos en `seg.memberships_menues`, la tabla donde se
--   guardan las asignaciones de opciones a grupos/roles. La tabla no tenía
--   ningún índice, y `seg.menu_resuelto()` la consulta muchas veces por cada
--   opción y cada usuario. En la copia local de TEST una llamada a
--   `menu_resuelto()` tardaba 1,57 s sin índices y 37 ms con ellos (~42 veces
--   más rápido); la comparación M-8 y el informe de verificación de REQ-016
--   pasan de más de 40 minutos a segundos.
--
-- Qué NO hace:
--   - No cambia filas ni columnas de ninguna tabla.
--   - No modifica funciones, vistas ni permisos.
--   - No crea tablas: `seg.memberships_menues` ya existe en los ambientes v2.
--
-- Idempotente: `CREATE INDEX IF NOT EXISTS` no hace nada si el índice ya existe.
--
-- Cambio de base: ADITIVO (índices nuevos). Lo decide el equipo (regla de
--   Rodolfo del 2026-11-10); no cambia datos existentes.
--
-- Dónde se ejecuta: terminal con `psql` contra la base del ambiente, antes de
--   correr la comparación M-8 y el informe de REQ-016 (pasos 21 y 22 del orden).
--     psql -h <host> -p <puerto> -U <usuario> -d <base> -v ON_ERROR_STOP=1 \
--       -f doc/v3/administracion/sql/REQ-009-indice-memberships-menues.sql
--
-- Vuelta atrás: `REQ-009-indice-memberships-menues-vuelta-atras.sql`.
-- =============================================================================

BEGIN;

-- Búsqueda por opción (la usan los EXISTS de seg.menu_resuelto()):
--   modulo + opcion + "group" + eliminado = 0 + role.
CREATE INDEX IF NOT EXISTS memberships_menues_busqueda_idx
  ON seg.memberships_menues (modulo, opcion, "group", eliminado, role);

-- Búsqueda por grupo/rol (la usan los EXISTS del padre y de los hijos):
--   modulo + "group" + eliminado = 0 + role.
CREATE INDEX IF NOT EXISTS memberships_menues_rol_idx
  ON seg.memberships_menues (modulo, "group", eliminado, role);

COMMIT;

-- Actualiza las estadísticas para que el planificador use los índices ya mismo.
ANALYZE seg.memberships_menues;
