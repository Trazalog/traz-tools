# REQ-014 · Tarea 4 — DataService: ejecutar carga de Tools + guardar resultado

> **Fecha:** 2026-12-09 · **Repositorio:** `traz-tools` · **Rama:** `feature/req-014-cargas-masivas`
> **Estado:** hecha, sin commit (lo decide Pablo). **No se desplegó** el DataService.
> **Qué es:** los dos recursos **nuevos de escritura** de Cargas masivas en `ADMDataService.dbs`. Solo se
> agregó; no se modificó ninguna consulta ni recurso existente.

## Resumen para Pablo

- ✅ Quedaron los dos recursos del plan:
  - `POST /carga` (ADM-UC-231 y parte de base de ADM-UC-234): llama a
    `seg.ejecutar_carga(entidad, ruta_archivo, empr_id, email)` con la empresa y el correo que el módulo
    toma de la sesión.
  - `POST /carga/resultado` (ADM-UC-232 y ADM-UC-233): guarda en `seg.cargas_resultados` el resumen de una
    carga que corre fuera de la sesión de base de Tools (AssetPlanner y Usuarios).
- 🔒 El nombre del procedimiento **nunca** se acepta en el pedido: `POST /carga` solo manda la entidad y la
  ruta del archivo, y `seg.ejecutar_carga` resuelve el procedimiento contra el catálogo (el rechazo de la
  entidad desconocida es el de T2, sin ejecutar nada).
- 🧾 `POST /carga` **no vuelve a insertar** en `seg.cargas_resultados`: la función de T2 ya guarda el
  historial. Si insertara también el recurso, cada carga de Tools quedaría duplicada.
- 🧪 Prueba DocTest de contrato: **14 pruebas nuevas, 14 en verde**. Al correr los casos de esta tarea
  (231, 232, 233 y 234) también entran las 11 de T2 y las 8 de T3 que llevan esas etiquetas, así que el
  resultado del comando fue **33/33 en verde**.
- 🚫 No se hizo commit ni se desplegó. La prueba E2E de la pantalla es la Tarea 8 y la funcional completa,
  la Tarea 10.

## Los recursos

| Recurso | Consulta | Qué hace |
|---|---|---|
| `POST /carga` | `setCarga` | `select seg.ejecutar_carga(:entidad, :ruta_archivo, cast(:empr_id as integer), :email) as resultado`. Devuelve el JSON de la función (texto) para que el módulo lo decodifique. |
| `POST /carga/resultado` | `setCargaResultado` | Inserta una fila en `seg.cargas_resultados` y devuelve `carga_id`. No ejecuta procedimientos ni lee el catálogo. |

Parámetros de `POST /carga`: `entidad`, `ruta_archivo`, `empr_id`, `email`.
Parámetros de `POST /carga/resultado`: `empr_id`, `email`, `entidad`, `filas_bien`, `filas_error`,
`detalle`.

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **La ruta del archivo se llama `ruta_archivo`** | Es el nombre que usa el plan y distingue la ruta del servidor (la que lee `COPY … FROM`) del archivo que sube el navegador. |
| **El correo se llama `email` en los dos recursos y se guarda en la columna `usuario`** | Mantiene el mismo nombre que la función de T2 y que la empresa/correo de la sesión. En la tabla, la columna histórica se llama `usuario`. |
| **Si el correo viene vacío se guarda `desconocido`** | Misma regla que `seg.ejecutar_carga`; evita que falle la columna `usuario NOT NULL` por un dato de sesión incompleto. |
| **`detalle` vacío se guarda como `[]`** | `seg.cargas_resultados.detalle` es `text`; el historial y la pantalla esperan una lista JSON. El módulo manda el JSON ya armado y acá no se reescribe. |
| **`filas_bien` y `filas_error` vacíos quedan en 0** | La tabla tiene `NOT NULL DEFAULT 0`; el módulo puede omitir un conteo en un caso borde sin romper el guardado. |
| **`POST /carga` no valida el catálogo en el DataService** | La validación y el rechazo viven en `seg.ejecutar_carga` (una sola sesión de base). Duplicar la lista en el recurso sería otro lugar donde puede quedar desactualizada. El módulo igual valida antes para dejar el intento en su log (Tarea 9). |
| **`POST /carga/resultado` no valida la entidad** | Es el guardado de un resultado de AssetPlanner/Usuarios, no una carga de Tools. La entidad la decide el módulo; el recurso solo escribe el historial. |
| **El recursos devuelve solo `carga_id`** | Es lo único que la pantalla necesita para abrir el resultado recién guardado; el resto ya lo tiene el módulo. |

## Cómo se verificó

En `doctest/`, con el entorno local:

```text
node scripts/pw.mjs --grep "@ADM-UC-231|@ADM-UC-232|@ADM-UC-233|@ADM-UC-234"
```

Resultado real:

| Qué | Resultado |
|---|---|
| Pruebas nuevas de la Tarea 4 (231, 232, 233 y 234) | 14/14 en verde |
| Pruebas de T2 que llevan `@ADM-UC-231` / `@ADM-UC-234` | 11/11 en verde |
| Pruebas de T3 que llevan `@ADM-UC-231` | 8/8 en verde |
| **Total del comando** | **33 passed (45.1 s)** |

También:

- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- Lectura del `.dbs` como XML: **XML OK**.
- No se corrió la suite completa (la corre Pablo una sola vez al final, según la guía).
- No se corrió `./mvnw clean install`: el pedido de esta tarea fue verificar solo sus pruebas y este
  checkout no tiene el wrapper `mvnw`/`mvnw.cmd` (solo `.mvn`). Queda para el cierre (Tarea 11).
- No se hizo `curl` contra el MI: los recursos nuevos todavía no están desplegados en el MI local.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs` | Dos consultas y dos recursos nuevos; solo se agregó. |
| `doctest/tests/e2e/specs/adm/ADM-UC-231-234.carga-escritura.spec.ts` | Prueba de contrato nueva (14 pruebas). |
| `doctest/catalogo/adm/ADM-UC-232.yaml` | `derivados.test_e2e` y referencia al DataService. |
| `doctest/catalogo/adm/ADM-UC-233.yaml` | `derivados.test_e2e` y referencia al DataService. |
| `doctest/catalogo/adm/ADM-UC-231.yaml` | Referencia al DataService ampliada con `POST /carga`. |
| `doctest/catalogo/adm/ADM-UC-234.yaml` | Referencia al DataService de T4. |

## Pendientes que hereda esta tarea

1. **Tarea 5:** el `POST /carga/resultado` es el que usará AssetPlanner después de llamar a su procedimiento
   de MariaDB.
2. **Tarea 7:** el módulo de Usuarios usa el mismo `POST /carga/resultado` con entidad "Usuarios" y el
   detalle de las filas con "tope del plan".
3. **Tarea 9:** el módulo valida la entidad contra el catálogo **antes** de `POST /carga`, para registrar el
   intento con el correo; el rechazo de la base ya está en `seg.ejecutar_carga`.
4. **Tarea 10:** prueba E2E funcional de ADM-UC-231 a 234; esta prueba es solo de contrato.
5. **Rodolfo:** sigue pendiente la respuesta a la puerta de la Tarea 1 por
   `sta.bulkload_solicitantes_transporte` (carga fila por fila).

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura de los recursos + 1 de la prueba; sin reintentos |
| Escalamientos | 0 |
| Test-gap abiertos | 1: la prueba es de contrato, no recorre la carga real contra el MI (la cubre T10) |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 0 (solo se corrieron los casos de la tarea: 33/33 en verde) |
| Despliegues revertidos | 0 (no hubo despliegue) |
