# REQ-014 · Tarea 10 — Pruebas DocTest (derivados) + regresión

> **Fecha:** 2026-12-12 · **Repositorio:** `traz-tools` (`doctest/`) · **Rama:**
> `feature/req-014-cargas-masivas` · **Estado:** hecha, sin commit (lo decide Pablo). **No se desplegó.**
> **Qué es:** la Tarea 10 del plan REQ-014. Escribe la prueba funcional de **ADM-UC-230 a 234**,
> declara los `derivados.test_e2e` que faltaban y deja los page objects y los `data-testid` que usan
> las pruebas. Las cargas reales que dependen del `ADMDataService` nuevo quedan escritas y
> **salteadas** en este checkout porque el servicio no está desplegado; se ejecutan en el ambiente que
> tenga la pila completa (detalle en "Cómo se verificó").

## Resumen para Pablo

- ✅ La prueba nueva está en `doctest/tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts` y
  cubre el flujo principal y los alternativos de los cinco casos: catálogo, plantilla, archivo
  obligatorio, formato, carga válida, fila con error, historial, tope de usuarios, vínculo/pendientes
  de AssetPlanner, entidad inventada, no administrador y envío sin código.
- ✅ Cada caso declara esa prueba como su `derivados.test_e2e`. Las pruebas de contrato de las Tareas
  3 a 9 siguen existiendo y se siguen ejecutando con sus etiquetas; no se borró ninguna.
- ✅ **No faltaba ningún `data-testid`**: los que pide el plan (`adm-cargas`, `adm-cargas-entidad`,
  `adm-cargas-plantilla`, `adm-cargas-archivo`, `adm-cargas-aviso-tope`, `adm-cargas-procesar`,
  `adm-cargas-historial`, `adm-carga-<id>`, `adm-cargas-resultado`, `adm-cargas-resultado-exportar`)
  ya estaban en la vista de la Tarea 8. La prueba nueva los usa y verifica que sigan ahí.
- ✅ Los datos de prueba usan los prefijos del catálogo (`ART-TEST-` para artículos) más un sello de
  tiempo de la corrida (`ART-TEST-20261212153000-0001`). Los correos de usuarios usan el sello en el
  nombre (`carga20261212153000N@doctest.invalid`).
- 🔧 **Un arreglo chico en la pantalla, necesario para el caso:** el selector ya **no preselecciona la
  primera entidad** del catálogo. Antes, con el servicio arriba, siempre había una entidad elegida y el
  flujo "sin entidad" de ADM-UC-231 no se podía recorrer (la plantilla apuntaba a una entidad que la
  persona no había elegido). Ahora arranca en "Elegí una entidad", como decía la decisión de la Tarea 8.
- 🧪 **Resultado de la Tarea 10:** **13 pruebas en verde y 14 salteadas** al correr solo este spec.
  Las 14 salteadas son los flujos que necesitan el `ADMDataService` nuevo desplegado (catálogo,
  plantilla de la base, carga real de Tools/AssetPlanner/Usuarios, entidad inventada). El motivo queda
  escrito en el informe de Playwright y en el código (`test.skip` con el motivo).
- 🧪 Con las pruebas de las Tareas 2 a 9 que llevan las mismas etiquetas, el comando completo de los
  casos 230 a 234 dio **115 en verde y 15 salteadas** (la salteada extra es la de la Tarea 9, por el
  mismo motivo). **No hay fallas.**
- 🚫 No se hizo commit, no se movió el puntero y no se desplegó nada.

## Qué se construyó

| Archivo | Qué hace |
|---|---|
| `doctest/tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts` | Spec nuevo (27 pruebas): 5 de flujo completo con los apoyos PHP (sin pila), 2 de contrato del módulo AssetPlanner, 6 de pantalla real que corren en este checkout y 14 que se saltean si falta el DataService. |
| `doctest/tests/e2e/pages/adm/CargasPage.ts` | Métodos nuevos para bajar la plantilla, adjuntar contenido en memoria, leer el historial vacío, las filas del resultado y el aviso general. |
| `doctest/scripts/adm-uc-230-234-xlsx.php` | Apoyo que arma un `.xlsx` real con las filas que le pasa el spec. Usa el mismo `Carga_masiva::generar_xlsx()` de la plantilla de Usuarios. |
| `doctest/catalogo/adm/ADM-UC-230.yaml` a `234.yaml` | `derivados.test_e2e` apunta al spec nuevo. |
| `application/modules/traz-comp-adm/views/portal_cargas.php` | El selector arranca en "Elegí una entidad" (arreglo del flujo sin entidad). |

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **Un solo spec funcional para los cinco casos** | Es el mismo circuito (entidad → plantilla → archivo → resultado) y así se comparte el sello de datos y la detección de "catálogo caído". Las etiquetas `@ADM-UC-###` de cada bloque permiten correr un caso suelto. |
| **Los flujos que dependen del DataService se saltean con el motivo, no se fingen** | En este checkout los recursos nuevos del `ADMDataService` dan 500 porque el `.dbs` no está desplegado. Inventar una lista de entidades haría pasar la prueba sin probar nada. Es el mismo criterio de las Tareas 8 y 9. |
| **Los cuatro flujos completos que no necesitan la pila corren con los apoyos PHP de las Tareas 6, 7 y 8** | Permiten verificar de verdad la conversión, los solicitantes, el mapeo de AssetPlanner y la carga de usuarios (tope y compensación) en este checkout. No reemplazan la prueba contra el MI; la complementan mientras no está desplegado. |
| **El `.xlsx` de prueba se arma con el generador de la plantilla** | Evita agregar una dependencia de Excel al `doctest/` y prueba la carga con un archivo del mismo formato que genera el módulo. |
| **No se borran los artículos que se cargan en la prueba válida** | El requerimiento dice que una carga no se deshace. Los códigos llevan el sello de la corrida para no chocar entre corridas; si se corre de nuevo, quedan juegos nuevos. Es la misma regla que dejó anotada DNATO-UC-026/027. |
| **El selector no preselecciona la primera entidad** | Es el comportamiento que decía la decisión de la Tarea 8 ("arranca con Elegí una entidad") y el que necesita el flujo alternativo "sin entidad" de ADM-UC-231. Antes la pantalla elegía la primera entidad sola. |
| **La prueba del no administrador usa el rol "almacen"** | Es el fixture de roles que ya usa la suite; el caso nombra a bruno@ como ejemplo, pero la regla es el rol, no un correo fijo. |
| **Se usa `--retries=0` para el informe de esta tarea** | Además de la corrida normal, se hizo una pasada sin reintentos para que el resultado no tape una falla intermitente. |

## Cómo se verificó

En `doctest/`, con el entorno local:

```text
node scripts/pw.mjs --grep "@ADM-UC-230|@ADM-UC-231|@ADM-UC-232|@ADM-UC-233|@ADM-UC-234" --retries=0 tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts
```

Resultado real:

| Qué | Resultado |
|---|---|
| Flujos completos con los apoyos PHP (pantalla, conversión/solicitantes, AssetPlanner, Usuarios) | 4/4 en verde |
| Pantalla real: servicio caído sin lista de prueba, sin entidad, historial sin borrar, empresa de la sesión, no administrador, envío sin código | 6/6 en verde |
| Flujos que necesitan el `ADMDataService` nuevo desplegado | 14 salteadas, con el motivo |
| **Total del spec nuevo** | **13 passed · 14 skipped (3.0 m)** |

Después se corrió el comando completo de los casos 230 a 234 (incluye las pruebas de las Tareas 2 a 9
con las mismas etiquetas):

| Qué | Resultado |
|---|---|
| Pruebas de las Tareas 2 a 9 con etiquetas 230 a 234 | 102 en verde · 1 salteada |
| Pruebas nuevas de la Tarea 10 | 13 en verde · 14 salteadas |
| **Total del comando** | **115 passed · 15 skipped (≈ 4 m)** |

También se corrió la regresión de DNATO que pide el plan (la carga de DNATO no cambió):

```text
node scripts/pw.mjs --grep "@DNATO-UC-026|@DNATO-UC-027" --retries=0
```

Resultado real: **3 en verde y 1 salteada** (la plantilla del catálogo se saltea en local porque la
dirección de la base no la sirve este Apache; es la salteada que ya existía en DNATO-UC-026/027).

También:

- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- `php -l` sobre el apoyo nuevo y la vista: sin errores.
- No se corrió la suite completa: la corre Pablo una sola vez al final.
- **No se pudo correr la carga real contra el MI**: los recursos nuevos de `ADMDataService` no están
  desplegados (los tres endpoints de lectura dan 500) y `seg.ejecutar_carga` no está aplicada en la
  base. No se desplegó nada desde esta tarea.

## Riesgos y test-gaps que hereda esta tarea

1. **Los 14 flujos contra la pila real no se ejecutaron**: catálogo desde la base, plantilla del
   catálogo, carga válida de Artículos, planilla con 3 errores, historial/CSV, vínculo y pendientes de
   AssetPlanner, carga de Usuarios y entidad inventada. Quedan escritos y se saltean solos cuando el
   DataService no responde. Hay que correrlos en el ambiente con el `.dbs` desplegado y la función
   aplicada.
2. **La carga válida de Artículos usa `UN` y `ART` como unidad y tipo**: son valores de ejemplo. Si la
   empresa de prueba no los tiene en `core.tablas`, el procedimiento la rechaza y la prueba falla. Hay
   que confirmar esos dos valores contra la empresa 1 antes de la corrida real.
3. **La carga válida deja artículos**: no se puede deshacer (regla del requerimiento). Los códigos
   llevan sello para no chocar; si se corre muchas veces, el catálogo de la empresa de prueba crece.
4. **La carga de Usuarios desde la pantalla no se ejecutó**: la prueba cubre la lógica con el apoyo PHP
   (invitación, tope y compensación) y la pantalla muestra el aviso del tope. Falta la corrida real
   contra BPM y el correo.
5. **La carga de AssetPlanner desde la pantalla no se ejecutó**: el apoyo cubre el mapeo y el lote; el
   `CALL` real de MariaDB con varios result sets sigue pendiente de la Tarea 5.
6. **El "sin entidad" ahora es probable de verdad** porque la pantalla no preselecciona. Si Pablo
   prefiere que arranque con la primera entidad, hay que cambiar la prueba y la decisión de la Tarea 8.
7. **La prueba del historial por empresa usa la sesión de rol "almacen"**: si esa persona no es
   administradora, la prueba verifica el 403; el aislamiento del historial entre dos administradoras
   queda para cuando haya una segunda empresa administradora en el ambiente.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `doctest/tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts` | Spec nuevo (24 pruebas). |
| `doctest/tests/e2e/pages/adm/CargasPage.ts` | Métodos nuevos de descarga, adjunto, historial y resultado. |
| `doctest/scripts/adm-uc-230-234-xlsx.php` | Apoyo nuevo para armar planillas `.xlsx`. |
| `doctest/catalogo/adm/ADM-UC-230.yaml` a `234.yaml` | `derivados.test_e2e` al spec nuevo. |
| `application/modules/traz-comp-adm/views/portal_cargas.php` | Sin preselección de la primera entidad. |
| `doc/v3/STATE.md` | Línea de la Tarea 10 y fila de REQ-014. |

## Pendientes que hereda esta tarea

1. **Tarea 11:** build (`./mvnw clean install`), revisión de secretos/conflictos, mover el puntero y
   abrir los PR. El orden de despliegue es: primero el SQL de `seg.ejecutar_carga`, después el
   `ADMDataService`. Este requerimiento **no agrega APIs**.
2. **Pablo/Rodolfo:** correr los 14 flujos salteados en un ambiente con el DataService desplegado y la
   función aplicada; avisar si la empresa de prueba no tiene `UN`/`ART` en `core.tablas`.
3. **Rodolfo:** sigue pendiente la respuesta a la puerta de la Tarea 1 por
   `sta.bulkload_solicitantes_transporte` (carga fila por fila).

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura del spec + 1 del apoyo `.xlsx` + 3 ajustes de aserciones (código 303, dos avisos con el mismo testid y filtro por texto) |
| Escalamientos | 0 |
| Test-gap abiertos | 7 (los de "Riesgos y test-gaps") |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 2 (las dos primeras corridas del spec nuevo; se corrigieron y después 13/13 + 14 salteadas) |
| Despliegues revertidos | 0 (no hubo despliegue) |

