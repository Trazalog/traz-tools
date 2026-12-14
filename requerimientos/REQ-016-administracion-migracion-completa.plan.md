# REQ-016 · Módulo Administración — Plan de trabajo

Plan de Pablo para **cerrar la migración de datos de DNATO v3**: crear el plan **"Completo"** y pasar a
él todas las empresas actuales (M-3), juntar en **un solo orden de ejecución por ambiente** las
migraciones que REQ-004 a REQ-015 dejaron repartidas (M-1 a M-7, M-4) y correr la **verificación final**
(M-8, CP-M1) con un informe que dice si el ambiente quedó listo. Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> ✅ **Estado de la preparación:** casos ADM-UC-270 a 272 pasados a `estado: validado` con
> `fecha_validacion: 2026-12-12` y `dudas: []`, y las dudas resueltas **con las propuestas del propio caso**
> (ver "Dudas resueltas" y "Supuestos"). REQ-016 queda **"Listo para Pablo"** en `requerimientos/README.md`.
> **Plan aprobado** (comentario **`✅ Plan aprobado`** de Rodolfo). El script de **M-3** (que cambia filas
> existentes de `core.empresas`) lo aprueba Rodolfo antes de correrlo, con su análisis de impacto (el
> requerimiento ya lo trae en la sección "Análisis de impacto").

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-tools`** | Los **tres scripts SQL nuevos** en `doc/v3/administracion/sql/` **[SUPUESTO]** (la carpeta que propuso REQ-004): `REQ-016-control.sql` (paso 0, tabla `seg.migracion_scripts`), `REQ-016-plan-completo.sql` (M-3) + su vuelta atrás, y `REQ-016-verificacion.sql` (informe de solo lectura). Más el **documento de orden de ejecución** y `doctest/`. |
| **`traz-comp-adm`** (submódulo) | **Nada nuevo.** La verificación reusa el servicio "Menú resuelto" y la comparación de REQ-009 (ya existen). |

## Ramas y pull requests

- Una rama en `traz-tools`: **`feature/req-016-migracion-completa`**, desde `develop`.
- **traz-tools**: la rama sale de `develop` con el plan; el PR se abre **en borrador** con solo el plan y
  pasa a revisión cuando estén las tareas. Este requerimiento **no toca el submódulo** (no hay código ni
  pantallas nuevas), así que no hay PR en `traz-comp-adm`.

## Dependencias con otros requerimientos

REQ-016 cierra lo que dejaron REQ-004 a REQ-015. Estado verificado contra `README.md` (2026-12-12):

| Requerimiento | Estado hoy (`README.md`) | Qué necesita REQ-016 de él |
|---|---|---|
| REQ-004 · base y atributos | Hecho | Los scripts de estructura y datos M-1, M-2, M-5, M-6, M-7 (se corren **enteros**, sin tocar) |
| REQ-005 · catálogo y planes | Hecho | `seg.planes`, `seg.planes_funcionalidades`, el plan base y `cuota_mcp` sin `NOT NULL` (permite "Completo" con IA ilimitada) |
| REQ-006 · funcionalidades | Hecho | M-4 base (`REQ-006-funcionalidades-m4.sql`) |
| REQ-007 · usuarios/roles | Hecho | `REQ-007-fix-vista-menues.sql` (arregla `seg.menues_users_vw`; sin él, M-8 da diferencias falsas) |
| REQ-008 · consola de empresas | Hecho | Columnas y variables nuevas; el correo del superusuario como parámetro |
| REQ-009 · menús | Hecho | M-4 complemento, la comparación M-8 y la variable `menu_resuelto_en_tools` (se **no** se enciende acá) |
| REQ-010 · plan y pedidos | Construido | Plan base en el registro; "Elegí tu plan" |
| REQ-011 · cuota del agente | Hecho | `REQ-011-cuota-agente.sql` (ya está terminado; se corre en su paso del orden) |
| REQ-012 · visibilidad | Hecho | `REQ-012-visibilidad.sql` |
| REQ-013 · actividad | Hecho | `REQ-013-actividad-auditoria.sql` |
| REQ-014 · cargas masivas | Hecho | `REQ-014-ejecutar-carga.sql`, `REQ-014-catalogo-articulos-acento.sql`, `REQ-014-solicitantes-todo-o-nada.sql` |
| REQ-015 · formularios | **Hecho** | `REQ-015-formularios.sql` (paso 17 del orden) y su vuelta atrás |

> ✅ **Sin riesgo de secuencia:** REQ-011 y REQ-015 ya están terminados, unidos a `develop` y con su
> script en el orden. Si faltara algún script, la regla del orden dice que **se para y se dice** (no se
> saltea en silencio).

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Plan aprobado** | Las tareas de este plan | ✅ **Cumplida** (comentario **`✅ Plan aprobado`** de Rodolfo) |
| **Script de M-3** | `REQ-016-plan-completo.sql` escribe `plan_id`, `estado_plan`, `plan_vence` y `uso_plan_gratuito` (columnas nuevas) en **todas** las empresas existentes de `core.empresas` (núcleo), en todos los ambientes, producción incluida | ✅ **Cumplida:** Rodolfo aprobó el script (confirmado por Pablo el 2026-12-12), con el análisis de impacto del requerimiento. Se corre primero en una copia |
| **Cambio de base aditivo** | La tabla nueva `seg.migracion_scripts` (paso 0) y las filas nuevas de M-3 en `seg.planes`/`seg.planes_funcionalidades` | Lo decide el equipo (regla de Rodolfo del 2026-11-10) |
| **Cargas M-2 / M-6 de REQ-004** | Ya tienen su aprobación del 2026-11-24; de M-7, Rodolfo corrige los valores antes de correr | Ya cumplida (se registra en el orden) |

## Decisiones que toma este plan

El requerimiento ya trae sus decisiones de diseño (M-3 solo toca `plan_id` nulo y es repetible; la tabla de
control vive en el ejecutor, no dentro de cada script; REQ-004 se corre entero; la verificación reusa la
comparación de REQ-009; el corte final va aparte en REQ-018). Este plan agrega solo el **cómo partirlo en
tareas**:

1. **Datos → reglas → (sin pantallas) → pruebas** (guía §2.4): tabla de control → plan "Completo"/base →
   migración de empresas → vuelta atrás → documento de orden → verificación → DocTest.
2. **No hay pantallas nuevas**, así que **no hay tarea de `data-testid`** (la guía la pide solo cuando hay
   vistas; acá lo que se ve después de M-3 sale de pantallas ya existentes). Se deja constancia explícita.
3. **M-3 se parte en tres tareas** (plan, migración de empresas, vuelta atrás) aunque viva en un solo
   archivo, porque es el corazón del requerimiento y cada parte tiene su propio "resultado comprobable".
4. **El documento de orden es una tarea propia de reglas** (T5), separada de los scripts, porque es el
   artefacto que hace a ADM-UC-271 "escrito y repetible" (dónde se corre cada paso, qué aprobación tiene y
   su vuelta atrás).
5. **La verificación es una tarea propia** (T6) de solo lectura, que reusa la comparación de REQ-009 y
   agrega las verificaciones de plan, membresías, funcionalidades, superusuario, variables y herramientas.

## Supuestos

Los `[SUPUESTO]` del requerimiento y las resoluciones a las dudas que se adoptan (ver "Dudas resueltas"):

- **Carpeta de los scripts SQL**: `doc/v3/administracion/sql/` **[SUPUESTO]**, la que propuso REQ-004.
- **Sin precio público** en el plan "Completo" **[SUPUESTO]** (M-3 §1) y **no se ofrece** en la comparativa
  de Plan ni en "Elegí tu plan" **[SUPUESTO]**.
- **Empresas dadas de baja** (duda ADM-UC-270): **sí pasan a "Completo"**, para que al recuperarlas tengan
  plan.
- **Cuota de IA del plan "Completo"** (duda ADM-UC-270): **ilimitada** (nula), igual a lo que asumieron
  REQ-011 y REQ-013 para "sin plan"; si Rodolfo quiere un tope, que sea un plan pago aparte.
- **Empresas registradas por DNATO después de M-3** (duda ADM-UC-270): **correr M-3 de nuevo antes del corte
  final** (las pasa a "Completo"); no se distinguen por fecha de alta.
- **Lo publicado después en el catálogo** (duda ADM-UC-270): el script carga **lo publicado al correr**; lo
  nuevo lo agrega el superusuario desde Planes.
- **Unicidad de `seg.migracion_scripts`**: única por `script` **[SUPUESTO]** (M-3 §Datos).
- **El informe de verificación** es un archivo de texto o salida de terminal **[SUPUESTO]**, no una
  pantalla.
- **Ambientes donde se corre** (duda ADM-UC-271): **copia de DEMO, DEMO, copia de producción y producción**,
  en ese orden (staging-v3 no está armado y hoy DEMO despliega desde `develop`).
- **Quién corre en producción** (duda ADM-UC-271): **Rodolfo o el especialista de infraestructura**, con el
  documento de ejecución; nunca Pablo directo.
- **Diferencias de menú justificadas** (duda ADM-UC-272): **solo los tres motivos de CP-M1** (regla "todos
  los hijos", opción despublicada, membresía sin empresa); cualquier otra es "sin justificar" y frena.
- **"Ambiente listo" para encender `menu_resuelto_en_tools`** (duda ADM-UC-272): **sí, el informe completo**
  (no solo la comparación de menú), porque una empresa sin plan o sin funcionalidades activas también
  cambiaría el menú.
- **Corte final** (duda ADM-UC-272): **va aparte, en REQ-018**, con su propio análisis de impacto (toca las
  direcciones de ingreso de Tools y el token del agente, que sigue emitiendo DNATO). Este requerimiento deja
  el informe "Ambiente listo" como condición para empezarlo.
- **Fecha de validación**: `2026-12-12` (la del último estado del proyecto en `doc/v3/STATE.md`).

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Control seg.migracion_scripts (paso 0, aditivo) · 271"] --> T5
  T2["T2 · M-3: plan Completo + plan base · 270"] --> T3
  T3["T3 · M-3: empresas a Completo + auditoría (🔴 aprueba Rodolfo) · 270"] --> T4
  T4["T4 · M-3: vuelta atrás · 270"] --> T5
  T5["T5 · Documento de orden único de ejecución · 271"] --> T7
  T6["T6 · Script de verificación (informe, solo lectura) · 272"] --> T7
  T7["T7 · Pruebas DocTest (derivados) + regresión · 270/271/272"] --> T8
  T8["T8 · Cierre: revisar, PRs"]
```

---

## Tareas

### Tarea 1 — Script de control `seg.migracion_scripts` (paso 0, aditivo)

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-016-control.sql`.
- **Qué hace:** crea la tabla nueva `seg.migracion_scripts` (`script`, `requerimiento`, `fecha`,
  `resultado` `ok`/`error`, `detalle`, `usuario`; única por `script` **[SUPUESTO]**). Es **aditiva** y la
  decide el equipo. Va **primero** en el orden porque los demás pasos dejan ahí su resultado. **No lleva
  vuelta atrás** (es un registro). Si la tabla ya existe, el script no hace nada (idempotente).
- **Cubre:** ADM-UC-271 (el registro de la ejecución queda en esta tabla).
- **Cómo se verifica:** corrido en una copia de DEMO dentro de una transacción; `INSERT`/`SELECT` de
  prueba; `validate:catalog` en verde.

### Tarea 2 — M-3: plan "Completo" y plan base (idempotente)

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-016-plan-completo.sql` (primera parte).
- **Qué hace:** crea el plan **"Completo"** en `seg.planes` si no existe (todas las funcionalidades
  **publicadas** del catálogo en `seg.planes_funcionalidades`, herramientas del agente incluidas; usuarios
  ilimitados, cuota de IA ilimitada, no gratuito, sin vencimiento, sin precio público **[SUPUESTO]**, no se
  ofrece en la comparativa ni en "Elegí tu plan" **[SUPUESTO]**). Crea el **plan base** (Freemium: 5
  usuarios · MAN, ALM, PAN · 30 consultas/semana) solo si el superusuario no lo creó ya en la Consola; lo
  marca base. `cuota_mcp` sin `NOT NULL` (de REQ-005) es lo que permite la IA ilimitada.
- **Cubre:** ADM-UC-270, flujos "Plan base" y la parte de datos del principal.
- **Cómo se verifica:** corrido dos veces en la copia (la segunda no cambia nada); `SELECT` de
  `seg.planes`/`seg.planes_funcionalidades`.

### Tarea 3 — M-3: empresas con `plan_id` nulo a "Completo" + auditoría (🔴)

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-016-plan-completo.sql` (segunda parte).
- **Qué hace:** toda empresa con `plan_id` nulo (también las dadas de baja **[SUPUESTO]**) pasa a
  "Completo": `plan_id`, `estado_plan = vigente`, `plan_vence` nulo, `uso_plan_gratuito = no`. Una fila de
  auditoría `empresa.cambiar_plan` por empresa, origen `migracion`, quién = el usuario del script. **No**
  recalcula cuota, **no** manda correos, **no** activa funcionalidades (M-4). Repetible: la segunda vez no
  toca nada (solo `plan_id` nulo).
- **🔴 Puerta:** cambia filas existentes de `core.empresas` (núcleo). **Rodolfo aprueba el script antes de
  correrlo**, con el análisis de impacto del requerimiento. Se redacta y se prueba en copia, **no** se corre
  en producción sin esa aprobación.
- **Cubre:** ADM-UC-270, flujo principal, "Correrlo de nuevo", "Empresa registrada por DNATO después" y
  "Sin correos".
- **Cómo se verifica:** corrido en una copia de DEMO; la salida dice cuántas empresas pasó y que no tocó
  las que ya tenían plan; segunda corrida sin efecto y sin filas de auditoría nuevas.

### Tarea 4 — M-3: vuelta atrás

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-016-plan-completo-vuelta-atras.sql`.
- **Qué hace:** vuelve a nulo `plan_id` (y las otras tres columnas) **solo** de las empresas con auditoría
  de origen `migracion` que siguen en "Completo"; **no** borra el plan si alguna empresa lo eligió después
  (las que no tienen auditoría `migracion` quedan como están).
- **Cubre:** ADM-UC-270, flujo "Vuelta atrás".
- **Cómo se verifica:** corrido en la copia; las empresas migradas vuelven a no tener plan y la empresa con
  Free sigue en Free.

### Tarea 5 — Documento de orden único de ejecución

- **Repositorio:** `traz-tools`. `doc/v3/administracion/REQ-016-orden-ejecucion.md` (nombre **[SUPUESTO]**).
- **Qué hace:** el documento con la lista de los 22 pasos en orden (paso 0 control → Bloque 1 estructura →
  Bloque 2 datos M-4/M-3 → Bloque 3 verificación), cada uno con: el requerimiento que lo definió, para los
  que cambian filas existentes su aprobación, dónde se corre (terminal con acceso a la base, como el
  refresco de indicadores de `doc/infra/kpi-cron-refresh.md`) y su vuelta atrás. Incluye las **reglas del
  orden**: cada paso se registra en `seg.migracion_scripts` (se saltea si está `ok`); se para en el primer
  error y dice cuál; si falta un script (por ejemplo, el de REQ-015 sin unir) se para y lo dice; cada script es
  repetible; primero en copia y después en el ambiente; el correo de M-6 y los valores de M-7 se pasan al
  correr y no quedan en el repositorio.
- **Cubre:** ADM-UC-271 (orden único escrito, repetible, se corta en el primer error).
- **Cómo se verifica:** lectura de Rodolfo; el orden completo corrido dos veces en la copia (la segunda no
  cambia nada) en la Tarea 7.

### Tarea 6 — Script de verificación (informe, solo lectura)

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-016-verificacion.sql`.
- **Qué hace:** script **de solo lectura** que arma el informe por ambiente: menú v2 = menú v3 por usuario
  (reusa la comparación de REQ-009, `REQ-009-M8-comparacion.sql`, sin cambios), diferencias justificadas con
  su motivo, plan (toda empresa tiene `plan_id`), membresías (estado + lista de `"group"` sin empresa),
  funcionalidades (toda empresa activa tiene al menos una), superusuario (al menos uno), variables (todas
  las de RF-102 + REQ-008/009) y herramientas del agente (cada una como `tool_mcp`). Termina con
  **"Ambiente listo"** o **"Ambiente no listo"** + la lista de lo que falta. No cambia ningún dato.
- **Cubre:** ADM-UC-272 (principal y alternativos: diferencia sin justificar, empresa sin plan, sin
  superusuario, solo lectura).
- **Cómo se verifica:** corrido en la copia con el orden completo; comparación de la base antes/después
  (no cambia nada); informe con "Ambiente listo".

### Tarea 7 — Pruebas DocTest (derivados) + regresión

- **Repositorio:** `traz-tools` (`doctest/`).
- **Qué hace:** escribir el `derivados.test_e2e` de ADM-UC-270 a 272 y sus specs
  (`doctest/tests/e2e/specs/adm/`), los page objects y ayudas que falten. Las pruebas corren **contra una
  copia de DEMO** (nunca producción). ADM-UC-270 recorre el Portal/Consola/Tools después de M-3; ADM-UC-271
  y ADM-UC-272 son en su mayor parte de contrato contra la base (correr el script y leer el resultado). Se
  corre también `npm run doctest -- regresion` para confirmar que Tools funciona igual después de M-3.
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión); `typecheck` y
  `validate:catalog` en verde. ⚠️ Riesgo "DocTest no corrible en local" (ver Riesgos).

### Tarea 8 — Cierre: revisar, correr el orden dos veces y abrir el PR

- **Repositorio:** `traz-tools`.
- **Qué hace:** revisar secretos (el correo del superusuario no queda en el repo), `validate:catalog`, el
  orden completo corrido **dos veces seguidas** en la copia (la segunda no cambia nada), última corrida
  DocTest, y abrir el PR a `develop` con la descripción en el formato de la guía (§2.10/§3). Aviso para el
  despliegue: son **scripts SQL de base** (no pantallas, no DataServices ni APIs); se corren en cada
  ambiente con su vuelta atrás, y el de M-3 con la aprobación de Rodolfo.

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🔴 **M-3 cambia filas existentes de `core.empresas`** (núcleo) | Alta | Análisis de impacto del requerimiento; Rodolfo aprueba el script antes de correrlo; copia primero, respaldo antes de producción, vuelta atrás por la auditoría de origen `migracion` |
| 🔴 **Un plan "Completo" al que le falte una funcionalidad** dejaría esa opción "de otro plan" para todas las empresas al encender el menú | Alta | La verificación M-8 lo detecta antes de encender `menu_resuelto_en_tools` |
| **Falta el script de REQ-015** (rama sin unir) | Media | La regla del orden **para y lo dice**; no se saltea en silencio; esa pieza se corre cuando se una |
| **Diferencias falsas en M-8** si no corre `REQ-007-fix-vista-menues.sql` antes | Media | Está en el orden, antes de la verificación (paso 6) |
| **El orden toca scripts de requerimientos ya cerrados** | Media | Ningún script individual se edita; el control vive en el ejecutor y en `seg.migracion_scripts` |
| **DocTest no corrible en local** (sin Apache + MI + base) | Alta | Correr en un entorno con la pila completa; las verificaciones de contrato contra la copia de DEMO |
| **Los supuestos no los confirmó Rodolfo** | Media | Están en el plan ("Supuestos" y "Dudas resueltas") para que Rodolfo los ajuste antes de aprobar |

## Dudas resueltas (adoptadas con las propuestas del propio caso)

Las dudas estaban en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-270..272.yaml`; hoy
quedaron en `dudas: []`). **Las resoluciones se adoptan tal como las proponía cada caso** y son las que se
programan:

- **Cuota de IA del plan "Completo"** (ADM-UC-270): **ilimitada**, igual que "sin plan" (REQ-011/013); si
  hay tope, va en un plan pago aparte.
- **Empresas registradas por DNATO después** (ADM-UC-270): **correr M-3 de nuevo antes del corte final**.
- **Empresas dadas de baja** (ADM-UC-270): **sí pasan a "Completo"**.
- **Lo publicado después** (ADM-UC-270): el script carga **lo publicado al correr**; lo nuevo lo agrega el
  superusuario.
- **Ambientes** (ADM-UC-271): **copia de DEMO, DEMO, copia de producción y producción**, en ese orden.
- **Quién corre en producción** (ADM-UC-271): **Rodolfo o el especialista de infraestructura**, nunca Pablo
  directo.
- **Corte final** (ADM-UC-272): **aparte, en REQ-018**, con su propio análisis de impacto.
- **Diferencias de menú justificadas** (ADM-UC-272): **solo los tres motivos de CP-M1**.
- **"Ambiente listo" para encender el menú** (ADM-UC-272): **sí, el informe completo**.

## Notas transversales

- 🚫 **Sin pantallas nuevas** y **sin código de módulo**: solo scripts SQL de base + documento de orden +
  pruebas. Por eso **no hay tarea de `data-testid`**.
- 🔴 **Núcleo**: M-3 toca `core.empresas` (columnas nuevas, no cambia columnas ni filas existentes de v2);
  la puerta de la Tarea 3 lo cubre. Los scripts de REQ-004 a REQ-015 **no se editan**.
- 🗄️ **Base aditiva**: `seg.migracion_scripts` (nueva) + filas nuevas de M-3; lo decide el equipo. Nada
  existente cambia salvo las columnas nuevas que llena M-3.
- 📦 **Commits en `traz-tools`**; `tipo(scope): descripción [REQ-016]`. No se commitea si Pablo no lo pide.
- 🧾 **Registro**: cada script deja en su salida qué hizo (cuántas empresas pasó, cuántas filas cargó); el
  informe de verificación se guarda con fecha y ambiente.
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas de DocTest en rojo y los
  despliegues que hubo que volver atrás.

---

## Métricas de cierre (guía §2.15)

| Qué | Resultado |
|---|---|
| Tareas que necesitaron más de dos intentos | Ninguna (la Tarea 7 necesitó una corrección, no dos intentos fallidos) |
| Veces que se escaló a Pro o a Claude | 0 |
| Avisos test-gap abiertos | 7 heredados de la Tarea 7 (detalle en `doc/v3/administracion/REQ-016-T7-PRUEBAS.md`); además siguen pendientes la corrida real del orden en la copia y la suite completa |
| Devoluciones en la revisión de Rodolfo | Sin observaciones: aprobado por Rodolfo y mergeado en `develop` (`traz-comp-adm#19` y `traz-tools#722`) |
| Corridas de DocTest en rojo por tarea | T7: 1 (ADM-UC-271 por una afirmación vieja, corregida); T1 a T6 y T8: 0 |
| Despliegues que hubo que volver atrás | 0 (no hubo despliegue) |
