# REQ-013 · Módulo Administración — Plan de trabajo

Plan de Pablo para la **Auditoría y uso** de la Consola, la **Actividad** del Portal, el **Inicio** del
Portal con sus avisos, el **registro de accesos** por empresa y las mejoras al **tablero del
Administrador de Tools** (T-1). Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> ⚠️ **Estado (2026-12-08):** REQ-013 figuraba **"Borrador, escrito por adelantado"**. Por indicación de
> Pablo (PM) se **sacó de borrador** hoy: los casos ADM-UC-210 a 218 pasaron a `estado: validado`
> (`fecha_validacion: 2026-12-08`, `dudas: []`) y el índice lo pasa a **"Listo para Pablo"**. Las dudas
> se resolvieron **con supuestos de Pablo** (sección "Supuestos de las dudas"); Rodolfo puede confirmarlas
> o ajustarlas en su revisión del plan. **No se programa** hasta el comentario **`✅ Plan aprobado`** de
> Rodolfo.

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | La pantalla **Auditoría y uso** de la Consola (`consola/auditoria`), la **Actividad** del Portal (`portal/actividad`), el **Inicio** del Portal (`portal`), la ampliación del **Contexto** (plan, lugares, pedido, avisos) y los modelos de datos nuevos. |
| **`traz-tools`** | Los **recursos nuevos** en `ADMDataService.dbs` (`GET /consola/auditoria`, `GET /consola/uso/{anio_mes}`, `GET /empresa/{empr_id}/actividad`, `POST /acceso`, `GET /empresa/{empr_id}/resumen`, `GET /empresa/{empr_id}/avisos`), la **ampliación** de `GET /empresa/{empr_id}/personas` (Último acceso), el **script de base** (`seg.accesos` + índices en `seg.auditoria`), del núcleo **`application/controllers/Dash.php`** y **`application/views/dashboard/admin_dashboard.php`**, `doctest/` y el **puntero** del submódulo. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-013-actividad-auditoria`**, desde `develop`.
- **traz-tools**: el plan abre un **PR en borrador** a `develop`; no se programa hasta el **`✅ Plan aprobado`**.
- **traz-comp-adm**: PR a `develop` del módulo, se une primero; después se mueve el puntero en `traz-tools`.

## Dependencias con otros requerimientos

| Requerimiento | Estado hoy (`README.md`) | Qué necesita REQ-013 de él |
|---|---|---|
| REQ-002 · esqueleto | Hecho | Controlador base, Portal, Consola, Inicio vacío (que acá se llena) |
| REQ-004 · base y atributos | Hecho | `seg.auditoria`, servicio Contexto, `Dash::index` con Contexto |
| REQ-005 · catálogo y planes | Hecho | Acciones `plan.*`, aviso de restricción (`plan.funcionalidad.quitar`, `plan.editar`) |
| REQ-006 · funcionalidades | Hecho | Funcionalidades activas, ícono del plan |
| REQ-007 · usuarios/roles | Hecho | Personas, lugares, invitaciones, "Último acceso" (que acá pasa a ser por empresa) |
| REQ-008 · consola de empresas | Hecho | Ficha, Usuarios de la plataforma, botón "📜 Ver actividad" (que acá aparece) |
| REQ-010 · plan y pedidos | Hecho | Plan y pedido pendiente |
| REQ-011 · cuota del agente | **Borrador (no desplegado)** | `seg.consumos_mcp`, `seg.cuota_periodos`, cuota en el Contexto |
| REQ-012 · visibilidad | Hecho | `funcionalidad.interes`, `plan.*` de los últimos requisitos |

> ⚠️ **Riesgo de secuencia (igual que REQ-012 con REQ-010):** REQ-013 cuelga de REQ-011 para el aviso
> "cuota agotada", la columna "IA usadas / cuota" de Uso y las tarjetas de IA del Inicio y del tablero.
> REQ-011 sigue **sin desplegar**. Se programa todo REQ-013, pero las piezas de cuota se guardan con "—"
> o se verifican contra lo que ya exista en DEV; el verde completo de esas piezas espera a REQ-011 "Hecho".

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Análisis de impacto en Tools** | `Dash.php` (`dashboard()` e `index()` con el registro de acceso) y `admin_dashboard.php`. Qué cambia, qué no, qué se rompe y la caída a "lo de hoy". La tabla ya está en el requerimiento; se confirma contra el código real | Rodolfo lo aprueba **antes** de la Tarea 10 (y de cualquier toque a `Dash.php`/`admin_dashboard.php`) |
| **Decisión de base aditiva** | La tabla nueva `seg.accesos` y los índices nuevos en `seg.auditoria` | Lo decide el equipo (regla de Rodolfo del 2026-11-10). Va en el script de la Tarea 2, con vuelta atrás |
| **Plan aprobado** | Las tareas de este plan | Comentario **`✅ Plan aprobado`** de Rodolfo en el PR en borrador |

## Decisiones que toma este plan

El requerimiento ya trae sus decisiones de diseño (una auditoría con dos vistas; el acceso en
`Dash::index`; los avisos en el Contexto; un recurso de resumen; caída del tablero a lo de hoy; los KPI no
se tocan). Este plan agrega solo el **cómo partirlo en tareas**:

1. **Datos → reglas → pantallas**: script de base → recursos del DataService → pantallas del módulo →
   Contexto/tablero → pruebas.
2. **Los recursos nuevos se agrupan en cinco tareas** (Tareas 3 a 6): auditoría + actividad (el grueso de
   lectura), el acceso, el uso por mes, y el resumen + avisos (que cuelgan de REQ-011).
3. **El tablero de Tools es una tarea propia de reglas** (Tarea 10), separada de las pantallas, porque toca
   el núcleo (`Dash.php` + `admin_dashboard.php`) y lleva la puerta de la Tarea 1.
4. **Inicio y avisos van juntos** (Tarea 9) porque comparten el Contexto ampliado y la pantalla se arma
   sobre lo que devuelve.

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Análisis de impacto tablero + cerrar supuestos (🔴)"] -.-> T3
  T1 -.-> T10
  T2["T2 · Script de base: seg.accesos + índices (aditivo)"] --> T3
  T3["T3 · DataService: auditoría + actividad (210/211/214)"] --> T7
  T3 --> T8
  T4["T4 · DataService: POST /acceso + Último acceso (213)"] --> T10
  T5["T5 · DataService: uso por mes (212)"] --> T7
  T6["T6 · DataService: resumen + avisos (215/216, REQ-011)"] --> T9
  T6 --> T10
  T7["T7 · Consola: Auditoría y uso (210/212)"] --> T11
  T8["T8 · Portal: Actividad (214)"] --> T11
  T9["T9 · Portal: Inicio + avisos (215/216)"] --> T11
  T10["T10 · Contexto + tablero de Tools (217/218, núcleo)"] --> T11
  T11["T11 · Pruebas DocTest + regresión"] --> T12
  T12["T12 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Análisis de impacto en Tools + cerrar supuestos (🔴 núcleo)

- **Repositorio:** `traz-tools`, en `doc/v3/administracion/IMPACTO_TABLERO_REQ013.md`.
- **Qué hace:** confirmar contra el código real el análisis de la sección "Análisis de impacto en Tools":
  `Dash::dashboard()` (líneas 57-97), `Dash::index()` (18-48, registro de acceso), `admin_dashboard.php`
  (tarjeta, píldora, módulos, actividad) y qué **no** cambia (`config/dashboard.php`, `Dashs.php`, los
  KPI, `Admin.php:497`, `Dash::kpi/kpiMan/cambiarDeEmpresa`). Dejar claro que el registro de acceso lo
  paga **toda** persona al entrar (un POST por sesión y empresa) y que, si el Contexto no responde, el
  tablero se ve **exactamente como hoy**. Cerrar los supuestos de la sección "Supuestos de las dudas".
- **Cómo se verifica:** Rodolfo aprueba el análisis (comentario en el PR). Sin esto no se tocan las
  Tareas 3 y 10.

### Tarea 2 — Script de base (aditivo) + vuelta atrás

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-013-actividad-auditoria.sql` + vuelta
  atrás.
- **Qué hace:** crear `seg.accesos` (`acce_id`, `email`, `empr_id`, `fecha` UTC; índices por
  (`empr_id`,`fecha`) y (`email`,`empr_id`)) y agregar los índices de `seg.auditoria` (por `fecha` desc,
  (`empr_id`,`fecha`), (`accion`,`fecha`), (`quien`,`fecha`)). Solo inserción desde la app; no cambia
  filas ni columnas; sin carga de datos.
- **Cómo se verifica:** corrido en DEV dentro de una transacción y vuelta atrás probada
  (`doc/v3/administracion/sql/REQ-013-corrida-DEV-<fecha>.md`).

### Tarea 3 — DataService: auditoría + actividad (ADM-UC-210/211/214)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** recurso **nuevo** `GET /consola/auditoria` (empresa, grupo de acción, persona, desde,
  hasta, página; paginado en el servidor, más nuevo primero) y `GET /empresa/{empr_id}/actividad` (misma
  auditoría filtrada por la empresa de la sesión + las restricciones del plan actual de la empresa; con
  `limite` para el tablero). Ninguno cambia ni borra filas. Cubre **ADM-UC-210**, la parte de datos de
  **ADM-UC-211** (que la prueba recorre) y **ADM-UC-214**.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de cada filtro, del paginado, del límite
  y del caso "acción sin empresa".

### Tarea 4 — DataService: `POST /acceso` + Último acceso (ADM-UC-213)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs`.
- **Qué hace:** recurso **nuevo** `POST /acceso` (inserta una fila por sesión y empresa; el controlador
  lo llama una vez) y **ampliar** `GET /empresa/{empr_id}/personas` con el último acceso **a esa empresa**
  (`seg.accesos`), con `last_login` de respaldo para quien no tiene registros. Cubre **ADM-UC-213**.
- **Cómo se verifica:** `./mvnw clean install`; `curl` de alta de acceso y de la columna (persona con
  acceso, persona sin acceso que muestra `last_login`).

### Tarea 5 — DataService: uso por mes (ADM-UC-212)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs`.
- **Qué hace:** recurso **nuevo** `GET /consola/uso/{anio_mes}`: una fila por empresa (no dada de baja)
  del mes elegido — usuarios activos (entraron en el mes), accesos, IA usadas/cuota (con "—" hasta
  REQ-011) y "Más usado" vacío ("—"). Ordenado por accesos desc. Cubre **ADM-UC-212**.
- **Cómo se verifica:** `./mvnw clean install`; `curl` del mes actual, de otro mes sin datos y del orden.

### Tarea 6 — DataService: resumen + avisos (ADM-UC-215/216)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs`.
- **Qué hace:** recursos **nuevos** `GET /empresa/{empr_id}/resumen` (plan, lugares, pedido pendiente y
  cuota en una sola lectura) y `GET /empresa/{empr_id}/avisos` (restricciones del plan e invitaciones sin
  aceptar de los últimos 30 días). La parte de cuota depende de REQ-011. Cubre la parte de datos de
  **ADM-UC-215** y **ADM-UC-216**.
- **Cómo se verifica:** `./mvnw clean install`; `curl` del resumen y de los avisos (cada tipo).

### Tarea 7 — Módulo: Consola → Auditoría y uso (ADM-UC-210/212)

- **Repositorio:** `traz-comp-adm`. `consola/auditoria` + menú lateral "📜 Auditoría y uso".
- **Qué hace:** dos pestañas (Auditoría y Uso), filtros en el servidor, "⬇ CSV" (de la pestaña abierta),
  pie con el total, y los accesos "📜 Ver actividad" (filtra persona) y la pestaña "Actividad" de la ficha
  (filtra empresa). Todos los `data-testid` de la tabla del requerimiento. Comparar contra
  `doc/v3/dnato/mockups/consola-auditoria.html`. Cubre **ADM-UC-210** y **ADM-UC-212**.
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-210 y ADM-UC-212 en verde (filtros, CSV, "llegaste desde",
  sin permiso para no superusuario); comparación maqueta vs pantalla.

### Tarea 8 — Módulo: Portal → Actividad (ADM-UC-214)

- **Repositorio:** `traz-comp-adm`. `portal/actividad` + menú "📜 Actividad".
- **Qué hace:** la auditoría filtrada por la empresa de la sesión, en lenguaje de usuario, con el
  superusuario como "Trazalog", los filtros de la maqueta, "⬇ CSV" y pie. Todos los `data-testid`.
  Comparar contra `doc/v3/dnato/mockups/empresa-auditoria.html`. Cubre **ADM-UC-214**.
- **Cómo se verifica:** `phpcs`; ADM-UC-214 en verde (textos, "Trazalog", filtros, sin permiso).

### Tarea 9 — Módulo: Portal → Inicio + avisos (ADM-UC-215/216)

- **Repositorio:** `traz-comp-adm`. `portal` (Inicio) + el Contexto ampliado.
- **Qué hace:** "Hola, <nombre>", los dos botones, las tres tarjetas (Plan, Lugares, IA), el pedido
  pendiente, "Requiere tu atención" con los avisos del Contexto y los accesos. Todos los `data-testid`.
  Comparar contra `doc/v3/dnato/mockups/inicio-admin.html`. Cubre **ADM-UC-215** y **ADM-UC-216**.
- **Cómo se verifica:** `phpcs`; ADM-UC-215 y ADM-UC-216 en verde (tarjetas, avisos por tipo, sin KPIs,
  "← Ir a Tools", sin permiso).

### Tarea 10 — Contexto ampliado + tablero de Tools (ADM-UC-217/218, núcleo)

- **Repositorio:** `traz-comp-adm` (`models/Contexto.php`) y `traz-tools`
  (`application/controllers/Dash.php`, `application/views/dashboard/admin_dashboard.php` — con la puerta
  de la Tarea 1 aprobada).
- **Qué hace:** el Contexto suma `plan`, `lugares`, `pedido` y `avisos` (solo administradores, modo
  completo). El tablero muestra la tarjeta "Tu plan y uso", la píldora y "Suscripción" con el plan real,
  los módulos con funcionalidades activas y "Últimos movimientos" (5 filas). Si el Contexto falla, el
  tablero queda **exactamente como hoy**. `Dash::index` registra el acceso (una vez por sesión y empresa).
  Cubre **ADM-UC-217** y **ADM-UC-218**.
- **Cómo se verifica:** `phpcs`; ADM-UC-217/218 en verde (tarjeta, plan real, módulos, actividad, caída a
  lo de hoy); `npm run doctest -- regresion` en verde (no rompe el tablero ni el login).

### Tarea 11 — Pruebas DocTest (derivados) + regresión

- **Repositorio:** `traz-tools` (`doctest/`). Escribir el `derivados.test_e2e` de ADM-UC-210 a 218 y sus
  specs (`doctest/tests/e2e/specs/adm/`), page objects y `data-testid` que falten.
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión); `typecheck` y
  `validate:catalog` en verde. ⚠️ Riesgo "DocTest no corrible en local" (ver abajo).

### Tarea 12 — Cierre: revisar, mover el puntero y abrir los PR

- **Qué hace:** secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última corrida
  DocTest, mover el puntero del submódulo y abrir los PR (módulo primero, después `traz-tools`) con enlace
  cruzado. Aviso para el despliegue: el script sube los DataServices pero no las APIs; este requerimiento
  **no agrega APIs** ni tareas programadas.

---

## Supuestos de las dudas (resueltos por indicación de Pablo, 2026-12-08)

Cada "Propuesta" del caso se tomó como supuesto; Rodolfo puede ajustarlos en su revisión.

| Caso | Duda | Supuesto adoptado |
|---|---|---|
| ADM-UC-210 | Filtro de persona desde "Ver actividad" | La historia completa: `quien` = la persona **o** `identificador` = su correo |
| ADM-UC-210 | `empresa.bloquear` vs `empresa.suspender` | Manda la especificación: `empresa.suspender` |
| ADM-UC-210 | Filtro de fechas | Dos campos Desde/Hasta, vacíos por defecto |
| ADM-UC-210 | Tope de exportación | Sin tope en este requerimiento (como REQ-008) |
| ADM-UC-211 | Quién en acciones de sistema (`empresa.vencer_plan`) | `sistema` (sin correo); en Actividad se muestra "Trazalog" |
| ADM-UC-211 | Depende de REQ-004 a REQ-012 | La prueba recorre solo las acciones de los requerimientos construidos y lista las que faltan |
| ADM-UC-212 | "Más usado" | Se muestra "—"; el registro por opción va en un requerimiento aparte (H-123/T-5) |
| ADM-UC-212 | Usuarios activos | Los que entraron en el mes (uso, no padrón) |
| ADM-UC-212 | Columna IA | Lo consumido en el mes; cuota del período en curso solo para el mes actual |
| ADM-UC-213 | Dónde se registra el acceso | En `Dash::index` (no toca DNATO, cubre el cambio de empresa) |
| ADM-UC-213 | "Último acceso" por empresa | Sí, con `last_login` de respaldo |
| ADM-UC-213 | Cuánto se guardan los accesos | 5 años, como la auditoría |
| ADM-UC-214 | Restricciones del plan sin empresa | Se muestran las del plan que la empresa tiene hoy |
| ADM-UC-214 | Qué no ve el administrador | Ni `perfil.password`, ni variables, ni catálogo |
| ADM-UC-214 | "Trazalog" en vez del correo | Se acepta (no expone correos internos) |
| ADM-UC-215 | Ubicación del pedido pendiente | Una línea debajo de la tarjeta Plan |
| ADM-UC-215 | Acceso "Cargas masivas" | Aparece cuando exista REQ-014 |
| ADM-UC-215 | "Sumar solo lo nuevo" | No repite el conteo de usuarios ni los KPI |
| ADM-UC-216 | Vencimiento/plan vencido en el Inicio | Sí; el tope no (ya lo dice Lugares) |
| ADM-UC-216 | Descartar avisos | No; se van solos a los 30 días o al resolverse |
| ADM-216 | Restricciones de tope/cuota | Los tres avisos, con textos propios |
| ADM-UC-216 | Antelación del vencimiento | 7 días (igual que REQ-008) |
| ADM-UC-217 | Ubicación de la tarjeta | Fila a todo el ancho entre el saludo y las tres cajas |
| ADM-UC-217 | Aterrizaje vs Contexto | Se acepta hasta resolver ADM-UC-032 |
| ADM-UC-217 | "Usuarios generados" vs "Lugares" | Dejar "Usuarios generados" como está; decidir después |
| ADM-UC-218 | Códigos de módulo | El tablero usa los códigos del catálogo; la config solo pone colores/nombres |
| ADM-UC-218 | Empresa sin funcionalidades activas | Los tres módulos de siempre |
| ADM-UC-218 | Línea de tiempo | Una lista con las 5 últimas acciones (no por módulo) |

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🔴 **Depende de REQ-011** (cuota en el Contexto, `seg.consumos_mcp`/`seg.cuota_periodos`) | Alta | Programar todo; las piezas de cuota con "—" hasta REQ-011 "Hecho"; confirmar la secuencia con Rodolfo |
| 🔴 **Núcleo: tablero de Tools** (`Dash.php`, `admin_dashboard.php`) | Alta | Análisis de impacto (Tarea 1) aprobado; caída a "lo de hoy" si el Contexto falla; DocTest `regresion` |
| 🔴 **Núcleo: registro de acceso** en `Dash::index` (un POST por sesión y empresa) | Media | Solo se registra si la sesión no marca esa empresa; si falla, no pasa nada visible |
| **Base aditiva** (`seg.accesos` + índices) | Media | Lo decide el equipo; script con vuelta atrás en DEV |
| **Índices de `seg.auditoria`** | Media | Aditivos; no cambian filas |
| **Volumen de auditoría** (filtros < 2 s con 10.000 filas) | Media | Índices nuevos + paginado en el servidor; se mide en DEV |
| **DocTest no corrible en local** (sin Apache + MI) | Alta | Correr en un entorno con la pila completa; `./mvnw clean install` en verde |
| **Los supuestos no los confirmó Rodolfo** | Media | Están en el plan para que Rodolfo los ajuste antes de aprobar |

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
- 🚫 **No se modifica** `application/config/dashboard.php` (respaldo), `Dashs.php`, `Admin.php:497`, el JS
  de KPI, `kpi.*`, `ToolsKPIDataService`, `Dash::kpi/kpiMan/cambiarDeEmpresa`. Nada nuevo va directo a la
  base: todo pasa por `ADMDataService` con `wso2()`.
- 🔴 **Núcleo** (`Dash.php` y `admin_dashboard.php`): solo con la puerta de la Tarea 1 aprobada.
- 🗄️ **Base aditiva**: tabla `seg.accesos` + índices en `seg.auditoria`; nada existente cambia.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-013]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...`; en `Dash.php` con `#TRAZA | CORE | Dash | ...`.
  Se registran rechazos, exportaciones y fallas del Contexto/registro de accesos.
- 📋 **Maquetas**: `consola-auditoria.html`, `empresa-auditoria.html`, `inicio-admin.html` y el tablero
  de Tools; comparar campo por campo al terminar cada pantalla (regla de Pablo).
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas rojas y los despliegues
  que hubo que volver atrás.

## Métricas de cierre (2026-12-09)

| Qué | Resultado |
|---|---|
| Tareas con más de dos intentos | Ninguna en la implementación. La corrida completa de DocTest se intentó en cada tarea y siempre cortó en el ingreso por la pila local caída. |
| Escalamientos a Pro o a Claude | Ninguno. |
| Test-gap abiertos | ADM-UC-211 sin recorrido real de acciones; ADM-UC-213 sin prueba contra la base (solo contrato); pruebas funcionales de pantalla escritas y sin correr por falta de Apache/MI/BPM. |
| Devoluciones de Rodolfo | Ninguna todavía: el plan está aprobado y falta su revisión del PR. |
| Corridas de DocTest en rojo | Todas las completas locales, siempre por el ingreso (MI/BPM caídos), no por las pruebas de REQ-013. Las 60 pruebas de contrato de ADM-UC-210 a 218 quedaron verdes. |
| Despliegues revertidos | Ninguno. |

Detalle del cierre, decisiones menores y pasos pendientes (puntero y PRs) en
`doc/v3/administracion/REQ-013-TAREA-12.md`.
