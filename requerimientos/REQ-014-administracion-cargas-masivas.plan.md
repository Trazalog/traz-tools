# REQ-014 · Módulo Administración — Plan de trabajo

Plan de Pablo para la pantalla **Cargas masivas** del Portal: el mismo circuito que la carga masiva de
DNATO (entidad → plantilla → archivo → resultado) con la regla **todo o nada**, más lo nuevo de la
especificación: el procedimiento **nunca** viene del navegador, la carga de **usuarios** respeta el tope
del plan y cada carga queda en un **historial**. Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> **Estado de la preparación:** casos ADM-UC-230 a 234 pasados a `estado: validado` con
> `fecha_validacion: 2026-12-08` y `dudas: []`, y las dudas resueltas con las propuestas del propio caso
> (ver "Dudas resueltas" y "Supuestos"). REQ-014 queda **"Listo para Pablo"** en `requerimientos/README.md`.
> El plan todavía no está aprobado: se espera el comentario **`✅ Plan aprobado`** de Rodolfo en el pull
> request en borrador antes de programar (guía §2.4).

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | La pantalla **Cargas masivas** (`traz-comp-adm/portal/cargas`), la conversión de la planilla (`.xlsx`/`.xls` → CSV), el paso de **solicitantes de transporte**, la entidad **Usuarios** (validación + `Membresias::invitar` + compensación) y el menú lateral. |
| **`traz-tools`** | Los **recursos nuevos** en `ADMDataService.dbs` (lecturas y escrituras de carga, sobre `ToolsDataSource` y `AssetPlannerDataSource`), la **función nueva de base** `seg.ejecutar_carga(…)` (script aditivo + vuelta atrás), el **versionado** de los procedimientos `sta.*` que difieran de la base de DEMO (primera tarea), `doctest/` y el **puntero** del submódulo. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-014-cargas-masivas`**, desde `develop`.
- **traz-tools**: la rama sale de `develop` con el plan; el PR se abre **en borrador** con solo el plan y
  pasa a revisión cuando estén las tareas.
- **traz-comp-adm**: PR a `develop` del módulo, se une primero; después se mueve el puntero en `traz-tools`.

## Dependencias con otros requerimientos

REQ-014 se apoya en casi todo lo anterior. Estado verificado contra `README.md` (2026-12-08):

| Requerimiento | Estado hoy (`README.md`) | Qué necesita REQ-014 de él |
|---|---|---|
| REQ-002 · esqueleto | Hecho | Controlador base (sesión obligatoria, empresa y persona de la sesión, protección de envíos) para la pantalla |
| REQ-004 · base y atributos | Hecho | La tabla **`seg.cargas_resultados` ya existe** (empresa, usuario, entidad, fecha, filas ok/error, detalle); la auditoría |
| REQ-007 · usuarios, roles y perfil | Hecho | El modelo **`Membresias`** y la operación **invitar** (la misma del Portal y la Consola); `GET /empresa/{empr_id}/lugares` (tope); `REST_BPM /roles` |
| REQ-013 · actividad y auditoría | **Borrador** | El acceso "Cargas masivas" del Inicio del Portal aparece **desde este requerimiento** (REQ-014 lo agrega; REQ-013 solo lo anuncia) |

> ℹ️ REQ-013 sigue en Borrador, pero **no bloquea**: REQ-014 agrega el menú y la pantalla de Cargas
> masivas por su cuenta. El único solape es físico (los dos tocarán el menú lateral del Portal), no lógico.

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Revisión de procedimientos** | La **primera tarea** de Pablo: bajar de DEMO los `sta.*` y los de AssetPlanner, compararlos contra el repositorio, versionar la versión de la base y **avisarle a Rodolfo las diferencias** (qué procedimiento, qué cambia, todo-o-nada vs fila-por-fila). Si alguno carga fila por fila, Pablo **para** y lo consulta | Antes de **cualquier** código del módulo. **Resuelta el 2026-12-12:** primero se aceptó la carga parcial de Solicitantes de Transporte; después Pablo pidió pasarla a **todo o nada**. Se modificó `sta.bulkload_solicitantes_transporte` con `sql/REQ-014-solicitantes-todo-o-nada.sql`. |
| **Análisis de impacto** | Llamar los procedimientos de carga de Tools y de AssetPlanner desde recursos nuevos del DataService **sin modificarlos** (la tabla ya está en el requerimiento, sección "Análisis de impacto") | Lo aprueba Rodolfo antes de construir |
| **Cambio de base aditivo** | La función nueva `seg.ejecutar_carga(…)` (envuelve `sta.ejecutar_carga_masiva` sin cambiarla) | Lo decide el equipo (regla de Rodolfo del 2026-11-10) |
| **Plan aprobado** | Las tareas de este plan | Comentario `✅ Plan aprobado` de Rodolfo |

## Decisiones que toma este plan

El requerimiento ya trae sus decisiones de diseño (todo o nada; el procedimiento sale del catálogo dentro
de la base; una función de base envuelve la carga de Tools; "Usuarios" es entidad del módulo; la invitación
sigue en `Membresias`). Este plan agrega solo el **cómo partirlo en tareas**:

1. **Datos → reglas → pantallas** (guía §2.4): revisión de procedimientos (puerta) → función de base →
   recursos del DataService → conversión y carga de usuarios → pantalla → rechazos → pruebas.
2. **La primera tarea es la revisión de procedimientos** (🔴 puerta), tal como pide el requerimiento:
   todo lo demás depende de que los de la base carguen todo o nada.
3. **Los recursos nuevos del DataService se parten en tres tareas** (T3, T4, T5): las lecturas
   (entidades/historial/resultado), la escritura de Tools (`POST /carga` + `POST /carga/resultado`) y lo
   de AssetPlanner (vínculo/pendientes/`POST /carga-asset`). Cada una comprobable por `./mvnw clean
   install` y por `curl`.
4. **La entidad "Usuarios" es una tarea propia de reglas** (T7), separada de la pantalla, porque es la
   parte con compensación y correos al final (lo que hay que probar contra fallas a mitad de camino).
5. **Los `data-testid` se agregan en la tarea de pantalla** (T8), explícitamente, como pide la guía.

## Supuestos

Los `[SUPUESTO]` del requerimiento y las propuestas a las dudas que se adoptan (ver "Dudas resueltas"):

- **Fuente de datos de AssetPlanner** (duda ADM-UC-232): se usa **una fuente aparte con permisos
  acotados** (insertar en las tablas de paso y llamar los procedimientos), en vez de ampliar lo que ya
  puede `AssetPlannerDataSource`. El nombre exacto de la fuente se define al programar T5.
- **Máximo de filas en la planilla de usuarios** (duda ADM-UC-233): **hasta 100 filas**; más, se rechaza
  el archivo con "La planilla de usuarios puede tener hasta 100 filas."
- **Plantilla de "Usuarios"** (duda ADM-UC-230): vive **dentro del módulo, versionada con el código**;
  columnas Correo, Nombre, Apellido, Rol.
- **La carga no deja fila en `seg.auditoria`** (duda ADM-UC-231): tiene su propio historial; los usuarios
  creados sí dejan su `miembro.invitar`.
- **Solicitantes de transporte** (duda ADM-UC-231): el módulo **copia el paso tal cual** de DNATO
  (`POST API_CORE/empresa` + `log.solicitantes_transporte.empr_id`), sin usar la librería de alta de
  REQ-008.
- **Procedimientos de AssetPlanner** (duda ADM-UC-232): se revisan **con el mismo criterio** que los
  `sta.*` (vale el de la base de DEMO; si alguno carga fila por fila, Pablo para y consulta).
- **Invitación en `Membresias`** (duda ADM-UC-233): sigue en el modelo del módulo; pasarla a una API va
  en un requerimiento aparte.
- **Correos al final** (duda ADM-UC-233): se validan todas las filas, se invita en orden y los correos se
  mandan **recién al final**, cuando todas quedaron hechas, para no avisar de una invitación que se deshace.
- **Texto del aviso de tope** (duda ADM-UC-233): "… si no entran todos, no se carga ninguno." (no la carga
  parcial de la maqueta).
- **Rechazo en dos lugares** (duda ADM-UC-234): la entidad se valida contra el catálogo **en la base**
  (dentro de `seg.ejecutar_carga`) **y en el módulo** (antes de llamar, para que el log del módulo
  registre el intento con el correo).
- **Nombre de la función nueva**: `seg.ejecutar_carga(entidad, archivo, empr_id, email)` `[SUPUESTO]`,
  confirmado por el equipo (cambio de base aditivo).
- **Fecha de validación**: `2026-12-08` (la del último estado del proyecto en `doc/v3/STATE.md`).

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Revisar procedimientos vs DEMO (🔴 puerta)"] --> T2
  T1 --> T5
  T2["T2 · Función seg.ejecutar_carga (base aditiva)"] --> T4
  T3["T3 · DataService: entidades + historial + resultado (230/231)"] --> T8
  T4["T4 · DataService: POST /carga + POST /carga/resultado (231/234)"] --> T6
  T4 --> T9
  T5["T5 · DataService: vínculo + pendientes + POST /carga-asset (232)"] --> T8
  T6["T6 · Módulo: conversión de planilla + solicitantes (231)"] --> T8
  T7["T7 · Módulo: carga de usuarios, todo o nada + tope (233)"] --> T8
  T8["T8 · Pantalla Cargas masivas + menú + data-testid (230-233)"] --> T10
  T9["T9 · Permisos y rechazos (234, 230 no-admin)"] --> T10
  T10["T10 · Pruebas DocTest + regresión"] --> T11
  T11["T11 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Revisar los procedimientos contra la base de DEMO (🔴 puerta, primera tarea)

- **Repositorio:** `traz-tools` (versionado de los `sta.*`); los de AssetPlanner en su repositorio.
- **Qué hace:** bajar de la base de **DEMO** (solo lectura) la definición de
  `sta.ejecutar_carga_masiva`, de cada `sta.bulkload_*` de `sta.entidades_negocio` y de lo que llamen
  (`sta.calcula_*`, `sta.insert_log_message`, y cualquier otra función que aparezca), más los
  procedimientos de carga de AssetPlanner (MariaDB). Compararlos contra el repositorio. **La que vale es
  la de la base**: versionar la versión de la base en un commit propio, **antes** del código del módulo.
  **Avisarle a Rodolfo las diferencias** (qué procedimiento, qué cambia, y de cada uno si carga todo o
  nada o fila por fila).
- **Regla de freno:** si alguno de la base carga fila por fila (las buenas entran y las malas se
  cuentan), **Pablo para y lo consulta con Rodolfo** — no lo cambia por su cuenta (cambiar un
  procedimiento existente necesita su aprobación).
- **Cubre:** la precondición de todo-o-nada de **ADM-UC-231** y **ADM-UC-232**, y la regla 11 del
  requerimiento.
- **Cómo se verifica:** documento de revisión + commit de versionado; las diferencias quedan en la
  descripción del pull request (qué se versionó y que todos cargan todo o nada).

### Tarea 2 — Función de base `seg.ejecutar_carga` (aditiva) + vuelta atrás

- **Repositorio:** `traz-tools`. Script SQL aditivo + vuelta atrás en `doc/v3/administracion/sql/`.
- **Qué hace:** la función **nueva** `seg.ejecutar_carga(entidad, archivo, empr_id, email)` que en **una
  sola sesión de base**: busca el procedimiento en `sta.entidades_negocio` por el nombre de la entidad con
  motor `postgresql` (si no está, devuelve "entidad desconocida" **sin ejecutar nada**); llama a
  `sta.ejecutar_carga_masiva(procedimiento, archivo, empr_id)` tal cual está en la base, **sin cambiar**
  lo que hace con una fila con error; lee `temp_log_messages` para armar el detalle por fila; guarda la
  fila en `seg.cargas_resultados` (empresa, usuario, entidad, fecha, filas ok/error, detalle); limpia
  `temp_log_messages` y devuelve el resumen y el detalle. El nombre es `[SUPUESTO]`, confirmado por el
  equipo (cambio de base aditivo).
- **Cubre:** la parte de datos de **ADM-UC-231** (Tools) y el rechazo por entidad desconocida de
  **ADM-UC-234**.
- **Cómo se verifica:** corrido en una copia de DEMO dentro de una transacción, vuelta atrás probada,
  constancia en `doc/v3/administracion/sql/REQ-014-corrida-<fecha>.md`.

### Tarea 3 — DataService: entidades, historial y resultado (lecturas)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** recursos **nuevos** de lectura: `GET /cargas/entidades` (de `sta.entidades_negocio`:
  nombre, plantilla, motor — **sin** devolver el nombre del procedimiento al navegador), `GET
  /empresa/{empr_id}/cargas` (historial, de la más nueva a la más vieja) y `GET
  /empresa/{empr_id}/carga/{carga_id}` (un resultado con su detalle guardado). Si el servicio no
  responde, la pantalla no muestra lista de prueba.
- **Cubre:** **ADM-UC-230** (catálogo de entidades, sin lista de prueba) y **ADM-UC-231** (historial y
  resultado).
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de cada recurso (catálogo con y sin
  entidades, historial vacío y con cargas, un resultado).

### Tarea 4 — DataService: ejecutar carga de Tools + guardar resultado

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** `POST /carga` → llama a `seg.ejecutar_carga(entidad, ruta_archivo, empr_id, email)` con
  la empresa y el correo **de la sesión**; y `POST /carga/resultado` para guardar en
  `seg.cargas_resultados` el resultado de una carga del módulo que **no** tiene sesión de base compartida
  (AssetPlanner y Usuarios).
- **Cubre:** **ADM-UC-231** (Tools), el guardado de resultado de **ADM-UC-232** y **ADM-UC-233**, y la
  parte de base del rechazo de **ADM-UC-234**.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` (carga que termina bien, con filas con
  error → todo o nada, entidad desconocida → sin ejecutar, y un `POST /carga/resultado`).

### Tarea 5 — DataService: vínculo, pendientes y carga de AssetPlanner

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** `GET /empresa/{empr_id}/vinculo-asset` (traduce `core.empresas.empr_id_mysql`; si está
  vacío, la carga se cancela), `GET /carga-asset/{entidad}/pendientes` (filas sin procesar de la tabla de
  paso) y `POST /carga-asset` (inserta las filas en la tabla de paso con las columnas mapeadas por el
  encabezado y llama al procedimiento con el `empr_id_mysql`). El nombre del procedimiento de MariaDB
  sale del catálogo por la entidad, **nunca** del navegador. Fuente de datos: aparte con permisos
  acotados (ver "Supuestos").
- **Cubre:** **ADM-UC-232** (carga, sin vínculo, carga anterior sin terminar, procedimiento por entidad).
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` (empresa con y sin `empr_id_mysql`,
  tabla de paso con y sin filas, carga válida y con una fila con error).

### Tarea 6 — Módulo: conversión de la planilla + solicitantes de transporte

- **Repositorio:** `traz-comp-adm`.
- **Qué hace:** valida que el archivo sea `.xlsx` o `.xls` (mensaje de formato si no); lo convierte a CSV
  en el servidor con la **misma lógica de DNATO** (`Bulkload.php:249, 352-620`), copiada al módulo sin
  cambiar lo que hace; lo guarda con nombre único en `BULKLOAD_STAGING_DIR` (la carpeta de DNATO, para
  que el servidor de PostgreSQL lo lea con `COPY … FROM`) y lo borra al terminar. Copia **tal cual** el
  paso de solicitantes de transporte (crear una empresa por solicitante con `POST API_CORE/empresa` y
  actualizar `log.solicitantes_transporte.empr_id`).
- **Cubre:** **ADM-UC-231** (formato de archivo, archivo obligatorio, y el paso de solicitantes).
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-231 en verde (`.xlsx` válido, `.pdf` rechazado, conversión
  igual a DNATO, solicitantes).

### Tarea 7 — Módulo: carga de usuarios (todo o nada + tope)

- **Repositorio:** `traz-comp-adm`.
- **Qué hace:** lee las filas de la planilla (Correo, Nombre, Apellido, Rol). Valida **todas antes de
  crear nada**: correo con formato válido, sin repetidos, rol que exista en la empresa (`REST_BPM
  /roles`), que no sea ya miembro, y que **todas** las filas entren en los lugares libres del plan; las
  que no entran figuran con "tope del plan". **Todo o nada**: si una sola fila tiene error, no se invita
  a nadie. Si todas están bien, se procesan en orden con `Membresias::invitar` (REQ-007); si una
  invitación falla a mitad de camino, se deshacen las anteriores con la compensación de REQ-007 y el
  resultado dice que no se cargó ninguna. Los correos se mandan **recién al final**. El resultado va a
  `seg.cargas_resultados` con entidad "Usuarios". Máximo 100 filas (ver "Supuestos").
- **Cubre:** **ADM-UC-233** (todos los flujos: tope, fila inválida, ya miembro, falla a mitad, tope
  alcanzado, sin tope).
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-233 en verde.

### Tarea 8 — Pantalla Cargas masivas + menú + `data-testid`

- **Repositorio:** `traz-comp-adm`. Controlador `traz-comp-adm/portal/cargas` + vista; menú lateral.
- **Qué hace:** agrega "🗂️ Cargas masivas" bajo "Datos" (`adm-portal-menu-cargas`). La pantalla muestra:
  título y subtítulo (`adm-cargas`), "Entidad" (catálogo + "Usuarios"; las de Mantenimiento con
  "(AssetPlanner)") (`adm-cargas-entidad`), "⬇ Descargar plantilla <entidad>.xlsx"
  (`adm-cargas-plantilla`), el selector de archivo (`adm-cargas-archivo`), el aviso del tope solo con
  "Usuarios" (`adm-cargas-aviso-tope`), "Procesar carga" (`adm-cargas-procesar`), el "Historial de
  cargas" (`adm-cargas-historial`, fila `adm-carga-<carga_id>`) y el "Resultado" con "⬇ CSV"
  (`adm-cargas-resultado`, `adm-cargas-resultado-exportar`). **Tarea explícita para los `data-testid`.**
  Comparar campo por campo contra `doc/v3/dnato/mockups/empresa-cargas.html`. La leyenda de la maqueta
  (nota para el programador) **no** va en la pantalla.
- **Cubre:** **ADM-UC-230** (pantalla, catálogo, plantilla, aviso), **ADM-UC-231** (historial/resultado),
  **ADM-UC-232** (pantalla) y **ADM-UC-233** (aviso del tope).
- **Cómo se verifica:** `phpcs`; comparación maqueta vs pantalla; los `data-testid` presentes.

### Tarea 9 — Permisos y rechazos (entidad desconocida, no administrador, envío falsificado)

- **Repositorio:** `traz-comp-adm` (control del módulo) + `traz-tools` (nada nuevo: usa lo de T2/T4).
- **Qué hace:** además del rechazo en la base, el módulo valida la entidad contra el catálogo **antes** de
  llamar a `POST /carga` (para que el log del módulo registre el intento con el correo). El controlador
  base de REQ-002 ya da el "no administrador" y el "envío falsificado" (sin código de seguridad); acá se
  enganchan los mensajes de la tabla del requerimiento ("Esa entidad no se puede cargar.", "No tenés
  permiso para entrar a esta pantalla.", "La página venció. Volvé a cargarla e intentá de nuevo.").
- **Cubre:** **ADM-UC-234** (entidad fuera del catálogo, no administrador, envío falsificado) y el flujo
  "usuario que no es administrador" de **ADM-UC-230**.
- **Cómo se verifica:** `phpcs`; prueba directa al recurso con `sta.cualquier_cosa` en el campo de entidad
  → se rechaza sin ejecutar nada; DocTest de ADM-UC-234.

### Tarea 10 — Pruebas DocTest (derivados) + regresión

- **Repositorio:** `traz-tools` (`doctest/`).
- **Qué hace:** escribir el `derivados.test_e2e` de ADM-UC-230 a 234 y sus specs
  (`doctest/tests/e2e/specs/adm/`), los page objects que falten y los `data-testid` que aún no estén.
  Cada prueba cubre el flujo principal y los alternativos de su caso. Los datos usan los prefijos de
  `datos_prueba` más un sello de tiempo.
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión); `typecheck` y
  `validate:catalog` en verde. También en verde: DNATO-UC-026 y 027 (la carga de DNATO no cambió).

### Tarea 11 — Cierre: revisar, mover el puntero y abrir los PR

- **Qué hace:** revisar secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última
  corrida DocTest, mover el puntero del submódulo y abrir los PR (módulo primero, después `traz-tools`)
  con enlace cruzado; completar la descripción con los resultados reales. **Aviso para el despliegue:** el
  script sube los DataServices pero no las APIs; este requerimiento **no agrega APIs**.

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🔴 **Procedimiento de la base carga fila por fila** (la revisión lo detecta) | Alta | La Tarea 1 es la puerta: si pasa, Pablo **para** y consulta. El 2026-12-12 decidió pasarlo a todo o nada; el cambio tiene script y vuelta atrás (`sql/REQ-014-solicitantes-todo-o-nada*.sql`) y se probó en la base antes de aplicarlo. |
| 🔴 **Núcleo: llamar los procedimientos de carga desde el DataService** (antes, desde DNATO con conexión directa) | Media | Análisis de impacto del requerimiento aprobado por Rodolfo; los procedimientos **no se modifican**; DNATO-UC-026/027 en verde como regresión |
| **Función nueva de base** (`seg.ejecutar_carga`) | Media | Cambio aditivo, lo decide el equipo; script con vuelta atrás probada en una copia de DEMO |
| **Lugar del archivo para `COPY … FROM`** (el servidor de base tiene que leerlo) | Media | Se usa la carpeta de DNATO en cada ambiente; anotado para la infraestructura nueva (ver "Supuestos") |
| **Carga a medias en AssetPlanner deja filas en la tabla de paso** | Media | La próxima carga de esa entidad se cancela hasta que soporte las limpie, **igual que hoy**; no se borran solas |
| **Invitación a mitad de camino** (Usuarios) | Media | Validar todo antes, compensación de REQ-007, correos al final (ver "Supuestos") |
| **Fuente de datos de AssetPlanner con permisos ampliados** | Media | Fuente aparte con permisos acotados (ver "Supuestos") |
| **DocTest no corrible en local** (sin Apache + MI + base) | Alta | Correr en un entorno con Apache + MI; `./mvnw clean install` en verde |
| **REQ-013 en Borrador** (toca el mismo menú del Portal) | Baja | Sin dependencia funcional; ramas separadas; REQ-014 agrega el menú por su cuenta |

## Dudas resueltas (adoptadas con las propuestas del propio caso)

Las dudas estaban en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-230..234.yaml`; hoy
quedaron en `dudas: []`). **Las resoluciones de abajo se adoptan tal como las proponía cada caso** (o con
el mejor supuesto documentado en "Supuestos") y son las que se programan:

- **"Usuarios" es entidad del módulo** (ADM-UC-230): no va en `sta.entidades_negocio` (si no, DNATO la
  ofrecería sin poder cargarla). Plantilla propia de cuatro columnas (Correo, Nombre, Apellido, Rol),
  dentro del módulo y versionada.
- **La plantilla de "Usuarios" vive en el módulo** (ADM-UC-230): un archivo versionado con el código.
- **Carpeta del archivo** (ADM-UC-231): la misma carpeta de DNATO en cada ambiente (fuera de la parte
  pública si se puede), anotado para la infraestructura nueva.
- **La carga no deja fila en auditoría** (ADM-UC-231): tiene su propio historial; los usuarios creados
  dejan su `miembro.invitar`.
- **Solicitantes de transporte** (ADM-UC-231): copiado tal cual de DNATO, sin la librería de REQ-008.
- **Fuente de datos de AssetPlanner** (ADM-UC-232): fuente aparte con permisos acotados.
- **"Pedile a soporte…"** (ADM-UC-232): soporte de Trazalog, a mano, como hasta ahora.
- **Procedimientos de AssetPlanner** (ADM-UC-232): se revisan con el mismo criterio que los `sta.*`.
- **La invitación sigue en `Membresias`** (ADM-UC-233): pasarla a una API va en un requerimiento aparte.
- **Hasta 100 filas** en la planilla de usuarios (ADM-UC-233).
- **Correo que no sale** (ADM-UC-233): la fila queda ok con el aviso "No pudimos mandar el correo;
  reenviá la invitación desde Usuarios."
- **Correos al final** (ADM-UC-233): validar todo, deshacer con la compensación si algo falla, y mandar
  los correos cuando todas quedaron hechas.
- **Texto del aviso de tope** (ADM-UC-233): "… si no entran todos, no se carga ninguno." (carga total,
  no parcial).
- **Rechazo en módulo + base** (ADM-UC-234): sí, las dos cosas, para que el log del módulo registre el
  intento con el correo.

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
- 🚫 **Nada va directo a la base desde PHP**: todo pasa por `ADMDataService` con `wso2()`. La empresa y el
  correo salen **siempre de la sesión**.
- 🔴 **Núcleo**: no se toca `COREDataService` (los recursos de DNATO siguen suyos); de los
  procedimientos `sta.*` solo se modificó `sta.bulkload_solicitantes_transporte` (decisión de Pablo
  del 2026-12-12, con script y vuelta atrás). Los de AssetPlanner no se modifican. Todo con la puerta
  de la Tarea 1 y el análisis de impacto aprobados.
- 🗄️ **Base aditiva**: solo la función `seg.ejecutar_carga`; nada existente cambia, sin carga de datos.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-014]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...` — cada carga (entidad, quién, filas ok/error) y
  cada rechazo (entidad desconocida, sin vínculo, pendientes), sin datos de las filas.
- 📋 **Maqueta**: `doc/v3/dnato/mockups/empresa-cargas.html`; comparar campo por campo al terminar la
  pantalla (regla de Pablo).
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas de DocTest en rojo y
  los despliegues que hubo que volver atrás.

---

## Métricas de cierre (guía §2.15)

| Qué | Resultado |
|---|---|
| Tareas que necesitaron más de dos intentos | **T8 y T10** (tres corridas cada una: dos en rojo y la tercera en verde) |
| Veces que se escaló a Pro o a Claude | **0**. La puerta de la Tarea 1 se resolvió con la decisión de Pablo del 2026-12-12 (todo o nada), sin escalar a Pro/Claude |
| Avisos test-gap abiertos | **10** (detalle en `doc/v3/administracion/REQ-014-T11-CIERRE.md`) |
| Devoluciones en la revisión de Rodolfo | **0** todavía (el plan está aprobado; falta la revisión del PR) |
| Corridas de DocTest en rojo por tarea | T2 1 · T5 1 · T7 1 · T8 2 · T9 1 · T10 2 = **8**; T11 **0**. La corrida completa de T1 también fue roja, por fallas de suites ajenas |
| Despliegues que hubo que volver atrás | **0** (no hubo despliegues) |
