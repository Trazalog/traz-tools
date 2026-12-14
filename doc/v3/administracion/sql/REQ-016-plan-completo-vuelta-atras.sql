-- =============================================================================
-- REQ-016 · Módulo Administración — Tarea 4
-- M-3: vuelta atrás de las empresas que pasó la migración a "Completo"
-- =============================================================================
-- Qué hace:
--   Devuelve a "sin plan" SOLO las empresas que cumplen las dos condiciones:
--     a) hoy están en el plan "Completo" (`plan_id` = el plan con código
--        `completo`), y
--     b) tienen una fila de auditoría `empresa.cambiar_plan` con origen
--        `migracion` (la que dejó la Tarea 3 al pasarlas).
--   Para esas empresas vuelve `plan_id` a nulo y `plan_vence` a nulo, deja
--   `estado_plan = 'vigente'` y `uso_plan_gratuito = false` (los valores por
--   defecto con los que REQ-004 agregó las columnas) e informa cuántas revirtió.
--
-- Qué NO hace:
--   - No toca las empresas que ya tenían plan antes de M-3 (por ejemplo la que
--     está en Free): no tienen auditoría de origen `migracion`.
--   - No toca una empresa que la migración pasó a "Completo" y después cambió a
--     otro plan: ya no está en "Completo" y se deja como está.
--   - No borra planes ni funcionalidades. El plan "Completo" se queda: no hay
--     registro de si lo creó M-3 o ya existía antes (la Tarea 2 no audita la
--     creación del plan), y alguna empresa pudo elegirlo después de la
--     migración. Además, borrarlo arrastraría sus funcionalidades por el
--     ON DELETE CASCADE de `seg.planes_funcionalidades`. La regla del
--     requerimiento ("no borra el plan si alguna empresa lo eligió después")
--     se cumple con la versión más conservadora: no borrar nunca un plan.
--   - No borra el plan base (Freemium): lo siguen necesitando las empresas
--     nuevas del registro.
--   - No borra ni modifica filas de `seg.auditoria`: es de solo inserción (el
--     disparador de REQ-004 lo impide). Las filas de la migración quedan como
--     registro histórico de lo que pasó.
--   - No borra el registro de `seg.migracion_scripts`: lo maneja el ejecutor del
--     orden único (Tarea 5).
--   - No toca ningún script de REQ-004 a REQ-015.
--
-- Idempotente: se puede correr más de una vez. La segunda no encuentra empresas
--   en "Completo" con auditoría `migracion` (ya quedaron sin plan) y no cambia
--   nada.
--
-- 🔴 Puerta de aprobación: esta vuelta atrás deshace parte de M-3, que cambia
--   filas existentes de `core.empresas` (núcleo). Se corre primero en una copia
--   y con la misma aprobación de Rodolfo que el script de ida.
--
-- Dónde se ejecuta: terminal con acceso a la base del ambiente, como el resto
--   del orden de REQ-016, después de `REQ-016-plan-completo.sql`.
--     psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-016-plan-completo-vuelta-atras.sql
--
-- Decisiones menores de la tarea (para revisión de Pablo):
--   * `estado_plan = 'vigente'` y `uso_plan_gratuito = false`, no NULL: REQ-004
--     creó las columnas NOT NULL con esos valores por defecto, y M-3 solo cambia
--     empresas sin plan, así que el estado anterior de esas columnas es el valor
--     por defecto. La auditoría de la Tarea 3 guarda los valores NUEVOS, no los
--     anteriores; no hay otro dato del que sacar el estado previo.
--   * El origen `migracion` se busca con `detalle->>'origen' = 'migracion'`,
--     que es donde lo dejó la Tarea 3, y se exige
--     `accion = 'empresa.cambiar_plan'`.
--   * Se exige además `detalle->>'plan_id'` igual al plan "Completo" actual:
--     evita revertir por una auditoría vieja de otra migración con otro plan_id
--     (por ejemplo, si el plan se recreó con otro identificador).
--   * La vuelta atrás NO deja una fila de auditoría propia: `seg.auditoria` es de
--     solo inserción y el requerimiento no pide auditar la vuelta atrás. El
--     registro de que corrió queda en `seg.migracion_scripts` (ejecutor, Tarea 5).
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_plan_id        integer;
    v_en_completo    integer := 0;
    v_sin_auditoria  integer := 0;
    v_ya_cambiadas   integer := 0;
    v_revertidas     integer := 0;
BEGIN
    SELECT plan_id INTO v_plan_id
      FROM seg.planes
     WHERE codigo = 'completo'
     ORDER BY plan_id
     LIMIT 1;

    IF v_plan_id IS NULL THEN
        RAISE NOTICE 'REQ-016 M-3 vuelta atrás: no existe el plan "Completo"; no hay nada que revertir';
        RETURN;
    END IF;

    -- Foto previa (antes del UPDATE), para informar qué quedó afuera y por qué.
    SELECT COUNT(*) INTO v_en_completo
      FROM core.empresas
     WHERE plan_id = v_plan_id;

    SELECT COUNT(*) INTO v_sin_auditoria
      FROM core.empresas e
     WHERE e.plan_id = v_plan_id
       AND NOT EXISTS (
           SELECT 1
             FROM seg.auditoria a
            WHERE a.empr_id = e.empr_id
              AND a.accion = 'empresa.cambiar_plan'
              AND a.detalle->>'origen' = 'migracion'
              AND a.detalle->>'plan_id' = v_plan_id::text
       );

    SELECT COUNT(*) INTO v_ya_cambiadas
      FROM core.empresas e
     WHERE e.plan_id IS DISTINCT FROM v_plan_id
       AND EXISTS (
           SELECT 1
             FROM seg.auditoria a
            WHERE a.empr_id = e.empr_id
              AND a.accion = 'empresa.cambiar_plan'
              AND a.detalle->>'origen' = 'migracion'
              AND a.detalle->>'plan_id' = v_plan_id::text
       );

    -- Solo las empresas que están en "Completo" Y tienen la auditoría de la
    -- migración. Las que no tienen esa auditoría (por ejemplo, una empresa que
    -- eligió "Completo" después) no se tocan.
    WITH migradas AS (
        SELECT e.empr_id
          FROM core.empresas e
         WHERE e.plan_id = v_plan_id
           AND EXISTS (
               SELECT 1
                 FROM seg.auditoria a
                WHERE a.empr_id = e.empr_id
                  AND a.accion = 'empresa.cambiar_plan'
                  AND a.detalle->>'origen' = 'migracion'
                  AND a.detalle->>'plan_id' = v_plan_id::text
           )
    )
    UPDATE core.empresas e
       SET plan_id = NULL,
           estado_plan = 'vigente',
           plan_vence = NULL,
           uso_plan_gratuito = false
      FROM migradas m
     WHERE e.empr_id = m.empr_id;

    GET DIAGNOSTICS v_revertidas = ROW_COUNT;

    RAISE NOTICE 'REQ-016 M-3 vuelta atrás: % empresa(s) vuelta(s) a sin plan; % en Completo sin auditoría de migración (no se tocaron); % en Completo en total antes de revertir',
        v_revertidas, v_sin_auditoria, v_en_completo;

    IF v_ya_cambiadas > 0 THEN
        RAISE NOTICE 'REQ-016 M-3 vuelta atrás: % empresa(s) migrada(s) ya no estaban en Completo; se dejan como están',
            v_ya_cambiadas;
    END IF;
END $$;

COMMIT;
