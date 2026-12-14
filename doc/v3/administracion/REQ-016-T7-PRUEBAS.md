# REQ-016 · Tarea 7 — Pruebas DocTest (derivados) + regresión

> **Fecha:** 2026-12-12 · **Repositorio:** `traz-tools` (`doctest/`) · **Rama:**
> `feature/req-016-administracion-migracion-completa` · **Estado:** hecha, **sin commit** (lo decide
> Pablo). **No se desplegó nada.**
>
> **Qué es:** la Tarea 7 del plan REQ-016. Escribe la prueba funcional de **ADM-UC-270 a 272**,
> declara los `derivados.test_e2e` que faltaban (el 272 no tenía), agrega los page objects y la ayuda
> de base que faltaban, y deja **escritas y salteadas** las verificaciones que necesitan una copia de
> DEMO con `psql`. No se corrió la suite completa ni la regresión: eso va una sola vez al final
> (Tarea 8), como pidió Pablo.
>
> **Actualización (2026-12-12):** REQ-015 ya está mergeado en `develop`; el paso 17 es
> `REQ-015-formularios.sql` y las pruebas se actualizaron a **23 scripts** en `ok`, sin pendientes.
> El script de M-3 tiene la aprobación de Rodolfo confirmada por Pablo.

## Resumen para Pablo

- ✅ La prueba nueva está en
  `doctest/tests/e2e/specs/adm/ADM-UC-270-272.migracion-completa.spec.ts` (27 pruebas) y cubre el
  flujo principal y los alternativos de los tres casos: plan "Completo", plan base Free, empresas
  migradas, auditoría, Portal/Consola/Tools, registro de la corrida y el informe "Ambiente listo".
- ✅ **Los tres casos declaran esa prueba** como `derivados.test_e2e`. Las pruebas de contrato de las
  Tareas 1 a 6 siguen existiendo y se siguen ejecutando con sus etiquetas; no se borró ninguna.
- ✅ **No faltaba ningún `data-testid`**: se usan los que ya tienen las pantallas. Se agregaron tres
  page objects/ayudas chicas: `FuncionalidadesPage`, métodos de empresas en `ConsolaPage` (plan por
  empresa) y el filtro por empresa en `AuditoriaConsolaPage`.
- ✅ **Guarda contra producción.** El acceso a la base de la copia se habilita a mano con
  `DOCTEST_MIGRACION_COPIA=1`, rechaza hosts/nombres de producción y exige que la base se llame
  `copia`, `demo`, `test` o `local`. Hay cuatro pruebas que verifican esa guarda y corren hoy.
- 🧪 **Resultado real de esta máquina** (sin copia ni `psql`):
  - ADM-UC-270: **31 pasan, 15 salteadas, 0 fallan**.
  - ADM-UC-271: **27 pasan, 4 salteadas, 0 fallan**.
  - ADM-UC-272: **20 pasan, 4 salteadas, 0 fallan**.
  - `typecheck` en verde y `validate:catalog`: **213 casos, 0 problemas**.
- 🚫 **No se corrió la suite completa ni `regresion`** (lo pidió Pablo: se corre una sola vez al
  final). No se hizo commit, no se movió el submódulo y no se tocó producción.

## Qué se construyó

| Archivo | Qué hace |
|---|---|
| `doctest/tests/e2e/specs/adm/ADM-UC-270-272.migracion-completa.spec.ts` | Spec funcional nuevo (27 pruebas): 15 de ADM-UC-270 (8 de datos y 7 de UI), 8 de ADM-UC-271 y 4 de ADM-UC-272. |
| `doctest/tests/e2e/helpers/copia-postgres.ts` | Acceso de **solo lectura** a la copia por `psql`, con guarda de producción, detección de `psql` y mensajes de salteo. |
| `doctest/tests/e2e/pages/adm/FuncionalidadesPage.ts` | Portal → Funcionalidades: activas, "sin activar", "de otros planes" y el estado de cada interruptor. |
| `doctest/tests/e2e/pages/adm/PortalPage.ts` | Getter `plan`: la línea "Plan Completo" de la cabecera. |
| `doctest/tests/e2e/pages/adm/ConsolaPage.ts` | Listado de empresas, fila por nombre y celda del plan. |
| `doctest/tests/e2e/pages/adm/AuditoriaConsolaPage.ts` | `filtrarPorEmpresa(nombre)` y espera del `GET` con `empresa=`. |
| `doctest/catalogo/adm/ADM-UC-270.yaml` a `272.yaml` | `derivados.test_e2e` apunta al spec funcional nuevo. El 272 no tenía ninguno. |
| `doc/v3/administracion/REQ-016-orden-ejecucion.md` | Se sacó el "Pendiente" del paso 22 (el script de verificación ya existe, Tarea 6) y se actualizó la regla de scripts faltantes. |
| `doctest/tests/e2e/specs/adm/ADM-UC-271.control-migracion.spec.ts` | Se actualizó la prueba de contrato de la Tarea 5: el paso 22 ya no está pendiente; queda pendiente solo REQ-015. |

No se tocó ningún script SQL, ni el submódulo `traz-comp-adm`, ni el DataService.

## Qué prueba cada caso

### ADM-UC-270 — M-3: empresas al plan "Completo"

| Prueba | Qué verifica | ¿Corre hoy? |
|---|---|---|
| Plan "Completo" | Existe uno solo, con usuarios e IA ilimitados, pago, sin vencimiento y activo. | No: necesita copia |
| Funcionalidades completas | Ninguna funcionalidad publicada falta en el plan (si falta, se vería "de otro plan"). | No: necesita copia |
| Empresas con plan | No queda ninguna empresa con `plan_id` nulo (también las dadas de baja). | No: necesita copia |
| Auditoría | Una sola fila `empresa.cambiar_plan` con origen `migracion` por empresa; al menos una. | No: necesita copia |
| Empresas con plan previo | No aparecen en la auditoría de migración. | No: necesita copia |
| Plan base | Free, 5 usuarios, 30 de IA por semana, marcado base y gratuito. | No: necesita copia |
| Registro copiado | La empresa que nació en Free sigue en Free. | No: necesita copia |
| Idempotencia | Un solo plan "Completo" y sin funcionalidades duplicadas. | No: necesita copia |
| Portal | La cabecera dice "Plan Completo". | No: necesita UI de la copia |
| Inicio | Lugares e IA dicen "sin tope". | No: necesita UI de la copia |
| Funcionalidades | No hay ninguna "de otros planes". | No: necesita UI de la copia |
| Tools | El tablero sigue mostrando los módulos MAN y ALM. | No: necesita UI de la copia |
| Consola → Empresas | La empresa de test está en "Completo" y las nuevas en "Free". | No: necesita UI de la copia |
| Auditoría | La fila del cambio de plan dice "origen migracion". | No: necesita UI de la copia |
| Comparativa de Plan | El plan "Completo" no se ofrece. | No: necesita UI de la copia |

### ADM-UC-271 — orden único y registro de la corrida

| Prueba | Qué verifica | ¿Corre hoy? |
|---|---|---|
| Guarda de producción | Rechaza `cloudtrazalog.com`, nombres con `prod`/`produccion`/`master` y bases que no dicen copia. | ✅ sí |
| Base de copia | Acepta nombres con `copia`, `demo`, `test` o `local`. | ✅ sí |
| Sin marca explícita | Sin `DOCTEST_MIGRACION_COPIA=1` no se conecta y explica qué falta. | ✅ sí |
| Producción configurada | Aunque tenga la marca, una base de producción no se habilita. | ✅ sí |
| Registro | Una fila por script, resultado `ok`/`error`, usuario registrado. | No: necesita copia |
| 22 scripts | Todos los scripts que existen quedaron en `ok`. | No: necesita copia |
| Pendientes | REQ-015 no se marca `ok` sin existir. | No: necesita copia |
| Repetible | No hay filas duplicadas de un mismo script. | No: necesita copia |

### ADM-UC-272 — informe de verificación

| Prueba | Qué verifica | ¿Corre hoy? |
|---|---|---|
| Resultado | El informe termina en "Ambiente listo", no en "Ambiente no listo". | No: necesita copia |
| Secciones | Trae INFORME, MENU, PLAN, MEMBRESIAS, FUNCIONALIDADES, SUPERUSUARIO, VARIABLES, HERRAMIENTAS y RESULTADO. | No: necesita copia |
| Diferencias | Ninguna `sin_justificar`; las justificadas usan solo los tres motivos de CP-M1. | No: necesita copia |
| Solo lectura | La foto de empresas, planes, funcionalidades, auditoría y control no cambia; `menu_resuelto_en_tools` queda como estaba. | No: necesita copia |

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **Un solo spec funcional para los tres casos** | Comparten la misma copia y el mismo estado de M-3. Cada bloque lleva su etiqueta y se puede correr suelto. |
| **Las pruebas de base son de LECTURA** | No corren M-3, no dan de baja empresas y no encienden el menú nuevo. La migración la corre una persona con el documento de orden y la aprobación 🔴 de Rodolfo. Así la suite nunca modifica una copia por su cuenta. |
| **El acceso se habilita a mano y rechaza producción** | `DOCTEST_MIGRACION_COPIA=1` + nombres de host/base seguros. Un error de tipeo no puede terminar leyendo producción. |
| **Las pruebas que necesitan la copia se saltean, no se fingen** | En esta máquina no hay `psql` ni copia: se saltean con el motivo escrito, igual que REQ-014 con el DataService. El día que exista la copia se configuran las variables y corren solas. |
| **La UI de la copia es opcional (`DOCTEST_MIGRACION_UI=1`)** | Una copia puede ser solo de base. Si la UI del entorno apunta a la copia con M-3 corrido, se enciende la bandera; si no, las pruebas de pantalla se saltean con el motivo. |
| **Los page objects nuevos viven en `pages/adm/`** | Se respeta la regla de no poner selectores en los specs. No se inventó ningún `data-testid`. |
| **Las pruebas de contrato de las Tareas 1 a 6 se mantienen** | Se cambiaron solo los `derivados` del catálogo al spec funcional, como en REQ-014. Las de contrato siguen corriendo con las mismas etiquetas. |
| **Se actualizó la prueba de la Tarea 5** | Decía que el paso 22 estaba pendiente; la Tarea 6 ya entregó el script. Si no se actualizaba, la corrida de ADM-UC-271 daba rojo por una afirmación vieja, no por el sistema. |
| **"22 scripts en ok" incluye control, M-8 y verificación** | Es lo que dice el documento de orden ("cada paso se registra"). Si el ejecutor de la copia no registra el paso 0, el 21 o el 22, hay que ajustar la lista o el documento; está anotado como test-gap. |

## Cómo se verificó (solo esta tarea)

En `doctest/`, con el entorno local (`DOCTEST_ENV=local`) y `--retries=0`:

```text
node scripts/pw.mjs --grep "@ADM-UC-270" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-271" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-272" --retries=0
```

Resultado real:

| Caso | Pruebas | Resultado |
|---|---|---|
| ADM-UC-270 | 46 (15 nuevas + 31 de contrato de T2/T3/T4) | **31 pasan · 15 salteadas · 0 fallan** |
| ADM-UC-271 | 31 (8 nuevas + 23 de contrato de T1/T5) | **27 pasan · 4 salteadas · 0 fallan** |
| ADM-UC-272 | 24 (4 nuevas + 20 de contrato de T6) | **20 pasan · 4 salteadas · 0 fallan** |

Las 23 salteadas son las que necesitan la copia de DEMO con `psql`; el motivo queda escrito en el
informe de Playwright. **No hay fallas.** La primera corrida de ADM-UC-271 dio **1 falla** (la
afirmación vieja del paso 22 pendiente); se corrigió la prueba, no el sistema.

También:

- `npm run typecheck`: **sin errores**.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- No se corrió la suite completa: la corre Pablo una sola vez al final (Tarea 8).
- No se corrió `npm run doctest -- regresion`: lo pidió Pablo para el cierre.
- No se hizo commit.

## Riesgos y test-gaps que hereda esta tarea

1. **Las 23 pruebas contra la copia no se ejecutaron**: no hay `psql` ni acceso a una copia en esta
   máquina (el mismo límite que anotaron las Tareas 1 a 6). Se completan configurando
   `DOCTEST_MIGRACION_*` y `DOCTEST_MIGRACION_COPIA=1`; para las de pantalla, además
   `DOCTEST_MIGRACION_UI=1`.
2. **La lista de 22 scripts asume que el ejecutor registra también el paso 0, el 21 y el 22.** El
   documento de orden lo pide, pero si en la copia no se registraron, la prueba va a marcar esos
   pasos como faltantes: hay que corregir la ejecución, no la prueba.
3. **"Correrlo de nuevo" y "Vuelta atrás" no se automatizan**: son operaciones que escriben la copia.
   La prueba verifica el resultado esperado (una sola auditoría por empresa y ningún `plan_id` nulo);
   la corrida real de la vuelta atrás sigue siendo manual, en una copia descartable y con la
   aprobación 🔴 de Rodolfo.
4. **"Un script falla y se corta" y "sin el correo del superusuario"** no se pueden provocar contra
   la copia sin romperla: quedan como verificación manual en el documento de orden.
5. **"No se mandan correos"** no se puede comprobar desde la base: se revisa en el ambiente con la
   casilla de los administradores, como dice el caso.
6. **La comparativa de Plan no debe mostrar "Completo"**: hoy depende de que no se ofrezca por datos.
   Si en la copia aparece, la prueba lo marca; la decisión funcional de cómo ocultarlo es la que
   dejó anotada la Tarea 2 (pendiente de revisión de Pablo).
7. **La auditoría por empresa asume nombres de empresa únicos** en el `<select>`. Si hay dos empresas
   con el mismo nombre, el filtro puede elegir la primera.

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura del spec + 1 corrección de una afirmación vieja de la Tarea 5 |
| Escalamientos | 0 |
| Test-gap abiertos | 7 (los de "Riesgos y test-gaps") |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 1 (ADM-UC-271 por el paso 22; corregida y verde) |
| Despliegues revertidos | 0 (no hubo despliegue) |
