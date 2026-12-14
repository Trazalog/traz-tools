-- =============================================================================
-- REQ-016 · Módulo Administración — Tareas 2 y 3
-- M-3: plan "Completo", plan base (Freemium) y empresas a "Completo", idempotente
-- =============================================================================
-- Qué hace:
--   1. (Tarea 2) Crea el plan "Completo" en `seg.planes` si todavía no existe uno
--      con código `completo`, con todas las funcionalidades PUBLICADAS del
--      catálogo (`seg.menues`) en `seg.planes_funcionalidades`, herramientas del
--      agente (`tipo = 'tool_mcp'`) incluidas. Sin tope de usuarios, sin cuota de
--      IA (NULL = ilimitada), no gratuito, sin vencimiento y sin precio público.
--   2. (Tarea 2) Crea el plan base (Freemium) SOLO si el superusuario todavía no
--      creó uno desde la Consola: Free, 5 usuarios, 30 consultas de IA por
--      semana, módulos MAN, ALM y PAN, gratuito, sin vencimiento y marcado como
--      base. Si ya existe un plan base, no se toca.
--   3. (Tarea 3) Pasa a "Completo" TODA empresa de `core.empresas` con `plan_id`
--      nulo (también las dadas de baja): `plan_id`, `estado_plan = 'vigente'`,
--      `plan_vence` nulo y `uso_plan_gratuito = false`. Deja UNA fila de
--      auditoría `empresa.cambiar_plan` por empresa, con `origen = 'migracion'`
--      dentro de `detalle` y `quien = current_user` (el usuario de base que corre
--      el script). Informa cuántas empresas pasó, cuántas ya tenían plan y
--      cuántas quedaron en "Completo".
--
-- Qué NO hace (queda para las siguientes tareas del plan):
--   - No deshace nada: la vuelta atrás de las empresas es la Tarea 4
--     (`REQ-016-plan-completo-vuelta-atras.sql`). Los planes NO se borran: si una
--     empresa los eligió después, borrarlos dejaría su `plan_id` sin referencia.
--   - No recalcula la cuota de IA (el plan "Completo" es ilimitado: no hay nada
--     que abrir), no activa funcionalidades (eso es M-4) y no manda correos ni
--     notifica a nadie.
--   - No crea la variable `precio_plan_completo` en `core.tablas`: el plan
--     "Completo" no tiene precio público. Tampoco crea la variable del plan base.
--   - No toca ningún script de REQ-004 a REQ-015.
--
-- 🔴 Puerta de aprobación: este script forma parte de M-3. Rodolfo lo aprueba,
--    con el análisis de impacto del requerimiento, ANTES de correrlo en cualquier
--    ambiente. La Tarea 3 cambia filas existentes de `core.empresas` (núcleo), en
--    todos los ambientes y producción incluida. El script se redacta y se prueba
--    primero en una copia, nunca directo en producción.
--
-- Idempotente: se puede correr dos veces. La segunda no crea filas ni cambia
--    datos: la migración de empresas solo toca `plan_id` nulo (la segunda no
--    encuentra ninguna) y del plan "Completo" solo agrega funcionalidades nuevas
--    si se publicó alguna entre las dos corridas, que es el comportamiento pedido
--    en el supuesto de ADM-UC-270.
--
-- Dónde se ejecuta: terminal con acceso a la base del ambiente, como el resto del
--   orden de REQ-016. Requiere que REQ-004 (seg.planes, seg.planes_funcionalidades
--   y seg.menues.tipo/publicacion) y REQ-005 (cuota_mcp sin NOT NULL y el índice
--   del plan base) ya estén corridos. En el orden único va después de M-4.
--     psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-016-plan-completo.sql
--
-- Decisiones menores de la tarea (para revisión de Pablo):
--   * El plan "Completo" se identifica por `codigo = 'completo'`, no por nombre
--     (el nombre se puede editar desde la Consola). El nombre es "Completo",
--     el ícono "⭐" y el orden 99 (último): el plan no se define en el
--     requerimiento ni en la maqueta.
--   * "Todas las funcionalidades publicadas" usa el mismo criterio que
--     `seg.plan_funcionalidad` (REQ-005): `publicacion = 'publicada'`,
--     `eliminado = 0` y (URL no vacía o `tipo = 'tool_mcp'`). Las filas de grupo
--     del menú (sin URL) no son funcionalidades de un plan.
--   * El plan base lleva además TODAS las herramientas `tool_mcp` publicadas,
--     no solo las de MAN/ALM/PAN: tiene 30 consultas de IA por semana y, si las
--     herramientas no estuvieran en el plan, la cuota no se podría usar (y el
--     agente no resolvería la empresa).
--   * El plan base se reconoce por `base = true`. Si no hay ninguno pero ya
--     existe un plan con código `free`, se usa ese y se lo marca base (evita
--     duplicar el código único). Si ya hay un plan base, no se modifica nada:
--     lo administra el superusuario desde la Consola.
--   * No se audita la creación de los planes. La auditoría de M-3 pedida por el
--     requerimiento es por EMPRESA (`empresa.cambiar_plan`, origen `migracion`)
--     y la hace la Tarea 3.
--   * (Tarea 3) `quien = current_user`: el requerimiento pide "el usuario del
--     script", y el usuario real que corre el script en cada ambiente es el rol de
--     base de la conexión. Así queda registrado sin pedir un parámetro más.
--   * (Tarea 3) El origen `migracion` va como clave del JSON `detalle`
--     (`detalle->>'origen' = 'migracion'`), porque `seg.auditoria` no tiene una
--     columna `origen`. El `detalle` guarda además `plan_anterior`,
--     `plan_nuevo`, `plan_id`, `estado_plan`, `plan_vence`,
--     `uso_plan_gratuito` y el nombre de la empresa: es lo que usa la vuelta
--     atrás (Tarea 4) para reconocer exactamente lo que hizo la migración.
--   * (Tarea 3) Las empresas dadas de baja (`eliminado = true`) también pasan a
--     "Completo", como dice el supuesto del plan: se actualiza toda empresa con
--     `plan_id` nulo, sin filtrar por `eliminado`.
--   * (Tarea 3) Si el plan "Completo" no existe o está inactivo, el bloque corta
--     con una excepción (y la transacción entera vuelve atrás) en vez de asignar
--     un plan inexistente o apagado. Es coherente con la regla "se para en el
--     primer error" del orden único.
--   * El script NO deja registro en `seg.migracion_scripts`: de eso se encarga el
--     ejecutor del orden único (Tarea 5), como pidió el plan.
--
-- ⚠️ Pendiente funcional (para Rodolfo): el requerimiento pide que "Completo" no
--    se ofrezca en la comparativa de Plan ni en "Elegí tu plan" [SUPUESTO]. Hoy
--    `seg.planes` no tiene una columna de visibilidad comercial y los listados
--    (`GET /planes`) muestran todos los planes activos. Para no inventar una
--    columna ni tocar el DataService/el módulo (fuera del alcance de REQ-016),
--    el plan queda `activo = true`: se ve en la Consola → Planes (lo pide
--    ADM-UC-270) pero también aparece en la comparativa/Elegí tu plan. Ocultarlo
--    sin perder la Consola exige una columna nueva (por ejemplo `ofrecido`) y
--    filtrar los listados: decisión aparte. Queda anotado en
--    `doc/v3/administracion/REQ-016-T2-PLAN-COMPLETO.md`.
-- =============================================================================

BEGIN;

-- ===== INICIO TAREA 2 =====

-- ---------------------------------------------------------------------------
-- 2.1  Plan "Completo": todas las funcionalidades publicadas, sin límites.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
    v_plan_id  integer;
    v_creado   boolean := false;
    v_cargadas integer := 0;
    v_total    integer := 0;
BEGIN
    SELECT plan_id INTO v_plan_id
      FROM seg.planes
     WHERE codigo = 'completo';

    IF v_plan_id IS NULL THEN
        INSERT INTO seg.planes
            (codigo, nombre, icono, orden, tope_usuarios, cuota_mcp, periodo,
             dia_renovacion, base, precio, gratuito, vencimiento_dias,
             vencimiento_unidad, activo)
        VALUES
            ('completo', 'Completo', '⭐', 99, NULL, NULL, 'mes',
             NULL, false, NULL, false, NULL,
             'dias', true)
        RETURNING plan_id INTO v_plan_id;

        v_creado := true;
    END IF;

    -- Todas las funcionalidades publicadas del catálogo. El ON CONFLICT permite
    -- volver a correr el script y agrega solo lo que se haya publicado después.
    INSERT INTO seg.planes_funcionalidades (plan_id, modulo, opcion)
    SELECT v_plan_id, m.modulo, m.opcion
      FROM seg.menues m
     WHERE m.publicacion = 'publicada'
       AND m.eliminado = 0
       AND (COALESCE(m.url, '') <> '' OR m.tipo = 'tool_mcp')
    ON CONFLICT (plan_id, modulo, opcion) DO NOTHING;

    GET DIAGNOSTICS v_cargadas = ROW_COUNT;

    SELECT COUNT(*) INTO v_total
      FROM seg.planes_funcionalidades
     WHERE plan_id = v_plan_id;

    RAISE NOTICE 'REQ-016 M-3 plan Completo: % (plan_id=%), % funcionalidad(es) nueva(s), % en total',
        CASE WHEN v_creado THEN 'creado' ELSE 'ya existía' END,
        v_plan_id, v_cargadas, v_total;
END $$;

-- ---------------------------------------------------------------------------
-- 2.2  Plan base (Freemium): solo si el superusuario todavía no creó uno.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
    v_base_id integer;
    v_creado  boolean := false;
    v_marcado boolean := false;
    v_funcs   integer := 0;
BEGIN
    SELECT plan_id INTO v_base_id
      FROM seg.planes
     WHERE base = true
     ORDER BY plan_id
     LIMIT 1;

    -- Ya hay un plan base: lo administra el superusuario desde la Consola.
    IF v_base_id IS NOT NULL THEN
        RAISE NOTICE 'REQ-016 M-3 plan base: ya existe (plan_id=%), no se toca', v_base_id;
        RETURN;
    END IF;

    -- No hay plan base. Si ya existe el código `free`, se usa ese y se lo marca.
    SELECT plan_id INTO v_base_id
      FROM seg.planes
     WHERE codigo = 'free'
     ORDER BY plan_id
     LIMIT 1;

    IF v_base_id IS NULL THEN
        INSERT INTO seg.planes
            (codigo, nombre, icono, orden, tope_usuarios, cuota_mcp, periodo,
             dia_renovacion, base, precio, gratuito, vencimiento_dias,
             vencimiento_unidad, activo)
        VALUES
            ('free', 'Free', '🥉', 1, 5, 30, 'semana',
             1, true, NULL, true, NULL,
             'dias', true)
        RETURNING plan_id INTO v_base_id;

        v_creado := true;
    ELSE
        UPDATE seg.planes
           SET base = true
         WHERE plan_id = v_base_id;

        v_marcado := true;
    END IF;

    -- MAN, ALM y PAN (pantallas/acciones) + todas las herramientas del agente:
    -- el plan tiene 30 consultas de IA por semana y sin las tools no se usan.
    INSERT INTO seg.planes_funcionalidades (plan_id, modulo, opcion)
    SELECT v_base_id, m.modulo, m.opcion
      FROM seg.menues m
     WHERE m.publicacion = 'publicada'
       AND m.eliminado = 0
       AND (
             m.modulo IN ('MAN', 'ALM', 'PAN')
             OR m.tipo = 'tool_mcp'
           )
       AND (COALESCE(m.url, '') <> '' OR m.tipo = 'tool_mcp')
    ON CONFLICT (plan_id, modulo, opcion) DO NOTHING;

    GET DIAGNOSTICS v_funcs = ROW_COUNT;

    RAISE NOTICE 'REQ-016 M-3 plan base: % (plan_id=%), %, % funcionalidad(es) cargada(s)',
        CASE
            WHEN v_creado  THEN 'creado'
            WHEN v_marcado THEN 'marcado como base'
            ELSE 'revisado'
        END,
        v_base_id,
        CASE WHEN v_marcado THEN 'se reusó el plan Free existente' ELSE 'Free' END,
        v_funcs;
END $$;

-- ===== FIN TAREA 2 =====

-- ===== INICIO TAREA 3 =====

-- ---------------------------------------------------------------------------
-- 3.1  Empresas con `plan_id` nulo -> plan "Completo" + auditoría.
--      Solo toca las empresas sin plan: las que ya eligieron uno (registro
--      copiado de REQ-010, o una corrida anterior de este script) no cambian.
--      Incluye las empresas dadas de baja (supuesto de ADM-UC-270): al
--      recuperarlas ya tienen plan.
--      No recalcula la cuota, no activa funcionalidades (M-4) y no manda correos.
-- ---------------------------------------------------------------------------
DO $$
DECLARE
    v_plan_id  integer;
    v_activo   boolean;
    v_sin_plan integer := 0;
    v_con_plan integer := 0;
    v_migradas integer := 0;
    v_total    integer := 0;
BEGIN
    SELECT plan_id, activo
      INTO v_plan_id, v_activo
      FROM seg.planes
     WHERE codigo = 'completo'
     ORDER BY plan_id
     LIMIT 1;

    IF v_plan_id IS NULL THEN
        RAISE EXCEPTION 'REQ-016 M-3: no existe el plan "Completo" (codigo = completo); correr primero la parte 1 del script';
    END IF;

    IF NOT v_activo THEN
        RAISE EXCEPTION 'REQ-016 M-3: el plan "Completo" (plan_id=%) está inactivo; activarlo en Consola -> Planes antes de migrar', v_plan_id;
    END IF;

    SELECT COUNT(*) INTO v_sin_plan FROM core.empresas WHERE plan_id IS NULL;
    SELECT COUNT(*) INTO v_con_plan FROM core.empresas WHERE plan_id IS NOT NULL;

    IF v_sin_plan > 0 THEN
        -- El UPDATE y la auditoría van en la misma sentencia: si la auditoría
        -- falla, la transacción entera vuelve atrás y no queda una empresa
        -- migrada sin su fila de auditoría (que es lo que usa la vuelta atrás).
        WITH migradas AS (
            UPDATE core.empresas e
               SET plan_id = v_plan_id,
                   estado_plan = 'vigente',
                   plan_vence = NULL,
                   uso_plan_gratuito = false
             WHERE e.plan_id IS NULL
            RETURNING e.empr_id, e.nombre
        )
        INSERT INTO seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle)
        SELECT current_user::varchar,
               m.empr_id,
               'empresa.cambiar_plan',
               'core.empresas',
               m.empr_id::varchar,
               jsonb_build_object(
                   'origen', 'migracion',
                   'plan_anterior', NULL,
                   'plan_nuevo', 'completo',
                   'plan_id', v_plan_id,
                   'estado_plan', 'vigente',
                   'plan_vence', NULL,
                   'uso_plan_gratuito', false,
                   'empresa', m.nombre
               )
          FROM migradas m;

        -- Una fila de auditoría por empresa migrada: el conteo es el de empresas.
        GET DIAGNOSTICS v_migradas = ROW_COUNT;
    END IF;

    SELECT COUNT(*) INTO v_total
      FROM core.empresas
     WHERE plan_id = v_plan_id;

    RAISE NOTICE 'REQ-016 M-3 empresas: % pasada(s) a Completo (plan_id=%), % ya tenían plan y no se tocaron, % en total con Completo',
        v_migradas, v_plan_id, v_con_plan, v_total;
END $$;

-- ===== FIN TAREA 3 =====

COMMIT;
