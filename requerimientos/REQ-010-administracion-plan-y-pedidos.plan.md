# REQ-010 · Módulo Administración — Plan de trabajo

Plan de Pablo para la pantalla **Plan** del Portal (comparativa de planes, pedir un cambio de plan y
cancelarlo), la **resolución de pedidos** por el superusuario en la Consola, la **cancelación automática**
del pedido cuando el superusuario cambia el plan directamente, y el paso nuevo **"Elegí tu plan"** en la
registración copiada del módulo (REQ-003). Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> ⚠️ **Estado (verificado el 2026-12-03 contra `requerimientos/README.md`):** REQ-010 figura **"Borrador,
> escrito por adelantado"**. El propio requerimiento lo confirma en su cabecera: *"Rodolfo tiene que
> contestar las dudas de los casos, y aprobar el análisis de impacto en la registración"*. Los casos
> **ADM-UC-150 a 154** están en **`borrador`** con sus dudas sin contestar. **Este plan se puede leer y
> revisar, pero no se programa** hasta que REQ-010 pase a "Listo para Pablo" (casos validados, análisis de
> impacto aprobado) — regla §2.3 de la guía y §3 de `REGLAS-PARA-AGENTES.md`.

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | La pantalla **Plan** del Portal (`portal/plan`), la **ventana de resolución** en la Consola (Empresas, ficha y Registros), el paso nuevo **"Elegí tu plan"** en la registración copiada (`register/elegirPlan`), el paso **"plan inicial"** de la librería `AltaEmpresa` y los **correos**. |
| **`traz-tools`** | Los **recursos nuevos** en `ADMDataService.dbs`, la **ampliación** de `PUT /consola/empresa/plan` (origen + cancelación del pendiente), el **script de base** chico (columnas + índice único de `seg.pedidos_plan`), `doctest/` y el **puntero** del submódulo. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-010-plan-y-pedidos`**, desde `develop`.
- **traz-tools**: el plan abre un **PR en borrador** a `develop`; no se programa hasta el **`✅ Plan aprobado`**.
- **traz-comp-adm**: PR a `develop` del módulo, se une primero; después se mueve el puntero en `traz-tools`.

## Dependencias con otros requerimientos

REQ-010 se apoya en casi todo lo anterior. Estado verificado contra `README.md` (2026-12-03):

| Requerimiento | Estado hoy (`README.md`) | Qué necesita REQ-010 de él |
|---|---|---|
| REQ-002 · esqueleto | **Hecho** | Controlador base, Portal y Consola montados |
| REQ-003 · identidad | **Hecho** | La registración copiada (donde se engancha el paso nuevo) y el mecanismo de correos |
| REQ-004 · base y atributos | **Hecho** | Tabla `seg.pedidos_plan` (creada acá, con los atributos), columnas de plan en `core.empresas` (`plan_id`, `estado_plan`, `plan_pedido_id`, `plan_vence`, `uso_plan_gratuito`), auditoría, variables (`precio_plan_*`), marca de superusuario |
| REQ-005 · catálogo y planes | **Borrador** en el índice, pero sus funciones (`plan_guardar`, íconos, orden, matriz) ya están en uso según `REQ-009-DECISIONES.md` | Planes activos y matriz (`GET /planes`, `GET /planes/matriz`), precios, `GET /empresa/{empr_id}/administradores` |
| REQ-006 · funcionalidades | **Borrador** en el índice; `funcionalidad_empresa` ya existe | R1 "lo nuevo queda sin activar" (`POST /empresa/funcionalidades/desde-plan`), catálogo publicado |
| REQ-007 · usuarios/roles | **Borrador** en el índice; `rol_acceso` ya existe | Lugares usados (`GET /empresa/{empr_id}/lugares`), botón "Pedir cambio de plan" del tope de Usuarios |
| REQ-008 · consola de empresas | **En construcción** (plan y análisis de impacto aprobados; PRs en borrador) | El **paso único de cambio de plan** (`PUT /consola/empresa/plan`), la librería **`AltaEmpresa`**, la pantalla **Registros**, `seg.eventos_registro` y el servicio **"Notificar a infra"** |
| REQ-009 · menús | **En construcción** (implementación completa) | Nada directo: la regla 9 de REQ-010 ("el menú ya lo resuelve REQ-009") solo evita trabajo |

> ⚠️ **Riesgo de secuencia — dos cosas a confirmar con Rodolfo antes de arrancar:**
> 1. REQ-010 se apoya en **REQ-008**, que todavía está **En construcción** y con un bloqueo vigente
>    (`POST /tools/core/empresa` de DEV cuelga a los 180 s — ver `STATE.md`). No se puede programar REQ-010
>    contra `develop` hasta que REQ-008 esté **Hecho** (mergeado y desplegado en DEMO).
> 2. El índice lista REQ-005/006/007 en **Borrador** aunque sus funciones de base ya existen y las usa
>    REQ-008/009. Es la misma discrepancia que anotó REQ-009; conviene dejar el índice coherente antes de
>    dar REQ-010 por listo.

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Pasar a "Listo para Pablo"** | REQ-010 deja de estar en Borrador: Rodolfo contesta las dudas de ADM-UC-150 a 154, los valida (`estado: validado`, `fecha_validacion`, `dudas: []`) y los une a `develop` | Antes de **cualquier** tarea (regla §2.3 / §3) |
| **Análisis de impacto en la registración** | Se agrega un paso a la registración copiada y el alta pasa a dejar plan, funcionalidades y pedido; qué cambia, quién lo consume y qué se rompe (tabla del requerimiento: `Register.php`, `AltaEmpresa.php`, vistas; **nada** en DNATO, `API_CORE/empresa`, `COREDataService`, Bonita ni el disparador) | Rodolfo lo aprueba **antes** de las Tareas 6, 11 y 12 |
| **Decisión de base aditiva** | Los nombres de las columnas de `seg.pedidos_plan` (nuevas) y su **índice único parcial** por `empr_id` donde `estado = 'pendiente'` | Lo decide el equipo (regla de Rodolfo del 2026-11-10). Va en el script de la Tarea 2, con vuelta atrás |
| **Plan aprobado** | Las tareas de este plan | Comentario **`✅ Plan aprobado`** de Rodolfo en el PR en borrador |

## Decisiones que toma este plan

El requerimiento ya trae sus decisiones de diseño (un solo paso de cambio de plan ampliado; un solo paso
"plan inicial" en `AltaEmpresa`; el paso nuevo se engancha en `crearEmpresa`, no en el formulario copiado;
el plan pago del registro es un pedido más; un pendiente por empresa lo garantiza la base). Este plan
agrega solo el **cómo partirlo en tareas**:

1. **Los datos primero, después las reglas, después las pantallas** (el orden "datos → reglas → pantallas"
   de la guía §2.4): script de base → recursos del DataService → librería `AltaEmpresa` → pantallas →
   correos → pruebas.
2. **Los recursos nuevos del DataService se agrupan en tres tareas** (Tarea 3, 4 y 5), separando el pedido
   del Portal, la resolución de la Consola y la ampliación del cambio de plan: cada una es comprobable por
   `./mvnw clean install` y por `curl` de pedidos directos.
3. **Los correos van en una tarea propia** (Tarea 12): comparten el mecanismo copiado de REQ-003 y el
   remitente `remitente_correo`, pero tienen cuatro asuntos y disparadores distintos (pedir, aprobar,
   rechazar, cambio directo). Una tarea chica evita repetir el mecanismo en cada pantalla.
4. **La cancelación automática (ADM-UC-153) es casi todo backend** (la ampliación de la Tarea 5); la tarea
   de pantalla (Tarea 11) es chica: el aviso del correo y verificar que la columna "Pedido" quede vacía.
5. **El paso "plan inicial" de `AltaEmpresa` es una tarea propia de reglas** (Tarea 6), compartida por el
   registro y la Consola, antes de tocarse ninguna pantalla.

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Análisis de impacto (🔴 puerta)"] -.-> T6
  T1 -.-> T11
  T1 -.-> T12
  T2["T2 · Script de base + vuelta atrás"] --> T3
  T3["T3 · DataService: pedido del Portal (150/151)"] --> T7
  T3 --> T8
  T4["T4 · DataService: resolución de la Consola (152)"] --> T9
  T4 --> T10
  T5["T5 · DataService: ampliar cambio de plan (152/153)"] --> T6
  T5 --> T11
  T6["T6 · Librería AltaEmpresa: paso 'plan inicial' (154)"] --> T12
  T7["T7 · Pantalla Plan — comparativa (150)"] --> T13
  T8["T8 · Pantalla Plan — pedir y cancelar (151)"] --> T13
  T9["T9 · Consola: columna Pedido + ventana resolver (152)"] --> T13
  T10["T10 · Consola Registros: pestaña Pedidos + contador (152)"] --> T13
  T11["T11 · Cambio directo cancela pendiente (153)"] --> T13
  T12["T12 · Registro: paso 'Elegí tu plan' (154) + correos"] --> T13
  T13["T13 · Pruebas DocTest + regresión"] --> T14
  T14["T14 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Análisis de impacto en la registración (🔴 núcleo)

- **Repositorio:** `traz-tools`, en `doc/v3/administracion/IMPACTO_REGISTRACION_PLAN_REQ010.md`.
- **Qué hace:** confirmar contra el código real el análisis que ya trae el requerimiento (sección "Análisis
  de impacto en la registración"): `traz-comp-adm/controllers/Register.php` (la copia de REQ-003) y
  `traz-comp-adm/libraries/AltaEmpresa.php`; qué **no** cambia (`traz-comp-dnato`, `API_CORE/empresa`,
  `COREDataService`, Bonita, el disparador `configuracion_inicial_empresa_trg`); y la prueba de que DNATO-UC-002
  a 005 contra la copia siguen pasando (sumando el paso de plan, CP-54) y contra DNATO no cambian.
- **Cómo se verifica:** Rodolfo aprueba el análisis (comentario en el PR). Sin esto no se tocan las Tareas 6,
  11 ni 12.

### Tarea 2 — Script de base (aditivo) + vuelta atrás

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-010-plan-y-pedidos.sql` + vuelta atrás.
- **Qué hace:** verificar si REQ-004 ya creó `seg.pedidos_plan` (la tabla la crea REQ-004, con los
  atributos). Si el script de REQ-004 no corrió, las columnas van en él; si no, en este script chico.
  Columnas **[SUPUESTO]** (lo decide el equipo, puerta): `pedido_id`, `empr_id`, `plan_actual_id`,
  `plan_pedido_id`, `motivo`, `origen` (`portal`/`registro`), `estado` (`pendiente`/`aprobado`/`rechazado`/
  `cancelado`), `pedido_por`, `fec_pedido`, `resuelto_por`, `fec_resolucion`, `motivo_resolucion`. Índice
  **único parcial** por `empr_id` donde `estado = 'pendiente'` (un pendiente por empresa). No cambia ninguna
  fila ni columna existente; no hay carga de datos.
- **Cómo se verifica:** corrido en DEV dentro de una transacción y vuelta atrás probada, dejando la
  constancia en `doc/v3/administracion/sql/REQ-010-corrida-DEV-<fecha>.md`.

### Tarea 3 — DataService: pedido del Portal (150/151)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** `GET /empresa/{empr_id}/plan` (plan, `estado_plan`, `plan_vence`, `uso_plan_gratuito`);
  `GET /empresa/{empr_id}/pedido-pendiente`; `POST /pedido-plan` (verifica la empresa de la sesión, rechaza
  409 "ya hay un pedido pendiente" — la base lo garantiza con el índice único —, el plan actual, un plan
  inactivo o un gratuito ya usado; crea la fila `pendiente` origen `portal`, auditoría `pedido.crear`,
  evento `pedido_plan` y "Notificar a infra" sin frenar; el correo va aparte); `PUT /pedido-plan/cancelar`
  (pasa a `cancelado` motivo "cancelado por el administrador" **[SUPUESTO]**, auditoría `pedido.cancelar`,
  verifica la empresa de la sesión). Cubre **ADM-UC-150** (datos del plan) y **ADM-UC-151**.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de pedidos directos (409 con pendiente, plan
  actual, inactivo, gratuito ya usado, `pedido_id` de otra empresa responde "no existe").

### Tarea 4 — DataService: resolución desde la Consola (152)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** `GET /consola/pedidos-plan` (pendientes, para Empresas, Registros y el contador);
  `GET /consola/pedido-plan/{pedido_id}` (un pedido, con lugares usados y si caben en el plan pedido);
  `PUT /consola/pedido-plan/resolucion` (aprobar = llama al paso único de cambio de plan con origen `pedido`
  en la misma operación; rechazar deja el plan como estaba con motivo; un pedido que ya no está `pendiente`
  responde "ya fue resuelto"; solo superusuario); `GET /consola/superusuarios` (destinatarios del correo de
  pedido nuevo). Cubre **ADM-UC-152**.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de resolución directa (403 sin superusuario,
  pedido ya resuelto).

### Tarea 5 — DataService: ampliar `PUT /consola/empresa/plan` (152/153)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (recurso **existente** de REQ-008; solo se agrega,
  no se cambia lo que ya hace).
- **Qué hace:** recibe el **origen** (`consola`/`pedido`/`registro`); si la empresa tiene un pedido
  `pendiente` y el origen es `consola`, lo pasa a `cancelado` con motivo "resuelto por cambio directo"
  (CP-27) y deja la auditoría `pedido.cancelar`; si el origen es `pedido` o `registro`, deja el pedido en
  `aprobado`. Todo en la misma operación (o los dos o ninguno). Cubre **ADM-UC-152** (aprobar) y
  **ADM-UC-153** (cancelación automática).
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de un cambio directo con pedido pendiente
  (al plan pedido y a otro) y con la base rechazando la cancelación (falla atómica, no cambia nada).

### Tarea 6 — Librería `AltaEmpresa`: paso "plan inicial" (154)

- **Repositorio:** `traz-comp-adm`, `libraries/AltaEmpresa.php` (con la puerta de la Tarea 1 aprobada).
- **Qué hace:** un paso nuevo, después de los pasos 1 a 3, que usan el registro y la Consola: plan
  gratuito/de prueba → el paso único de cambio de plan con origen `registro` y ese plan, `plan_vence` si
  vence, `uso_plan_gratuito = sí`, funcionalidades activas en el orden del catálogo
  (`POST /empresa/funcionalidades/desde-plan`), evento `alta_registro` con aprobación `no_requiere`; plan no
  gratuito → empresa en el plan base + pedido `pendiente` origen `registro`, `estado_plan = pendiente`,
  `plan_pedido_id`, evento con aprobación `pendiente`, correo a superusuarios. "Notificar a infra" no frena.
  La Consola pasa a usar este paso en vez de su código propio (ADM-UC-111 sigue en verde). Cubre **ADM-UC-154**.
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-154 en verde; ADM-UC-111 (alta desde la Consola) en verde.

### Tarea 7 — Pantalla Plan — comparativa (150)

- **Repositorio:** `traz-comp-adm`. `portal/plan`, vista del Portal; menú lateral "📦 Plan" bajo "Plan y
  consumo" (`data-testid` `adm-portal-menu-plan`).
- **Qué hace:** título "Plan" con el texto de aprobación y cobro; tabla "Qué incluye" (columnas = planes
  activos en su orden con ícono/nombre/precio o "Tu plan actual"; filas Usuarios, Consultas de IA y
  funcionalidades publicadas por módulo, incluidas las herramientas de IA bajo "IA (herramientas MCP)"; lo
  que suma en verde); pie de columna ("Tu plan actual", "gratuito · ya usado", "Pedir cambio a <plan>",
  "Consultar"); aviso de plan vencido (`adm-plan-vencido`) con solo planes no gratuitos; empresa sin plan
  **[SUPUESTO]**; **todos los `data-testid`** de la tabla del requerimiento. Comparar campo por campo contra
  `doc/v3/dnato/mockups/empresa-plan.html`. Cubre **ADM-UC-150**.
- **Cómo se verifica:** `phpcs`; ADM-UC-150 en verde; comparación maqueta vs pantalla.

### Tarea 8 — Pantalla Plan — pedir y cancelar (151)

- **Repositorio:** `traz-comp-adm`. Sobre `portal/plan`.
- **Qué hace:** ventana "Pedir cambio al plan <ícono> <plan>" con "Ganás: …" (y "Dejás de tener: …" si baja
  **[SUPUESTO]**), "Motivo (opcional)", el texto de aprobación/cobro y "Cancelar"/"Enviar pedido"; el aviso
  "⏳ Pediste pasar al plan <plan>" con "Cancelar pedido" y los botones deshabilitados; "Cancelar pedido" con
  confirmación; el plan pendiente del registro ("Tu plan <plan> está pendiente de aprobación por Trazalog");
  los mensajes de error/aviso (`adm-plan-ok`, `adm-plan-error`, `adm-plan-aviso`). Cubre **ADM-UC-151**.
- **Cómo se verifica:** `phpcs`; ADM-UC-151 en verde (incluido el 409 y el doble pedido simultáneo).

### Tarea 9 — Consola Empresas/ficha: columna Pedido + ventana resolver (152)

- **Repositorio:** `traz-comp-adm`. Sobre Empresas y la ficha (REQ-008).
- **Qué hace:** columna "Pedido" ("<plan> → <plan> pendiente", `adm-empresa-pedido`), filtro "Con pedido
  pendiente (N)", botón "Resolver" en la fila y en la tarjeta "Pedido pendiente" de la ficha; la ventana
  "Pedido de cambio de plan · <empresa>" con plan actual/pedido (usuarios, IA), "Pedido por <nombre> el
  <fecha> · motivo", lugares usados y si caben, "Motivo (opcional)", "Cerrar"/"Rechazar"/"Aprobar";
  mensajes (`adm-registros-ok`/`adm-registros-error`). Cubre **ADM-UC-152**.
- **Cómo se verifica:** `phpcs`; ADM-UC-152 en verde (aprobar, rechazar, plan pendiente del registro, salir
  del plan vencido, pedido ya resuelto).

### Tarea 10 — Consola Registros: pestaña "Pedidos de plan" + contador (152)

- **Repositorio:** `traz-comp-adm`. Sobre la pantalla Registros (REQ-008).
- **Qué hace:** pestaña "Pedidos de plan" con "📨 Pedido de plan", "<plan> → <plan>", motivo y estado,
  "Aprobar"/"Rechazar" (la misma ventana de la Tarea 9); el contador "📬 Registros" suma registros y pedidos
  pendientes ("1 registro · 1 pedido", CP-33). Cubre **ADM-UC-152** (resolver desde Registros) y el contador
  de **ADM-UC-151** (CP-33).
- **Cómo se verifica:** `phpcs`; ADM-UC-152 en verde (flujo "Rechazar" desde Registros).

### Tarea 11 — Cambio directo cancela el pendiente (153)

- **Repositorio:** `traz-comp-adm`. Sobre Empresas (el cambio directo de REQ-008) y el correo.
- **Qué hace:** verificar que al cambiar el plan directamente con un pedido pendiente, la columna "Pedido"
  queda vacía y el pedido figura "cancelado" con motivo "resuelto por cambio directo" (la lógica es la
  Tarea 5); el correo a los administradores con la línea "Tu pedido de plan <plan> quedó resuelto por este
  cambio" **[SUPUESTO]** (CP-27). Cubre **ADM-UC-153**.
- **Cómo se verifica:** `phpcs`; ADM-UC-153 en verde (cambio al plan pedido y a otro, sin pedido, y falla en
  el medio).

### Tarea 12 — Registro: paso "Elegí tu plan" + correos (154)

- **Repositorio:** `traz-comp-adm`. `controllers/Register.php` (copia de REQ-003), vista nueva
  `register/elegirPlan`, y el bloque de correos (mecanismo de REQ-003, remitente `remitente_correo`).
- **Qué hace:** `crearEmpresa` redirige a `register/elegirPlan` si la sesión no tiene plan (el formulario
  copiado `formulario_page.php` **no cambia**); `elegirPlan` con tarjetas de planes activos (plan base
  preseleccionado "Recomendado para empezar", "✔ Seguir con Freemium", "Pedir <plan>", "Consultar", el texto
  ℹ️, "← Volver"/"Paso siguiente: datos de la empresa"); guarda `registro_plan_id` en la sesión y el
  servidor verifica plan existente y activo; `guardarEmpresa` llama al paso "plan inicial" de `AltaEmpresa`
  (Tarea 6). Correos: pedido nuevo al superusuario "Pedido de cambio de plan · <empresa>" **[SUPUESTO]**,
  aprobado "Tu pedido fue aprobado" (CP-31), rechazado "No pudimos aprobar tu pedido de plan <plan>"
  **[SUPUESTO]**, cancelado por cambio directo (CP-27). Cubre **ADM-UC-154** (y los correos de ADM-UC-151/152/153).
- **Cómo se verifica:** `phpcs`; ADM-UC-154 en verde (plan gratuito y plan pago, "Volver", plan manipulado,
  falla del paso revierte el alta, DNATO no cambia); DNATO-UC-002 a 005 contra la copia en verde.

### Tarea 13 — Pruebas DocTest (derivados) + regresión

- **Repositorio:** `traz-tools` (`doctest/`). Escribir el `derivados.test_e2e` de ADM-UC-150 a 154 y sus
  specs (`doctest/tests/e2e/specs/adm/`), los page objects que falten y los `data-testid` que aún no estén.
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión + DNATO-UC-002 a
  005 contra la copia); `typecheck` y `validate:catalog` en verde. ⚠️ Ver el riesgo de "DocTest no corrible
  en local" abajo.

### Tarea 14 — Cierre: revisar, mover el puntero y abrir los PR

- **Qué hace:** secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última corrida
  DocTest, mover el puntero del submódulo y abrir los PR (módulo primero, después `traz-tools`) con enlace
  cruzado; completar la descripción con los resultados reales. Aviso para el despliegue: el script sube los
  DataServices pero no las APIs; este requerimiento **no agrega APIs**.

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🔴 **REQ-010 está en Borrador** (dudas sin contestar, análisis de impacto sin aprobar) | Alta | No se programa hasta "Listo para Pablo"; este plan es solo para revisión |
| 🔴 **Depende de REQ-008, que sigue En construcción y bloqueado** (`POST /tools/core/empresa` cuelga en DEV) | Alta | Esperar a REQ-008 "Hecho" antes de arrancar; confirmar la secuencia con Rodolfo |
| 🔴 **Núcleo: registración** — se agrega un paso y el alta pasa a dejar plan, funcionalidades y pedido | Alta | Análisis de impacto (Tarea 1) aprobado; DNATO-UC-002 a 005 como prueba de no regresión; DNATO no se toca |
| 🔴 **Núcleo: cambio de plan** — se amplía `PUT /consola/empresa/plan` (recurso en uso desde REQ-008) | Alta | Solo se agrega (origen + cancelación), en la misma operación; ADM-UC-111/113 de REQ-008 en verde |
| Dos pedidos simultáneos de la misma empresa | Media | Índice único parcial por `empr_id` donde `estado = 'pendiente'` (lo decide el equipo); prueba explícita |
| **Índice `README.md` desincronizado** (REQ-005/006/007 en "Borrador" aunque sus funciones ya están en uso) | Media | Anotar y confirmar con Rodolfo al cierre (igual que REQ-009) |
| Empresas sin plan (`plan_id` nulo) hasta M-3 | Media | La comparativa muestra todas las columnas con botón y "Tu empresa todavía no tiene un plan" **[SUPUESTO]**; duda de ADM-UC-150 |
| **DocTest no corrible en local** (sin Apache local + MI; `validate:catalog` con `spawn EPERM`) | Alta | Correr en un entorno con Apache + MI; `./mvnw clean install` en verde (ver `REQ-009-PRUEBAS.md`) |
| La empresa queda a medias si el paso "plan inicial" falla | Media | Se revierte como cualquier otro paso de `AltaEmpresa` (duda de ADM-UC-154) |

## Dudas abiertas

Las dudas completas están en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-150..154.yaml`);
las contesta Rodolfo antes de validar. Las que más afectan a este plan:

- **"Consultar" (Enterprise)** (ADM-UC-150 y 154): qué hace el botón; propuesta — lo mismo que pedir, con
  título "Consultar por el plan Enterprise".
- **Empresas sin plan** (ADM-UC-150): qué muestra la comparativa hasta M-3.
- **Bajar de plan** (ADM-UC-150): mostrar también "Dejás de tener: …" y el aviso de lugares que sobran.
- **Herramientas de IA como filas** (ADM-UC-150): una por una vs agrupadas.
- **De dónde se pide** (ADM-UC-151): los botones de Uso de IA (REQ-011) y Usuarios (REQ-007) llevan a Plan;
  origen `portal` en los dos.
- **A quién llega el correo de pedido nuevo** (ADM-UC-151): a todos los superusuarios.
- **¿Cancelar avisa?** (ADM-UC-151): propuesta — no manda correo, queda en auditoría/Registros.
- **Asunto del correo de aprobado** (ADM-UC-152): uno solo "Tu pedido fue aprobado" para los dos orígenes.
- **Aprobar un gratuito ya usado** (ADM-UC-152): deshabilitar "Aprobar" con "Ya usó un plan de prueba".
- **Uno o dos correos en el cambio directo** (ADM-UC-153): uno solo; y "cancelado" (no "aprobado") aunque
  coincida con lo pedido (CP-27).
- **Reversión del alta si falla el plan** (ADM-UC-154): sí, baja lógica + el mensaje del registro copiado.
- **Qué planes se ofrecen en el registro** (ADM-UC-154): todos los activos; "paso 3 de 4" vs sin número;
  `uso_plan_gratuito` para Freemium; "Consultar" igual que "Pedir".

> ℹ️ **Observación menor:** el índice `README.md` anota REQ-010 con "Casos ADM-UC-150 a 169", pero el
> requerimiento y el catálogo solo traen **ADM-UC-150 a 154** (los siguientes, 155 en adelante, no están
> escritos). No bloquea el plan, pero conviene corregir el rango en el índice.

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
- 🚫 **No se modifica** la registración de DNATO, `API_CORE/empresa`, `COREDataService`, Bonita ni el
  disparador `configuracion_inicial_empresa_trg`. Nada nuevo va directo a la base: el paso "plan inicial"
  usa recursos del DataService aunque corra dentro de la registración copiada.
- 🔴 **Núcleo** (registración copiada y el recurso de cambio de plan): solo con la puerta de la Tarea 1
  aprobada y el recurso ampliado sin cambiar lo que ya hace.
- 🗄️ **Base aditiva**: columnas nuevas + índice único en `seg.pedidos_plan`; nada existente cambia, sin
  carga de datos.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-010]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...` — rechazos, cada pedido (empresa, planes, origen,
  quién), su resolución, la cancelación automática y, en el registro, el plan elegido y el resultado del
  paso "plan inicial". Sin datos personales del formulario de registro. Nunca contraseñas ni enlaces de
  invitación.
- 📋 **Maquetas**: `doc/v3/dnato/mockups/empresa-plan.html` (pantalla Plan) y `registro-plan.html` (paso
  "Elegí tu plan"); comparar campo por campo al terminar cada pantalla (regla de Pablo). Si la maqueta pide
  algo que todavía no existe (otro requerimiento), dejar el lugar con "—" y avisarlo.
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas de DocTest en rojo y los
  despliegues que hubo que volver atrás.
