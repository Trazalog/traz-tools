# REQ-015 · Módulo Administración — Plan de trabajo

Plan de Pablo para las pantallas de **Formularios de la empresa**: el listado y el constructor del
Portal (propios y globales disponibles, vista previa, "Usar como base" y "Dónde se usan") y los
**Formularios globales** de la Consola con su catálogo de puntos de uso. Revisa Rodolfo. Forma de
trabajo: `doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> **Estado: TAREAS 1 A 15 EJECUTADAS + CIERRE TÉCNICO; MERGEADO EN `develop` (2026-12-12).**
> Casos `ADM-UC-250` a `ADM-UC-255` en `estado: validado`. La aprobación la dio **Pablo por
> instrucción directa** el 2026-12-12; el comentario **`✅ Plan aprobado`** de Rodolfo en el PR quedó
> como formalidad y no frenó la ejecución. Pull requests unidos:
> [traz-comp-adm#18](https://github.com/Trazalog/traz-comp-adm/pull/18) (código del módulo, merge
> `2ae4100`, primero) y [traz-tools#716](https://github.com/Trazalog/traz-tools/pull/716) (base,
> DataService y DocTest, merge `066dfaa`); el puntero del submódulo quedó en el `develop` del módulo.
> En el cierre técnico se corrigieron los parámetros repetidos de 9 recursos del DataService, se dejó
> verde el control de CI que carga la suite sin el submódulo privado, se corrió PHPCompatibility
> (0 errores), REQ-015 **4/4** y la regresión `ALM-UC-010` **5/5**. **Falta el despliegue a DEMO y las
> pruebas posteriores** (DEMO y producción no se probaron, pedido de Pablo): el paso a paso y la lista
> de pruebas quedaron en
> [`doc/despliegue/req-015-formularios-demo.md`](../doc/despliegue/req-015-formularios-demo.md).
> Detalle del cierre en
> [`doc/v3/administracion/REQ-015-CIERRE-TECNICO-2026-12-12.md`](../doc/v3/administracion/REQ-015-CIERRE-TECNICO-2026-12-12.md).

## Qué se construye (y qué no se toca)

Se construye **solo el ABM**: administrar formularios y elegir qué formulario usa cada pantalla. La
decisión de Rodolfo del 2026-11-10 sigue firme: **está prohibido tocar cómo se muestran, se dibujan o
se completan los formularios en Tools**.

| Se toca | No se toca |
|---|---|
| `traz-comp-adm`: pantallas, constructor, vista previa, listas y puntos de uso | `application/modules/traz-comp-formularios` (el módulo que dibuja en Tools) |
| `traz-tools`: estructura real de `frm.*` versionada, recursos **nuevos** en `ADMDataService.dbs` y un script de base aditivo | `FRMDataService.dbs` (combos de tareas, subtareas y etapas) y `Forms.php` / `Form.php` |
| Filas **nuevas** de `core.tablas` (listas y configuración de un punto que la empresa no tenía) | El disparador `configuracion_inicial_empresa_trg` (clona "Entrega Materiales" de la 9000) |
| Filas **existentes** de `frm.*` y de configuración al editar o inactivar (con el análisis de impacto aprobado) | La empresa plantilla 9000 (no aparece en el Portal ni en la Consola hasta REQ-017) |

Las pantallas de Tools que leen la configuración (`Entrega_Material.php`, `Order.php`,
`Herramienta.php`) **no cambian de código**: ven enseguida lo que se elige en "Dónde se usan" porque
ya leen `core.tablas` (`configuraciones/formulario_<punto>`).

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | Modelo **`Formularios`**, librería de vista previa, pantalla **Formularios** del Portal (`portal/formularios`), constructor (`portal/formulario/…`), pestaña **Dónde se usan**, pantalla **Formularios globales** de la Consola (`consola/formularios`) y la pestaña **Formularios** de la ficha de empresa (solo lectura). Menús laterales del Portal y de la Consola. |
| **`traz-tools`** | El **retrato de `frm.*`** sacado de DEMO (Tarea 1), el **script aditivo** con las funciones de base y su vuelta atrás (Tarea 2), los **recursos nuevos** de `ADMDataService.dbs` (Tareas 3 a 5), `doctest/` y el **puntero** del submódulo. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-015-administracion-formularios`**,
  desde `develop`.
- **traz-tools**: la rama sale de `develop` con el plan; el PR se abre **en borrador** con solo el plan
  y pasa a revisión cuando estén las tareas. Es el PR donde Rodolfo deja **`✅ Plan aprobado`**.
- **traz-comp-adm**: PR a `develop` del módulo, se une primero; después se mueve el puntero en
  `traz-tools`. El submódulo está hoy en **HEAD detached**: antes del primer commit hay que crear ahí
  la rama `feature/req-015-administracion-formularios` (regla de agentes §1), o el commit queda suelto.
- No se commitea nada hasta que Pablo lo pida (regla de agentes §2).

## Dependencias con otros requerimientos

Estado verificado contra `requerimientos/README.md` (2026-12-12):

| Requerimiento | Estado hoy | Qué necesita REQ-015 de él |
|---|---|---|
| REQ-002 · esqueleto | Hecho | Controlador base (sesión obligatoria, empresa de la sesión, protección de envíos), Portal y Consola, 404 |
| REQ-004 · base y atributos | Hecho | Auditoría (`seg.auditoria`) y la decisión de dejar los atributos de `frm.*` para este requerimiento |
| REQ-008 · consola de empresas | Hecho | La ficha de la empresa, con la pestaña "Formularios" hoy como marcador ("Llega con REQ-015") |
| REQ-013 · actividad y auditoría | Hecho | Lectura de la Actividad de la empresa, donde se ven los cambios de formularios |
| REQ-017 · formularios globales en Tools | **Borrador** | **No bloquea**: REQ-015 guarda "Global al alta" y muestra la leyenda; el disparador y los combos cambian recién en REQ-017 |

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Retrato de `frm.*` y datos reales** | La **primera tarea** de Pablo: sacar de DEMO la estructura real de `frm.*` (con `frm.items.multiple`) y el estado de los datos (formularios sin empresa, configuraciones, nombres repetidos, claves de pañol). **Solo lectura**, no cambia nada. Si la estructura real no coincide con la del requerimiento, Pablo **para** y ajusta el script | Antes de escribir el script aditivo |
| **Análisis de impacto** | Escribir filas de `frm.formularios` / `frm.items`, listas nuevas de `core.tablas` y la configuración de los puntos de uso; inactivar limpia configuraciones existentes | **Aprobado para planificar y construir** con el OK del PM a las propuestas (2026-12-12); el detalle queda en la sección "Análisis de impacto" del requerimiento. La aprobación final del plan por Rodolfo se hace en el PR (`✅ Plan aprobado`) |
| **Cambio de base aditivo** | Columnas nuevas de `frm.formularios`, tabla `seg.formularios_puntos_uso` con su carga inicial y funciones nuevas en `seg` | Lo decide el equipo (regla de Rodolfo del 2026-11-10); script con vuelta atrás probada en una copia de DEMO |
| **Verificación §8.5 en producción** | Qué formularios sin `empr_id` existen y si alguno es de un cliente puntual | Antes de desplegar; si aparece uno de un cliente, se asigna a su empresa con un script aparte (no es M-7b) |
| **Plan aprobado** | Las tareas de este plan | Comentario `✅ Plan aprobado` de Rodolfo |

## Decisiones que toma este plan

1. **Datos → reglas → pantallas** (guía §2.4): primero el retrato de la base, después el script y las
   funciones, después los recursos del DataService, y recién al final las pantallas.
2. **La primera tarea es solo lectura** (F-5): versionar la estructura real de `frm.*` antes de escribir
   una sola línea de DDL. Es la forma de no inventar columnas que la base no tiene (hoy `multiple` no
   está en ningún script del repositorio).
3. **Las reglas de negocio viven en la base**: las funciones `seg.*` hacen en **una sola transacción**
   el guardado (cabecera + ítems + listas + auditoría), el cambio de estado con la limpieza de la
   configuración, la copia y el guardado de uso. El módulo valida lo mismo **antes** de llamar, para
   dar mensajes claros y registrar el intento; la base es la última defensa.
4. **Los recursos del DataService se parten en tres tareas** (lecturas de formularios, lecturas de
   puntos de uso y ABM, escrituras), cada una comprobable por `./mvnw clean install` y por `curl`.
5. **La vista previa usa la función existente `form($data)`** y la llama con el segundo parámetro en
   verdadero (`form($data, true)`), que **oculta el botón "Guardar"**. No se usa `nuevoForm()` porque
   crea una respuesta. Para ver cambios sin guardar, el constructor manda la definición a un recurso
   **del módulo** que dibuja y no escribe nada.
6. **Un solo modelo nuevo en el módulo** (`Formularios`): todas las pantallas hablan por ahí; ninguna
   consulta la base ni usa `FRMDataService`.
7. **Las listas de opciones globales se marcan en la vista previa** con "(global · en Tools se ve
   vacía)", porque F-1 (resolver empresa → global al dibujar en Tools) está prohibido en este plan.
8. **El ancho se guarda como la clase de hoy**: Completo = `col-md-12`, Mitad = `col-md-6`, Un tercio =
   `col-md-4`. El nombre del formulario se limita a **45** caracteres (el largo real de la columna).
9. **Inactivar usa solo el estado nuevo** (`inactivo`); la columna `eliminado` existente no se toca.
   Reactivar **no** devuelve el formulario a las pantallas: se vuelve a elegir en "Dónde se usan".
10. **"Ninguno" da de baja la fila de configuración** (`eliminado`), que es lo que hoy deja la pantalla
    de Tools sin formulario. Si la fila no existe, se crea al guardar.
11. **Los `data-testid` se agregan en la tarea de cada pantalla**, explícitamente, y cada pantalla se
    compara campo por campo contra su maqueta (regla de Pablo).
12. **El correo a los administradores al inactivar un global** se manda con la librería de correo que ya
    usa el módulo; si el correo falla, la baja **no** se deshace: se registra y se avisa en pantalla.

## Supuestos

Los `[SUPUESTO]` del requerimiento y las respuestas adoptadas (ver "Dudas resueltas"):

- **Nombres de las funciones nuevas**: `seg.guardar_formulario`, `seg.cambiar_estado_formulario`,
  `seg.copiar_formulario`, `seg.guardar_uso_formulario` y `seg.guardar_punto_uso` `[SUPUESTO]`,
  confirmados por el equipo (cambio de base aditivo).
- **Tabla nueva**: `seg.formularios_puntos_uso (clave, pantalla, modulo, form_id_alta, orden, fec_alta,
  usuario)` `[SUPUESTO]`. Carga inicial: las cuatro claves de la maqueta
  (`formulario_entrega_materiales`, `formulario_salida_herramientas`,
  `formulario_recepcion_herramientas`, `formulario_checklist_herramientas`), con `form_id_alta` nulo.
  Si la Tarea 1 confirma que salida y recepción comparten clave, quedan **tres** filas y una sola
  pantalla "Salida y recepción de pañol".
- **Columna `copiado_de`**: entero nulo, **sin clave foránea** `[SUPUESTO]`; la copia nunca se borra,
  así que no hace falta la restricción y se evita un cambio extra en una tabla del núcleo.
- **Ruta del constructor nuevo**: `portal/formulario/nuevo` y `consola/formulario/nuevo` `[SUPUESTO]`
  (el requerimiento escribe `<form_id>` para editar; para crear no hay número todavía).
- **Ámbito del nombre**: los propios son únicos entre los de la empresa; los globales, entre los
  globales. Un propio puede llamarse igual que un global (es lo que propone "Usar como base").
- **Listas al copiar**: si la empresa ya tiene una lista con el mismo nombre, se usa la de la empresa y
  no se copia; la pantalla lo avisa.
- **Tipos avanzados** (`service`, `urlConsultor`, `urlEvaluador`): solo la Consola los ofrece. Al copiar
  un global se copian tal cual y en el Portal se ven **bloqueados** con "lo configura Trazalog".
- **Vista previa**: `info_id = 0`, sin botón de guardar y sin escribir en
  `frm.instancias_formularios`. Las listas globales se marcan como se explicó.
- **Formulario del autorregistro**: en la Consola se ve con "lo usa el autorregistro" y **solo vista
  previa**, sin "Editar" ni "Inactivar". El número se confirma en la Tarea 1 y se guarda en una
  constante **del módulo** (`ADM_FORM_AUTORREGISTRO`) `[SUPUESTO]`.
- **"Global al alta"**: se muestra y se guarda desde ya, con la leyenda "Se va a usar cuando el alta de
  empresa escriba la configuración (todavía clona desde la empresa plantilla)." Hasta REQ-017 no lo lee
  nadie.
- **Empresa plantilla 9000**: sus formularios **no** se muestran en el Portal ni en la Consola hasta
  REQ-017 `[SUPUESTO]`, para que nadie los renombre y rompa el clonado del disparador de alta. Las
  lecturas filtran `empr_id = 9000`.
- **Formularios sin empresa de un cliente**: la Tarea 1 corre la verificación §8.5 en DEMO y en
  producción; si hay alguno identificable como de un cliente, se asigna a su empresa con un script
  aparte antes de desplegar (solo esas filas; **no** es la migración M-7b).
- **Correo al inactivar un global**: se avisa a los administradores de cada empresa afectada; el envío
  no bloquea la baja y queda en el log.
- **Fecha de validación**: `2026-12-12` (la del último estado del proyecto en `doc/v3/STATE.md`).

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Retrato de frm.* y datos reales (🔴 solo lectura)"] --> T2
  T2["T2 · Script aditivo + funciones seg.* (base)"] --> T3
  T2 --> T4
  T3["T3 · DataService: formularios y listas (lecturas)"] --> T5
  T4["T4 · DataService: puntos de uso y ABM (lecturas)"] --> T5
  T3 --> T6
  T5["T5 · DataService: guardar, estado, copia y uso (escrituras)"] --> T6
  T6["T6 · Módulo: modelo Formularios + librería de vista previa"] --> T7
  T6 --> T8
  T7["T7 · Portal: listado, estado y menú (250)"] --> T10
  T8["T8 · Portal: constructor (251)"] --> T9
  T8 --> T10
  T9["T9 · Portal: vista previa sin respuesta (252)"] --> T13
  T10["T10 · Portal: duplicar y usar como base (253)"] --> T13
  T7 --> T11
  T3 --> T11
  T5 --> T11
  T11["T11 · Portal: Dónde se usan (254)"] --> T13
  T6 --> T12
  T5 --> T12
  T12["T12 · Consola: globales, puntos de uso y ficha de empresa (255)"] --> T13
  T13["T13 · Permisos y rechazos (todas)"] --> T14
  T14["T14 · DocTest + regresión ALM/PAN"] --> T15
  T15["T15 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Retrato real de `frm.*` y de los datos (🔴 puerta, solo lectura)

- **Repositorio:** `traz-tools`.
- **Qué hace:** correr el archivo de consultas de solo lectura que ya está en
  `doc/v3/administracion/sql/REQ-015-consultas-lectura.sql` contra **DEMO**:
  - Q0: `pg_dump --schema-only -n frm` a `doc/v3/administracion/sql/frm-schema-demo-2026-12-12.sql`,
    versionado en el repositorio. Tiene que traer `frm.items.multiple`.
  - Q1 a Q6: columnas, restricciones, índices, disparadores, funciones que asignan `info_id` y
    secuencias del esquema `frm`.
  - B1 a B10: formularios sin empresa, inventario por empresa, tipos y anchos reales, nombres internos
    y de formulario repetidos, mapa de `configuraciones/formulario_*`, listas y cantidad de respuestas.
  - Confirmar en el código de pañol qué clave lee cada pantalla (salida, recepción, checklist) para
    definir las filas de puntos de uso, y cuál es el formulario del autorregistro.
  - Correr **B1 y B8 también en producción** (solo lectura), antes de desplegar.
- **Entregable:** `doc/v3/administracion/REQ-015-RELEVAMIENTO-DATOS.md` con los resultados, las
  diferencias contra el requerimiento y la lista de formularios sin empresa revisada.
- **Regla de freno:** si `frm.items.multiple` no existe, si el `info_id` se asigna de una forma que el
  módulo no contempla, o si aparecen datos que las reglas nuevas rechazan y no hay forma de corregirlos
  sin tocar producción, **Pablo para y lo consulta** antes de la Tarea 2.
- **Cubre:** la tarea 0 (F-5) del requerimiento y la precondición de todas las demás.
- **Cómo se verifica:** el `.sql` del esquema y el informe están versionados; no se ejecutó ningún
  `insert`, `update`, `delete` ni DDL.

### Tarea 2 — Script aditivo de base + funciones `seg.*` + vuelta atrás

- **Repositorio:** `traz-tools`; scripts en `doc/v3/administracion/sql/REQ-015-formularios.sql` y
  `REQ-015-formularios-vuelta-atras.sql`.
- **Qué hace:**
  - `frm.formularios`: columnas nuevas `estado` (`borrador` / `publicado` / `inactivo`, por defecto
    `publicado`) y `copiado_de` (entero nulo).
  - Tabla nueva `seg.formularios_puntos_uso` con su carga inicial (ver "Supuestos").
  - Funciones nuevas, todas en `seg` y en **una sola transacción** por operación:
    - `seg.guardar_formulario(...)`: cabecera, ítems, listas nuevas, auditoría; valida nombre único del
      ámbito, nombre interno único, publicar con al menos un campo con nombre, campos bloqueados si hay
      respuestas, tipos avanzados solo superusuario (recibe `es_super`, que el DataService pone desde la
      sesión). También da de baja un ítem (`eliminado`), conservando las respuestas viejas.
    - `seg.cambiar_estado_formulario(...)`: cambia el estado y, si estaba en uso, deja "Ninguno" en los
      puntos de la empresa (Portal) o de **todas** las empresas (Consola) en la misma transacción;
      devuelve las empresas y pantallas afectadas para el correo.
    - `seg.copiar_formulario(...)`: copia cabecera, ítems y listas; usa la lista de la empresa si ya
      existe; deja `borrador` y `copiado_de`.
    - `seg.guardar_uso_formulario(...)`: escribe o da de baja la fila
      `configuraciones/formulario_<punto>` de la empresa; crea la fila si no existía; valida que el
      formulario sea propio o global y esté publicado.
    - `seg.guardar_punto_uso(...)`: alta y edición de un punto de uso del catálogo (Consola).
  - Auditoría en la misma operación: `formulario.crear`, `formulario.editar`, `formulario.publicar`,
    `formulario.inactivar`, `formulario.activar`, `formulario.duplicar`, `formulario.copiar`,
    `formulario.punto_uso`, `lista.crear`, `punto_uso.editar` `[SUPUESTO]`.
- **Cubre:** las reglas 1 a 10 del requerimiento y los datos de las seis pantallas. La parte de escritura
  de ADM-UC-250 a ADM-UC-255.
- **Cómo se verifica:** corrida real en una **copia de DEMO** dentro de una transacción con rollback,
  con constancia en `doc/v3/administracion/sql/REQ-015-corrida-2026-12-12.md`: guardar, publicar,
  inactivar en uso (la configuración queda en "Ninguno"), copiar (lista existente y lista nueva),
  "Ninguno" y alta de punto de uso. La vuelta atrás deja la base como estaba.

### Tarea 3 — DataService: formularios y listas (lecturas)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (**solo se agrega**; no se toca
  `FRMDataService.dbs`).
- **Qué hace:** recursos nuevos de lectura:
  - `GET /empresa/{empr_id}/formularios`: propios (todos los estados, **sin la empresa 9000**) y
    globales publicados, con estado, campos, "dónde se usa", respuestas y "copiado de".
  - `GET /consola/formularios`: globales con estado, campos, empresas que los usan, copias, "al alta"
    y el formulario del autorregistro marcado.
  - `GET /empresa/{empr_id}/formulario/{form_id}`: cabecera, ítems y valores de las listas; verifica
    que sea de la empresa o global y devuelve si es de solo lectura.
  - `GET /empresa/{empr_id}/listas`: listas de la empresa y globales, con su origen.
  - `GET /lista/{nombre}/empresa/{empr_id}`: resuelve empresa → global (para la vista previa) y avisa
    si la lista no existe.
- **Cubre:** el listado de ADM-UC-250, el constructor y las listas de ADM-UC-251, la vista previa de
  ADM-UC-252 y la copia de ADM-UC-253.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de cada recurso con empresa con y sin
  formularios, formulario propio, global y ajeno, listas de la empresa y globales, lista inexistente.

### Tarea 4 — DataService: puntos de uso y ABM (lecturas)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** recursos nuevos de lectura:
  - `GET /formularios/puntos-uso`: catálogo de puntos (clave, pantalla, módulo, global al alta).
  - `GET /empresa/{empr_id}/formularios/uso`: para cada punto, lo elegido por la empresa, con nombre,
    origen (propio/global) y estado (para deshabilitar borradores e inactivos).
  - `GET /empresa/{empr_id}/formularios/usos-abm`: procesos (`pro.procesos_forms`), tareas estándar
    (`tst.tareas_std`) y etapas (`prd.etapas`) con su formulario, **solo lectura**.
  - `GET /consola/formularios/puntos-uso`: el catálogo con la cantidad de empresas que usa cada global
    `[SUPUESTO]` (si no alcanza con el de la Tarea 3).
- **Cubre:** "Dónde se usan" de ADM-UC-254 y las pestañas "Globales" y "Puntos de uso" de ADM-UC-255.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` (empresa sin configuraciones, con
  propias y globales, punto sin fila, proceso/tarea/etapa con y sin formulario).

### Tarea 5 — DataService: guardar, estado, copia y uso (escrituras)

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** recursos nuevos de escritura:
  - `PUT /formulario`: cabecera + ítems + listas nuevas; llama a `seg.guardar_formulario` con la
    empresa y el correo **de la sesión**; en la Consola, empresa nula y solo superusuario.
  - `PUT /formulario/estado`: `{form_id, estado}` → `seg.cambiar_estado_formulario`; devuelve las
    empresas y pantallas afectadas.
  - `POST /formulario/copia`: `{origen_id, nombre}` → `seg.copiar_formulario`.
  - `PUT /empresa/formulario/uso`: `{punto, form_id}` (`form_id` vacío = "Ninguno") →
    `seg.guardar_uso_formulario`.
  - `PUT /consola/formularios/punto-uso`: alta/edición de un punto de uso →
    `seg.guardar_punto_uso`.
- **Cubre:** el guardado y la publicación de ADM-UC-251, inactivar/activar de ADM-UC-250, la copia de
  ADM-UC-253, "Dónde se usan" de ADM-UC-254 y los puntos de uso de ADM-UC-255.
- **Cómo se verifica:** `./mvnw clean install` en verde; `curl` de cada recurso (guardar nuevo, editar,
  publicar sin campos → rechazo, nombre repetido → rechazo, inactivar en uso, copiar, "Ninguno",
  punto de uso nuevo), siempre con la empresa de la sesión y sin aceptar `empr_id` del navegador.

### Tarea 6 — Módulo: modelo `Formularios` + librería de vista previa

- **Repositorio:** `traz-comp-adm`.
- **Qué hace:** modelo nuevo `Formularios` que es el **único** cliente de los recursos de las Tareas 3
  a 5, con el mismo patrón de los demás modelos del módulo (`REST_ADM` + `rest->callAPI`, sin consultar
  la base): listar, obtener, guardar, cambiar estado, copiar, listas, valores de lista, puntos de uso,
  uso por empresa, usos del ABM, guardar uso y guardar punto de uso. Maneja el servicio caído sin
  inventar datos ("No pudimos cargar los formularios. Probá de nuevo en un rato."). Registra en el log
  `#TRAZA | ADM | Formularios | <metodo>() ...` cada guardado, estado, copia y cambio de uso, y cada
  rechazo, sin datos personales.
- **Además:** librería `Formulario_vista` que arma el objeto que espera `form($data)` (incluido
  `values` de cada lista) y la llama con `form($data, true)` para que **no muestre el botón Guardar**.
- **Cubre:** el soporte de todas las pantallas; en particular la regla de que la empresa sale de la
  sesión y la vista previa no escribe.
- **Cómo se verifica:** `php -l` y `phpcs` con PHPCompatibility 5.6; prueba de que el modelo no tiene
  SQL ni `$this->db`.

### Tarea 7 — Portal: listado de formularios, estado y menú (ADM-UC-250)

- **Repositorio:** `traz-comp-adm`. Controlador `Portal::formularios()` y `Portal::formulario_estado()`;
  vista `portal_formularios.php`.
- **Qué hace:** menú **"📝 Formularios"** (`adm-portal-menu-formularios`) en las vistas del Portal que
  comparten el menú lateral. Pestañas "Formularios" (`adm-formularios-tab-lista`) y "Dónde se usan"
  (`adm-formularios-tab-uso`). "＋ Nuevo formulario" (`adm-formularios-nuevo`). Tabla de **Mis
  formularios** (`adm-formularios-propios`; fila `adm-formulario-<form_id>`) con Formulario (nombre y
  "copiado de …" o "creado el …"), Estado, Campos, Dónde se usa, Respuestas y acciones "Editar"
  (`adm-formulario-editar`), "Vista previa"
  (`adm-formulario-vista-previa`), "Duplicar" (`adm-formulario-duplicar`), "Publicar" / "Inactivar" /
  "Activar" (`adm-formulario-publicar`, `adm-formulario-inactivar`, `adm-formulario-activar`). Bloque
  **Globales disponibles** (`adm-formularios-globales`; columnas Formulario, Campos y "Lo usás en")
  con "Vista previa" y "⧉ Usar como base" (`adm-formulario-usar-base`), **sin "Editar"**. Ventana de inactivar
  (`adm-formulario-inactivar-modal`, `adm-inactivar-confirmar`) con el texto del requerimiento: avisa
  dónde se usa, cuántas respuestas hay y que la pantalla quedará sin formulario. "Activar" no vuelve a
  asignar la pantalla.
- **Cubre:** **ADM-UC-250** completo (incluye inactivar en uso, baja lógica, respuestas viejas,
  formularios de otra empresa y no administrador).
- **Cómo se verifica:** `phpcs`; comparación campo por campo contra
  `doc/v3/dnato/mockups/empresa-formularios.html`; `data-testid` presentes; ADM-UC-250 en verde.

### Tarea 8 — Portal: constructor (ADM-UC-251)

- **Repositorio:** `traz-comp-adm`. Controlador `Portal::formulario($form_id = 'nuevo')`; vista
  `portal_formulario_editor.php`.
- **Qué hace:** cabecera con Nombre (obligatorio, 45, único en el ámbito) y Descripción (300); paleta de
  tipos agrupada (Texto, Elegir, Adjuntos, Diseño), **sin** los avanzados en el Portal (se muestra
  "Los tipos avanzados (lista desde servicio / URL) solo los configura Trazalog."); campos
  arrastrables con etiqueta, nombre interno sugerido (minúsculas, sin acentos, espacios por "_"),
  obligatorio, ancho (Completo/Mitad/Un tercio), valor por defecto; listas existentes ("de tu empresa"
  / "(global)") o "＋ Crear lista nueva" (nombre y valores uno por línea) y "Permite varias"; "Guardar
  borrador" y "Publicar". Con respuestas: nombre interno y tipo **bloqueados** y el servidor rechaza
  igual el cambio; se puede dar de baja un ítem (queda `eliminado`, el dibujo de Tools ya lo oculta y
  las respuestas viejas lo conservan). Mensajes de la tabla del requerimiento. `data-testid` del constructor completo
  (`adm-constructor`, `adm-constructor-nombre`, `adm-constructor-descripcion`, `adm-constructor-paleta`,
  `adm-tipo-<tipo>`, `adm-constructor-campos`, `adm-campo-<name>`, `adm-campo-props`,
  `adm-campo-etiqueta`, `adm-campo-nombre`, `adm-campo-obligatorio`, `adm-campo-ancho`,
  `adm-campo-defecto`, `adm-campo-lista`, `adm-campo-lista-nueva`, `adm-campo-lista-nombre`,
  `adm-campo-lista-valores`, `adm-campo-multiple`, `adm-constructor-guardar`,
  `adm-constructor-publicar`, `adm-constructor-error`, `adm-constructor-ok`,
  `adm-constructor-aviso-respuestas`).
- **Cubre:** **ADM-UC-251** completo (todos los tipos, nombre interno, listas, publicar sin campos,
  nombre repetido, formulario con respuestas y tipos avanzados rechazados).
- **Cómo se verifica:** `phpcs`; comparación con `doc/v3/dnato/mockups/empresa-formulario-editor.html`;
  guardar borrador y publicar; los rechazos se prueban también por envío directo; ADM-UC-251 en verde.

### Tarea 9 — Portal: vista previa sin respuesta (ADM-UC-252)

- **Repositorio:** `traz-comp-adm`. Recurso del módulo `POST portal/formulario/vista-previa` (AJAX con
  el código de seguridad del controlador base).
- **Qué hace:** dibuja el formulario con `form($data, true)` (mismo helper que Tools, sin botón de
  guardar) usando la definición actual, incluso cambios sin guardar del constructor; `info_id = 0`; no
  crea ninguna respuesta; resuelve las listas empresa → global y marca la global con
  "(global · en Tools se ve vacía)"; una lista inexistente se ve vacía con aviso. Muestra el aviso de
  la vista previa y, en el constructor, `adm-vista-previa` y `adm-constructor-vista-previa`.
- **Cubre:** **ADM-UC-252** completo (vista previa, lista global, cambios sin guardar, lista
  inexistente, sin respuesta nueva).
- **Cómo se verifica:** `phpcs`; contar las filas de `frm.instancias_formularios` antes y después de
  abrir la vista previa varias veces (no cambia); ADM-UC-252 en verde.

### Tarea 10 — Portal: duplicar y "Usar como base" (ADM-UC-253)

- **Repositorio:** `traz-comp-adm`. Ventana de nombre de la copia
  (`adm-formulario-copia-modal`, `adm-copia-confirmar`) y llamada a `POST /formulario/copia`.
- **Qué hace:** "⧉ Usar como base" sobre un global y "Duplicar" sobre un propio piden el nombre y crean
  en **una** operación la copia en `borrador` con `copiado_de`; abren el constructor con el aviso
  "Esta copia no sigue los cambios del formulario global" (`adm-constructor-aviso-copia`). Si la
  empresa ya tiene una lista con el mismo nombre, se usa la de la empresa (aviso). Los tipos avanzados
  se copian y quedan bloqueados. Nombre repetido → "Ya hay un formulario con ese nombre". La copia no
  se asigna sola a ninguna pantalla.
- **Cubre:** **ADM-UC-253** completo (copia, no sigue al global, duplicar propio, nombre repetido, no
  se usa sola).
- **Cómo se verifica:** `phpcs`; comparación con la maqueta; ADM-UC-253 en verde.

### Tarea 11 — Portal: "Dónde se usan" (ADM-UC-254)

- **Repositorio:** `traz-comp-adm`. Pestaña dentro de `portal_formularios.php` y controlador
  `Portal::formulario_uso()`.
- **Qué hace:** una fila por punto de uso (`adm-uso-<clave>`): Pantalla, Módulo y selector con los
  propios **publicados**, los globales **publicados** ("🌐 … (global)") y "Ninguno"; los borradores
  aparecen deshabilitados con "(propio · borrador, publicalo primero)". "Guardar"
  (`adm-formularios-uso-guardar`) escribe la configuración. "Ninguno" avisa "La pantalla quedará sin
  formulario" y da de baja la fila. Abajo, **solo lectura** (`adm-formularios-usos-abm`): procesos,
  tareas estándar y etapas con su formulario y enlaces "Ir a Procesos →", "Ir a Tareas estándar →",
  "Ir a Etapas →". Confirmar antes de construir si salida y recepción de pañol comparten clave; si es
  así, una sola fila "Salida y recepción de pañol".
- **Cubre:** **ADM-UC-254** completo (propio, global, ninguno, Tools lo refleja, borrador no elegible,
  formulario de otra empresa, ABM en solo lectura).
- **Cómo se verifica:** `phpcs`; comparación con la maqueta; abrir en Tools la pantalla de entrega y
  ver el formulario elegido (sin tocar su código); ADM-UC-254 en verde.

### Tarea 12 — Consola: globales, puntos de uso y ficha de empresa (ADM-UC-255)

- **Repositorio:** `traz-comp-adm`. Controlador `Consola::formularios()`, `Consola::formulario($id =
  'nuevo')`, `Consola::punto_uso()`; vista `consola_formularios.php`; pestaña "Formularios" de
  `consola_empresa_ficha.php`.
- **Qué hace:**
  - Menú **"📝 Formularios globales"** (`adm-consola-menu-formularios`) y título
    (`adm-consola-formularios`), pestañas **Globales** y **Puntos de uso**.
  - Tabla de globales (`adm-globales-tabla`; fila `adm-global-<form_id>`) con Formulario, Estado,
    Campos, Empresas que lo usan, Copias y "Al alta de empresa"; "＋ Nuevo global"
    (`adm-consola-formularios-nuevo`), "Editar", "Vista previa", "Publicar" / "Inactivar". Mismo
    constructor, con los **tipos avanzados** y la posibilidad de crear **listas globales** en
    `core.tablas` (sin empresa).
  - Inactivar un global en uso: ventana (`adm-global-inactivar-modal`,
    `adm-global-inactivar-confirmar`) con la cantidad de empresas y pantallas; al confirmar, deja
    "Ninguno" en esas empresas, no toca las copias y **manda correo** a sus administradores (si falla,
    se registra y la baja sigue).
  - Pestaña **Puntos de uso** (`adm-puntos-uso`; fila `adm-punto-<clave>`): Clave, Pantalla, Módulo,
    "Global al alta" (selector) y "＋ Punto de uso" (`adm-puntos-uso-nuevo`), con la leyenda de que
    recién se usará cuando el alta escriba la configuración (REQ-017).
  - El formulario del autorregistro se ve con "lo usa el autorregistro" y **solo vista previa**.
  - En la ficha de la empresa, la pestaña "Formularios" muestra los propios en **solo lectura**.
- **Cubre:** **ADM-UC-255** completo (globales, tipos avanzados, inactivar global en uso, copias
  intactas, puntos de uso, autorregistro, no superusuario).
- **Cómo se verifica:** `phpcs`; comparación con `doc/v3/dnato/mockups/consola-formularios.html`;
  inactivar un global de prueba y verificar que las empresas quedan en "Ninguno" y las copias intactas;
  ADM-UC-255 en verde.

### Tarea 13 — Permisos y rechazos (todas las pantallas)

- **Repositorio:** `traz-comp-adm` (control y mensajes) y `traz-tools` (validaciones de las funciones,
  ya hechas en T2).
- **Qué hace:** además de lo que ya hace el controlador base de REQ-002 (sesión → permiso → código de
  seguridad → ejecutar), se cubren los rechazos del requerimiento: no administrador en el Portal, no
  superusuario en la Consola, formulario de otra empresa (404 "Esa página no existe."), formulario en
  borrador o inactivo elegido por envío manipulado, ítem de tipo avanzado desde el Portal, cambio de
  nombre interno o tipo con respuestas, nombre de formulario o nombre interno repetido, publicar sin
  campos, y lista inexistente. El servidor rechaza **siempre**, aunque la pantalla no ofrezca la
  opción.
- **Cubre:** los flujos alternativos de **ADM-UC-250 a ADM-UC-255** que no son de pantalla.
- **Cómo se verifica:** `phpcs`; pedidos directos a cada recurso con datos ajenos o inválidos (todos
  rechazados, sin cambios en la base); DocTest de los casos alternativos.

### Tarea 14 — DocTest: derivados, specs y regresión

- **Repositorio:** `traz-tools` (`doctest/`).
- **Qué hace:** completar `derivados.test_e2e` de `ADM-UC-250` a `ADM-UC-255` y escribir los specs en
  `doctest/tests/e2e/specs/adm/` (por ejemplo `ADM-UC-250-255.formularios.spec.ts`), los page objects
  que falten y los datos de prueba (P-1, P-2, G-1 a G-3) con sello de tiempo. Cada prueba recorre el
  flujo principal y los alternativos de su caso. Ajustar la carga inicial de la base de prueba si hace
  falta.
- **Cómo se verifica:** `npm run typecheck` y `npm run validate:catalog` en verde;
  `npm run doctest -- --entorno local` en verde (nuevas + regresión); **ALM y PAN** de `regresion` en
  verde, porque usan esos formularios.

### Tarea 15 — Cierre: revisar, mover el puntero y abrir los PR

- **Qué hace:** revisar secretos y marcadores de conflicto; `phpcs` con PHPCompatibility 5.6;
  `./mvnw clean install` en verde; `validate:catalog`; última corrida DocTest. Revisar que el
  `git diff` **no** tenga cambios en `application/modules/traz-comp-formularios`,
  `FRMDataService.dbs` ni el disparador. Mover el puntero del submódulo y abrir los PR (módulo primero,
  después `traz-tools`) con enlace cruzado; completar la descripción con los resultados reales y las
  métricas.
- **Aviso para el despliegue:** el script sube los DataServices pero no las APIs; este requerimiento
  **no agrega APIs**. Orden: primero el script `REQ-015-formularios.sql`, después `ADMDataService.dbs`
  y el módulo. Antes de desplegar, correr la verificación §8.5 en producción.

---

## Riesgos

| Riesgo | Gravedad | Cómo se cubre |
|---|---|---|
| 🔴 **La estructura real de `frm.*` no coincide con el repositorio** (`multiple`, `info_id`, largos) | Alta | Tarea 1 (solo lectura) primero; si algo no coincide, Pablo para y ajusta antes del DDL |
| 🔴 **Filas existentes de `frm.*` y de configuración** que leen almacenes, pañol, tareas y etapas | Alta | Análisis de impacto aprobado; regla de no cambiar nombre interno ni tipo con respuestas; inactivar limpia la configuración; ALM/PAN en regresión |
| 🔴 **Formularios sin empresa de un cliente** aparecen como globales | Media | Verificación §8.5 en DEMO y producción antes de desplegar; script aparte de asignación si aparece alguno |
| **Funciones nuevas en `seg` con permisos del DataSource** | Media | Cambio aditivo, lo decide el equipo; probar ejecución real de cada función en una copia de DEMO |
| **Correo a administradores al inactivar un global** | Media | Envío con la librería existente, después de confirmar la baja; si falla, se registra y no se deshace |
| **Vista previa que crea respuestas sin querer** | Alta | Se usa `form($data, true)` y `info_id = 0`; se cuenta la tabla antes y después en la prueba |
| **Nombre interno duplicado en datos viejos** | Media | La Tarea 1 lo detecta (B6/B7); no se corrigen filas viejas sin decisión; las reglas nuevas aplican al guardar |
| **DocTest no corrible en local** (sin Apache + MI + base) | Alta | Correr en un entorno con la pila completa; `./mvnw clean install` en verde |
| **REQ-017 todavía en Borrador** | Baja | "Global al alta" se guarda igual y se muestra con leyenda; no bloquea |

## Dudas resueltas (adoptadas con las propuestas del propio caso)

Las dudas estaban en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-250..255.yaml`; hoy
quedaron en `dudas: []`). Se adoptan **tal como las proponía cada caso**, con el OK del PM del
2026-12-12, y son las que se programan:

**ADM-UC-250**

- **Formularios sin empresa**: se corre la verificación §8.5 antes de desplegar; los que sean de un
  cliente se asignan a su empresa con un script aparte (solo esas filas, no es M-7b) y no se muestran
  como globales.
- **Inactivar**: solo el estado nuevo `inactivo`; `eliminado` queda como está para no cambiar lo que lee
  `FRMDataService`.
- **Reactivar**: no vuelve solo a las pantallas; se elige otra vez en "Dónde se usan".

**ADM-UC-251**

- **Ámbito del nombre**: la empresa entre los propios y los globales entre sí; un propio puede llamarse
  igual que un global.
- **Largo del nombre**: 45 caracteres; no se agranda la columna.
- **Ancho**: Completo = `col-md-12`, Mitad = `col-md-6`, Un tercio = `col-md-4`.

**ADM-UC-252**

- **Lista global en la vista previa**: se muestra llena y marcada "(global · en Tools se ve vacía)",
  para no engañar al administrador.
- **Número de respuesta**: la vista previa usa `info_id = 0` y `form($data, true)`, sin botón de
  guardar.

**ADM-UC-253**

- **Lista con el mismo nombre en la empresa**: se usa la de la empresa y no se copia; la pantalla lo
  avisa.
- **Tipos avanzados**: se copian tal cual y en el Portal se ven bloqueados con "lo configura Trazalog".

**ADM-UC-254**

- **Claves de pañol**: se confirman en el código antes de construir; si salida y recepción comparten
  clave, se muestran como una sola fila "Salida y recepción de pañol".
- **"Ninguno"**: se da de baja la fila de configuración (`eliminado`).
- **Puntos sin fila**: se pueden elegir y la fila se crea al guardar; sembrarlas en el alta es REQ-017.
- **Prohibición**: "Dónde se usan" queda dentro del ABM; no cambia código de Tools, solo la
  configuración que las pantallas ya leen.

**ADM-UC-255**

- **Inactivar un global en uso**: además de dejar "Ninguno" en esas empresas, se manda correo a sus
  administradores.
- **"Global al alta"**: se muestra y se guarda desde ya, con la leyenda de que el alta todavía clona
  desde la 9000 hasta REQ-017.
- **Formulario del autorregistro**: solo lectura y vista previa; editarlo queda para cuando Rodolfo lo
  decida.

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
- 🚫 **Nada va directo a la base desde PHP**: todo pasa por `ADMDataService` con el cliente del módulo.
  La empresa y el correo salen **siempre de la sesión**; el navegador nunca elige `empr_id`.
- 🔴 **Núcleo**: no se toca `traz-comp-formularios`, `FRMDataService.dbs` ni el disparador de alta. Las
  escrituras sobre `frm.*` y `core.tablas` pasan por funciones nuevas, en una transacción y con
  auditoría.
- 🗄️ **Base aditiva**: dos columnas nuevas, una tabla nueva, funciones nuevas y filas nuevas. La vuelta
  atrás está probada.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-015]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...` — cada guardado, estado, copia y cambio de uso
  (formulario, empresa, quién) y cada rechazo, sin datos personales.
- 📋 **Maquetas**: `doc/v3/dnato/mockups/empresa-formularios.html`,
  `doc/v3/dnato/mockups/empresa-formulario-editor.html` y
  `doc/v3/dnato/mockups/consola-formularios.html`; comparar campo por campo al terminar cada pantalla.
- 🔄 **Métricas de cierre** (guía §2.15): anotar al final las tareas con más de dos intentos, los
  escalamientos, los test-gap abiertos, las devoluciones de Rodolfo, las corridas de DocTest en rojo y
  los despliegues que hubo que volver atrás.

---

## Métricas de cierre (guía §2.15)

| Qué | Resultado |
|---|---|
| Tareas que necesitaron más de dos intentos | T1 (DEMO inalcanzable: se hizo en TEST/DEV), T2 (un `ROWTYPE` mal declarado y el `PUT` sin cuerpo) y el preview del constructor (faltaba usar los ítems guardados) |
| Veces que se escaló a Pro o a Claude | 0 (se resolvió con la base y la pila local) |
| Avisos test-gap abiertos | PAN sin specs automatizados; DEMO/producción no verificados. `phpcs`, la carga de la suite sin submódulo y la regresión ALM quedaron resueltos en el cierre técnico. |
| Devoluciones en la revisión de Rodolfo | Pendiente: el `✅ Plan aprobado` formal no está en el PR |
| Corridas de DocTest en rojo por tarea | 1 (las primeras corridas del spec nuevo, por login y por el vacío de globales; corregidas) |
| Despliegues que hubo que volver atrás | 0 (el script aditivo queda aplicado en TEST/DEV; la app volvió a apuntar a TEST después de la prueba local) |
