--
-- REQ-009 · M-8 · Comparación del menú de hoy contra el menú resuelto predeterminado.
--
-- Solo lectura. Para cada persona con membresía activa compara:
--   - lo que hoy ve en Tools (seg.menues_users_vw + la regla
--     "si ningún hijo está habilitado se muestran todos" de menu_helper.php), y
--   - las opciones con estado 'visible' del menú resuelto PREDETERMINADO (R3).
--
-- El resultado lista "falta_en_nuevo" (hoy se ve y el nuevo no lo muestra) y
-- "sobra_en_nuevo" (el nuevo lo muestra y hoy no se ve). Una diferencia es
-- aceptable solo con una explicación; con cero diferencias sin explicar se
-- puede autorizar encender menu_resuelto_en_tools en ese ambiente.
--
-- Se corre en una copia de DEMO, nunca en producción.
--

WITH usuarios AS (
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
)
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
 ORDER BY 1, 3, 4, 5;

-- Resumen por usuario (cero filas = sin diferencias).
-- NOTA: una diferencia por el comodín 'TODOS' de seg.menues_users_vw tiene que
-- explicarse antes de encender la variable (ver ADM-UC-135).
