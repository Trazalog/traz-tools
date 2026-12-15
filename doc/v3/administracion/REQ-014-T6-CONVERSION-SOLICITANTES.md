# REQ-014 · Tarea 6 — Módulo: conversión de la planilla + solicitantes de transporte

> **Fecha:** 2026-12-10 · **Repositorio:** `traz-comp-adm` (submódulo) + un recurso nuevo en
> `traz-tools` · **Rama:** `feature/req-014-cargas-masivas`
> **Estado:** hecha, sin commit (lo decide Pablo). **No se desplegó.**
> **Qué es:** la validación y conversión de la planilla a CSV con la lógica de DNATO, el guardado en
> la carpeta de paso compartida y el paso que crea una empresa por solicitante de transporte.

## Resumen para Pablo

- ✅ La clase `Carga_masiva` del módulo valida `.xlsx`/`.xls`, convierte a CSV con la **misma lógica de
  DNATO** (SimpleXLSX + respaldo manual), guarda con nombre único en la carpeta de paso y borra los
  temporales.
- ✅ El paso de solicitantes, copiado de DNATO: por cada `SOTR_ID` lee el solicitante, crea la empresa
  con `POST API_CORE/empresa` y le pega el `empr_id` nuevo.
- 🧩 Para que ese paso funcione hubo que agregar **`sotr_ids`** al JSON de `seg.ejecutar_carga` y un
  recurso **nuevo** en `ADMDataService` para el update. Las dos cosas se explican abajo.
- 🧪 La prueba DocTest nueva tiene **8 pruebas** y ejecuta de verdad la conversión con PHP CLI. Al
  correr `@ADM-UC-231` entran también las pruebas de las Tareas 2 a 4 del mismo caso: **34/34 en
  verde**.
- 🚫 No se hizo commit ni se desplegó. La pantalla y el controlador son la Tarea 8.

## Qué se construyó

| Pieza | Dónde | Qué hace |
|---|---|---|
| Validación del archivo | `libraries/Carga_masiva.php` | Rechaza lo que no sea `.xlsx`/`.xls` con el mensaje exacto; exige archivo y avisa si está vacío (solo encabezado). |
| Conversión | `libraries/Carga_masiva.php` | Copia de `Bulkload.php:249, 352-620` de DNATO: SimpleXLSX para `.xlsx`; conversión manual de respaldo; mismo escapado de comillas y mismo `\n`. |
| Carpeta de paso | `config/constants.php` | `ADM_BULKLOAD_STAGING_DIR`, configurable por entorno; por defecto busca la carpeta de DNATO al lado de Tools. |
| Nombre único | `libraries/Carga_masiva.php` | `adm_bulkload_<fecha>_<uniqid>.<ext>`, en la misma carpeta que lee PostgreSQL con `COPY ... FROM`. |
| Borrado | `libraries/Carga_masiva.php` | `limpiar()` borra el Excel y el CSV, también en los caminos de error. |
| Solicitantes | `libraries/Carga_masiva.php` | Lee los `SOTR_IDs`, pide el solicitante a `REST_RESI`, crea la empresa en `API_CORE` y actualiza el vínculo. |
| Update del vínculo | `ADMDataService.dbs` | `PUT /carga/solicitante/{sotr_id}/empresa/{empr_id}` → un UPDATE por `sotr_id`. |
| Dato que faltaba | `REQ-014-ejecutar-carga.sql` | La función devuelve `sotr_ids` (texto con coma) además del resumen. |

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **El update de `log.solicitantes_transporte.empr_id` va por un recurso nuevo del DataService**, no por conexión directa como en DNATO | El plan dice "copia ese paso tal cual", pero la regla del mismo plan y de `REGLAS-PARA-AGENTES.md` es "nada directo a la base desde PHP" (RNF-03). La Tarea 5 ya había sumado recursos de apoyo al DataService; acá se hizo lo mismo para no romper la arquitectura. El recurso solo hace un UPDATE por `sotr_id`: no crea ni borra solicitantes. |
| **Se agregó `sotr_ids` al JSON de `seg.ejecutar_carga`** | La función de la Tarea 2 devolvía solo el resumen y el detalle, así que el módulo no tenía forma de saber qué solicitantes se acababan de crear. La función es nueva y todavía no está aplicada en la base: la clave nueva no cambia nada existente. Se extrae del texto que ya devuelve `sta.ejecutar_carga_masiva` (`SOTR_IDs: ...`) y no se guarda en el historial. |
| **La carpeta de paso se configura con `ADM_BULKLOAD_STAGING_DIR`** | El servidor de PostgreSQL lee el CSV por ruta absoluta: en cada ambiente tiene que ser la misma carpeta que usa DNATO. El valor se puede fijar por entorno; si no está, se busca `../traz-comp-dnato/bulkload_stage_files` y, como último recurso, se usa la de Tools. **En el despliegue hay que fijar la variable** si la disposición de carpetas no es la local. |
| **El archivo se llama `adm_bulkload_...`** | Evita confundirlo con los de DNATO y mantiene el nombre único con fecha + `uniqid`. La extensión se conserva. |
| **`.xls` se acepta, pero la conversión falla igual que en DNATO** | DNATO valida `.xls` pero, como tiene SimpleXLSX cargado, su conversión solo soporta `.xlsx`: un `.xls` real termina en "Error al convertir...". Se copió el comportamiento sin cambiarlo (el plan pide no cambiar lo que hace). Si Pablo quiere soportar `.xls` de verdad, es una tarea aparte para DNATO y el módulo. |
| **La clase no carga filas ni ejecuta procedimientos** | La carga de Tools va por `POST /carga` (Tarea 4) y la de usuarios es la Tarea 7. Esta tarea deja las dos piezas de borde (planilla y solicitantes) listas para que el controlador de la Tarea 8 las use. |

## Cómo se verificó

En `doctest/`:

```text
node scripts/pw.mjs --grep "@ADM-UC-231"
```

Resultado real:

| Qué | Resultado |
|---|---|
| Pruebas nuevas de la Tarea 6 | 8/8 en verde |
| Pruebas de las Tareas 2, 3 y 4 que llevan `@ADM-UC-231` | 26/26 en verde |
| **Total del comando** | **34 passed (40.9 s)** |

La prueba de conversión ejecuta `scripts/adm-uc-231-conversion.php` con PHP CLI y comprueba:
un `.xlsx` real se convierte al CSV esperado (con comillas escapadas), un `.pdf` se rechaza con el
mensaje exacto, el archivo vacío se rechaza, `.xls` falla como DNATO y no queda ningún temporal.

También:

- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- XML del `ADMDataService.dbs`: **XML OK**.
- `php -l` sobre la clase y el apoyo de prueba: sin errores.
- **`phpcs` no está instalado en este checkout** (no hay `vendor/bin/phpcs` ni comando global). Se
  revisó a mano PSR-12/PHP 5.6: sin `??`, sin tipos de retorno, sin tipos escalares, sin `<=>`, sin
  clases anónimas.
- No se corrió `./mvnw clean install`: este checkout no tiene el wrapper (`mvnw`/`mvnw.cmd`), igual
  que en la Tarea 5. Queda para el cierre.
- No se corrió la suite completa (la corre Pablo una sola vez al final).

## Riesgos y test-gaps que hereda esta tarea

1. **La puerta de la Tarea 1 sigue abierta.** `sta.bulkload_solicitantes_transporte` carga fila por
   fila. El módulo copia el paso de DNATO y procesa los `sotr_ids` que haya, aunque la carga haya
   quedado `parcial`. Si Rodolfo decide que Solicitantes no se ofrece hasta arreglar el procedimiento,
   la Tarea 8 tiene que no llamar a este paso en estado `parcial` (o no ofrecer la entidad). No se
   tomó esa decisión acá.
2. **La carpeta compartida depende del ambiente.** En local funciona con la carpeta de DNATO al lado.
   En DEMO/PROD hay que fijar `ADM_BULKLOAD_STAGING_DIR` y confirmar que el servidor de PostgreSQL
   puede leer esa ruta. Es el mismo riesgo que ya tiene DNATO.
3. **`.xls` no se convierte.** Se copia el comportamiento de DNATO; si se pide soporte real, es un
   cambio en las dos partes.
4. **El paso de solicitantes no es transaccional con la carga.** Si crear una empresa falla a mitad,
   las anteriores quedan creadas y el solicitante sin vínculo. DNATO hace lo mismo: se registra en el
   log y sigue. No se inventó una compensación que el requerimiento no pide.
5. **El recurso nuevo del DataService no se probó contra el MI.** No está desplegado. La prueba es de
   contrato más el REST falso del apoyo PHP. Validar con la pila arriba en la Tarea 10.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `application/modules/traz-comp-adm/libraries/Carga_masiva.php` | Clase nueva con validación, conversión, limpieza y solicitantes. |
| `application/modules/traz-comp-adm/third_party/simplexlsx/SimpleXLSX.php` | Copia de la biblioteca que ya usa DNATO (MIT), para no depender de la carpeta de otro repo. |
| `application/modules/traz-comp-adm/config/constants.php` | Constante `ADM_BULKLOAD_STAGING_DIR` con valor por entorno y respaldo. |
| `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs` | Consulta y recurso nuevos `setSolicitanteEmpresa` / `PUT /carga/solicitante/{sotr_id}/empresa/{empr_id}`; solo se agregó. |
| `doc/v3/administracion/sql/REQ-014-ejecutar-carga.sql` | La función devuelve `sotr_ids` (clave nueva). |
| `doc/v3/administracion/REQ-014-T2-FUNCION.md` | Se documenta el ajuste de `sotr_ids`. |
| `doctest/tests/e2e/specs/adm/ADM-UC-231.conversion-planilla.spec.ts` | Prueba de contrato y de conversión real (8 pruebas). |
| `doctest/scripts/adm-uc-231-conversion.php` | Apoyo de la prueba: genera el `.xlsx`, ejecuta la conversión y usa un REST falso. |
| `doc/v3/STATE.md` | Línea de la Tarea 6 y fila de REQ-014. |

## Pendientes que hereda esta tarea

1. **Tarea 8:** el controlador usa `preparar()`, llama a `POST /carga`, ejecuta
   `procesar_solicitantes()` con la respuesta y llama a `limpiar()` siempre (bien o mal).
2. **Tarea 9:** los rechazos de entidad y permisos.
3. **Tarea 10:** probar el paso completo contra el MI y una base real; incluye el recurso nuevo y la
   variable de la carpeta de staging.
4. **Rodolfo:** sigue pendiente la respuesta a la puerta de la Tarea 1 por
   `sta.bulkload_solicitantes_transporte`.

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura de la clase + 2 ajustes del apoyo PHP (el POST de empresa y el identificador del `sotr_id`), sin rehacer |
| Escalamientos | 0; la decisión de Solicitantes sigue pendiente de la Tarea 1 |
| Test-gap abiertos | 2: el recurso nuevo sin probar contra el MI y la lectura real de `.xls` |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 0 (la primera corrida ya dio 34/34; los ajustes fueron antes de correr el spec) |
| Despliegues revertidos | 0 (no hubo despliegue) |
