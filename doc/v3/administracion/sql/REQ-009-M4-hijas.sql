--
-- REQ-009 · M-4 (complemento) · Funcionalidades activas de las empresas existentes.
--
-- REQ-006 ya cargó las opciones que los roles tenían asignadas en
-- seg.memberships_menues. Este complemento cierra lo que faltaba:
--   1. las opciones raíz asignadas que no tenían fila;
--   2. las hijas publicadas de toda opción raíz activa, para que el menú
--      predeterminado nuevo no pierda opciones que hoy Tools muestra por la
--      regla "si ningún hijo está habilitado se muestran todos".
--
-- Solo INSERTA en seg.empresas_funcionalidades y marca lo cargado con
-- origen = 'M4-REQ009' para que la vuelta atrás borre solo eso.
-- No toca seg.memberships_menues, seg.menues ni ninguna otra tabla.
-- Es idempotente: se puede correr dos veces.
--

BEGIN;

-- 1. Opciones raíz asignadas a roles de la empresa que no estaban activas.
WITH asignadas AS (
    SELECT DISTINCT e.empr_id, mm.modulo, mm.opcion,
           coalesce(m.orden, 999999) AS orden_catalogo
      FROM core.empresas e
      JOIN seg.memberships_users mu
        ON mu."group" = e.nombre
      JOIN seg.memberships_menues mm
        ON mm."group" = e.nombre AND mm.role = mu.role AND mm.eliminado = 0
      LEFT JOIN seg.menues m
        ON m.modulo = mm.modulo AND m.opcion = mm.opcion
     WHERE e.eliminado = false
       AND NOT EXISTS (
            SELECT 1 FROM seg.empresas_funcionalidades ef
             WHERE ef.empr_id = e.empr_id
               AND ef.modulo = mm.modulo AND ef.opcion = mm.opcion)
),
base AS (
    SELECT empr_id, coalesce(max(orden), 0) AS max_orden
      FROM seg.empresas_funcionalidades
     GROUP BY empr_id
)
INSERT INTO seg.empresas_funcionalidades (empr_id, modulo, opcion, activa, orden, origen)
SELECT a.empr_id, a.modulo, a.opcion, true,
       coalesce(b.max_orden, 0) + row_number() OVER (
           PARTITION BY a.empr_id ORDER BY a.orden_catalogo, a.modulo, a.opcion),
       'M4-REQ009'
  FROM asignadas a
  LEFT JOIN base b ON b.empr_id = a.empr_id
ON CONFLICT (empr_id, modulo, opcion) DO NOTHING;

-- 2. Hijas publicadas de toda opción raíz activa.
WITH base AS (
    SELECT empr_id, coalesce(max(orden), 0) AS max_orden
      FROM seg.empresas_funcionalidades
     GROUP BY empr_id
),
hijas AS (
    SELECT DISTINCT e.empr_id, m.modulo, m.opcion,
           root.orden AS orden_raiz, m.orden AS orden_hija
      FROM core.empresas e
      JOIN seg.empresas_funcionalidades ef
        ON ef.empr_id = e.empr_id AND ef.activa = true
      JOIN seg.menues root
        ON root.modulo = ef.modulo AND root.opcion = ef.opcion
       AND root.eliminado = 0 AND root.publicacion = 'publicada'
       AND (root.opcion_padre IS NULL OR root.opcion_padre = '')
      JOIN seg.menues m
        ON m.modulo = root.modulo AND m.opcion_padre = root.opcion
       AND m.eliminado = 0 AND m.publicacion = 'publicada'
     WHERE e.eliminado = false
       AND NOT EXISTS (
            SELECT 1 FROM seg.empresas_funcionalidades ef2
             WHERE ef2.empr_id = e.empr_id
               AND ef2.modulo = m.modulo AND ef2.opcion = m.opcion)
)
INSERT INTO seg.empresas_funcionalidades (empr_id, modulo, opcion, activa, orden, origen)
SELECT h.empr_id, h.modulo, h.opcion, true,
       coalesce(b.max_orden, 0) + row_number() OVER (
           PARTITION BY h.empr_id ORDER BY h.orden_raiz, h.orden_hija, h.modulo, h.opcion),
       'M4-REQ009'
  FROM hijas h
  LEFT JOIN base b ON b.empr_id = h.empr_id
ON CONFLICT (empr_id, modulo, opcion) DO NOTHING;

COMMIT;

-- Listado para Rodolfo: "group" de seg.memberships_menues sin empresa.
SELECT DISTINCT mm."group" AS grupo_sin_empresa
  FROM seg.memberships_menues mm
  LEFT JOIN core.empresas e ON e.nombre = mm."group" AND e.eliminado = false
 WHERE e.empr_id IS NULL
 ORDER BY 1;
