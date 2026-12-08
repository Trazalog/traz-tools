--
-- REQ-009 · Corrección para WSO2 EI 6.5 / DSS: parámetros jsonb
--
-- Qué hace:
--   EI 6.5 lanza NullPointerException al bindear un parámetro que se usa en un
--   `cast(:param as jsonb)`. Se agregan dos envoltorios que reciben texto y
--   castean dentro de la base:
--     · seg.menu_guardar(..., p_items text, ...)
--     · seg.auditoria_agregar(..., p_detalle text)
--
-- No cambia datos ni funciones existentes: agrega una sobrecarga y una función.
-- Vuelta atrás: REQ-009-fix-jsonb-dss-vuelta-atras.sql
--

BEGIN;

CREATE OR REPLACE FUNCTION seg.menu_guardar(
    p_menu_id integer,
    p_empr_id integer,
    p_nombre varchar,
    p_descripcion text,
    p_items text,
    p_quien varchar
) RETURNS text
LANGUAGE sql
AS $$
    SELECT seg.menu_guardar($1, $2, $3, $4, $5::jsonb, $6);
$$;

CREATE OR REPLACE FUNCTION seg.auditoria_agregar(
    p_quien varchar,
    p_empr_id integer,
    p_accion varchar,
    p_entidad varchar,
    p_identificador varchar,
    p_detalle text
) RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, p_accion, p_entidad, p_identificador,
            CASE WHEN p_detalle IS NULL OR btrim(p_detalle) = '' THEN NULL
                 ELSE p_detalle::jsonb END);
    RETURN 'ok';
END;
$$;

CREATE OR REPLACE FUNCTION seg.menu_guardar(
    p_menu_id integer,
    p_empr_id integer,
    p_nombre varchar,
    p_descripcion text,
    p_items varchar,
    p_quien varchar
) RETURNS text
LANGUAGE sql
AS $$
    SELECT seg.menu_guardar($1, $2, $3, $4, $5::jsonb, $6);
$$;

CREATE OR REPLACE FUNCTION seg.auditoria_agregar(
    p_quien varchar,
    p_empr_id integer,
    p_accion varchar,
    p_entidad varchar,
    p_identificador varchar,
    p_detalle varchar
) RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
    VALUES (p_quien, p_empr_id, p_accion, p_entidad, p_identificador,
            CASE WHEN p_detalle IS NULL OR btrim(p_detalle) = '' THEN NULL
                 ELSE p_detalle::jsonb END);
    RETURN 'ok';
END;
$$;

COMMIT;
