--
-- REQ-007 · Arreglo de la vista del menú (recomendación A del análisis de impacto).
--
-- La vista seg.menues_users_vw no filtraba `eliminado`, así que una opción dada de baja
-- seguía apareciendo en el menú de Tools. Se agrega `mm.eliminado = 0` a las tres ramas.
--
-- Cambio de núcleo: lo aprueba Rodolfo (análisis de impacto IMPACTO_MENU_TOOLS_REQ007.md).
--

create or replace view seg.menues_users_vw as
 SELECT mm.modulo,
    mm.opcion,
    mm."group",
    mm.role,
    mu.email
   FROM seg.memberships_menues mm,
    seg.memberships_users mu
  WHERE (((mm."group")::text = (mu."group")::text) AND ((mm.role)::text = (mu.role)::text) AND (mm.eliminado = 0))
UNION
 SELECT mm.modulo,
    mm.opcion,
    mm."group",
    'TODOS'::character varying AS role,
    mu.email
   FROM seg.memberships_menues mm,
    seg.memberships_users mu
  WHERE (((mm."group")::text = (mu."group")::text) AND ((mm.role IS NULL) OR ((mm.role)::text = ''::text)) AND (mm.eliminado = 0))
UNION
 SELECT mm.modulo,
    mm.opcion,
    'TODOS'::character varying AS "group",
    'TODOS'::character varying AS role,
    'TODOS'::character varying AS email
   FROM seg.memberships_menues mm,
    seg.memberships_users mu
  WHERE (((mm."group" IS NULL) OR ((mm."group")::text = ''::text)) AND ((mm.role IS NULL) OR ((mm.role)::text = ''::text)) AND (mm.eliminado = 0))
  ORDER BY 1, 2;
