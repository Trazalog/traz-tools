--
-- REQ-009 · Vuelta atrás del complemento M-4.
--
-- Borra solo las filas que cargó REQ-009-M4-hijas.sql (origen = 'M4-REQ009').
-- No toca lo que ya había cargado REQ-006 ni seg.memberships_menues.
--

BEGIN;

DELETE FROM seg.empresas_funcionalidades WHERE origen = 'M4-REQ009';

COMMIT;
