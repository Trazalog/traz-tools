--
-- REQ-006 · Vuelta atrás de M-4.
--
-- Antes de M-4 la tabla seg.empresas_funcionalidades estaba vacía en DEV, así que la
-- vuelta atrás la deja vacía. Si ya se usaron las pantallas, hay que borrar solo lo de
-- la migración (no hay marca de origen en la tabla; se documenta en el PR).
--
delete from seg.empresas_funcionalidades;
