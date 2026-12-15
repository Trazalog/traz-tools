# REQ-012 · Módulo Administración — Plan de trabajo

Plan de Pablo para la **vista de presentación** de una funcionalidad de otro plan (o con el plan
vencido), el botón **"Me interesa"** que avisa al administrador, y el **contador** de "Me interesa"
del catálogo con datos reales. Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> ✅ **Estado: PLAN APROBADO el 2026-12-04.** Aprobado por Pablo (PM) junto con las propuestas a las
> dudas y el análisis de impacto del menú
> (`doc/v3/administracion/IMPACTO_MENU_PRESENTACION_REQ012.md`). Ese mismo día se registró la
> aprobación acá, en `requerimientos/README.md` y en los casos: **ADM-UC-190 a 192** quedaron
> `estado: validado`, `fecha_validacion: 2026-12-04` y `dudas: []`. REQ-012 pasa a **"En
> construcción"** y sus tareas se programan en la rama `feature/req-012-visibilidad`.
>
> ℹ️ La aprobación quedó asentada por indicación de Pablo; **no hay comentario `✅ Plan aprobado` de
> Rodolfo en GitHub** porque el plan todavía no tenía un PR abierto. Si Rodolfo pide cambios al
> revisarlo, se ajusta el plan antes de cerrar las tareas.

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | El controlador y la vista de la **vista de presentación** (`presentacion/<modulo>/<opcion>`), el botón **"Me interesa"** (registro + correo + auditoría) y el enlace desde la fila 💎 de **Funcionalidades del Portal** (REQ-006), aprobado el 2026-12-04. |
| **`traz-tools`** | Los **recursos nuevos** en `ADMDataService.dbs` (`GET /presentacion/…`, `GET /interes/…`, `POST /interes`), el **script de base** chico (índice único de `seg.intereses`), del núcleo **`application/helpers/menu_helper.php`** (la función `menu_resuelto_otro_plan()` de REQ-009 pasa a navegar), `doctest/` y el **puntero** del submódulo. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-012-visibilidad`**, desde `develop`.
- **traz-tools**: la rama sale de `develop` con el plan **ya aprobado**; el PR se abre en borrador y pasa a revisión cuando estén las tareas.
- **traz-comp-adm**: PR a `develop` del módulo, se une primero; después se mueve el puntero en `traz-tools`.

## Dependencias con otros requerimientos

REQ-012 se apoya en casi todo lo anterior. Estado verificado contra `README.md` (2026-12-04):

| Requerimiento | Estado hoy (`README.md`) | Qué necesita REQ-012 de él |
|---|---|---|
| REQ-002 · esqueleto | Hecho | Controlador base (sesión obligatoria, empresa de la sesión) para la vista |
| REQ-003 · identidad | Hecho | Mecanismo de correos (remitente `remitente_correo`) |
| REQ-004 · base y atributos | Hecho | La tabla **`seg.intereses` ya existe** (la crea REQ-004), la auditoría, `seg.menues.texto_presentacion` |
| REQ-005 · catálogo y planes | Hecho | El recurso **`GET /catalogo/intereses/{modulo}/{opcion}` ya existe** (el contador por empresa), `GET /empresa/{empr_id}/administradores`, y el catálogo ya muestra "Me interesa (N)" |
| REQ-006 · funcionalidades | Hecho | El recurso **`GET /funcionalidad-visible/{email}/empresa/{empr_id}/{modulo}/{opcion}` ya existe** (R2: si es de otro plan, motivo y plan mínimo); la fila 💎 de Funcionalidades del Portal |
| REQ-009 · menús | Hecho | La función **`menu_resuelto()`** y `menu_resuelto_otro_plan()` de `menu_helper.php`, y el **`url_presentacion`** que ya calcula `seg.menu_resuelto(...)` (`traz-comp-adm/presentacion/<módulo>/<opción>`) |
| REQ-010 · plan y pedidos | Hecho | `GET /empresa/{empr_id}/plan` (plan actual de la empresa), la pantalla Plan a la que lleva "Ver planes" |
| REQ-011 · cuota del agente | **Hecho** (verificado con DocTest en desarrollo; no se despliega en DEMO por decisión del PM) | **No hay dependencia funcional**: REQ-012 toca `menu_helper.php` y recursos distintos. Solo conviene no entrelazar las dos ramas para evitar conflictos de merge en `menu_helper.php` y `ADMDataService.dbs` |

> ℹ️ **Sin riesgo de secuencia como el de REQ-011**: todo lo que REQ-012 reutiliza (recursos de
> REQ-005/REQ-006/REQ-010 y la función de menú de REQ-009) ya está **Hecho**. La única convivencia es
> física (los dos tocan `ADMDataService.dbs` y `menu_helper.php`), no lógica.

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Pasar a "Listo para Pablo"** | ✅ **Cumplida el 2026-12-04:** casos ADM-UC-190 a 192 validados (`estado: validado`, `fecha_validacion`, `dudas: []`) y REQ-012 en "En construcción" | Antes de **cualquier** tarea (regla §2.3 / §3) |
| **Análisis de impacto en Tools** | `application/helpers/menu_helper.php`: `menu_resuelto_otro_plan()` pasa de `onclick="return false;"` a navegar con `linkTo(url_presentacion)`. **Escrito y aprobado por Pablo el 2026-12-04** en `doc/v3/administracion/IMPACTO_MENU_PRESENTACION_REQ012.md` (confirma la tabla del requerimiento contra el código real, con líneas, escape y respaldo ante `url_presentacion` vacío) | ✅ **Aprobada el 2026-12-04:** habilita la Tarea 7 y el toque a `menu_helper.php` |
| **Decisión de base aditiva** | El índice único de `seg.intereses` por (`empr_id`, `usuario`, `modulo`, `opcion`) — la tabla ya existe, solo falta el índice | ✅ **Resuelta:** el script de la Tarea 2 con vuelta atrás se corrió en DEV |
| **Plan aprobado** | Las tareas de este plan | ✅ **Aprobado el 2026-12-04** (registro en `requerimientos/README.md` y en el encabezado de este plan) |

## Decisiones que toma este plan

El requerimiento ya trae sus decisiones de diseño (el servidor decide si corresponde la vista; un
interés por persona, empresa y funcionalidad garantizado en la base; fondo genérico de relleno; el
cambio en Tools va solo en la función nueva de REQ-009). Este plan agrega solo el **cómo partirlo en
tareas**:

1. **Datos → reglas → pantallas** (guía §2.4): índice de base → recursos del DataService → vista del
   módulo → "Me interesa" → menú de Tools → contador → pruebas.
2. **Los tres recursos nuevos del DataService se parten en dos tareas** (Tareas 3 y 4): los dos de
   lectura (`/presentacion/…` y `/interes/…`) juntos, porque los dos alimentan la vista; el `POST
   /interes` aparte porque es una escritura atómica con auditoría (la parte que hay que probar contra
   toques simultáneos). Cada una comprobable por `./mvnw clean install` y por `curl`.
3. **El menú de Tools es una tarea propia de reglas** (Tarea 7), separada de las pantallas, porque
   toca el núcleo (`menu_helper.php`) y lleva la puerta de la Tarea 1.
4. **El contador (ADM-UC-192) casi no trae trabajo nuevo**: el recurso y la pantalla son de REQ-005.
   La tarea (Tarea 8) es verificar que cuenta lo que dice (filtro de empresas dadas de baja, ya
   aprobado) y probarlo con intereses reales hechos con el botón.

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Análisis de impacto menú + cerrar dudas (🔴 puerta)"] -.-> T3
  T1 -.-> T7
  T2["T2 · Script de base: índice único + vuelta atrás"] --> T4
  T3["T3 · DataService: GET /presentacion + GET /interes (190/191)"] --> T5
  T3 --> T6
  T4["T4 · DataService: POST /interes con auditoría (191)"] --> T6
  T5["T5 · Módulo: vista de presentación (190)"] --> T6
  T5 --> T9
  T6["T6 · Módulo: 'Me interesa' + correo (191)"] --> T9
  T7["T7 · menu_helper: opción sombreada navega (190, núcleo)"] --> T9
  T8["T8 · Contador del catálogo + fila 💎 (192)"] --> T9
  T9["T9 · Pruebas DocTest + regresión"] --> T10
  T10["T10 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Análisis de impacto del menú + cerrar las dudas (🔴 núcleo)

- **Repositorio:** `traz-tools`, en `doc/v3/administracion/IMPACTO_MENU_PRESENTACION_REQ012.md`.
- **Estado:** **hecha (documento) y aprobada por Pablo el 2026-12-04.** El análisis contra el código real
  ya está escrito: `menu_resuelto_otro_plan()` (hoy `onclick="return false;"`), el `url_presentacion` que
  ya calcula `seg.menu_resuelto(...)` (REQ-009), qué **no** cambia (`menu()`, `Dash.php`, `Dashs.php`,
  `layout/Admin.php`) y el respaldo ante `url_presentacion` vacío. Las dudas de los casos quedaron
  cerradas por Pablo (sección "Dudas abiertas").
- **Pendiente:** nada. La aprobación quedó registrada el 2026-12-04 en `requerimientos/README.md`, en
  el encabezado de este plan y en los casos (`dudas: []`, `estado: validado`). Si Rodolfo pide cambios
  al revisar el PR, se ajustan antes de cerrar las Tareas 3 y 7.

### Tarea 2 — Script de base (aditivo) + vuelta atrás

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-012-visibilidad.sql` + vuelta atrás.
- **Verificado (2026-12-04):** REQ-004 **ya creó** `seg.intereses` en DEV
  (`doc/v3/administracion/sql/REQ-004-base-y-atributos.sql` línea 187), con columnas `interes_id`,
  `empr_id`, **`usuario`** (no `email`, como proponía REQ-012), `modulo`, `opcion`, `fecha`, **sin
  índice único**. No se renombra ni se borra nada: la persona queda en la columna `usuario` (igual que
  hizo REQ-011 con `seg.consumos_mcp`).
- **Qué hace (aditivo):** `doc/v3/administracion/sql/REQ-012-visibilidad.sql` + vuelta atrás. Agrega
  **solo lo que falta**: el índice único por (`empr_id`, `usuario`, `modulo`, `opcion`), que es lo que
  garantiza "un interés por persona, empresa y funcionalidad" y que dos toques a la vez no dupliquen
  (CP-93). No cambia ninguna fila ni columna existente; no hay carga de datos.
- **Cómo se verifica:** corrido en DEV dentro de una transacción y vuelta atrás probada, dejando la
  constancia en `doc/v3/administracion/sql/REQ-012-corrida-DEV-<fecha>.md`.

### Tarea 3 — DataService: lectura de la vista (ADM-UC-190/191)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** dos recursos **nuevos** de lectura. `GET /presentacion/{modulo}/{opcion}` devuelve
  **solo campos del catálogo y del plan** (nombre, ícono, texto de presentación, plan mínimo y su
  ícono) — **ningún dato de la empresa** (CP-90). `GET /interes/{email}/empresa/{empr_id}/{modulo}/
  {opcion}` devuelve si la persona ya avisó y cuándo (para el "Ya avisaste el <fecha>"). La
  verificación de si corresponde la vista la hace el módulo con el recurso R2 de REQ-006 que **ya
  existe** (`GET /funcionalidad-visible/…`), no acá. Cubre la parte de datos de **ADM-UC-190** y
  **ADM-UC-191**.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de cada recurso (funcionalidad
  existente, inexistente, con y sin texto de presentación, persona que ya avisó y que no).

### Tarea 4 — DataService: `POST /interes` (ADM-UC-191)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** recurso **nuevo** `POST /interes` que inserta una fila en `seg.intereses` (empresa,
  correo→`usuario`, módulo, opción, fecha) y deja la auditoría `funcionalidad.interes` **en una
  operación**. El índice único de la Tarea 2 hace que un segundo toque (también simultáneo) no cree
  otra fila ni dispare otro correo: el recurso devuelve "ya avisaste". Cubre **ADM-UC-191** (avisar,
  no repetir, dos toques a la vez, otra persona/funcionalidad).
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` (alta, repetido → "ya avisaste", dos
  pedidos simultáneos → una sola fila, funcionalidad que la vista no mostraría → rechazado).

### Tarea 5 — Módulo: vista de presentación (ADM-UC-190)

- **Repositorio:** `traz-comp-adm`. Controlador `Presentacion.php` + vista, en
  `traz-comp-adm/presentacion/<modulo>/<opcion>` (la dirección que ya devuelve `url_presentacion`).
- **Qué hace:** pasa por el controlador base (sesión obligatoria; persona y empresa **de la sesión**).
  Verifica con R2 de REQ-006 si la funcionalidad es `otro_plan` para esa persona (o el plan está
  vencido). Según el caso muestra: la tarjeta (ícono del plan, nombre, "No está en tu plan <plan
  actual> · está incluido en el plan <plan>", texto de presentación escapado, "👍 Me interesa"), el
  fondo esfumado de relleno dibujado en el navegador, la variante "plan vencido", "ya está en tu plan"
  con "Abrir" **[SUPUESTO]**, o "no disponible" (404, sin decir por qué) **[SUPUESTO]**. Todos los
  `data-testid` de la tabla del requerimiento. Comparar campo por campo contra
  `doc/v3/dnato/mockups/vista-esfumada.html`. Cubre **ADM-UC-190**.
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-190 en verde (otro plan, plan vencido, ya en su plan,
  no corresponde, texto con código escapado, sin sesión); comparación maqueta vs pantalla; revisar en
  el navegador que la respuesta no baja datos de la empresa (CP-90).

### Tarea 6 — Módulo: "Me interesa" + correo + auditoría (ADM-UC-191)

- **Repositorio:** `traz-comp-adm`. Sobre la vista de la Tarea 5.
- **Qué hace:** al tocar "👍 Me interesa" llama a `POST /interes`. Si ya avisó, muestra "Ya avisaste el
  <fecha>"; si no, manda el correo a los administradores (definición única de REQ-004) "A <nombre> le
  interesa <funcionalidad>. Podés pedir el cambio desde Mi empresa → Plan" **[SUPUESTO]** con el
  enlace a Plan (mecanismo de correo de REQ-003) y muestra "Listo: le avisamos a tu administrador". Si
  el correo falla, el interés queda y se muestra el aviso correspondiente **[SUPUESTO]**. Cubre
  **ADM-UC-191**.
- **Cómo se verifica:** `phpcs`; ADM-UC-191 en verde (aviso enviado, repetido, dos toques, otra
  persona/funcionalidad, correo que falla, funcionalidad que no corresponde).

### Tarea 7 — `menu_helper.php`: la opción sombreada navega (ADM-UC-190, núcleo)

- **Repositorio:** `traz-tools`, `application/helpers/menu_helper.php` (con la puerta de la Tarea 1
  aprobada).
- **Qué hace:** `menu_resuelto_otro_plan()` pasa de `onclick="return false;"` a
  `onclick="linkTo('<url_presentacion>')"`, con el mismo escape que ya usa `menu_resuelto()` para las
  opciones normales (líneas 229-233). Nada más del menú cambia; `menu()` no se toca. La opción sigue
  sombreada, en cursiva y con el ícono del plan (REQ-009). Cubre la parte de menú de **ADM-UC-190** y
  actualiza **ADM-UC-135** de REQ-009 (la opción sombreada ahora abre la vista).
- **Cómo se verifica:** `phpcs`; con la variable `menu_resuelto_en_tools` encendida, tocar la opción
  sombreada abre la vista dentro de `#content`; con la variable apagada, Tools queda exactamente como
  hoy (regresión de REQ-009).

### Tarea 8 — Contador del catálogo + fila 💎 de Funcionalidades (ADM-UC-192)

- **Repositorio:** `traz-tools` (posible ajuste chico de `getIntereses` en `ADMDataService.dbs`) y
  `traz-comp-adm` (fila 💎 de Funcionalidades, aprobada el 2026-12-04).
- **Qué hace:** el recurso `GET /catalogo/intereses/{modulo}/{opcion}` y la ficha "Me interesa (N):
  <empresa> ×n, …" **ya existen** (REQ-005). Esta tarea (a) ajusta `getIntereses` para no contar
  intereses de empresas dadas de baja (duda de ADM-UC-192 aprobada el 2026-12-04; hoy el `left join` no
  filtra `e.eliminado`); y (b) prueba el contador con intereses reales hechos con el botón. El enlace
  de la fila 💎 del Portal a la vista (duda de ADM-UC-190, aprobada) también se engancha acá. Cubre
  **ADM-UC-192** y la parte del clic de **CU-31/CP-67**.
- **Cómo se verifica:** `./mvnw clean install` (si se tocó el `.dbs`); ADM-UC-192 en verde (contador
  por empresa, uno más, repetido no suma, no superusuario → 403).

### Tarea 9 — Pruebas DocTest (derivados) + regresión

- **Estado:** **escrita el 2026-12-04 y revisada el 2026-12-08.** 13 pruebas en
  `ADM-UC-190.presentacion.spec.ts`, `ADM-UC-191.interes.spec.ts` y
  `ADM-UC-192.contador-intereses.spec.ts`, con el page object `PresentacionPage.ts`. La revisión del
  2026-12-08 corrigió dos problemas: el aviso es para siempre (la segunda prueba tocaba un botón ya
  apagado) y no todas las filas 💎 abren la tarjeta (`tool_mcp` responde "no disponible"). Ahora se
  busca una opción libre y una ya avisada, y se prueban hasta 12 filas. `typecheck`,
  `validate-catalog` y `playwright --list` en verde; la corrida de navegador sigue pendiente por
  **falta de entorno** (sin VPN al 10.142.0.13, sin Apache, MI ni base local), no por las pruebas.
- **Repositorio:** `traz-tools` (`doctest/`). Escribir el `derivados.test_e2e` de ADM-UC-190 a 192 y
  sus specs (`doctest/tests/e2e/specs/adm/`), los page objects que falten y los `data-testid` que aún no
  estén. La prueba de "dos toques a la vez" se documenta aparte (pedidos directos al recurso, no por
  navegador), igual que la revisión de que la vista no baja datos de la empresa (CP-90).
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión);
  `typecheck` y `validate:catalog` en verde. ⚠️ Ver el riesgo de "DocTest no corrible en local" abajo.

### Tarea 10 — Cierre: revisar, mover el puntero y abrir los PR

- **Estado:** **commits y PRs hechos.** Ramas `feature/req-012-visibilidad` subidas en los dos repos el
  2026-12-08, con los PR abiertos **en borrador**: [traz-tools#706](https://github.com/Trazalog/traz-tools/pull/706)
  y [traz-comp-adm#14](https://github.com/Trazalog/traz-comp-adm/pull/14). Las descripciones están
  escritas en `doc/v3/administracion/REQ-012-PR.md`; la comparación con la maqueta y el detalle de las
  pruebas corregidas están en `doc/v3/administracion/REQ-012-HANDOFF.md`. **Falta la corrida de
  DocTest** en un entorno con VPN + Apache + MI + base para pasarlos a revisión.
- **Qué hace:** secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última corrida
  DocTest, mover el puntero del submódulo y abrir los PR (módulo primero, después `traz-tools`) con
  enlace cruzado; completar la descripción con los resultados reales. Aviso para el despliegue: el
  script sube los DataServices pero no las APIs; este requerimiento **no agrega APIs** y **no agrega
  tareas programadas**.

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🟢 **REQ-012 estaba en Borrador** (dudas sin contestar, análisis de impacto sin aprobar) | Resuelto | Plan aprobado y casos validados el 2026-12-04; se programa con las resoluciones de la sección "Dudas resueltas" |
| 🔴 **Núcleo: menú de Tools** — `menu_resuelto_otro_plan()` pasa a navegar | Media | Análisis de impacto (Tarea 1) aprobado; solo cambia la función nueva de REQ-009; con la variable apagada, Tools queda igual; DocTest `regresion` en verde |
| **Índice único de `seg.intereses`** (base aditiva) | Media | Lo decide el equipo; script con vuelta atrás probada en DEV |
| **Dos toques a la vez** (un interés, un correo) | Media | Índice único en la base + `POST /interes` idempotente; prueba explícita en la Tarea 4 |
| **Fuga de datos de la empresa en la vista** (CP-90) | Alta | El recurso `/presentacion/…` devuelve solo campos del catálogo y del plan; se revisa en el navegador que la respuesta no trae datos reales |
| **Discrepancia de columna** (`email` en REQ-012 vs `usuario` en la tabla real) | Baja | Se documenta en la Tarea 2; no se renombra (igual que REQ-011) |
| **Convivencia con REQ-011** (los dos tocan `ADMDataService.dbs` y `menu_helper.php`) | Baja | Ramas separadas y sin mezclar; REQ-011 no toca `menu_resuelto_otro_plan()` ni los recursos de REQ-012 |
| **DocTest no corrible en local** (sin Apache local + MI) | Alta | Correr en un entorno con Apache + MI; `./mvnw clean install` en verde (ver `REQ-009-PRUEBAS.md`) |

## Dudas resueltas (aprobadas el 2026-12-04)

Las dudas estaban en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-190..192.yaml`; hoy
quedaron en `dudas: []`). **Las resoluciones de abajo las aprobó Pablo el 2026-12-04** y son las que
se programan:

- **Fondo esfumado** (ADM-UC-190): RF-91 no dice si es distinto por pantalla. ✅ Aprobado — uno genérico
  (tarjetas con "00" y una tabla de filas inventadas) para todas; uno por pantalla queda para después.
- **Funcionalidad sin texto de presentación** (ADM-UC-190): ✅ Aprobado — mostrar solo "Está incluido en
  el plan <plan>" y el botón; el catálogo ya pide el texto al publicar (REQ-005).
- **Desde la fila 💎 de Funcionalidades del Portal** (ADM-UC-190): ✅ Aprobado — se abre la misma vista
  como página del Portal, para el administrador; ahí "Me interesa" se reemplaza por "Ver planes" (lleva
  a Plan).
- **Administrador que toca una opción sombreada** (ADM-UC-190): ✅ Aprobado — ve además "Ver planes" (se
  avisaría a sí mismo si solo estuviera "Me interesa"); "Me interesa" sigue para que cuente en el
  catálogo.
- **¿"Me interesa" lo puede tocar cualquier rol?** (ADM-UC-191, pregunta 2 de la especificación):
  ✅ Aprobado — sí, cualquier persona con membresía activa en la empresa.
- **¿"Ya avisaste" es para siempre?** (ADM-UC-191): ✅ Aprobado — para siempre en esta versión; se puede
  volver a avisar a los 90 días si Rodolfo lo prefiere.
- **Mensaje de correo fallido** (ADM-UC-191): ✅ Aprobado — cambiar a "Guardamos tu aviso, pero no pudimos
  mandar el correo." (hoy dice "lo verá en el catálogo de intereses", que solo ve el superusuario).
- **¿El contador cuenta empresas dadas de baja?** (ADM-UC-192): ✅ Aprobado — no; muestra solo empresas no
  dadas de baja, y la base conserva las filas (hoy el recurso de REQ-005 no las filtra).
- **¿Hace falta ver quién dentro de cada empresa?** (ADM-UC-192): ✅ Aprobado — no en la Consola; el
  detalle por persona queda en la auditoría `funcionalidad.interes`.
- **Textos propuestos** (sin respaldo de la especificación): "Esta funcionalidad ya está en tu plan." y
  "Esta página no está disponible." (ADM-UC-190), y el asunto/cuerpo del correo al administrador —
  ✅ aprobados por Pablo; quedan para confirmar con Rodolfo si quiere ajustarlos.

> ℹ️ **Observación menor de base:** REQ-012 propone la columna `seg.intereses.email`, pero REQ-004 la
> creó como `seg.intereses.usuario`. No bloquea nada (se usa `usuario`, como hizo REQ-011 con
> `seg.consumos_mcp`), solo se deja anotado para no sorprenderse al programar.

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
- 🚫 **No se modifica** `menu()` (el menú de siempre), `Dash.php`, `Dashs.php` ni `layout/Admin.php`;
  el cambio de menú va solo en `menu_resuelto_otro_plan()` (la función nueva de REQ-009). Nada nuevo va
  directo a la base: todo pasa por `ADMDataService` con `wso2()`.
- 🔴 **Núcleo** (`menu_helper.php` de Tools): solo con la puerta de la Tarea 1 aprobada.
- 🗄️ **Base aditiva**: solo el índice único de `seg.intereses`; nada existente cambia, sin carga de
  datos.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-012]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...` — cada "Me interesa" (empresa, persona,
  funcionalidad), los pedidos de vista rechazados (no corresponde) y las fallas del correo.
- 📋 **Maquetas**: `doc/v3/dnato/mockups/vista-esfumada.html` (vista) y `consola-catalogo.html`
  (contador, ya hecho en REQ-005); comparar campo por campo al terminar cada pantalla (regla de Pablo).
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas de DocTest en rojo y
  los despliegues que hubo que volver atrás.

---

## Métricas de cierre (guía §2.15)

| Qué | Resultado |
|---|---|
| Tareas que necesitaron más de dos intentos | T9 (DocTest): dos iteraciones de la búsqueda de la vista (secuencial lenta, paralela con ECONNRESET, final filtrada por la insignia de plan) |
| Veces que se escaló a Pro o a Claude | 0 |
| Avisos test-gap abiertos | 0 |
| Devoluciones en la revisión de Rodolfo | 0 (todavía no revisó) |
| Corridas de DocTest en rojo por tarea | 2 corridas rojas de las pruebas nuevas (defectos reales, no de las pruebas) y 1 regresión con fallas ajenas |
| Despliegues que hubo que volver atrás | 0 |

**Cierre técnico del 2026-12-08:** pruebas nuevas 10 pasan / 3 salteadas / 0 fallas; `phpcs` PHPCompatibility 5.6: 0 errores; `mvnw clean install`: BUILD SUCCESS; PRs actualizados y en borrador. La regresión completa tiene fallas en módulos no tocados (ADM-UC-071/151, DNATO, MAN, TAR), pendientes de triage.
