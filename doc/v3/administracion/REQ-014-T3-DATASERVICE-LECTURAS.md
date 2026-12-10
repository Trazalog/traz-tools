# REQ-014 · Tarea 3 — DataService: entidades, historial y resultado (lecturas)

> **Fecha:** 2026-12-09 · **Repositorio:** `traz-tools` · **Rama:** `feature/req-014-cargas-masivas`
> **Estado:** hecha, sin commit (lo decide Pablo). **No se desplegó** el DataService.
> **Qué es:** los tres recursos **nuevos de lectura** de Cargas masivas en `ADMDataService.dbs`. Solo se
> agregó; no se modificó ninguna consulta ni recurso existente.

## Resumen para Pablo

- ✅ Quedaron los tres recursos del plan:
  - `GET /cargas/entidades` (ADM-UC-230): nombre, plantilla y motor de `sta.entidades_negocio`.
  - `GET /empresa/{empr_id}/cargas` (ADM-UC-231): historial de la empresa, de la más nueva a la más vieja.
  - `GET /empresa/{empr_id}/carga/{carga_id}` (ADM-UC-231): un resultado con su detalle guardado.
- 🔒 El **nombre del procedimiento no se devuelve** al navegador: la consulta del catálogo ni siquiera
  selecciona `stored_procedure`.
- 🏢 El historial y el resultado se filtran **siempre por empresa**. Un resultado se busca por
  `carga_id` **y** `empr_id`: no se puede leer el de otra empresa cambiando el número.
- 🧪 Prueba DocTest de contrato: **13 pruebas nuevas, 13 en verde**. Al correr los casos de esta tarea
  (230 y 231) también entran las 11 de la Tarea 2, así que el resultado del comando fue **24/24 en verde**.
- 🚫 No se hizo commit ni se desplegó. La prueba E2E de la pantalla es la Tarea 8 y la funcional completa,
  la Tarea 10.

## Los recursos

| Recurso | Consulta | Qué devuelve |
|---|---|---|
| `GET /cargas/entidades` | `getCargasEntidades` | Una fila por entidad: `nombre`, `plantilla` (columna `template`) y `motor` (columna `motor_bd`). Ordenado por nombre. |
| `GET /empresa/{empr_id}/cargas` | `getEmpresaCargas` | `carga_id`, `fecha`, `usuario`, `entidad`, `filas_bien`, `filas_error` y `filas_tope`. Solo las de esa empresa, de la más nueva a la más vieja. |
| `GET /empresa/{empr_id}/carga/{carga_id}` | `getEmpresaCarga` | `carga_id`, `empr_id`, `fecha`, `usuario`, `entidad`, `filas_bien`, `filas_error` y `detalle`. Filtrado por carga **y** empresa. |

Los dos recursos de historial/resultado **solo leen**: no hay borrar ni deshacer, como pide ADM-UC-231.

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **La clave se llama `plantilla`, no `template`** | El plan y la pantalla hablan de "plantilla"; el nombre de la columna de la base no se filtra al navegador. |
| **`motor` viaja tal cual (`postgresql` / `mariadb`)** | La pantalla de la Tarea 8 lo usa para marcar las entidades de Mantenimiento con "(AssetPlanner)"; no se traduce en la base para no esconder el dato. |
| **Se descartan entidades sin nombre o sin motor** | Evita ofrecer en la pantalla una fila incompleta del catálogo que después no se puede cargar. |
| **Sin límite ni paginado en el historial** | El plan no pide paginar y el historial es por empresa (volumen chico). Si crece, se agrega en otra tarea. |
| **El historial no trae `detalle`; el resultado sí** | La lista queda liviana y el detalle por fila se pide al abrir una carga, como dice el requerimiento ("tocar una fila abre su resultado"). |
| **`filas_tope` se calcula en el historial** | El requerimiento pide marcar "tope" en la columna Error. Se cuentan los mensajes del detalle que empiezan con "Tope del plan", sin abrir cada resultado. |
| **El `detalle` se devuelve como texto JSON (el mismo que se guardó)** | `seg.cargas_resultados.detalle` es `text`; el módulo lo decodifica en la Tarea 8. Si está vacío, devuelve `[]`. |
| **El resultado se filtra por `carga_id` + `empr_id`** | Un administrador no puede leer el resultado de otra empresa adivinando el número de carga. |
| **El catálogo no agrega "Usuarios"** | "Usuarios" es una entidad del módulo (`traz-comp-adm`), no de `sta.entidades_negocio`; la agrega la pantalla en la Tarea 8, como dice el requerimiento. |
| **No se excluye "Solicitantes de Transporte"** | La Tarea 3 solo lee el catálogo; la decisión de la puerta de la Tarea 1 (procedimiento que carga fila por fila) sigue pendiente de Rodolfo. T2 ya lo informa como `parcial`. |

## Cómo se verificó

En `doctest/`, con el entorno local:

```text
node scripts/pw.mjs --grep "@ADM-UC-230|@ADM-UC-231" --pass-with-no-tests
```

Resultado real:

| Qué | Resultado |
|---|---|
| Pruebas nuevas de la Tarea 3 (ADM-UC-230 y 231) | 13/13 en verde |
| Pruebas de la Tarea 2 que llevan la etiqueta `@ADM-UC-231` | 11/11 en verde |
| **Total del comando** | **24 passed (46.4 s)** |

También:

- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- Lectura del `.dbs` como XML: **XML OK**.
- No se corrió la suite completa (la corre Pablo una sola vez al final, según la guía).
- No se corrió `./mvnw clean install`: este checkout no tiene el wrapper `mvnw`/`mvnw.cmd` (solo `.mvn`).
  Queda para el cierre (Tarea 11), donde además se corre el build completo.
- No se hizo `curl` contra el MI: los recursos nuevos todavía no están desplegados en el MI local.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs` | Tres consultas y tres recursos nuevos; solo se agregó. |
| `doctest/tests/e2e/specs/adm/ADM-UC-230-231.dataservice-cargas.spec.ts` | Prueba de contrato nueva (13 pruebas). |
| `doctest/catalogo/adm/ADM-UC-230.yaml` | `derivados.test_e2e` y referencia al DataService. |
| `doctest/catalogo/adm/ADM-UC-231.yaml` | Referencia al DataService (su `derivados` sigue apuntando a la prueba de la Tarea 2). |

## Pendientes que hereda esta tarea

1. **Tarea 4:** `POST /carga` y `POST /carga/resultado` (escrituras). El `carga_id` que devuelve
   `seg.ejecutar_carga` es el que después pide este recurso de resultado.
2. **Tarea 8:** la pantalla suma "Usuarios" al catálogo y usa `filas_tope` para la marca de la columna
   Error.
3. **Tarea 10:** prueba E2E funcional de ADM-UC-230 y 231; esta prueba es solo de contrato.
4. **Rodolfo:** sigue pendiente la respuesta a la puerta de la Tarea 1 por
   `sta.bulkload_solicitantes_transporte` (carga fila por fila).

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura de los recursos + 1 de la prueba; sin reintentos |
| Escalamientos | 0 |
| Test-gap abiertos | 0 |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 0 (solo se corrieron los casos de la tarea: 24/24 en verde) |
| Despliegues revertidos | 0 (no hubo despliegue) |
