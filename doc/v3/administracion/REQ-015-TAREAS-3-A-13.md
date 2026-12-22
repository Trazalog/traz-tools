# REQ-015 · Tareas 3 a 13 — DataService, módulo y pantallas

Resumen de lo construido después de la Tarea 2, con las decisiones menores y cómo se verificó.
El detalle de los frenos está en [`REQ-015-SEGUIMIENTO.md`](REQ-015-SEGUIMIENTO.md).

## Tareas 3, 4 y 5 · Recursos nuevos en `ADMDataService.dbs`

**Solo se agregó**: no se cambió ninguna consulta, recurso ni configuración existente. No se tocó
`FRMDataService.dbs`.

### Lecturas

| Recurso | Para qué |
|---|---|
| `GET /empresa/{empr_id}/formularios` | Listado del Portal: propios (todos los estados) + globales publicados, con campos, respuestas, uso y copiado de |
| `GET /consola/formularios` | Globales + el formulario del autorregistro (72), con empresas que los usan, copias y "al alta" |
| `GET /empresa/{empr_id}/formulario/{form_id}` | Cabecera + ítems (JSON) + solo lectura; valida que sea propio o global |
| `GET /consola/formulario/{form_id}` | Igual para la Consola (incluye borradores globales y el 72) |
| `GET /empresa/{empr_id}/listas` | Listas de la empresa y globales, con valores |
| `GET /consola/listas` | Listas globales para el constructor de la Consola |
| `GET /lista/{nombre}/empresa/{empr_id}` | Empresa primero, global si no hay propia |
| `GET /formularios/puntos-uso` | Catálogo de puntos |
| `GET /empresa/{empr_id}/formularios/uso` | Lo elegido por la empresa en cada punto |
| `GET /empresa/{empr_id}/formularios/usos-abm` | Procesos, tareas estándar y etapas (solo lectura) |
| `GET /consola/formularios/puntos-uso` | Catálogo + cantidad de empresas por punto |

### Escrituras

`PUT /formulario`, `PUT /formulario/estado`, `POST /formulario/copia`,
`PUT /empresa/formulario/uso` y `PUT /consola/formularios/punto-uso`. Todas llaman a las funciones
`seg.*` de la Tarea 2 y **no aceptan `empr_id` del navegador**: la empresa la pasa el módulo desde la
sesión y el superusuario se calcula en la base desde el correo de la sesión
(`seg.users.superusuario`), no desde un booleano del pedido.

**Decisión menor:** el PUT del DataService necesita un **cuerpo vacío** para tomar los `query-param`
(mismo comportamiento que ya usaba `Planes::put`). El modelo lo hace con cURL propio; el POST de
copia manda `Accept: application/json` para que el DataService responda JSON y no SOAP/XML.

**Verificación:** `./mvnw clean install` en verde (Maven, JDK 17) y prueba de contrato de las 16
consultas nuevas con datos reales de `tools_prod_t`: **16/16 en verde**. La salida está en
[`sql/REQ-015-contrato-dbs-2026-12-12.md`](sql/REQ-015-contrato-dbs-2026-12-12.md).

**Corrección posterior (cierre técnico):** 9 de esas consultas repetían un parámetro (`:empr_id` o
`:usuario`). El MI local lo acepta, pero el EI 6.5 de DEMO/producción no. Se ligaron una sola vez en
una tabla derivada `param`; `scripts/ci/dbs-sin-parametros-repetidos.py` quedó en verde y los 9
recursos se volvieron a probar contra PostgreSQL y contra el MI local. Detalle en
[`REQ-015-CIERRE-TECNICO-2026-12-12.md`](REQ-015-CIERRE-TECNICO-2026-12-12.md).

## Tarea 6 · Modelo `Formularios` y vista previa

- [`models/Formularios.php`](../../../application/modules/traz-comp-adm/models/Formularios.php): único
  cliente de los recursos nuevos. No consulta la base, no usa `FRMDataService`. Devuelve mensajes
  claros cuando el servicio no responde y traduce los rechazos de las funciones de base.
- [`libraries/Formulario_vista.php`](../../../application/modules/traz-comp-adm/libraries/Formulario_vista.php):
  carga el helper real de `traz-comp-formularios` y llama a `form($data, true)` con `info_id = 0`.
  Marca las listas globales con "(global · en Tools se ve vacía)" y las listas inexistentes con
  "(la lista no existe)".

**Verificación:** `php -l` sin errores; la vista previa devuelve el mismo HTML del helper y el botón
`frm-save` queda con la clase `hidden`; no se escribe en `frm.instancias_formularios`.

## Tareas 7 a 11 · Portal

- [`Portal::formularios()`](../../../application/modules/traz-comp-adm/controllers/Portal.php) y
  [`views/portal_formularios.php`](../../../application/modules/traz-comp-adm/views/portal_formularios.php):
  listado de propios y globales, pestañas "Formularios"/"Dónde se usan", inactivar con ventana,
  duplicar / usar como base, vista previa y "Dónde se usan" (3 puntos reales).
- [`Portal::formulario()`](../../../application/modules/traz-comp-adm/controllers/Portal.php) y
  [`views/portal_formulario_editor.php`](../../../application/modules/traz-comp-adm/views/portal_formulario_editor.php):
  constructor con paleta, campos arrastrables, nombre interno sugerido, listas nuevas, ancho,
  obligatorio, valor por defecto, "Permite varias", guardar borrador y publicar. Con respuestas se
  bloquean nombre interno y tipo (`adm-constructor-aviso-respuestas`).
- La vista previa del constructor manda la definición actual por AJAX y no guarda nada.
- El enlace **📝 Formularios** se agregó al menú lateral de todas las vistas del Portal.

**Decisiones menores:**
- Los formularios viejos con nombres repetidos se conservan; la unicidad se exige al guardar solo si
  el nombre cambia.
- Los anchos viejos (`col-sm12 col-md-6`, etc.) se reconocen por el `col-md-*` y se normalizan al
  guardar.
- "Dónde se usan" tiene **tres** filas: salida y recepción de pañol comparten
  `formulario_salida_herramientas` (F-04 del seguimiento).
- Guardar "Dónde se usan" hace **una llamada por punto** (no es una transacción única entre puntos).
  Si una falla, las anteriores quedan guardadas y se informa; se puede reintentar (F-11).

## Tarea 12 · Consola

- [`Consola::formularios()`](../../../application/modules/traz-comp-adm/controllers/Consola.php) y
  [`views/consola_formularios.php`](../../../application/modules/traz-comp-adm/views/consola_formularios.php):
  globales con empresas/copias/al alta, autorregistro en solo lectura, inactivar con aviso y correo
  a los administradores (si falla, la baja no se deshace), y catálogo de puntos de uso con alta y
  edición.
- El mismo constructor se reutiliza con `es_consola = true`: muestra los tipos avanzados y crea
  listas globales.
- La ficha de la empresa (`consola_empresa_ficha.php`) tiene la pestaña **Formularios** en solo
  lectura; el controlador le pasa los propios de la empresa.
- El enlace **📝 Formularios globales** se agregó al menú de todas las vistas de la Consola.

## Tarea 13 · Permisos y rechazos

- El controlador base de REQ-002 sigue haciendo sesión → permiso → código de seguridad → ejecutar.
- El Portal usa `$permiso = 'administrador'`; la Consola, `'superusuario'`.
- Un formulario de otra empresa devuelve **404** (`adm-no-existe`); se corrigió el modelo para que
  una respuesta vacía del DataService no se confunda con un formulario nuevo.
- La base rechaza igual: nombre o nombre interno repetido, publicar sin campos, cambiar nombre
  interno/tipo con respuestas, tipos avanzados sin superusuario, elegir un borrador o inactivo,
  formulario de otra empresa, lista inexistente.
- Probado por envío directo en la corrida de la Tarea 2 (22 casos, incluidos los rechazos) y por la
  prueba E2E del formulario de otra empresa.

## Verificación de pantallas

Contra la pila local (Apache + MI con `ADMDataService` + `tools_prod_t`):

- `ADM-UC-250-255.formularios.spec.ts`: **4/4 en verde** (listado y puntos de uso, constructor +
  vista previa + copia, Consola con globales y puntos, y 404 de otra empresa). Ver la corrida en
  `doc/v3/administracion/sql/REQ-015-doctest-2026-12-12.md`.
- Se comparó cada pantalla contra su maqueta:
  - `empresa-formularios.html`: título, subtítulo, pestañas, tablas, acciones, ventana de inactivar.
  - `empresa-formulario-editor.html`: encabezado, paleta, campos, propiedades, lista de opciones,
    vista previa.
  - `consola-formularios.html`: título, tabs Globales/Puntos de uso, columnas, ventana de inactivar.
  - **Diferencia consciente:** la maqueta de la Consola muestra cuatro puntos de uso; la base real
    solo lee tres claves (salida y recepción comparten una). No se inventó la cuarta.
