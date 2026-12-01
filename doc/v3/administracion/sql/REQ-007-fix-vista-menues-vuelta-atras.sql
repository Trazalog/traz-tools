--
-- REQ-007 · Vuelta atrás del arreglo de la vista del menú.
-- Deja la vista como estaba (sin el filtro de `eliminado`).
--

create or replace view seg.menues_users_vw as
 SELECT mm.modulo,
    mm.opcion,
    mm."group",
    mm.role,
    mu.email
   FROM seg.memberships_menues mm,
    seg.memberships_users mu
  WHERE (((mm."group")::text = (mu."group")::text) AND ((mm.role)::text = (mu.role)::text))
UNION
 SELECT mm.modulo,
    mm.opcion,
    mm."group",
    'TODOS'::character varying AS role,
    mu.email
   FROM seg.memberships_menues mm,
    seg.memberships_users mu
  WHERE (((mm."group")::text = (mu."group")::text) AND ((mm.role IS NULL) OR ((mm.role)::text = ''::text)))
UNION
 SELECT mm.modulo,
    mm.opcion,
    'TODOS'::character varying AS "group",
    'TODOS'::character varying AS role,
    'TODOS'::character varying AS email
   FROM seg.memberships_menues mm,
    seg.memberships_users mu
  WHERE (((mm."group" IS NULL) OR ((mm."group")::text = ''::text)) AND ((mm.role IS NULL) OR ((mm.role)::text = ''::text)))
  ORDER BY 1, 2;
