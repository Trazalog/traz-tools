-- =============================================================================
-- 041 - Lo que sale de los casos de uso y las ayudas no se edita (H-89, PM 2026-12-16)
-- =============================================================================
-- Idempotente. Rollback: 041-conocimiento-del-sistema.rollback.sql
--
-- Los casos de uso (doctest/catalogo/*.yaml) y las ayudas (ayuda/*.html) tienen
-- una sola fuente: sus archivos. El motor ya rechaza editarlos desde la consola;
-- este candado lo asegura en la base, para cualquier usuario y cualquier camino.
--
-- Solo frena UPDATE. Cuando cambia el archivo, agente/sincronizar.py borra lo
-- viejo e inserta lo nuevo: ese camino sigue abierto.
-- =============================================================================

\set ON_ERROR_STOP on

CREATE OR REPLACE FUNCTION agente.tg_conocimiento_del_sistema()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = agente, public, pg_temp
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM agente.fuente
                WHERE fuente_id IN (OLD.fuente_id, NEW.fuente_id) AND tipo IN ('caso_uso', 'ayuda')) THEN
        RAISE EXCEPTION 'El conocimiento de los casos de uso y las ayudas no se edita: se cambia el archivo y se actualiza solo'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END
$$;

COMMENT ON FUNCTION agente.tg_conocimiento_del_sistema() IS
    'Frena editar fragmentos de casos de uso y ayudas: su unica fuente es el archivo (H-89).';

DROP TRIGGER IF EXISTS chunk_del_sistema_no_se_edita ON agente.chunk;
CREATE TRIGGER chunk_del_sistema_no_se_edita
    BEFORE UPDATE ON agente.chunk
    FOR EACH ROW EXECUTE FUNCTION agente.tg_conocimiento_del_sistema();
