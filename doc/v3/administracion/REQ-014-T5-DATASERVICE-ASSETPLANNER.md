# REQ-014 · Tarea 5 — DataService: vínculo, pendientes y carga de AssetPlanner

> **Fecha:** 2026-12-09 · **Repositorio:** `traz-tools` · **Rama:** `feature/req-014-cargas-masivas`
> **Estado:** hecha, sin commit (lo decide Pablo). **No se desplegó** el DataService.
> **Qué es:** los recursos **nuevos** de AssetPlanner (MariaDB) de Cargas masivas en
> `ADMDataService.dbs`. Solo se agregó; no se modificó ninguna consulta ni recurso existente.

## Resumen para Pablo

- ✅ Quedaron los recursos del plan, más uno de apoyo:
  - `GET /empresa/{empr_id}/vinculo-asset` (ADM-UC-232): traduce la empresa a
    `core.empresas.empr_id_mysql`. Si está vacío o es 0, `vinculada` = `no` y el módulo cancela.
  - `GET /carga-asset/{entidad}/pendientes` (ADM-UC-232): cuenta las filas sin procesar de
    `sta_equipos` o `sta_articulos`. **No las borra ni las marca.**
  - `GET /carga-asset/{entidad}/columnas` (apoyo, no estaba en el plan): devuelve las columnas
    reales de la tabla de paso para que el módulo mapee el encabezado del CSV por nombre, como
    hace DNATO (`Bulkloads.php:745-757`).
  - `POST /carga-asset/mantenimiento-equipos` y `POST /carga-asset/mantenimiento-articulos`
    (ADM-UC-232): insertan el lote en la tabla de paso y llaman a `bulkload_equipos` /
    `bulkload_articulos` **con el nombre fijo en la consulta**.
- 🔒 El nombre del procedimiento **nunca** es un dato del pedido: no hay parámetro
  `procedimiento` ni `stored_procedure`. El navegador elige una entidad del catálogo y el módulo
  llama al recurso que le corresponde; el procedimiento sale de la consulta, no del navegador.
- 🧪 Prueba DocTest de contrato: **21 pruebas nuevas, 21 en verde**. Al correr el caso de esta
  tarea también entran las 8 pruebas de la Tarea 4 que llevan `@ADM-UC-232`, así que el resultado
  del comando fue **29/29 en verde**.
- 🚫 No se hizo commit ni se desplegó. La prueba E2E de la pantalla es la Tarea 8 y la funcional
  completa, la Tarea 10.

## Los recursos

| Recurso | Consulta | Fuente | Qué hace |
|---|---|---|---|
| `GET /empresa/{empr_id}/vinculo-asset` | `getVinculoAsset` | `ToolsDataSource` | Lee `empr_id`, `nombre`, `empr_id_mysql` y `vinculada` de `core.empresas` (empresa no eliminada). |
| `GET /carga-asset/{entidad}/pendientes` | `getCargaAssetPendientes` | `AssetPlannerCargasDataSource` | Cuenta `procesado = 0` en la tabla de paso de la entidad. Solo lee. |
| `GET /carga-asset/{entidad}/columnas` | `getCargaAssetColumnas` | `AssetPlannerCargasDataSource` | Lista `COLUMN_NAME`, `DATA_TYPE` y `ORDINAL_POSITION` de `information_schema`, sin `procesado` ni `fec_proceso`. |
| `POST /carga-asset/mantenimiento-equipos` | `setCargaAssetEquipos` + `procCargaAssetEquipos` | `AssetPlannerCargasDataSource` | Inserta el lote en `sta_equipos` (16 columnas) y llama a `bulkload_equipos(empr_id_mysql)`. |
| `POST /carga-asset/mantenimiento-articulos` | `setCargaAssetArticulos` + `procCargaAssetArticulos` | `AssetPlannerCargasDataSource` | Inserta el lote en `sta_articulos` (`codigo`, `u_medida`, `descripcion`) y llama a `bulkload_articulos(empr_id_mysql)`. |

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **Dos recursos de carga, uno por entidad, en vez de un único `POST /carga-asset`** | El SQL de un DataService es fijo: no puede elegir la tabla ni el `CALL` en tiempo de ejecución. La alternativa era un ejecutor nuevo en MariaDB o SQL dinámico, y ninguna de las dos está aprobada (el SQL dinámico además deja que el navegador elija el procedimiento). Con un recurso por entidad, el nombre del procedimiento queda **fijo en el `.dbs`**. Si el catálogo suma otra entidad `mariadb`, hay que agregar su recurso. |
| **El recurso de columnas se agrega aunque el plan no lo listaba** | El módulo tiene que mapear el encabezado del CSV por **nombre** de columna, no por posición. Sin este recurso tendría que hardcodear las columnas de cada tabla de paso, que es justo lo que DNATO evita. |
| **La fuente lógica se llama `AssetPlannerCargasDataSource`** | Cumple el supuesto del plan de una fuente aparte. Apunta a la **misma fuente física** `AssetPlannerDataSource` (la única que el proyecto tiene desplegada), así que no rompe el ADR-014 ni requiere un datasource nuevo para levantar el MI. El acotamiento real de permisos (insertar solo en las tablas de paso y ejecutar los dos procedimientos) es un **grant de base** pendiente de infraestructura; no se amplió nada de lo que ya podía la fuente de MAN. |
| **El lote viaja como un solo texto `filas`** | WSO2/EI 6.5 no soporta repetir un parámetro y un `POST` con N filas necesitaría N parámetros. Formato: una fila por registro, separadas por `char(30)`, campos separados por `char(31)`, **siempre en el orden que devuelve `/columnas`**. El módulo rellena con vacío los campos que falten en el CSV. |
| **Máximo 1000 filas por pedido** | `seq_1_to_1000` es una tabla de secuencia que ya existe en MariaDB 10.1 y permite parsear el lote en un solo `INSERT ... SELECT`. Si el archivo supera las 1000 filas, el módulo parte la carga en lotes; el procedimiento procesa todos los pendientes al final. |
| **Cada fila debe traer todos los campos** | Se valida la cantidad de `char(31)`: 15 separadores para Equipos (16 campos) y 2 para Artículos (3 campos). Una fila incompleta no se inserta, para no correr valores a la columna equivocada. |
| **El `empr_id_mysql` lo manda el módulo, tomado del vínculo resuelto en el servidor** | El DataService de AssetPlanner no puede leer `core.empresas` (está en PostgreSQL). El módulo lo obtiene de `GET /vinculo-asset` y **nunca** de un campo del formulario. Si el vínculo no existe, el módulo cancela antes de llamar. |
| **La carga no se rechaza en el recurso por entidad desconocida** | Los recursos son por entidad y el nombre del procedimiento está fijo. Una entidad fuera del catálogo no tiene recurso: el módulo valida contra el catálogo (Tarea 9) y el caso ADM-UC-234 se rechaza antes. |
| **No se borran las filas pendientes** | Igual que DNATO: avisar y dejar que soporte decida. Borrarlas podría destruir una carga de otro usuario o una corrida recuperable. |

## Cómo se verificó

En `doctest/`:

```text
node scripts/pw.mjs --grep "@ADM-UC-232"
```

Resultado real:

| Qué | Resultado |
|---|---|
| Pruebas nuevas de la Tarea 5 | 21/21 en verde |
| Pruebas de la Tarea 4 que llevan `@ADM-UC-232` | 8/8 en verde |
| **Total del comando** | **29 passed (35.4 s)** |

También:

- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- Lectura del `.dbs` como XML: **XML OK** (111 consultas, 110 recursos, 2 fuentes).
- **Pruebas de SQL en solo lectura** contra las bases de DEV/DEMO:
  - el parseo de `filas` devuelve bien las dos filas de ejemplo de Equipos (16 campos);
  - `getCargaAssetPendientes` para Equipos devuelve **201** filas pendientes hoy (dato real de
    `sta_equipos`), lo que confirma el freno de ADM-UC-232 sin tocar nada;
  - `getCargaAssetColumnas` devuelve `codigo`, `u_medida`, `descripcion` para Artículos;
  - `getVinculoAsset` devuelve `vinculada = si` para MinTest_SJ (187 → 17) y `no` para una
    empresa sin vínculo.
- No se corrió la suite completa (la corre Pablo una sola vez al final).
- No se corrió `./mvnw clean install`: este checkout no tiene el wrapper `mvnw`/`mvnw.cmd` (solo
  `.mvn`). Queda para el cierre (Tarea 11).
- No se hizo `curl` contra el MI: los recursos nuevos todavía no están desplegados.

## Riesgos y test-gaps que hereda esta tarea

1. **Llamar a los procedimientos de AssetPlanner desde el DataService.** Los procedimientos
   devuelven **varios result sets** (`SELECT` de avance). El `.dbs` declara el `CALL` sin mapeo de
   salida; hay que confirmar en el MI 6.5 que el DataService no falla al ejecutarlo. Si falla, el
   módulo verá un error y no podrá distinguir "no cargó nada" de "cargó y falló el transporte".
   **Validar en la Tarea 10 con la pila arriba.** No se resolvió con SQL dinámico ni con un
   ejecutor nuevo porque no están aprobados.
2. **Permisos acotados de la fuente.** `AssetPlannerCargasDataSource` apunta hoy a la misma
   fuente física (usuario `rootremote`). El acotamiento real es un grant de base: un usuario que
   solo pueda insertar en `sta_equipos` / `sta_articulos` y ejecutar `bulkload_equipos` /
   `bulkload_articulos`. Queda para infraestructura, no para este `.dbs`.
3. **El `empr_id_mysql` viaja del módulo al DataService.** El módulo lo toma del servidor, pero
   el recurso no puede revalidarlo contra `core.empresas` (otra base). La defensa real es que el
   navegador no arme ese dato y que el módulo no acepte un `empr_id_mysql` del formulario.
4. **Lote de 1000 filas.** Si una planilla de Mantenimiento supera ese tamaño, el módulo debe
   partirla. El plan no fijó máximo para AssetPlanner (el de Usuarios es 100).
5. **Los procedimientos no distinguen "sin filas" de "todo bien".** El módulo decide el mensaje
   de éxito/error y guarda el resumen con `POST /carga/resultado` (Tarea 4). El detalle por fila
   de AssetPlanner no viene del procedimiento: los mensajes son de avance, no por fila.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs` | Una fuente lógica nueva, siete consultas y cinco recursos nuevos; solo se agregó. |
| `doctest/tests/e2e/specs/adm/ADM-UC-232.carga-asset.spec.ts` | Prueba de contrato nueva (21 pruebas). |
| `doctest/catalogo/adm/ADM-UC-232.yaml` | `derivados.test_e2e` apunta a la prueba nueva. |
| `doc/v3/STATE.md` | Línea de la Tarea 5 y fila de REQ-014. |

## Pendientes que hereda esta tarea

1. **Tarea 8:** la pantalla muestra "(AssetPlanner)" en las entidades de Mantenimiento y usa el
   vínculo para avisar cuando falta; el mensaje de "sin vínculo" y el de "quedaron N pendientes"
   están en el requerimiento.
2. **Tarea 9:** el módulo valida la entidad contra el catálogo antes de llamar y engancha los
   rechazos.
3. **Tarea 10:** prueba funcional de ADM-UC-232 contra el MI; incluye validar el `CALL` con
   varios result sets y limpiar las 201 filas pendientes de `sta_equipos` en el entorno de prueba
   (o usarlas a propósito para el flujo "carga anterior sin terminar").
4. **Rodolfo:** sigue pendiente la respuesta a la puerta de la Tarea 1 por
   `sta.bulkload_solicitantes_transporte` (carga fila por fila).

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura de los recursos + 2 ajustes de la prueba (entidades XML y aserción de pendientes); sin rehacer |
| Escalamientos | 0 |
| Test-gap abiertos | 2: el `CALL` con varios result sets desde el MI y el acotamiento real de permisos de la fuente |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 1 (las dos primeras fallas fueron de aserción de la prueba, corregidas; después 29/29 en verde) |
| Despliegues revertidos | 0 (no hubo despliegue) |
