-- REQ-012 · Módulo Administración — Visibilidad de funcionalidades de otro plan
-- Tarea 2 del plan: script de base ADITIVO.
--
-- Qué hace: agrega SOLO el índice único que garantiza "un interés por persona,
-- empresa y funcionalidad" (ADM-UC-191, CP-93 y el doble toque simultáneo).
-- La tabla seg.intereses ya existe (la crea REQ-004, con la columna `usuario`,
-- no `email`). No se renombra ni se borra nada; no hay carga de datos.
--
-- Idempotente: se puede correr más de una vez sin efecto adicional.
-- Vuelta atrás: REQ-012-visibilidad-vuelta-atras.sql
--
-- Dónde se ejecuta: en DEV dentro de una transacción. NUNCA en producción sin
-- aprobación.
--   psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-012-visibilidad.sql
--
-- Nota: el índice es por lower(usuario) para que el mismo correo escrito con
-- mayúsculas no cree dos intereses. El recurso POST /interes debe usar el mismo
-- objetivo de conflicto: ON CONFLICT (empr_id, lower(usuario), modulo, opcion).
--
-- Antes de correrlo en un ambiente con datos: verificar que no haya duplicados.
--   select empr_id, lower(usuario), modulo, opcion, count(*)
--     from seg.intereses
--    group by 1,2,3,4 having count(*) > 1;
-- Si hubiera, el índice falla y hay que decidir con el equipo qué fila conservar
-- (este script NO borra filas por sí solo).

BEGIN;

CREATE UNIQUE INDEX IF NOT EXISTS intereses_unico_persona_funcionalidad
    ON seg.intereses (empr_id, lower(usuario), modulo, opcion);

COMMIT;
