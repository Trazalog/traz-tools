# REQ-016 · Tarea 2 — Plan "Completo" y plan base (M-3, parte 1)

> **Estado:** implementada el 2026-12-12, **sin commit** (lo decide Pablo). Corresponde a la Tarea 2
> del plan (`requerimientos/REQ-016-administracion-migracion-completa.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo y Rodolfo
> las revisen. No reemplaza al plan: lo complementa. La corrida real en una copia de DEMO queda
> pendiente (en esta máquina no hay `psql` ni acceso a la copia).

## Qué se agregó

| Archivo | Qué es |
|---|---|
| `doc/v3/administracion/sql/REQ-016-plan-completo.sql` | Primera parte de M-3: crea el plan **Completo** y el plan **base** (Free) de forma idempotente. |
| `doctest/tests/e2e/specs/adm/ADM-UC-270.plan-completo.spec.ts` | Prueba DocTest de contrato del script (10 pruebas), etiqueta `@ADM-UC-270`. |
| `doctest/catalogo/adm/ADM-UC-270.yaml` | Se declaró el `derivados.test_e2e` que apunta al spec nuevo. |

No se tocó ningún script de REQ-004 a REQ-015, ni el submódulo `traz-comp-adm`, ni el DataService.
Las Tareas 3 (empresas + auditoría) y 4 (vuelta atrás) agregan sus sentencias **en el mismo archivo**,
fuera de los marcadores `INICIO/FIN TAREA 2`; la prueba de esta tarea verifica solo ese tramo.

## El plan "Completo"

| Columna | Valor | Por qué |
|---|---|---|
| `codigo` | `completo` | Es la clave estable para reconocerlo; el nombre se puede editar. |
| `nombre` | `Completo` | El que pide el requerimiento. |
| `icono` | `⭐` | No estaba definido en el requerimiento ni en la maqueta. |
| `orden` | `99` | Queda último; no compite con los planes comerciales. |
| `tope_usuarios` | `NULL` | Ilimitado: nadie pierde lugares. |
| `cuota_mcp` | `NULL` | IA ilimitada (decisión de ADM-UC-270); REQ-005 dejó la columna sin `NOT NULL`. |
| `periodo` | `mes` | La columna no admite nulo; con cuota nula el período no se usa. |
| `dia_renovacion` | `NULL` | Sin cuota no hay renovación. |
| `base` | `false` | El plan base es Free. |
| `precio` | `NULL` | Sin precio público (`[SUPUESTO]` del plan). No se crea `precio_plan_completo`. |
| `gratuito` | `false` | No es gratuito ni de prueba: no vence. |
| `vencimiento_dias` | `NULL` | Sin vencimiento, como pidió el requerimiento. |
| `vencimiento_unidad` | `dias` | Valor por defecto de REQ-005; sin vencimiento no se usa. |
| `activo` | `true` | Para que se vea en Consola → Planes (ADM-UC-270). Ver el pendiente de visibilidad. |

**Funcionalidades cargadas:** todas las `seg.menues` con `publicacion = 'publicada'` y `eliminado = 0`
que tengan URL no vacía o `tipo = 'tool_mcp'`. Es el mismo criterio que usa `seg.plan_funcionalidad`
de REQ-005 para dejarte marcar una casilla: las filas de grupo (sin URL) no son funcionalidades de un
plan. Incluye las herramientas del agente (`MCP`).

## El plan base (Freemium)

| Columna | Valor |
|---|---|
| `codigo` / `nombre` | `free` / `Free` (los nombres de los casos y las maquetas: ADM-UC-154, ADM-UC-215) |
| `icono` / `orden` | `🥉` / `1` |
| `tope_usuarios` | `5` |
| `cuota_mcp` | `30` |
| `periodo` / `dia_renovacion` | `semana` / `1` (lunes) |
| `base` | `true` |
| `gratuito` | `true`, sin vencimiento |
| `precio` | `NULL` |

**Funcionalidades:** MAN, ALM y PAN publicadas, **más todas las herramientas `tool_mcp` publicadas**.
La razón: el plan tiene 30 consultas de IA por semana; si las herramientas no estuvieran en el plan, la
cuota no se podría usar y el agente no resolvería la empresa. Si Rodolfo prefiere limitar la IA del
plan base a las tools de MAN/ALM/PAN, se cambia la condición en un solo lugar (decisión menor, se puede
ajustar antes de correr).

## Decisiones menores tomadas (para revisar)

1. **Se reconoce el plan base por `base = true`, no por código.** Si ya existe un plan base, el script
   no toca nada (lo administra el superusuario desde la Consola). Si no hay base pero existe un plan
   con código `free`, se reusa y se marca base, para no chocar con el `UNIQUE (codigo)`.
2. **Al plan "Completo" se le agregan funcionalidades publicadas en cada corrida** (`ON CONFLICT DO
   NOTHING`). La segunda corrida no cambia nada si no se publicó algo nuevo; si se publicó, lo agrega,
   que es el comportamiento que pide el supuesto "lo publicado después" de ADM-UC-270. No se quita
   nada de lo que ya tenga el plan.
3. **No se audita la creación de los planes.** La auditoría que pide el requerimiento es por empresa
   (`empresa.cambiar_plan`, origen `migracion`) y va en la Tarea 3. Las filas de auditoría de `plan.*`
   de REQ-005 son para acciones de la Consola, no para una migración.
4. **No se crea la variable de precio** en `core.tablas`: el plan no se vende. Consecuencia: la
   comparativa lo mostraría como "Consultar" (ver el pendiente de visibilidad).
5. **El bucle queda en dos bloques `DO`**: uno para Completo y otro para el base. Así la salida dice
   por separado qué hizo cada uno y el base puede cortar con `RETURN` si ya existe.
6. **Los marcadores `INICIO/FIN TAREA 2`** separan este tramo de los de T3/T4. La prueba de contrato
   los usa para no confundir la migración de empresas (T3) con las sentencias aditivas de esta tarea.

## ⚠️ Pendiente funcional: "Completo" no se debería ofrecer en la comparativa

El requerimiento pide que el plan "Completo" **no se ofrezca** en la comparativa de Plan ni en "Elegí
tu plan" (`[SUPUESTO]`). Hoy **no hay cómo hacerlo sin cambiar código**:

- `seg.planes` no tiene una columna de visibilidad comercial (revisado contra REQ-004/REQ-005/REQ-008
  y contra `ADMDataService.dbs`).
- `GET /planes` devuelve **todos** los planes con `activo = true`, y de esa lista salen la comparativa
  (`Portal::plan()`) y "Elegí tu plan" (`Register::elegirPlan()`).
- Poner `activo = false` lo ocultaría de esos dos lugares, pero también de **Consola → Planes**
  (`getPlanes` filtra `activo = true`), y ADM-UC-270 pide verlo ahí.

**Decisión tomada ahora:** dejarlo `activo = true` para no romper la Consola ni inventar una columna
fuera del alcance de REQ-016. **Opciones para Rodolfo:**

1. **(Recomendada)** Agregar en un requerimiento aparte una columna `ofrecido` (o `visible_comercial`)
   a `seg.planes` y filtrar `GET /planes` en la comparativa/Elegí tu plan, dejando la Consola con todos.
   Es cambio aditivo de base + DataService + módulo.
2. Poner `activo = false` en este script y aceptar que el plan no se vea en Consola → Planes (se
   contradice con el paso de ADM-UC-270 y complica administrarlo).
3. No ofrecerlo es una regla de producto y no de datos: dejarlo activo y que el superusuario lo
   resuelva al revisar los pedidos (menos prolijo, pero sin cambios).

Mientras tanto, la prueba de esta tarea **no** verifica la pantalla; verifica el contrato del script.
La prueba funcional de la comparativa corresponde a la Tarea 7, cuando se decida el punto.

> **Actualización (2026-12-12):** Pablo aprobó la **opción 1** (agregar la columna `ofrecido` y filtrar los
> listados comerciales en un requerimiento aparte). Por ahora el script deja el plan `activo = true` y
> visible, tal como está; el ocultamiento no se hace en REQ-016.

## Cómo se verificó (solo esta tarea)

- `node scripts/pw.mjs --grep "@ADM-UC-270"` en `doctest/`: **10 pasan, 0 fallan** (1,1 min; incluye
  el ingreso previo de las empresas de prueba). El caso asignado a esta tarea es ADM-UC-270.
- `npm run validate:catalog`: **213 casos, 0 problemas** (159 validados, 52 borradores, 2 obsoletos).
- `npm run typecheck`: **sin errores**.

No se corrió la suite completa (se corre una sola vez al final, Tarea 7) ni pruebas de otras tareas.

## Pendiente (no ejecutado en esta máquina)

La Tarea 2 del plan pide **correr el script dos veces en una copia de DEMO** y verificar con `SELECT`
que la segunda no cambia nada. En esta máquina no hay `psql` ni acceso a la copia, así que la
verificación quedó en el contrato del script. La corrida real corresponde a quien tenga acceso a la
copia (Tareas 5 a 8), con el documento de orden de la Tarea 5.

> ⚠️ La prueba DocTest es de contrato (lee el `.sql`), igual que las de ADM-UC-213, ADM-UC-231 y
> ADM-UC-271 en sus primeras tareas. La corrida real contra la base se completa cuando exista el orden
> y la copia.
