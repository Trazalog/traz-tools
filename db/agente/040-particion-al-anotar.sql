-- =============================================================================
-- 040 - La memoria de una empresa nueva se crea sola al anotar (H-70, OK del PM 2026-12-08)
-- =============================================================================
-- Idempotente. Rollback: 040-particion-al-anotar.rollback.sql
--
-- Cada empresa guarda su memoria en su propia particion de agente.memoria
-- (003). Hasta aca la creaba alguien a mano con crear_particion_empresa(), y
-- una empresa nueva no podia guardar lo que aprenden Quirqui y Kuntur (ADR-017)
-- ni el "algo mas" de la entrevista inicial (ADR-018).
--
-- asegurar_particion_actual() la crea si falta, SOLO para la empresa del
-- contexto (agente.empr_id, el mismo que usa el RLS): el runtime no puede
-- crear la de otra. Corre con los permisos de su duenio porque agente_app no
-- crea tablas.
-- =============================================================================

\set ON_ERROR_STOP on

CREATE OR REPLACE FUNCTION agente.asegurar_particion_actual()
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = agente, public, pg_temp
AS $$
DECLARE
    v_empr_id integer := NULLIF(current_setting('agente.empr_id', true), '')::integer;
BEGIN
    IF v_empr_id IS NULL THEN
        RAISE EXCEPTION 'Sin empresa en el contexto (agente.empr_id)';
    END IF;
    RETURN agente.crear_particion_empresa(v_empr_id);
END
$$;

COMMENT ON FUNCTION agente.asegurar_particion_actual() IS
    'Crea la particion de memoria de la empresa del contexto si falta (H-70). Solo la de esa empresa.';

REVOKE ALL ON FUNCTION agente.asegurar_particion_actual() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION agente.asegurar_particion_actual() TO agente_app;
