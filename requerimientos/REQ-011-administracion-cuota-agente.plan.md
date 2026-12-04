# REQ-011 · Módulo Administración — Plan de trabajo

Plan de Pablo para el servicio **"Consumir cuota"** (R5/R6, atómico), los **períodos** con su
renovación diaria, los **avisos** al 80 % y al 100 %, la **bonificación** del superusuario, la
pantalla **Uso de IA** del Portal, el **indicador** de cuota en la barra de Tools y del Portal, y la
columna **"IA esta semana"** de Usuarios. Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> ⚠️ **Estado (verificado el 2026-12-04 contra `requerimientos/README.md`):** REQ-011 figura
> **"Borrador, escrito por adelantado"**. El propio requerimiento lo confirma en su cabecera:
> *"Rodolfo tiene que contestar las dudas de los casos, aprobar el análisis de impacto de la barra y
> acordar el contrato con el frente del agente"*. Los casos **ADM-UC-170 a 175** están en **`borrador`**
> con sus dudas sin contestar. **Este plan se puede leer y revisar, pero no se programa** hasta que
> REQ-011 pase a "Listo para Pablo" (casos validados, análisis de impacto aprobado, contrato acordado)
> — regla §2.3 de la guía y §3 de `REGLAS-PARA-AGENTES.md`.

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | La pantalla **Uso de IA** del Portal (`portal/uso-ia`), los **procesos** por línea de comandos (`procesos/renovar_cuotas`, `procesos/avisos_cuota`), el **Contexto** ampliado (suma `cuota`), la **bonificación** y las **columnas de IA** en la Consola (ficha, Empresas, Usuarios de la plataforma), la **barra del Portal** y la columna **"IA esta semana"** de Usuarios. |
| **`traz-tools`** | Los **recursos nuevos** en `ADMDataService.dbs`, la **ampliación** de `PUT /consola/empresa/plan` (recálculo del período) y de los listados (`GET /consola/empresas`, `GET /consola/personas`, `GET /empresa/{empr_id}/personas`), el **script de base** chico (funciones nuevas en `seg` + índices, si REQ-004 no creó las tablas), **`application/views/layout/perfil.php`** (indicador, núcleo), `doctest/` y el **puntero** del submódulo. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-011-cuota-agente`**, desde `develop`.
- **traz-tools**: el plan abre un **PR en borrador** a `develop`; no se programa hasta el **`✅ Plan aprobado`**.
- **traz-comp-adm**: PR a `develop` del módulo, se une primero; después se mueve el puntero en `traz-tools`.

## Dependencias con otros requerimientos

REQ-011 se apoya en casi todo lo anterior. Estado verificado contra `README.md` (2026-12-04):

| Requerimiento | Estado hoy (`README.md`) | Qué necesita REQ-011 de él |
|---|---|---|
| REQ-002 · esqueleto | Hecho | Controlador base, Portal y Consola montados |
| REQ-003 · identidad | Hecho | Mecanismo de correos (remitente `remitente_correo`) |
| REQ-004 · base y atributos | Hecho | Tablas `seg.cuota_periodos` y `seg.consumos_mcp` (las crea REQ-004, con los atributos), auditoría, variables `aviso_cuota_porcentaje` y `zona_horaria_cuotas`, servicio **Contexto** (hoy devuelve `empresa`/`es_admin`/`es_super`; acá se le suma `cuota`), barra de Tools |
| REQ-005 · catálogo y planes | Hecho | Planes (`cuota`, `periodo`, `dia_renovacion`), herramientas de IA del catálogo (módulo `MCP`, tipo `tool_mcp`), `GET /empresa/{empr_id}/administradores` |
| REQ-006 · funcionalidades | Hecho | R1/R2: "activada" y acceso por rol, que R5 chequea en el paso 2 |
| REQ-007 · usuarios/roles | Hecho | Estado de membresía (`seg.membresias_estado`, ban global), columna "IA esta semana" que REQ-007 dejó para acá, `GET /empresa/{empr_id}/personas` |
| REQ-008 · consola de empresas | Hecho | El **paso único de cambio de plan** (`PUT /consola/empresa/plan`, lo amplía REQ-011 con el recálculo), el **mecanismo de proceso por línea de comandos** (`controllers/Procesos.php`, `vencer_planes`), la ficha y los listados de la Consola donde se agregan las columnas de IA |
| REQ-009 · menús | Hecho | El menú del Portal resuelto por REQ-009 ya incluye el ítem "Uso de IA" (si no, se agrega igual que REQ-010 agregó "Plan") |
| REQ-010 · plan y pedidos | **Construido** (PRs #13 y #702; falta desplegar el `.dbs` en el MI de DESA y unir los PRs) | El `PUT /consola/empresa/plan` **ampliado** (origen + cancelación del pendiente) del que REQ-011 cuelga el recálculo del período |

> ⚠️ **Riesgo de secuencia — dos cosas a confirmar con Rodolfo antes de arrancar:**
> 1. REQ-011 cuelga el recálculo del período de **`PUT /consola/empresa/plan`**, que REQ-010 terminó de
>    ampliar (origen + cancelación del pendiente). No se puede programar la Tarea 5 de este plan contra
>    `develop` hasta que REQ-010 esté **Hecho** (PRs unidos y `.dbs` desplegado en DEMO). El usuario ya
>    avisó que REQ-010 "está terminando"; falta confirmar el corte exacto.
> 2. El índice lista REQ-011 con "Casos ADM-UC-170 a **189**", pero el requerimiento y el catálogo solo
>    traen **ADM-UC-170 a 175** (los siguientes no están escritos). Es la misma discrepancia que anotó
>    REQ-010; conviene corregir el rango en el índice.

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Pasar a "Listo para Pablo"** | REQ-011 deja de estar en Borrador: Rodolfo contesta las dudas de ADM-UC-170 a 175, los valida (`estado: validado`, `fecha_validacion`, `dudas: []`) y los une a `develop` | Antes de **cualquier** tarea (regla §2.3 / §3) |
| **Análisis de impacto en la barra de Tools** | Se agrega el indicador "🤖 N/M" a `application/views/layout/perfil.php`, que se ve en **todas** las pantallas de Tools. Qué cambia, quién lo consume (la barra de todas las pantallas + las copias de `perfil.php` en submódulos, que **no** cambian) y qué se rompe (el Contexto tarda/falla). La tabla ya está en el requerimiento; se confirma contra el código real | Rodolfo lo aprueba **antes** de la Tarea 8 (y de cualquier toque a `perfil.php`) |
| **Contrato con el frente del agente** | Sección "Derivación al frente del agente": recurso, entrada, de dónde sale cada dato, salida, cuándo y qué hace si el servicio no responde. Se cierra con el frente del agente **antes** de construir el servicio (Tarea 3) | Antes de la Tarea 3 |
| **Decisión de base aditiva** | Los nombres de las columnas de `seg.cuota_periodos` y `seg.consumos_mcp` (si REQ-004 no las creó), sus índices y las **funciones nuevas** en `seg` (`consumir_cuota`, `periodo_de`, `renovar_cuotas`, `recalcular_periodo`) | Lo decide el equipo (regla de Rodolfo del 2026-11-10). Va en el script de la Tarea 2, con vuelta atrás |
| **Plan aprobado** | Las tareas de este plan | Comentario **`✅ Plan aprobado`** de Rodolfo en el PR en borrador |

## Decisiones que toma este plan

El requerimiento ya trae sus decisiones de diseño (la regla vive en una función de base detrás de un
recurso del DataService; el portero de WSO2 llama directo al DataService; el recálculo va en el paso
único de cambio de plan; los procesos usan el mecanismo de REQ-008; los correos los manda un proceso).
Este plan agrega solo el **cómo partirlo en tareas**:

1. **Los datos primero, después las reglas, después las pantallas** (el orden "datos → reglas →
   pantallas" de la guía §2.4): script de base → recursos del DataService → procesos del módulo →
   Contexto/barra → pantallas → pruebas.
2. **Los recursos nuevos del DataService se agrupan en cuatro tareas** (Tareas 3 a 6): el servicio de
   consumo (la parte dura, atómica y medida), los recursos de lectura + avisos pendientes + renovación,
   la ampliación del cambio de plan (recálculo), y la bonificación + columnas en listados. Cada una es
   comprobable por `./mvnw clean install` y por `curl` de pedidos directos.
3. **Los dos procesos del módulo van en una tarea propia** (Tarea 7): `renovar_cuotas` y `avisos_cuota`
   reusan el mecanismo de `vencer_planes` (REQ-008), pero tienen lógica y correos distintos; el de
   avisos además corre cada 5 minutos. Una tarea chica evita repetir el mecanismo en cada pantalla.
4. **El indicador de la barra de Tools es una tarea propia de reglas** (Tarea 8), separada de las
   pantallas, porque toca el núcleo (`perfil.php`) y depende del Contexto ampliado. Lleva la puerta de
   la Tarea 1.
5. **La bonificación y las columnas de IA de la Consola se parten entre el DataService (Tarea 6) y la
   pantalla (Tarea 10)**: el recurso con su auditoría va con los demás recursos; la ficha y los listados
   se hacen después, contra lo que el recurso ya devuelve.
6. **La barra del Portal y la columna "IA esta semana" de Usuarios son una tarea propia de pantalla**
   (Tarea 11), porque cuelgan del mismo dato del Contexto/detalle pero en dos vistas distintas y una ya
   existente (Usuarios, de REQ-007).

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Análisis de impacto barra + contrato (🔴 puerta)"] -.-> T3
  T1 -.-> T8
  T2["T2 · Script de base + vuelta atrás"] --> T3
  T3["T3 · DataService: POST /cuota/consumir (170)"] --> T4
  T4["T4 · DataService: lectura + avisos + renovar (171/172/173)"] --> T7
  T5["T5 · DataService: ampliar cambio de plan (171)"] --> T12
  T6["T6 · DataService: bonificar + columnas IA (174)"] --> T10
  T7["T7 · Procesos: renovar_cuotas + avisos_cuota (171/173)"] --> T12
  T8["T8 · Contexto + indicador barra Tools (175)"] --> T12
  T9["T9 · Pantalla Uso de IA (172)"] --> T12
  T10["T10 · Consola: ficha + columnas (174)"] --> T12
  T11["T11 · Barra Portal + columna Usuarios (175)"] --> T12
  T12["T12 · Pruebas DocTest + concurrencia + regresión"] --> T13
  T13["T13 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Análisis de impacto de la barra + contrato con el frente (🔴 núcleo)

- **Repositorio:** `traz-tools`, en `doc/v3/administracion/IMPACTO_BARRA_CUOTA_REQ011.md`.
- **Qué hace:** confirmar contra el código real el análisis que ya trae el requerimiento (sección
  "Análisis de impacto en Tools"): `application/views/layout/perfil.php` (dónde se inyecta
  `$adm_contexto` desde `Dash.php`), `traz-comp-adm/models/Contexto.php` (hoy devuelve
  `empresa`/`es_admin`/`es_super`; acá se le suma `cuota`); qué **no** cambia (las copias de
  `perfil.php` en los submódulos, `Dash.php` no cambia más); y la prueba de que si el Contexto no trae
  `cuota`, el indicador no aparece y la barra queda igual (regla 11). Cerrar en el mismo documento el
  **contrato** de la sección "Derivación al frente del agente" (recurso, entrada, salida, de dónde sale
  cada dato, qué hace el portero si el servicio no responde — la duda de ADM-UC-170).
- **Cómo se verifica:** Rodolfo aprueba el análisis (comentario en el PR) y el contrato queda acordado
  con el frente del agente. Sin esto no se tocan las Tareas 3 y 8.

### Tarea 2 — Script de base (aditivo) + vuelta atrás

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-011-cuota-agente.sql` + vuelta atrás.
- **Verificado (2026-12-04):** REQ-004 **ya creó** las dos tablas en DEV, pero con otras columnas:
  `seg.cuota_periodos` (`periodo_id`, `empr_id`, `inicio`, `fin`, `cuota`, `bonificacion`,
  `consumidas`, `avisos_enviados`; única por `empr_id, inicio`) y `seg.consumos_mcp` (`consumo_id`,
  `empr_id`, `usuario`, `herramienta`, `fecha`, `resultado`). No se renombra ni se borra nada:
  la persona queda en la columna `usuario`.
- **Qué hace (aditivo, aprobado 2026-12-04):** `doc/v3/administracion/sql/REQ-011-cuota-agente.sql` +
  vuelta atrás. Agrega **solo lo que falta**: a `seg.cuota_periodos`, `plan_id`, `aviso_umbral` y
  `aviso_total`; a `seg.consumos_mcp`, `periodo_id`; y los índices por (`empr_id`, `fecha`) y
  (`periodo_id`). **Funciones nuevas** en `seg`: `consumir_cuota(empr_id, email, herramienta)` (R5
  atómico; el correo se guarda en `usuario`), `periodo_de(empr_id, momento)`, `renovar_cuotas(momento)`
  y `recalcular_periodo(empr_id)`; y los permisos del rol de WSO2 para **ejecutarlas** e insertar en
  `seg.consumos_mcp` (comentados: el rol lo define cada ambiente). No cambia ninguna fila ni columna
  existente; no hay carga de datos.
- **Cómo se verifica:** corrido en DEV dentro de una transacción y vuelta atrás probada, dejando la
  constancia en `doc/v3/administracion/sql/REQ-011-corrida-DEV-<fecha>.md`. **Pendiente:** el script
  está escrito como borrador; falta correrlo en DEV (no hay acceso a base desde el agente).

### Tarea 3 — DataService: `POST /cuota/consumir` (ADM-UC-170)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** recurso **nuevo** `POST /cuota/consumir` que llama a `seg.consumir_cuota(...)`, con el
  cuerpo envuelto como piden los DataServices de MI para POST (`_post_cuota_consumir`). Devuelve
  `resultado` ∈ `ok`, `sin_acceso`, `plan_vencido`, `fuera_plan`, `sin_ia`, `sin_cuota`, con
  `codigo_http`, `mensaje`, `restantes` y `fin_periodo`; el DataService responde siempre 200 (el
  Gateway usa `codigo_http`). No lo llama el navegador: lo llama el portero de WSO2 por la red interna.
  Cubre **ADM-UC-170** (R5 completo: orden acceso → plan vencido → plan → IA → cuota; atómico; abre el
  período al vuelo; registra cada intento; ilimitado y cuota 0).
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de pedidos directos (ok, `sin_cuota`
  con el mensaje, `fuera_plan`, `sin_acceso`, `plan_vencido`, `sin_ia`, ilimitado, herramienta que no
  está en el catálogo). **Prueba de concurrencia** (CP-81): 20 pedidos a la vez con un lugar libre → 1
  `ok` y 19 `sin_cuota`, consumidas = tope. **Tiempo** medido en la copia de DEMO (objetivo < 50 ms).

### Tarea 4 — DataService: lectura de cuota, avisos pendientes y renovación (171/172/173)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** recursos **nuevos** de lectura y proceso: `GET /empresa/{empr_id}/cuota` (período en
  curso), `GET /empresa/{empr_id}/cuota/detalle/{periodo_id}` (por día, persona y herramienta; el
  módulo arma el CSV con el mismo detalle sin paginar), `GET /empresa/{empr_id}/cuota/periodos`
  (últimos 6), `POST /cuota/renovar` (→ `seg.renovar_cuotas`, para el proceso diario),
  `GET /cuota/avisos-pendientes` y `PUT /cuota/aviso-enviado` (para el proceso de avisos). Cubre la
  parte de datos de **ADM-UC-171** (renovación), **ADM-UC-172** (Uso de IA) y **ADM-UC-173** (avisos).
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de cada recurso (período en curso,
  detalle agrupado, últimos 6, renovar no duplica al correrlo dos veces, avisos pendientes y marcarlos
  enviados).

### Tarea 5 — DataService: ampliar `PUT /consola/empresa/plan` (ADM-UC-171)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (recurso **existente** de REQ-008/REQ-010; solo
  se agrega, no se cambia lo que ya hace).
- **Qué hace:** en la misma operación del cambio de plan (cambio directo, pedido aprobado y registro),
  llamar a `seg.recalcular_periodo(empr_id)`: el período en curso toma la cuota y el fin del plan nuevo
  (la próxima renovación del plan nuevo después de ahora), sin descontar lo consumido. Cubre
  **ADM-UC-171** (cambio de plan a mitad de período, pedido aprobado) y cierra la duda que REQ-008 dejó
  en ADM-UC-113.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de un cambio de plan semanal→mensual
  (período en curso pasa a cuota y fin nuevos, consumidas intactas), y a un plan con cuota 0 (R5
  responde `sin_ia` desde ese momento). Requiere REQ-010 "Hecho" (riesgo de secuencia).

### Tarea 6 — DataService: bonificación + columnas de IA en listados (ADM-UC-174)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (recursos **nuevos** y **ampliaciones**).
- **Qué hace:** recurso **nuevo** `PUT /consola/empresa/cuota/bonificacion` (solo superusuario; cantidad
  entero > 0; suma a la bonificación del período en curso —si no hay, lo abre—; auditoría
  `cuota.bonificar` con cantidad y motivo). Ampliar `GET /consola/empresas` y `GET /consola/personas`
  (REQ-008) con la columna "IA (período)", y `GET /empresa/{empr_id}/personas` (REQ-007) con "IA esta
  semana". Cubre **ADM-UC-174** (bonificar y uso en listados) y la parte de IA de RF-27/CP-26 que
  REQ-008 dejó para acá.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de bonificación (403 sin superusuario,
  cantidad 0 o texto, empresa bloqueada vuelve a tener consultas, auditoría con cantidad y motivo) y de
  los listados con la columna.

### Tarea 7 — Procesos del módulo: `renovar_cuotas` y `avisos_cuota` (171/173)

- **Repositorio:** `traz-comp-adm`, `controllers/Procesos.php` (mismo mecanismo que `vencer_planes` de
  REQ-008).
- **Qué hace:** dos procesos por línea de comandos. `renovar_cuotas` (diario, 00:05 **[SUPUESTO]**)
  llama a `POST /cuota/renovar` y deja en el log cuántos períodos abrió y si algo falló. `avisos_cuota`
  (cada 5 minutos **[SUPUESTO]**) toma los avisos pendientes (`GET /cuota/avisos-pendientes`), manda
  los correos a los administradores (asuntos "Usaste el 80 % de tu cuota de IA" y "Usaste toda tu cuota
  de IA", cuerpo **[SUPUESTO]** con consumidas, cuota, renovación y enlace a Uso de IA; mecanismo de
  correo de REQ-003) y los marca enviados (`PUT /cuota/aviso-enviado`); un correo fallido se reintenta
  y no frena el consumo. Cubre **ADM-UC-171** (proceso diario) y **ADM-UC-173** (avisos).
- **Cómo se verifica:** `phpcs` PHP 5.6; por CLI `php index.php traz-comp-adm/procesos/renovar_cuotas` y
  `.../avisos_cuota` en DEV (abre lo que falta, no duplica, manda los correos una vez, reintenta un
  fallido, no avisa a ilimitado/sin IA).

### Tarea 8 — Contexto ampliado + indicador en la barra de Tools (ADM-UC-175)

- **Repositorio:** `traz-comp-adm` (`models/Contexto.php`) y `traz-tools`
  (`application/views/layout/perfil.php`, núcleo — con la puerta de la Tarea 1 aprobada).
- **Qué hace:** el Contexto suma `cuota` (consumidas, cuota + bonificación o ilimitado / sin IA,
  período "esta semana"/"este mes" y estado), solo para administradores. La barra de Tools muestra
  "🤖 <N>/<M>" (o "🤖 <N>" si ilimitado) al lado de "🏢 Mi empresa", solo si es administrador, y lleva
  a Uso de IA; si el Contexto falla o no trae `cuota`, el indicador no aparece y la barra queda igual
  (regla 11). `data-testid` `adm-tools-cuota`. Cubre **ADM-UC-175**.
- **Cómo se verifica:** `phpcs`; ADM-UC-175 en verde (con administrador, sin administrador, con el
  Contexto caído); `npm run doctest -- regresion` en verde (no rompe la barra en las demás pantallas).

### Tarea 9 — Pantalla Uso de IA del Portal (ADM-UC-172)

- **Repositorio:** `traz-comp-adm`. `portal/uso-ia`, vista del Portal; menú lateral "🤖 Uso de IA" bajo
  "Plan y consumo" (`data-testid` `adm-portal-menu-uso-ia`).
- **Qué hace:** título "Uso de IA" y "Consultas de IA de tu empresa en el período del plan <plan>."
  **[SUPUESTO]**; "⬇ Exportar CSV"; la tarjeta con sus cinco estados (`normal`, `aviso`, `bloqueado`,
  `sin_ia`, `ilimitado`); en bloqueado, "🤖 Lo que ve el usuario en Claude cuando no hay cuota" con el
  mensaje de `sin_cuota`; "Por día", "Por persona", "Por herramienta" (con el ícono del plan si es de
  otro plan) y "Períodos anteriores" (con "bloqueado <N> días"). "Pedir cambio de plan" y la
  comparativa del estado sin IA llevan a Plan (REQ-010). Todos los `data-testid` de la tabla del
  requerimiento. Comparar campo por campo contra `doc/v3/dnato/mockups/empresa-uso-ia.html`. Cubre
  **ADM-UC-172**.
- **Cómo se verifica:** `phpcs`; ADM-UC-172 en verde (cinco estados, por persona/herramienta, exportar
  CSV, no administrador ve "No tenés permiso"); comparación maqueta vs pantalla.

### Tarea 10 — Consola: ficha, bonificación y columnas (ADM-UC-174)

- **Repositorio:** `traz-comp-adm`. Sobre la ficha y los listados de REQ-008.
- **Qué hace:** tarjeta "IA este período" ("<N> / <M>" y "renueva <día> <fecha> · <K> bonificadas");
  bloque "Otorgar consultas de IA extra" (Cantidad, Motivo, "Bonificar", "Queda en la auditoría y se
  avisa por correo al administrador."); historial "Uso de IA · últimos 6 períodos"; pestaña "Uso de IA"
  (la pantalla del Portal en solo lectura, para esa empresa) **[SUPUESTO]**; columnas "IA (período)" en
  Empresas (`adm-empresa-ia`) y "IA período" en Usuarios de la plataforma (`adm-persona-ia`). Cubre
  **ADM-UC-174** (bonificar, uso en listados, mensajes).
- **Cómo se verifica:** `phpcs`; ADM-UC-174 en verde (bonificar 5 a una empresa bloqueada, cantidad
  inválida, no superusuario, columnas en los listados).

### Tarea 11 — Barra del Portal + columna "IA esta semana" de Usuarios (ADM-UC-175)

- **Repositorio:** `traz-comp-adm`. Sobre el Portal (barra) y `portal_usuarios.php` (REQ-007).
- **Qué hace:** indicador del Portal "🤖 <N>/<M> esta semana" (o "este mes") `adm-portal-cuota`; la
  columna "IA esta semana"/"IA este mes" en Usuarios del Portal (`adm-usuarios-ia`) con las consultas
  `ok` de cada persona en el período en curso. Cubre **ADM-UC-175** (barra del Portal y Usuarios).
- **Cómo se verifica:** `phpcs`; ADM-UC-175 en verde (indicador semanal/mensual, ilimitado, columna por
  persona).

### Tarea 12 — Pruebas DocTest (derivados) + concurrencia + regresión

- **Repositorio:** `traz-tools` (`doctest/`). Escribir el `derivados.test_e2e` de ADM-UC-170 a 175 y sus
  specs (`doctest/tests/e2e/specs/adm/`), los page objects que falten y los `data-testid` que aún no
  estén. La prueba de concurrencia (CP-81) y la del tiempo (< 50 ms) se documentan aparte (pedidos
  directos al recurso, no por navegador).
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión);
  `typecheck` y `validate:catalog` en verde. ⚠️ Ver el riesgo de "DocTest no corrible en local" abajo.

### Tarea 13 — Cierre: revisar, mover el puntero y abrir los PR

- **Qué hace:** secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última corrida
  DocTest, mover el puntero del submódulo y abrir los PR (módulo primero, después `traz-tools`) con
  enlace cruzado; completar la descripción con los resultados reales. Aviso para el despliegue: el
  script sube los DataServices pero no las APIs; este requerimiento **no agrega APIs**. Las dos tareas
  programadas (`renovar_cuotas` y `avisos_cuota`) se instalan aparte en cada servidor, como la de
  REQ-008.

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🔴 **REQ-011 está en Borrador** (dudas sin contestar, análisis de impacto sin aprobar, contrato sin acordar) | Alta | No se programa hasta "Listo para Pablo"; este plan es solo para revisión |
| 🔴 **Depende de REQ-010** (el `PUT /consola/empresa/plan` ampliado del que cuelga el recálculo) | Alta | Esperar a REQ-010 "Hecho" antes de la Tarea 5; confirmar la secuencia con Rodolfo |
| 🔴 **Núcleo: barra de Tools** — se agrega el indicador a `perfil.php`, que se ve en todas las pantallas | Alta | Análisis de impacto (Tarea 1) aprobado; si el Contexto no trae `cuota`, el indicador no aparece y la barra queda igual; DocTest `regresion` en verde |
| 🔴 **Núcleo: cambio de plan** — se amplía `PUT /consola/empresa/plan` (recurso en uso) | Alta | Solo se agrega (recálculo), en la misma operación; ADM-UC-111/113 de REQ-008 en verde |
| **Base aditiva**: funciones nuevas en `seg` (consumo atómico) | Media | Lo decide el equipo; script con vuelta atrás probada en DEV |
| **Concurrencia** (20 llamadas, una pasa) | Media | Función "sumar 1 si cabe" en una sola sentencia dentro de la transacción; prueba explícita CP-81 |
| **Tiempo del servicio (< 50 ms)** | Media | Se mide en la copia de DEMO; si no llega, se lleva a revisión de la función |
| **Índice `README.md` desincronizado** ("ADM-UC-170 a 189" pero solo existen 170-175) | Baja | Anotar y confirmar con Rodolfo al cierre (igual que REQ-010) |
| **El correo de la persona no está en los claims del JWT** (ADR-009 mapea `empr_id` y `empr_id_mysql`) | Media | Es la duda de ADM-UC-170: el frente del agente agrega el mapeo del claim; sin correo, `sin_acceso` |
| **DocTest no corrible en local** (sin Apache local + MI; `validate:catalog` con `spawn EPERM`) | Alta | Correr en un entorno con Apache + MI; `./mvnw clean install` en verde (ver `REQ-009-PRUEBAS.md`) |

## Dudas abiertas

Las dudas completas están en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-170..175.yaml`);
las contesta Rodolfo antes de validar. Las que más afectan a este plan:

- **Contrato con el frente** (ADM-UC-170): el correo de la persona no está en los claims que el APIM
  pasa hoy al MI; y qué hace el portero de WSO2 si el servicio no responde (dejar pasar vs frenar). Se
  cierran en la Tarea 1, antes de construir el servicio.
- **Empresas sin plan hasta M-3** (ADM-UC-170): propuesta — sin plan = ilimitado, para que nadie pierda
  el agente el día que se enganche el freno.
- **R2 vs `fuera_plan`** (ADM-UC-170): herramienta en el plan pero sin activar o sin acceso para el rol.
  Propuesta — responde `fuera_plan` sin el plan; no se agrega un resultado nuevo.
- **Código de `plan_vencido`** (ADM-UC-170): propuesta — 403, como los demás rechazos de plan.
- **Hora y mecanismo de la renovación** (ADM-UC-171): propuesta — 00:05 de San Juan, en la misma tarea
  programada que el vencimiento de REQ-008 (un mecanismo para los procesos del módulo, no `psql`
  directo).
- **"bloqueado <N> días"** (ADM-UC-172): propuesta — días enteros entre el tope y el fin del período,
  redondeado hacia arriba.
- **El correo "al cruzar" el umbral** (ADM-UC-173): la base y el portero no mandan correos; propuesta —
  un proceso del módulo cada 5 minutos (el correo llega con hasta 5 minutos de demora).
- **Tope de bonificación** (ADM-UC-174): propuesta — sin tope, con confirmación si supera la cuota del
  plan; no se bonifica a ilimitado ni sin IA.
- **Indicador con cuota 0** (ADM-UC-175): propuesta — no se muestra; y las copias de `perfil.php` en los
  submódulos quedan como hoy (se igualan cuando se unifiquen las barras, T-3).

> ℹ️ **Observación menor:** el índice `README.md` anota REQ-011 con "Casos ADM-UC-170 a 189", pero el
> requerimiento y el catálogo solo traen **ADM-UC-170 a 175** (los siguientes no están escritos). No
> bloquea el plan, pero conviene corregir el rango en el índice.

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
- 🚫 **No se modifica** `Dash.php` (el Contexto se pide desde REQ-004 y no cambia más), las copias de
  `perfil.php` en los submódulos, ni el freno técnico por minuto de WSO2 (queda fuera, frente del
  agente). Nada nuevo va directo a la base: los procesos usan recursos del DataService aunque corran por
  línea de comandos.
- 🔴 **Núcleo** (`perfil.php` de Tools y el recurso de cambio de plan): solo con la puerta de la Tarea 1
  aprobada y el recurso ampliado sin cambiar lo que ya hace.
- 🗄️ **Base aditiva**: columnas/funciones nuevas + índices en `seg`; nada existente cambia, sin carga de
  datos.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-011]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...` — bonificaciones, cada corrida de los procesos
  (períodos abiertos, avisos mandados, fallas) y los rechazos de las pantallas. Cada consumo **no** va
  al log de PHP: queda en `seg.consumos_mcp`.
- 📋 **Maquetas**: `doc/v3/dnato/mockups/empresa-uso-ia.html` (Uso de IA), `tools-barra-superior.html`
  (indicador) y `consola-empresa-ficha.html` (bonificación); comparar campo por campo al terminar cada
  pantalla (regla de Pablo). Si la maqueta pide algo que todavía no existe (otro requerimiento), dejar
  el lugar con "—" y avisarlo.
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas de DocTest en rojo y
  los despliegues que hubo que volver atrás.
