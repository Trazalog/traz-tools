# REQ-017 · Formularios globales en Tools — Plan de trabajo

Plan de Pablo para que los **formularios globales** (sin empresa, decisión D1 del relevamiento)
funcionen en Tools: los combos de tareas estándar, subtareas y etapas los muestren, el **alta de
empresa** deje de clonar desde la plantilla 9000 y apunte a los "Global al alta" de REQ-015, y el
**pase mínimo** ponga global solo el formulario "Entrega Materiales" de la 9000. Revisa Rodolfo. Forma
de trabajo: `doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> **Estado: ✅ Hecho — [PR #724](https://github.com/Trazalog/traz-tools/pull/724) aprobado por
> Rodolfo y mergeado en `develop` (merge `deed0599`) el 2026-12-15.** Casos `ADM-UC-290` a
> `ADM-UC-292` en `estado: validado`, `dudas: []`, `fecha_validacion: 2026-12-12`. El plan y el
> análisis de impacto quedaron aprobados por Rodolfo (2026-12-15) y se ejecutaron las tareas 0 a 5
> (commits por tarea en la rama `feature/req-017-administracion-formularios-globales`). Por
> decisión de Pablo (2026-12-15), la confirmación de la Tarea 0 en DEMO/producción, la prueba
> funcional en copia de DEMO, la regresión pendiente (ALM-UC-010/011 y PAN) y el despliegue quedan
> para el pasaje / después; no se despliega nada y el despliegue queda para Rodolfo con el OK del
> PM.

## Qué se construye (y qué no se toca)

Se construye **solo el cambio del núcleo de Tools** que habilita los globales. La decisión de Rodolfo
del 2026-11-10 sigue firme: **está prohibido tocar cómo se muestran, se dibujan o se completan los
formularios en Tools**, y **no** se hace la migración completa M-7b / RF-131.

| Se toca | No se toca |
|---|---|
| `FRMDataService.dbs` — consulta `getFormularios` (núcleo) | `application/modules/traz-comp-formularios` (el módulo que dibuja en Tools) |
| `core.configuracion_inicial_empresa_trg()` — versión nueva de la función (núcleo) | Las pantallas de tareas estándar, subtareas y etapas (solo cambia lo que devuelve la consulta) |
| Script de datos: `frm.formularios.empr_id` de **una** fila de la 9000 pasa a vacío | `traz-comp-adm` (el ABM queda en REQ-015) |
| Filas **nuevas** de `core.tablas` que escribe el disparador para cada empresa nueva | `esb/dataservices/FRMDataService.xml` (copia vieja, no se despliega) |
| | Las empresas existentes (conservan su clon y su configuración) |
| | El formulario del autorregistro y `REGISTER_TEMP_EMPR_ID='9000'` de DNATO |
| | La parte del disparador que no es de formularios (menús, superadmin, listas) |

No hay pantallas nuevas ni `data-testid` nuevos: el requerimiento toca solo lo que devuelven tres
combos existentes, sin cambiar su código.

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-tools`** | La consulta modificada de `FRMDataService.dbs` (Tarea 3), la versión nueva de la función del disparador (Tarea 2), el script de datos del pase mínimo y su vuelta atrás (Tarea 1), `doctest/` (Tarea 4). |

**No se toca `traz-comp-adm`** (submódulo): las pantallas del ABM y el catálogo de puntos de uso ya
quedaron en REQ-015. Por eso este requerimiento lleva **un solo pull request**, en `traz-tools`.

## Ramas y pull requests

- Una rama única: **`feature/req-017-administracion-formularios-globales`**, desde `develop`.
- El PR a `develop` se abre **en borrador** con solo el plan y pasa a "Ready for review" cuando estén
  las tareas. Es el PR donde Rodolfo deja **`✅ Plan aprobado`**.
- No se commitea nada hasta que Pablo lo pida (regla de agentes §2).

## Dependencias con otros requerimientos

Estado verificado contra `requerimientos/README.md` y `doc/v3/STATE.md` (2026-12-12):

| Requerimiento | Estado hoy | Qué necesita REQ-017 de él |
|---|---|---|
| REQ-015 · formularios | Hecho, mergeado en `develop`; base aditiva aplicada en TEST/DEV, **no desplegada en DEMO** | La columna `frm.formularios.estado` y la tabla `seg.formularios_puntos_uso` con su "Global al alta". **Precondición de las tres tareas**: sin eso, la consulta nueva y el disparador nuevo fallan |
| REQ-002 · esqueleto | Hecho | Nada directo: no se toca el módulo |

**Orden de despliegue (del requerimiento):** 1) el script de base de REQ-015 (columna `estado`, tabla
`seg.formularios_puntos_uso`); 2) (vii) disparador + (viii) pase mínimo, juntos en una transacción;
3) (vi) consulta. (vi) y (vii)+(viii) se pueden desplegar por separado; las dos dependen de REQ-015.

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Retrato del disparador (Tarea 0)** | Comparar la definición **actual** de `core.configuracion_inicial_empresa_trg()` en DEMO (Pablo) y producción (Rodolfo) contra la versión vigente del repo. **Solo lectura.** Si difieren, **parar y avisar a Rodolfo** | Antes de escribir la versión nueva del disparador |
| **Análisis de impacto en Tools** | Modificar un DataService existente, un disparador existente del schema `core` y una fila existente de `frm.formularios` | Ya está en el requerimiento ("Análisis de impacto en Tools"); **aprobado por Rodolfo el 2026-12-15** (por instrucción directa de Pablo), junto con el plan |
| **Plan aprobado** | Las tareas de este plan | Aprobado por Rodolfo el 2026-12-15 (por instrucción directa de Pablo; el PR se abre ya con las tareas hechas) |

## Decisiones que toma este plan

1. **Datos → reglas → (pantallas)** (guía §2.4): primero el retrato de solo lectura (Tarea 0), después
   el script de datos del pase mínimo (Tarea 1), después las reglas — el disparador (Tarea 2) y la
   consulta (Tarea 3) — y al final DocTest (Tarea 4). **No hay tareas de pantalla**: este
   requerimiento no toca pantallas ni crea `data-testid`; los tres combos cambian lo que muestran solo
   por la consulta.
2. **La versión vigente del disparador en el repo es `v2.8.1.7`, no `v2.8.1.3`** como asumía el
   requerimiento (nació el 2026-11-10): v2.8.1.5 agregó el menú de Mantenimiento y los roles de
   Residuos, y v2.8.1.7 el `PROCESO-STANDAR` de pedidos de trabajo y las pantallas de Tareas. La
   versión nueva sale de `v2.8.1.7` y cambia **solo el bloque del clonado "Entrega Materiales"**
   (líneas 134–169 en `v2.8.1.7/configuracion_inicial_empresa_trg_func.sql`), que en v2.8.1.3 estaban
   en 94–129. La Tarea 0 lo confirma contra la base real.
3. **El disparador y el script del pase mínimo se prueban y despliegan juntos, en una transacción**
   (decisión de Rodolfo del 2026-11-10): el disparador viejo depende de que el formulario sea de la
   9000, y el nuevo de que sea global. Nunca puede quedar uno sin el otro.
4. **La consulta `getFormularios` se modifica, no se crea una nueva** (decisión D2 del relevamiento), y
   el "(global)" lo agrega la propia consulta (D3). El contrato no cambia: mismas claves
   (`form_id`, `nombre`, `descripcion`), así que ningún llamador se rompe por la forma.
5. **Solo publicados en los combos** (T-8): `coalesce(f.estado, 'publicado') = 'publicado'`, así un
   borrador o inactivo no se ofrece y, además, deja de aparecer un formulario que alguien inactive en
   el ABM (REQ-015).
6. **La copia vieja `esb/dataservices/FRMDataService.xml` no se toca** (duda de ADM-UC-290): lo que se
   despliega es `ToolsAPIProject`. Queda como supuesto a confirmar que `esb/` no se despliega en ningún
   ambiente.

## Supuestos

Los `[SUPUESTO]` del requerimiento y las respuestas adoptadas (ver "Dudas resueltas"):

- **Versión vigente del disparador**: el repo tiene `v2.8.1.2`, `v2.8.1.3`, `v2.8.1.5` y `v2.8.1.7`.
  La versión nueva se construye sobre **`v2.8.1.7`** y cambia solo el bloque del clonado. El número de
  carpeta nuevo es **`v2.8.1.8`** `[SUPUESTO]` (la siguiente a `v2.8.1.7`, la más alta hoy). La Tarea 0
  confirma contra DEMO/producción que lo desplegado es efectivamente `v2.8.1.7`.
- **`esb/dataservices/FRMDataService.xml`**: no se toca y se asume que `esb/` no se despliega en ningún
  ambiente `[SUPUESTO]`; se confirma antes de desplegar.
- **ALM-UC-011 sobre una empresa nueva sigue en verde** `[SUPUESTO]` (del requerimiento): las cargas de
  datos de DocTest que crean una empresa nueva van a quedar con el global en vez del clon; la entrega
  directa por número no mira la empresa del formulario, así que debería seguir igual.
- **REQ-015 como precondición**: la columna `frm.formularios.estado` y la tabla
  `seg.formularios_puntos_uso` ya existen y tienen su carga inicial (clave
  `formulario_entrega_materiales` con `form_id_alta`). Está aplicado en TEST/DEV; **hay que
  desplegarlo en DEMO/producción antes** de correr el disparador nuevo o la consulta nueva.
- **Fecha de validación de los casos**: `2026-12-12` (la del último estado del proyecto en
  `doc/v3/STATE.md`).

## Orden y dependencias

```mermaid
flowchart TD
  T0["T0 · Retrato del disparador (🔴 solo lectura)"] --> T1
  T0 --> T2
  T1["T1 · Script del pase mínimo de la 9000 (viii, 292)"] --> T4
  T2["T2 · Disparador nuevo (vii, 291) — mismo deploy que T1"] --> T4
  T1 --> T3
  T3["T3 · Consulta getFormularios (vi, 290)"] --> T4
  T4["T4 · DocTest + regresión ALM/PAN/DNATO"] --> T5
  T5["T5 · Cierre: build, núcleo, PR"]
```

T1 y T2 se desarrollan como tareas separadas (cada una mapea a su caso) pero **se prueban y se
despliegan juntas, en una transacción**.

---

## Tareas

### Tarea 0 — Retrato del disparador (🔴 puerta, solo lectura)

- **Repositorio:** `traz-tools`.
- **Qué hace:** sacar de DEMO la definición actual de la función y compararla con el repo:
  `select pg_get_functiondef('core.configuracion_inicial_empresa_trg'::regproc)`. Rodolfo hace lo
  mismo en producción. **Importante:** la referencia a comparar es `v2.8.1.7` (ver "Decisiones" punto
  2 y "Supuestos"), no `v2.8.1.3`. El retrato se versiona en `doc/v3/administracion/sql/`.
- **Regla de freno:** si lo desplegado difiere de `v2.8.1.7` (o la versión no está clara), **Pablo para
  y avisa a Rodolfo** antes de la Tarea 2.
- **Cubre:** la "tarea 0" del requerimiento. Sin caso propio: se revisa en "Cómo se revisa".
- **Cómo se verifica:** el retrato versionado; no se ejecutó ningún `insert`, `update`, `delete` ni
  DDL.

### Tarea 1 — Script de datos: pase mínimo de la 9000 a globales (viii) — ADM-UC-292

- **Repositorio:** `traz-tools`; script en `_backend/database/scripts/versiones/v2.8.1.8/` y su vuelta
  atrás, en la misma transacción que el disparador nuevo (Tarea 2).
- **Qué hace:**
  - identifica "Entrega Materiales" de la 9000 con **la misma consulta** que usa hoy el disparador
    (`empr_id = 9000`, `nombre = 'Entrega Materiales'`, no eliminado, `form_id` más alto) y guarda su
    `form_id` en el registro del script (para la vuelta atrás);
  - `update frm.formularios set empr_id = null where form_id = <ese>` (cambia **una** fila existente);
  - lo deja `publicado` (la columna `estado` de REQ-015 ya trae ese valor por defecto);
  - carga ese `form_id` como `form_id_alta` de `formulario_entrega_materiales` en
    `seg.formularios_puntos_uso`;
  - es **repetible**: si ya corrió, no hace nada y lo informa.
  - No toca sus ítems, listas en `core.tablas`, respuestas ni ningún otro formulario de la 9000.
- **Cubre:** **ADM-UC-292** completo (solo ese formulario, repetible, vuelta atrás, el administrador ve
  el global sin editarlo).
- **Cómo se verifica:** corrida real en una **copia de DEMO** dentro de una transacción con rollback,
  con constancia en `doc/v3/administracion/sql/`: el `form_id` pasa a global, queda `publicado`, se
  marca "Global al alta", correr dos veces no cambia nada, y la vuelta atrás devuelve la fila a la 9000
  y vacía el `form_id_alta`.

### Tarea 2 — Disparador de alta: versión nueva (vii) — ADM-UC-291

- **Repositorio:** `traz-tools`; `CREATE OR REPLACE` en `_backend/database/scripts/versiones/v2.8.1.8/`.
- **Qué hace:** la **misma** función, construida sobre `v2.8.1.7` e idéntica **salvo el bloque del
  clonado "Entrega Materiales"**, que pasa a:
  - por cada fila de `seg.formularios_puntos_uso` con `form_id_alta` cargado, si ese formulario existe,
    es global (`empr_id` vacío), no está eliminado y está `publicado`, escribe
    `insert into core.tablas (tabla, valor, descripcion, empr_id) values ('configuraciones', <clave>, <form_id_alta>::text, new.empr_id)`;
  - **no** crea ningún formulario ni ítem, ni copia ni crea listas de opciones;
  - si algo falla, `raise warning 'CONFINICEMP: …'` y el alta sigue, como hoy.
  - Se copian **tal cual** los demás bloques (menús, menú de Mantenimiento, superadmin, listas por
    defecto, `PROCESO-STANDAR`).
- **Cubre:** **ADM-UC-291** completo (apunta al global por referencia, no crea formularios, punto sin
  global al alta, global no publicado, puntos de pañol, autorregistro, empresas existentes, listas de
  opciones, falla no frena el alta).
- **Cómo se verifica:** alta de una empresa de prueba en la copia de DEMO → tiene la fila
  `configuraciones/formulario_entrega_materiales` apuntando al global y **ningún** formulario con su
  `empr_id`; la entrega directa dibuja el global. **Se prueba junto con la Tarea 1**, en la misma
  transacción.

### Tarea 3 — DataService: consulta `getFormularios` (vi) — ADM-UC-290

- **Repositorio:** `traz-tools`, en `FRMDataService.dbs` (se **modifica** la consulta `getFormularios`,
  recurso `GET /formularios/{empr_id}`, líneas 5–9).
- **Qué hace:** la consulta nueva (forma, Pablo la ajusta):
  - trae los de la empresa **o** sin empresa: `(f.empr_id = cast(:empr_id as integer) or f.empr_id is null)`;
  - `f.eliminado != 1`, como hoy;
  - **estado**: `coalesce(f.estado, 'publicado') = 'publicado'`;
  - nombre: `case when f.empr_id is null then f.nombre || ' (global)' else f.nombre end`;
  - orden: primero los de la empresa, después los globales, y por nombre dentro de cada grupo.
  - El resultado sigue con las mismas tres claves (`form_id`, `nombre`, `descripcion`).
  - **No** se toca `esb/dataservices/FRMDataService.xml`.
- **Cubre:** **ADM-UC-290** completo (propios primero y después globales con "(global)", borradores e
  inactivos no se ofrecen, formulario de otra empresa no aparece, las tres pantallas muestran lo mismo,
  elegir un global funciona igual que uno propio).
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` del recurso con una empresa con propios
  y globales, una sin propios, y un global en borrador/inactivo (no aparece).

### Tarea 4 — DocTest: derivados, specs y regresión

- **Repositorio:** `traz-tools` (`doctest/`).
- **Qué hace:**
  - completar `derivados.test_e2e` de `ADM-UC-290`, `ADM-UC-291` y `ADM-UC-292` y escribir los specs en
    `doctest/tests/e2e/specs/adm/` (por ejemplo `ADM-UC-290-292.formularios-globales.spec.ts`) con sus
    page objects y datos de prueba (fixture de formularios P-9/P-10/G-1…G-4, empresas Nueva SA / Otra SA
    / Tercera SA, con sello de tiempo);
  - **ampliar** `doctest/tests/e2e/specs/dnato/DNATO-UC-002-005.alta-de-empresa.spec.ts` (DNATO-UC-004)
    y DNATO-UC-023: comprobar que la empresa nueva apunta al global y no se creó ningún formulario suyo
    (ADM-UC-291);
  - la comprobación del resultado del alta se hace por la pantalla **"Dónde se usan"** del Portal de la
    empresa nueva y dibujando la entrega directa (duda de ADM-UC-291).
- **Cómo se verifica:** `npm run typecheck` y `npm run validate:catalog` en verde;
  `npm run doctest -- --entorno local` en verde (nuevas + regresión); **ALM-UC-010, ALM-UC-011 y PAN**
  de `regresion` en verde (usan el formulario de entrega); DNATO de alta de empresa en verde.

### Tarea 5 — Cierre: revisar el núcleo, build y PR

- **Qué hace:** revisar secretos y marcadores de conflicto; `./mvnw clean install` en verde;
  `validate:catalog`; última corrida DocTest. Revisar que el `git diff` **no** tenga cambios en
  `application/modules/` (ni `traz-comp-formularios` ni las pantallas de tareas/etapas ni
  `traz-comp-adm`) ni en `esb/`. Abrir el PR a `develop` (borrador → ready) con la descripción del
  formato obligatorio y los resultados reales de DocTest.
- **Aviso para el despliegue:** el script de despliegue sube los DataServices (entra el cambio de
  `FRMDataService.dbs`); este requerimiento no cambia APIs. El cambio del disparador y el script de
  datos se corren **aparte, en la base, con el OK de Rodolfo**, en el orden de la sección
  "Dependencias". Antes, desplegar el script de base de REQ-015 si el ambiente no lo tiene.

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🔴 **El disparador desplegado difiere del repo** (o de `v2.8.1.7`) | Alta | Tarea 0 (solo lectura) primero; si difiere, Pablo para y avisa antes de escribir la versión nueva |
| 🔴 **Se modifica un DataService existente** que llenan tres combos de producción | Alta | Contrato sin cambios (mismas claves); análisis de impacto aprobado; `./mvnw clean install` + `curl`; revertir es volver a desplegar la versión anterior |
| 🔴 **Se modifica un disparador existente** que corre en toda alta de empresa, por cualquier canal | Alta | Solo se reemplaza el bloque del clonado; el resto se copia tal cual de `v2.8.1.7`; falla → `raise warning` y el alta sigue; probado en copia de DEMO |
| 🔴 **Cambia una fila existente** (`frm.formularios.empr_id` de la 9000 pasa a vacío) | Alta | Lo aprueba Rodolfo; en la misma transacción que el disparador; vuelta atrás probada (devolver la fila + reaplicar el disparador viejo) |
| **REQ-015 no desplegado en el ambiente objetivo** | Media | Precondición explícita: desplegar el script de base de REQ-015 antes que (vii)+(viii) y (vi) |
| **Versión del disparador asumida errónea** (`v2.8.1.7` en vez de la real) | Media | La Tarea 0 la confirma contra DEMO/producción antes de escribir nada |
| **`esb/dataservices/FRMDataService.xml` se despliega en algún ambiente** | Baja | Supuesto documentado; se confirma antes de desplegar; no se toca |
| **ALM-UC-011 (empresa nueva) se rompe al pasar al global** | Media | `[SUPUESTO]` del requerimiento; lo cubre la regresión ALM de la Tarea 4; la entrega por número no mira la empresa del formulario |
| **DocTest no corrible en local** (sin Apache + MI + base) | Alta | Correr en un entorno con la pila completa; `./mvnw clean install` en verde |

## Dudas resueltas (adoptadas con las propuestas del propio caso)

Las dudas estaban en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-290..292.yaml`; hoy
quedaron en `dudas: []`). Se adoptan **tal como las proponía cada caso** y son las que se programan:

**ADM-UC-290**

- **Formulario ya elegido que después se inactiva**: se acepta. El combo de edición ya no lo trae y, en
  etapas, guardar lo deja vacío (`Etapa.php:764-765`). Hoy no pasa porque todos los formularios nacen
  `publicado`; la ventana "Inactivar" del ABM (REQ-015) ya avisa cuántas tareas estándar y etapas lo
  usan. No cambia código de pantallas.
- **Perfil de quien arma etapas productivas**: el caso usa `Planificador` y el flujo de etapas se corre
  con un usuario que tenga el rol de producción. **No** se propone perfil nuevo en `SCHEMA.md` por ahora.
- **Copia vieja `esb/dataservices/FRMDataService.xml`**: no se toca (lo que se despliega es
  `ToolsAPIProject`); queda el supuesto de confirmar que `esb/` no se despliega en ningún ambiente.

**ADM-UC-291**

- **Comparación del disparador antes de escribir la versión nueva**: Pablo la hace en DEMO y Rodolfo en
  producción, en solo lectura, antes de escribir la versión nueva; si difieren, se para. Es la Tarea 0.
- **Cómo se comprueba el resultado del alta**: en DocTest se mira la pantalla "Dónde se usan" del Portal
  de la empresa nueva y además dibujando la entrega directa.

**ADM-UC-292**

- **Más de un "Entrega Materiales" no eliminado en la 9000**: se pasa solo el que usa hoy el disparador
  (el de `form_id` más alto); los otros quedan en la 9000 y se informan en el resultado del script.
- **Quién corre el script en cada ambiente**: Rodolfo, con el disparador nuevo y en la misma transacción,
  después de probarlo en la copia de DEMO. El perfil del caso es `Superusuario` porque es quien revisa el
  resultado en la Consola.
- **"(global)" duplicado en los combos**: se acepta que "Entrega Materiales (global)" aparezca en los
  combos de todas las empresas y que las que ya tienen su clon vean también el suyo con el mismo nombre.
  Si molesta, el superusuario le cambia el nombre al global en la Consola sin romper el alta (el
  disparador lo busca por número).

## Notas transversales

- 🐘 **No hay código PHP nuevo**: solo SQL (disparador + script de datos) y una consulta de DataService.
- 🔴 **Núcleo**: se toca `FRMDataService.getFormularios` y `core.configuracion_inicial_empresa_trg()`,
  ambos existentes; el análisis de impacto y el script los aprueba Rodolfo antes de construir.
- 🗄️ **Una sola fila existente cambia** (`frm.formularios.empr_id` de la 9000); todo lo demás es aditivo
  (filas nuevas de `core.tablas` por empresa nueva, fila nueva del "Global al alta" en
  `seg.formularios_puntos_uso`). La vuelta atrás está probada.
- 🚫 **Sin cambios en `application/modules/` ni en `esb/`**: se revisa en el cierre.
- 📦 **Un commit por tarea**; `tipo(scope): descripción [REQ-017]`. No se commitea si Pablo no lo pide.
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas de DocTest en rojo y
  los despliegues que hubo que volver atrás.

---

## Métricas de cierre (guía §2.15)

| Qué | Resultado |
|---|---|
| Tareas que necesitaron más de dos intentos | Ninguna (T3 y T4 se corrigieron una vez antes de quedar verdes: contrato de `ORDER BY` en mayúsculas) |
| Veces que se escaló a Pro o a Claude | 0 |
| Avisos test-gap abiertos | 0 |
| Devoluciones en la revisión de Rodolfo | Sin observaciones: PR #724 aprobado por Rodolfo y mergeado en `develop` el 2026-12-15 (merge `deed0599`) |
| Regresión ALM/PAN | Pendiente de correr en la copia de DEMO: ALM-UC-010 (entregar contra pedido), ALM-UC-011 (entrega directa) y PAN de `regresion` no se corrieron en la pasada final |
| Corridas de DocTest en rojo por tarea | 0 en la pasada final: contrato 7/7 en verde; funcional local 2/2 (`preparación` + ADM-UC-290 combos) con el MI local; en el primer intento la prueba funcional falló por el page object `EtapaAbmPage` (no tocaba "Agregar"), corregido antes del verde |
| Despliegues que hubo que volver atrás | 0 (no se desplegó) |

**Nota de cierre (2026-12-15):** tareas 0 a 5 ejecutadas y commiteadas por tarea en la rama
`feature/req-017-administracion-formularios-globales`; [PR #724](https://github.com/Trazalog/traz-tools/pull/724) aprobado por Rodolfo y mergeado en `develop` (merge `deed0599`) el 2026-12-15. T3 y T4
implementadas; validación estática en verde, consulta SQL validada en TEST/DEV con rollback, build
`./mvnw clean install` BUILD SUCCESS. Se corrió la parte funcional local que no depende del
despliegue de base: `preparación` + ADM-UC-290 combos **2/2 en verde** con el MI local y el `.car`
nuevo (se corrigió el page object `EtapaAbmPage`, que no hacía clic en "Agregar"). Rodolfo aprobó el
plan y el análisis de impacto (2026-12-15). Por decisión de Pablo (2026-12-15), la Tarea 0 en
DEMO/producción, la prueba funcional en copia de DEMO con REQ-015 y (vii)+(viii) aplicados
(ADM-UC-291/292 y DNATO de alta), **la regresión ALM-UC-010/011 y PAN (no se corrió en la pasada
final)** y el despliegue quedan para el pasaje / después. Detalle en
`doc/v3/administracion/sql/REQ-017-retrato-y-validacion-2026-12-14.md`.
