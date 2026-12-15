-- =============================================================================
-- REQ-016 · Módulo Administración — Tarea 6
-- Verificación final del ambiente (M-8, CP-M1) — informe de SOLO LECTURA
-- =============================================================================
-- Qué hace:
--   Arma el informe de ADM-UC-272 para un ambiente, en una sola salida:
--     1. Menú v2 = menú v3 por usuario (CP-M1), con sus diferencias justificadas.
--     2. Plan: toda empresa tiene `plan_id`.
--     3. Membresías: toda (correo, "group") tiene estado y lista de los grupos
--        que no resuelven empresa (M-5).
--     4. Funcionalidades: toda empresa activa tiene al menos una activa (M-4).
--     5. Superusuario: hay al menos uno (M-6).
--     6. Variables: están las de RF-102 más las de REQ-008 y REQ-009 (M-7).
--     7. Herramientas del agente: cada una está en el catálogo como `tool_mcp`
--        (M-2).
--   Termina con **"Ambiente listo"** o **"Ambiente no listo"** y la lista de lo
--   que falta.
--
-- Qué NO hace:
--   - No cambia ningún dato: corre en una transacción `READ ONLY` y no hace
--     INSERT/UPDATE/DELETE, ni crea tablas, vistas ni funciones.
--   - No enciende `menu_resuelto_en_tools`: solo deja el informe que habilita a
--     Rodolfo a decidirlo (REQ-009).
--   - No es la vuelta atrás de nada: es una foto del ambiente.
--
-- Dónde se ejecuta: terminal con `psql` contra la base del ambiente, como el
--   resto del orden de REQ-016. Es el paso 22 del orden único (Tarea 5).
--     psql -h <host> -p <puerto> -U <usuario> -d <base> -v ON_ERROR_STOP=1 \
--       -f REQ-016-verificacion.sql > REQ-016-verificacion-<ambiente>-<fecha>.txt
--   El informe se guarda FUERA del repositorio: puede tener correos y nombres
--   de empresas. No se commitea.
--
-- Requisitos: el orden completo de REQ-016 ya corrido (REQ-004 a REQ-015) y,
--   en particular, la vista `seg.menues_users_vw` arreglada por
--   `REQ-007-fix-vista-menues.sql` y la función `seg.menu_resuelto` de
--   `REQ-009-menus.sql`. Si falta algo, el error de PostgreSQL dice qué.
--
-- La comparación de menú es una COPIA LITERAL de
--   `REQ-009-M8-comparacion.sql` (mismas CTE `usuarios`, `vista`, `raices`,
--   `hoy` y `nuevo`, y misma consulta final). El archivo de REQ-009 no se
--   modifica: se copia para que el informe sea autocontenido y se pueda guardar
--   como un solo archivo de texto. Si REQ-009 cambia, hay que actualizar esta
--   copia (decisión menor anotada en REQ-016-T6-VERIFICACION.md).
--
-- Regla de diferencias de menú (ADM-UC-272, CP-M1): solo son justificadas:
--   * la regla "todos los hijos" (la vista vieja muestra un hijo porque ningún
--     hermano estaba habilitado y el menú nuevo no lo muestra);
--   * una opción despublicada (la vista vieja todavía la devuelve);
--   * una membresía sin empresa (no entra a la comparación por usuario).
--   Cualquier otra diferencia es "sin_justificar" y deja el ambiente NO listo.
--
-- Decisiones menores de la tarea (para revisión de Pablo):
--   * El informe es UNA sola consulta con una CTE grande y varias ramas
--     `UNION ALL`, para no usar tablas temporales ni escribir nada. La salida
--     tiene columnas ordenadas: sección, estado, referencia y detalle.
--   * "Empresa activa" para funcionalidades = `eliminado = false` y
--     `estado = 'activa'` (si `estado` viniera nulo, se toma 'activa'). Las
--     empresas dadas de baja no se exigen.
--   * "Toda empresa tiene plan" incluye las dadas de baja: M-3 las migra
--     también (supuesto de ADM-UC-270).
--   * `precio_plan_<codigo>` es la única clave de RF-102 con forma variable. Se
--     exige para todos los planes activos que no son el plan base ni "Completo":
--     esos dos no se venden y la Tarea 2 decidió no crearles variable de precio.
--     La columna `seg.planes.precio` no se usa (REQ-005): el precio vive en la
--     variable.
--   * La lista de herramientas del agente son las 25 de
--     `doc/api/trazalog-operaciones.yaml` (las mismas de M-2). Si el agente
--     suma una tool, hay que agregarla acá; el script no la adivina.
--   * Las opciones despublicadas que la vista vieja todavía devuelve se listan
--     aparte, como justificadas. La comparación de REQ-009 filtra las
--     publicadas, así que sin este chequeo esas diferencias quedarían
--     invisibles.
-- =============================================================================

BEGIN;

SET TRANSACTION READ ONLY;

WITH
-- ===========================================================================
-- 1. MENÚ v2 = MENÚ v3 (CP-M1)
--    Copia literal de REQ-009-M8-comparacion.sql. No se toca ese archivo.
-- ===========================================================================
usuarios AS (
    SELECT lower(mu.email) AS email, e.empr_id, e.nombre AS empresa
      FROM seg.memberships_users mu
      JOIN core.empresas e
        ON e.nombre = mu."group" AND e.eliminado = false
      LEFT JOIN seg.membresias_estado me
        ON me.email = mu.email AND me."group" = mu."group"
     WHERE coalesce(me.estado, 'activo') = 'activo'
     GROUP BY lower(mu.email), e.empr_id, e.nombre
),
vista AS (
    SELECT DISTINCT lower(v.email) AS email, v."group" AS grupo, v.modulo, v.opcion
      FROM seg.menues_users_vw v
),
raices AS (
    SELECT m.modulo, m.opcion, m.texto, m.url, m.orden
      FROM seg.menues m
     WHERE m.eliminado = 0
       AND m.publicacion = 'publicada'
       AND (m.opcion_padre IS NULL OR m.opcion_padre = '')
),
hoy AS (
    -- Opción raíz que es una pantalla (nivel 1 con url): se ve si está habilitada.
    SELECT u.email, u.empr_id, r.modulo, r.opcion
      FROM usuarios u
      JOIN raices r ON true
     WHERE coalesce(r.url, '') <> ''
       AND EXISTS (
            SELECT 1 FROM vista v
             WHERE v.email = u.email AND v.modulo = r.modulo AND v.opcion = r.opcion
               AND (v.grupo = u.empresa OR v.grupo = 'TODOS'))
    UNION ALL
    -- Hijas: se ve la habilitada; si ninguna hija está habilitada, se ven todas.
    SELECT u.email, u.empr_id, m.modulo, m.opcion
      FROM usuarios u
      JOIN raices r ON true
      JOIN seg.menues m
        ON m.modulo = r.modulo AND m.opcion_padre = r.opcion AND m.eliminado = 0
       AND m.publicacion = 'publicada'
     WHERE EXISTS (
            SELECT 1 FROM vista v
             WHERE v.email = u.email AND v.modulo = r.modulo AND v.opcion = r.opcion
               AND (v.grupo = u.empresa OR v.grupo = 'TODOS'))
       AND (
            EXISTS (
                SELECT 1 FROM vista vh
                 WHERE vh.email = u.email AND vh.modulo = m.modulo AND vh.opcion = m.opcion
                   AND (vh.grupo = u.empresa OR vh.grupo = 'TODOS'))
            OR NOT EXISTS (
                SELECT 1 FROM vista vh
                  JOIN seg.menues mh ON mh.modulo = vh.modulo AND mh.opcion = vh.opcion
                 WHERE vh.email = u.email AND mh.modulo = r.modulo
                   AND mh.opcion_padre = r.opcion
                   AND (vh.grupo = u.empresa OR vh.grupo = 'TODOS'))
       )
),
nuevo AS (
    SELECT u.email, u.empr_id, r.modulo, r.opcion
      FROM usuarios u
      CROSS JOIN LATERAL seg.menu_resuelto(u.email, u.empr_id, NULL, false, true) r
     WHERE r.estado = 'visible'
),
m8 AS (
    SELECT coalesce(h.email, n.email) AS email,
           coalesce(h.empr_id, n.empr_id) AS empr_id,
           CASE WHEN n.email IS NULL THEN 'falta_en_nuevo' ELSE 'sobra_en_nuevo' END AS diferencia,
           coalesce(h.modulo, n.modulo) AS modulo,
           coalesce(h.opcion, n.opcion) AS opcion,
           coalesce(ef.activa, false) AS activa_empresa,
           CASE
               WHEN n.email IS NULL AND ef.activa = false THEN 'apagada_en_empresa'
               WHEN n.email IS NULL AND ef.empr_id IS NULL THEN 'sin_fila_m4'
               WHEN n.email IS NULL AND EXISTS (
                    SELECT 1 FROM seg.menu_resuelto(h.email, h.empr_id, NULL, false, true) r
                     WHERE r.modulo = h.modulo AND r.opcion = h.opcion AND r.estado = 'otro_plan')
                   THEN 'otro_plan'
               WHEN n.email IS NULL AND EXISTS (
                    SELECT 1 FROM seg.menues_users_vw v
                     WHERE v.email = h.email AND v.modulo = h.modulo AND v.opcion = h.opcion
                       AND (v."group" IS NULL OR v."group" = '' OR v."group" = 'TODOS'
                            OR v.role IS NULL OR v.role = '' OR v.role = 'TODOS'
                            OR v.email = 'TODOS'))
                   THEN 'comodin_todos'
               WHEN n.email IS NULL THEN 'revisar_acceso_r2'
               ELSE 'revisar_comodin_todos'
           END AS explicacion
      FROM hoy h
      FULL OUTER JOIN nuevo n
        ON n.email = h.email AND n.empr_id = h.empr_id
       AND n.modulo = h.modulo AND n.opcion = h.opcion
      LEFT JOIN seg.empresas_funcionalidades ef
        ON ef.empr_id = coalesce(h.empr_id, n.empr_id)
       AND ef.modulo = coalesce(h.modulo, n.modulo)
       AND ef.opcion = coalesce(h.opcion, n.opcion)
     WHERE h.email IS NULL OR n.email IS NULL
),
-- El motivo CP-M1 de cada diferencia. Se puede justificar sola la regla "todos
-- los hijos": el hijo está en el menú de hoy porque ningún hermano estaba
-- habilitado (no aparece en la vista vieja) y el menú nuevo no lo muestra.
menu_motivo AS (
    SELECT m.*,
           CASE
               WHEN m.diferencia = 'falta_en_nuevo'
                AND EXISTS (
                    SELECT 1 FROM seg.menues mm
                     WHERE mm.modulo = m.modulo AND mm.opcion = m.opcion
                       AND mm.opcion_padre IS NOT NULL AND mm.opcion_padre <> '')
                AND NOT EXISTS (
                    SELECT 1 FROM vista v
                     WHERE v.email = m.email
                       AND v.modulo = m.modulo AND v.opcion = m.opcion
                       AND (v.grupo = (SELECT e.nombre FROM core.empresas e WHERE e.empr_id = m.empr_id)
                            OR v.grupo = 'TODOS'))
                   THEN 'regla_todos_los_hijos'
               ELSE 'sin_justificar'
           END AS motivo
      FROM m8 m
),
-- Opciones que la vista vieja todavía devuelve y en el catálogo ya no están
-- publicadas (o están dadas de baja). La comparación de REQ-009 no las lista
-- porque filtra publicadas; acá se justifican con su motivo.
menu_despublicadas AS (
    SELECT DISTINCT lower(mu.email) AS email, e.empr_id, v.modulo, v.opcion
      FROM seg.menues_users_vw v
      JOIN seg.memberships_users mu
        ON lower(mu.email) = lower(v.email)
      JOIN core.empresas e
        ON e.nombre = mu."group" AND e.eliminado = false
      LEFT JOIN seg.membresias_estado me
        ON me.email = mu.email AND me."group" = mu."group"
      JOIN seg.menues m
        ON m.modulo = v.modulo AND m.opcion = v.opcion
     WHERE coalesce(me.estado, 'activo') = 'activo'
       AND (v."group" = e.nombre OR v."group" = 'TODOS' OR v."group" IS NULL OR v."group" = '')
       AND (m.publicacion <> 'publicada' OR m.eliminado <> 0)
       -- Solo si el menú VIEJO la mostraba: la raíz está visible y, si es una
       -- hija, estaba habilitada o se mostraba por la regla "todos los hijos".
       AND (
           m.opcion_padre IS NULL OR m.opcion_padre = ''
           OR EXISTS (
               SELECT 1 FROM vista vh
                WHERE vh.email = lower(mu.email)
                  AND vh.modulo = m.modulo AND vh.opcion = m.opcion
                  AND (vh.grupo = e.nombre OR vh.grupo = 'TODOS'))
           OR NOT EXISTS (
               SELECT 1
                 FROM vista vh
                 JOIN seg.menues mh
                   ON mh.modulo = vh.modulo AND mh.opcion = vh.opcion
                WHERE vh.email = lower(mu.email)
                  AND mh.modulo = m.modulo
                  AND mh.opcion_padre = m.opcion_padre
                  AND (vh.grupo = e.nombre OR vh.grupo = 'TODOS'))
       )
       -- La opción tiene que ser visible en el menú VIEJO: la raíz (ella misma
       -- si es de nivel 1, o su padre si es hija) publicada y habilitada.
       AND EXISTS (
           SELECT 1
             FROM seg.menues r
             JOIN vista vr
               ON vr.email = lower(mu.email)
              AND vr.modulo = r.modulo AND vr.opcion = r.opcion
            WHERE r.modulo = m.modulo
              AND r.opcion = CASE WHEN m.opcion_padre IS NULL OR m.opcion_padre = ''
                                  THEN m.opcion ELSE m.opcion_padre END
              AND (vr.grupo = e.nombre OR vr.grupo = 'TODOS'))
),
-- Membresías cuyo "group" no resuelve ninguna empresa: no entran a la
-- comparación por usuario y son una diferencia justificada de CP-M1.
membresias_sin_empresa AS (
    SELECT DISTINCT mu.email, mu."group" AS grupo
      FROM seg.memberships_users mu
     WHERE NOT EXISTS (
           SELECT 1 FROM core.empresas e
            WHERE e.nombre = mu."group" AND e.eliminado = false)
),
-- ===========================================================================
-- 2. PLAN
-- ===========================================================================
plan_falta AS (
    SELECT e.empr_id, e.nombre
      FROM core.empresas e
     WHERE e.plan_id IS NULL
),
-- ===========================================================================
-- 3. MEMBRESÍAS
-- ===========================================================================
membresias_sin_estado AS (
    SELECT DISTINCT mu.email, mu."group" AS grupo
      FROM seg.memberships_users mu
     WHERE NOT EXISTS (
           SELECT 1 FROM seg.membresias_estado me
            WHERE me.email = mu.email AND me."group" = mu."group")
),
-- ===========================================================================
-- 4. FUNCIONALIDADES
-- ===========================================================================
funcionalidades_falta AS (
    SELECT e.empr_id, e.nombre
      FROM core.empresas e
     WHERE e.eliminado = false
       AND coalesce(e.estado, 'activa') = 'activa'
       AND NOT EXISTS (
           SELECT 1 FROM seg.empresas_funcionalidades ef
            WHERE ef.empr_id = e.empr_id AND ef.activa = true)
),
-- ===========================================================================
-- 5. SUPERUSUARIO
-- ===========================================================================
superusuarios AS (
    SELECT count(*) AS total
      FROM seg.users
     WHERE superusuario = true
),
-- ===========================================================================
-- 6. VARIABLES (RF-102 + REQ-008 + REQ-009)
-- ===========================================================================
variables_esperadas AS (
    SELECT * FROM (VALUES
        ('texto_suspension_empresa'),
        ('texto_suspension_miembro'),
        ('contacto_soporte'),
        ('validez_invitacion_dias'),
        ('validez_recuperacion_horas'),
        ('aviso_cuota_porcentaje'),
        ('zona_horaria_cuotas'),
        ('remitente_correo'),
        ('monedas_permitidas'),
        ('aviso_vencimiento_dias'),
        ('notificacion_infra_url'),
        ('notificacion_infra_email'),
        ('menu_resuelto_en_tools')
    ) AS v(clave)
),
variables_falta AS (
    SELECT v.clave
      FROM variables_esperadas v
     WHERE NOT EXISTS (
           SELECT 1 FROM core.tablas t
            WHERE t.tabla = v.clave
              AND t.empr_id IS NULL
              AND coalesce(t.eliminado, false) = false)
),
-- `precio_plan_<codigo>`: para todos los planes activos que no sean el plan base
-- ni "Completo" (esos dos no se venden y no llevan precio). La columna
-- `seg.planes.precio` no se usa: el precio vive en esta variable de RF-102.
precios_falta AS (
    SELECT p.codigo, 'precio_plan_' || p.codigo AS clave
      FROM seg.planes p
     WHERE p.activo = true
       AND coalesce(p.base, false) = false
       AND p.codigo <> 'completo'
       AND NOT EXISTS (
           SELECT 1 FROM core.tablas t
            WHERE t.tabla = 'precio_plan_' || p.codigo
              AND t.empr_id IS NULL
              AND coalesce(t.eliminado, false) = false)
),
-- ===========================================================================
-- 7. HERRAMIENTAS DEL AGENTE (M-2)
--    Lista de las 25 tools del contrato doc/api/trazalog-operaciones.yaml.
--    Si el agente suma una tool, hay que agregarla en este VALUES.
-- ===========================================================================
herramientas_esperadas AS (
    SELECT * FROM (VALUES
        ('man_get_equipos'),
        ('man_get_equipo'),
        ('man_get_ots'),
        ('man_get_ot'),
        ('man_create_ot'),
        ('man_get_lecturas'),
        ('man_get_preventivos'),
        ('man_get_kpi_disponibilidad'),
        ('man_get_kpi_mttr'),
        ('man_get_kpi_mttf'),
        ('man_get_kpi_fallas'),
        ('core_get_empresa_actual'),
        ('pan_get_herramientas'),
        ('pan_get_herramienta'),
        ('pan_get_movimientos'),
        ('pan_get_certificaciones'),
        ('alm_get_stock'),
        ('alm_get_depositos'),
        ('alm_get_vencimientos'),
        ('alm_get_movimientos'),
        ('alm_get_entregas'),
        ('alm_get_movimientos_internos'),
        ('alm_get_pedidos_materiales'),
        ('alm_get_pedido_material'),
        ('alm_crear_pedido_materiales')
    ) AS v(opcion)
),
herramientas_falta AS (
    SELECT v.opcion
      FROM herramientas_esperadas v
     WHERE NOT EXISTS (
           SELECT 1 FROM seg.menues m
            WHERE m.modulo = 'MCP'
              AND m.opcion = v.opcion
              AND m.tipo = 'tool_mcp'
              AND m.eliminado = 0
              AND m.publicacion = 'publicada')
),
-- ===========================================================================
-- 8. RESUMEN
-- ===========================================================================
resumen AS (
    SELECT
        (SELECT count(*) FROM menu_motivo WHERE motivo = 'sin_justificar') AS menu_sin,
        (SELECT count(*) FROM menu_motivo) AS menu_total,
        (SELECT count(*) FROM menu_motivo WHERE motivo = 'regla_todos_los_hijos') AS menu_hijos,
        (SELECT count(*) FROM menu_despublicadas) AS menu_despublicadas,
        (SELECT count(*) FROM membresias_sin_empresa) AS membresias_sin_empresa,
        (SELECT count(*) FROM plan_falta) AS plan_falta,
        (SELECT count(*) FROM membresias_sin_estado) AS membresias_sin_estado,
        (SELECT count(*) FROM funcionalidades_falta) AS funcionalidades_falta,
        (SELECT total FROM superusuarios) AS superusuarios,
        (SELECT count(*) FROM variables_falta) AS variables_falta,
        (SELECT count(*) FROM precios_falta) AS precios_falta,
        (SELECT count(*) FROM herramientas_falta) AS herramientas_falta
),
fallas AS (
    SELECT menu_sin
         + plan_falta
         + membresias_sin_estado
         + funcionalidades_falta
         + CASE WHEN superusuarios = 0 THEN 1 ELSE 0 END
         + variables_falta
         + precios_falta
         + herramientas_falta AS total
      FROM resumen
),
resultado AS (
    -- Encabezado
    SELECT 0 AS orden,
           'INFORME'::text AS seccion,
           'info'::text AS estado,
           ''::text AS referencia,
           ('REQ-016 · Verificación final del ambiente (ADM-UC-272) · solo lectura · '
            || to_char(now(), 'YYYY-MM-DD HH24:MI:SS'))::text AS detalle

    UNION ALL
    -- Resumen por verificación (primero, para leer rápido)
    SELECT 5, 'MENU',
           CASE WHEN menu_sin = 0 THEN 'ok' ELSE 'falta' END,
           '',
           'Diferencias sin justificar: ' || menu_sin || ' de ' || menu_total
           || '; justificadas por la regla "todos los hijos": ' || menu_hijos
           || '; opciones despublicadas: ' || menu_despublicadas
           || '; membresías sin empresa: ' || membresias_sin_empresa
      FROM resumen
    UNION ALL
    SELECT 6, 'PLAN',
           CASE WHEN plan_falta = 0 THEN 'ok' ELSE 'falta' END,
           '',
           'Empresas sin plan: ' || plan_falta
      FROM resumen
    UNION ALL
    SELECT 7, 'MEMBRESIAS',
           CASE WHEN membresias_sin_estado = 0 THEN 'ok' ELSE 'falta' END,
           '',
           'Membresías sin estado: ' || membresias_sin_estado
           || '; grupos sin empresa: ' || membresias_sin_empresa
      FROM resumen
    UNION ALL
    SELECT 8, 'FUNCIONALIDADES',
           CASE WHEN funcionalidades_falta = 0 THEN 'ok' ELSE 'falta' END,
           '',
           'Empresas activas sin funcionalidad activa: ' || funcionalidades_falta
      FROM resumen
    UNION ALL
    SELECT 9, 'SUPERUSUARIO',
           CASE WHEN superusuarios > 0 THEN 'ok' ELSE 'falta' END,
           '',
           'Superusuarios: ' || superusuarios
      FROM resumen
    UNION ALL
    SELECT 10, 'VARIABLES',
           CASE WHEN variables_falta + precios_falta = 0 THEN 'ok' ELSE 'falta' END,
           '',
           'Variables fijas faltantes: ' || variables_falta
           || '; precios de plan faltantes: ' || precios_falta
      FROM resumen
    UNION ALL
    SELECT 11, 'HERRAMIENTAS',
           CASE WHEN herramientas_falta = 0 THEN 'ok' ELSE 'falta' END,
           '',
           'Herramientas del agente faltantes: ' || herramientas_falta
      FROM resumen

    UNION ALL
    -- Detalle del menú: cada diferencia con su motivo CP-M1
    SELECT 20, 'MENU',
           CASE WHEN m.motivo = 'sin_justificar' THEN 'sin_justificar' ELSE 'justificada' END,
           m.email || ' / empresa ' || m.empr_id,
           m.diferencia || ' ' || m.modulo || '.' || m.opcion
           || ' — motivo: ' || m.motivo
           || ' — comparación REQ-009: ' || m.explicacion
      FROM menu_motivo m
    UNION ALL
    SELECT 21, 'MENU', 'justificada',
           d.email || ' / empresa ' || d.empr_id,
           'falta_en_nuevo ' || d.modulo || '.' || d.opcion
           || ' — motivo: opcion_despublicada'
      FROM menu_despublicadas d
    UNION ALL
    -- Membresías sin empresa: diferencia justificada de CP-M1
    SELECT 22, 'MEMBRESIAS', 'justificada',
           g.email,
           'membresía sin empresa: grupo ' || coalesce(g.grupo, '(nulo)')
           || ' — motivo: membresia_sin_empresa'
      FROM membresias_sin_empresa g
    UNION ALL
    -- Detalle de lo que falta
    SELECT 30, 'PLAN', 'falta', 'empresa ' || p.empr_id, p.nombre
      FROM plan_falta p
    UNION ALL
    SELECT 31, 'MEMBRESIAS', 'falta', m.email,
           'sin estado para el grupo ' || coalesce(m.grupo, '(nulo)')
      FROM membresias_sin_estado m
    UNION ALL
    SELECT 32, 'FUNCIONALIDADES', 'falta', 'empresa ' || f.empr_id, f.nombre
      FROM funcionalidades_falta f
    UNION ALL
    SELECT 33, 'VARIABLES', 'falta', v.clave,
           'falta en core.tablas sin empresa'
      FROM variables_falta v
    UNION ALL
    SELECT 34, 'VARIABLES', 'falta', p.clave,
           'falta para el plan ' || p.codigo
      FROM precios_falta p
    UNION ALL
    SELECT 35, 'HERRAMIENTAS', 'falta', h.opcion,
           'no está en seg.menues como tool_mcp publicada'
      FROM herramientas_falta h

    UNION ALL
    -- Resultado final: última fila del informe
    SELECT 999, 'RESULTADO',
           CASE WHEN f.total = 0 THEN 'Ambiente listo' ELSE 'Ambiente no listo' END,
           '',
           CASE
               WHEN f.total = 0 THEN 'Ambiente listo'
               ELSE 'Ambiente no listo: ' || concat_ws(', ',
                   CASE WHEN r.menu_sin > 0
                        THEN 'menú (' || r.menu_sin || ' sin justificar)' END,
                   CASE WHEN r.plan_falta > 0
                        THEN 'plan (' || r.plan_falta || ')' END,
                   CASE WHEN r.membresias_sin_estado > 0
                        THEN 'membresías (' || r.membresias_sin_estado || ')' END,
                   CASE WHEN r.funcionalidades_falta > 0
                        THEN 'funcionalidades (' || r.funcionalidades_falta || ')' END,
                   CASE WHEN r.superusuarios = 0
                        THEN 'superusuario (0)' END,
                   CASE WHEN r.variables_falta + r.precios_falta > 0
                        THEN 'variables (' || (r.variables_falta + r.precios_falta) || ')' END,
                   CASE WHEN r.herramientas_falta > 0
                        THEN 'herramientas (' || r.herramientas_falta || ')' END)
           END
      FROM resumen r
      CROSS JOIN fallas f
)
SELECT seccion, estado, referencia, detalle
  FROM resultado
 ORDER BY orden, seccion, referencia, detalle;

COMMIT;
