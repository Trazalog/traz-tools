# REQ-014 · Tarea 11 — Cierre: revisar, mover el puntero y abrir los PR

> **Fecha:** 2026-12-12 · **Repositorios:** `traz-tools` y `traz-comp-adm` · **Rama:**
> `feature/req-014-cargas-masivas` · **Estado:** ejecutada, **sin commit** (lo pidió Pablo).
>
> **Aclaración importante:** la Tarea 11 **no agrega código ni una prueba nueva**. El plan la define
> como el cierre del requerimiento: revisar, correr la última prueba y dejar listos el puntero y los
> pull requests. Por eso acá no hay una pantalla ni un recurso nuevo: la "prueba de la tarea" es la
> corrida de los casos **ADM-UC-230 a 234** y las comprobaciones de cierre. Lo que no se pudo hacer sin
> commit (mover el puntero y abrir los PR) queda detallado abajo con los pasos exactos.

> **Actualización 2026-12-12 — el cierre se completó después de escribir este documento:** el módulo
> se mergeó en su `develop` (PR #16), Tools se mergeó en `develop` (PR #711) y el puntero del submódulo
> quedó en `8a24555`. Lo de abajo describe el estado al momento de escribirlo; los pasos pendientes que
> figuran ya se ejecutaron.
>
> **Actualización 2026-12-12 (después de la prueba local) — despliegue y decisión de Solicitantes:**
> se sumaron los dos arreglos de la prueba local (pedir JSON al DataService y el `id` del aviso de
> tope), se pasó "Solicitantes de Transporte" a **todo o nada** (decisión de Pablo), se aplicó
> `REQ-014-solicitantes-todo-o-nada.sql` en la base y se desplegó `ADMDataService.dbs` en el WSO2 de
> **TEST `10.142.0.13`**. El WSDL ya expone los recursos de carga. **DEMO (`10.142.0.11`) no es
> alcanzable desde esta máquina**, así que el despliegue quedó en TEST. La corrida real del cambio de
> Solicitantes (una fila buena + una mala: 0 cargadas; dos buenas: 2) está en
> `sql/REQ-014-solicitantes-todo-o-nada-corrida-2026-12-12.md`.

## Resumen para Pablo

- ✅ **Prueba de los casos de REQ-014 en verde:** **115 pasan · 15 salteadas · 0 fallas** (3,7 min) al
  correr solo ADM-UC-230 a 234. Las 15 salteadas son los flujos que necesitan el `ADMDataService`
  desplegado; el MI local no responde en este checkout. **No se corrió la suite completa** (la corre
  Pablo una sola vez al final).
- ✅ **Build en verde:** `./mvnw clean install` → **BUILD SUCCESS** (25,8 s) y el `.car` contiene
  `ADMDataService`. El wrapper `mvnw`/`mvnw.cmd` faltaba en el checkout; se repuso **solo localmente**
  para poder correr el comando (el `.gitignore` del proyecto lo excluye, así que no va al commit; ver
  "Decisiones menores").
- ✅ **PHP 5.6:** PHPCompatibility **0 errores** en los 15 archivos PHP tocados del módulo; `php -l`
  **15/15** sin errores.
- ✅ **Sin secretos ni marcadores de conflicto** en los cambios pendientes. El `ADMDataService.dbs`
  **solo agrega** consultas y recursos: no modifica nada existente.
- ✅ `npm run typecheck` sin errores; `npm run validate:catalog` **213 casos, 0 problemas**.
- ✅ **La puerta de la Tarea 1 quedó cerrada con todo o nada:** `sta.bulkload_solicitantes_transporte`
  ya no carga fila por fila. La migración está en `sql/REQ-014-solicitantes-todo-o-nada.sql` y se
  aplicó en la base de TEST.
- 🚫 **No se hizo commit, no se movió el puntero y no se abrió el PR del módulo.** El PR de Tools
  **#711** sigue en borrador con el plan y el comentario `✅ Plan aprobado` de Pablo. Los comandos para
  terminar el cierre quedan abajo.
- 📌 **Para el commit:** `third_party/simplexlsx/SimpleXLSX.php` **sí** va (lo usa la conversión de
  planillas). `assets/koolreport_assets/...` y `scripts/dev/...` **no** van (son archivos generados o
  ayudas de desarrollo ajenas a REQ-014).

## Qué se revisó

| Chequeo | Resultado |
|---|---|
| Secretos en los cambios | **Sin secretos.** No hay `.env`, claves, tokens ni contraseñas nuevas en el diff de Tools ni del módulo. Las credenciales de DocTest siguen en `doctest/.env`, que está ignorado. |
| Marcadores de conflicto | **Ninguno** en los archivos cambiados. `git diff --check` no marca errores (los `=======` que aparecen en un `grep` general son subrayados de README de librerías, no conflictos). |
| Archivos del núcleo | Solo `ADMDataService.dbs` (DataService) y el módulo. **No se tocaron** `COREDataService`, APIs, secuencias de WSO2, Bonita ni procedimientos `sta.*`. Los tres bloques del `.dbs` son altas al final del archivo; la única línea existente que cambia es `</data>`, que se corre para insertar antes. |
| PHP 5.6 (PHPCompatibility) | **0 errores** en 15 archivos. Se usó PHPCS 3.7.2 + PHPCompatibility 9.3.5 en una carpeta temporal, sin instalar nada en el repo. Se comprobó que el chequeo realmente detecta sintaxis PHP 7 con un archivo de prueba (`??` → 1 error). |
| `php -l` (PHP 7.1 local) | **15/15 sin errores** en los archivos PHP cambiados del módulo. |
| `./mvnw clean install` | **BUILD SUCCESS** (25,8 s). El `.car` generado contiene `ADMDataService-1.0.0.dbs`. El wrapper se repuso **solo en el checkout** (el `.gitignore` del proyecto lo excluye). Quedan dos avisos del empaquetador que ya existían y no son de REQ-014: `querysServicios.sql` no es XML y falta `resources/identity/dnato-public-key.pem`. |
| `npm run validate:catalog` | **213 casos, 0 problemas** (156 validados, 55 borrador, 2 obsoletos). |
| `npm run typecheck` | **Sin errores.** |
| DocTest de ADM-UC-230 a 234 | **115 pasan · 15 salteadas · 0 fallas** (3,7 min). Las salteadas tienen su motivo escrito y son las mismas que dejó la Tarea 10. |
| PR de Tools | **#711**, en borrador, con dos comentarios `✅ Plan aprobado` de Pablo (2026-12-09). Sigue con la descripción del plan; no se pasó a revisión. |
| PR del módulo | **No existe todavía**, porque el código del módulo sigue sin commit. |
| Puntero del submódulo | Sigue en `b5d6129` (el `develop` del módulo). La rama del módulo es `feature/req-014-cargas-masivas` y el working tree está sucio. |

## La corrida de DocTest (resultado real)

En `doctest/`, con el entorno local:

```text
node scripts/pw.mjs --grep "@ADM-UC-230|@ADM-UC-231|@ADM-UC-232|@ADM-UC-233|@ADM-UC-234" --retries=0
```

Resultado:

```text
15 skipped
115 passed (3.7m)
```

- **No hay fallas, ni pruebas en `otro-punto`, ni `dejo-de-fallar`.**
- Las **15 salteadas** son los flujos que necesitan el `ADMDataService` nuevo desplegado: catálogo
  desde la base, plantilla del catálogo, carga real de Tools/AssetPlanner/Usuarios, historial y
  entidad inventada. El MI local no responde (`http://localhost:8280/services/ADMDataService?wsdl`
  devuelve error de conexión), así que se saltean solas con el motivo.
- La corrida incluye las pruebas de contrato de las Tareas 2 a 9 y el spec funcional de la Tarea 10.
- **No se corrió la suite completa.** Es la que corre Pablo una sola vez al final; además, con el MI
  caído cortaría en el ingreso y no aportaría información nueva.

## Qué falta y por qué

La Tarea 11 pedía mover el puntero y abrir los PR. **No se hizo porque Pablo pidió no hacer commit**,
y esas dos cosas no se pueden hacer sin commits:

1. **El módulo tiene todos los cambios de las Tareas 6 a 10 sin commitear.** El puntero de Tools sigue
   en `b5d6129`, el `develop` del módulo.
2. **Sin commit del módulo no hay PR del módulo.** Y por la regla del repo, el PR del módulo se une
   **primero**; recién después se mueve el puntero en Tools a ese commit de `develop`.
3. **El PR #711 de Tools sigue en borrador** con solo el plan. Cuando estén los commits, se completa
   la descripción, se mueve el puntero y se pasa a "Ready for review".

## Pasos exactos para cerrar (cuando Pablo decida commitear)

### 1. Módulo `traz-comp-adm`

```powershell
cd application/modules/traz-comp-adm
git status
git add config/constants.php controllers/Portal.php models/Membresias.php models/Cargas.php libraries/Carga_asset.php libraries/Carga_masiva.php libraries/Carga_usuarios.php views/portal.php views/portal_actividad.php views/portal_cargas.php views/portal_funcionalidades.php views/portal_menus.php views/portal_plan.php views/portal_roles.php views/portal_usuarios.php third_party/simplexlsx/SimpleXLSX.php
git commit -m "feat(adm): cargas masivas, conversion de planillas y carga de usuarios [REQ-014]"
git push origin feature/req-014-cargas-masivas
```

Abrir el PR del módulo a `develop`, con enlace al PR #711 de Tools. **Unirlo primero**, con la
aprobación de Rodolfo.

> `third_party/simplexlsx/SimpleXLSX.php` va en el commit: `Carga_masiva` lo carga para convertir
> `.xlsx`. Si se olvida, la conversión cae al método manual y el comportamiento no es el de DNATO.

### 2. Tools: commits y puntero

```powershell
cd C:\xampp\htdocs\traz-tools-wt014
git status
git add _backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs _backend/database/scripts/assetplanner/REQ-014-procedimientos-carga-assetv2-2026-12-09.sql database/sta/sta_procedimientos_demo_2026-12-09.sql doc/v3/STATE.md doc/v3/administracion requerimientos/REQ-014-administracion-cargas-masivas.plan.md doctest/catalogo/adm doctest/scripts doctest/tests/e2e/specs/adm doctest/tests/e2e/pages/adm
git commit -m "feat(core): cargas masivas, funcion de carga y pruebas de ADM-UC-230 a 234 [REQ-014]"
```

**No agregar** `assets/koolreport_assets/143045268/`, `scripts/dev/ejecutar-req.ps1` ni
`scripts/dev/pr.ps1` (no son de REQ-014), y tampoco logs de corrida.

Con el PR del módulo ya unido, traer su `develop` y mover el puntero:

```powershell
cd application/modules/traz-comp-adm
git fetch origin
git checkout develop
git pull origin develop

cd C:\xampp\htdocs\traz-tools-wt014
git add application/modules/traz-comp-adm
git commit -m "chore(adm): puntero del submodulo con REQ-014 [REQ-014]"
git push origin feature/req-014-cargas-masivas
```

### 3. PR de Tools

Completar la descripción del PR #711 con el formato del repo (`## Qué cambia`, `## Por qué`,
`## Cómo lo verifiqué`), pegar el resultado real de DocTest y pasarlo a "Ready for review". No unirlo
sin la aprobación de Rodolfo.

### 4. Orden de despliegue (importante)

1. Primero se aplica `doc/v3/administracion/sql/REQ-014-ejecutar-carga.sql` (función aditiva
   `seg.ejecutar_carga`) + la vuelta atrás está en el archivo aparte.
2. Después se despliega `ADMDataService.dbs`.

Si se despliega el DataService sin la función, `POST /carga` falla. El requerimiento **no agrega APIs
ni tareas programadas**; el script de despliegue de DataServices alcanza.

## Decisiones menores tomadas (para que revise Pablo)

1. **La Tarea 11 no lleva prueba nueva.** Es cierre; la prueba es la corrida de los cinco casos. No se
   inventó un caso de uso ni un spec para "tener algo que correr".
2. **Se corrieron solo los casos 230 a 234**, como pidió Pablo, y no la suite completa.
3. **Se repuso el wrapper `mvnw`/`mvnw.cmd` solo en el checkout** de `ToolsAPIProject`: el proyecto
   tenía `.mvn/wrapper/maven-wrapper.properties` pero le faltaban los dos scripts, así que el comando
   del plan (`./mvnw clean install`) no existía. Se copiaron los del proyecto hermano
   `ToolsCoreAPIProjectCompositeExporter`, que usan **la misma versión** (wrapper 3.3.4, Maven 3.8.7).
   El `.gitignore` del proyecto los excluye: **no se commitean**. Es una ayuda local, no un cambio de
   lógica.
4. **El build se corrió sin conexión (`-o`)** con el Maven 3.8.7 que ya estaba en la caché de la
   máquina. No se descargó nada nuevo.
5. **PHP 5.6 se midió con PHPCompatibility descargado en una carpeta temporal**, porque en esta máquina
   no hay `phpcs` instalado y Composer 2.3 no corre con PHP 7.1. No se agregó nada al repo.
6. **No se hicieron commits, puntero ni PRs.** Se priorizó la instrucción de Pablo. Los comandos
   quedaron arriba.
7. **El PR #711 queda en borrador.** No se pasa a "Ready" mientras no tenga los commits de las
   Tareas 2 a 10.
8. **No se incluyen archivos generados ni ayudas de desarrollo** en los pasos de commit
   (`assets/koolreport_assets/...`, `scripts/dev/...` y logs).

## Hallazgo preexistente (no es de REQ-014)

En `application/modules/traz-comp-adm/libraries/AltaEmpresa.php:806` hay un valor por defecto con un
`X-Bonita-API-Token` y un `JSESSIONID` escritos en el código. **No lo tocó REQ-014** y no está en el
diff de esta tarea, pero es un secreto en el repositorio: conviene que Pablo decida si se saca en un
cambio aparte. Se deja anotado para no mezclarlo con este requerimiento.

## Test-gaps y pendientes que quedan abiertos

1. **Los 15 flujos contra la pila real no se ejecutaron**: catálogo desde la base, plantilla del
   catálogo, carga válida de Artículos, planilla con errores, historial/CSV, vínculo y pendientes de
   AssetPlanner, carga de Usuarios y entidad inventada. Hay que correrlos con el `.dbs` desplegado y
   la función aplicada.
2. **La puerta de la Tarea 1 quedó cerrada**: `sta.bulkload_solicitantes_transporte` pasó a todo o
   nada el 2026-12-12 y se aplicó en la base de TEST. Falta repetir la carga real en un entorno donde
   la base vea la carpeta de paso.
3. **`CALL` de MariaDB con varios result sets** sin probar desde el MI (Tarea 5).
4. **Permisos reales de la fuente de AssetPlanner**: el grant acotado (insertar solo en las tablas de
   paso y ejecutar los dos procedimientos) queda para infraestructura.
5. **Carga de Usuarios contra BPM y correo real** no ejecutada (solo con los apoyos PHP).
6. **Detalle por fila de Tools** corta en el primer error del procedimiento (Tarea 2).
7. **La carga válida de Artículos** usa `UN` y `ART` como unidad y tipo; hay que confirmar que la
   empresa de prueba los tenga en `core.tablas`.
8. **La carga válida deja artículos**: no se puede deshacer (regla del requerimiento). Los códigos
   llevan sello de tiempo para no chocar.
9. **Aislamiento del historial entre dos empresas administradoras** no probado; falta una segunda
   empresa administradora en el ambiente.
10. **Lectura real de `.xls`** no probada (solo `.xlsx`).

## Métricas de cierre (guía §2.15)

| Qué | Resultado |
|---|---|
| Tareas que necesitaron más de dos intentos | **T8 y T10** (tres corridas cada una: dos en rojo y la tercera en verde) |
| Veces que se escaló a Pro o a Claude | **0**. La puerta de la Tarea 1 sigue esperando respuesta de Rodolfo; no es un escalamiento a Pro/Claude |
| Avisos test-gap abiertos | **10** (los de "Test-gaps y pendientes") |
| Devoluciones en la revisión de Rodolfo | **0** todavía (el plan está aprobado; falta la revisión del PR) |
| Corridas de DocTest en rojo por tarea | T2 1 · T5 1 · T7 1 · T8 2 · T9 1 · T10 2 = **8**; T11 **0**. La corrida completa de T1 también fue roja, por fallas de suites ajenas |
| Despliegues que hubo que volver atrás | **0** (no hubo despliegues) |

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `_backend/api/ToolsAPIProject/ToolsAPIProject/mvnw` y `mvnw.cmd` | Wrapper repuesto **solo en el checkout** para poder correr el build; el `.gitignore` del proyecto lo excluye y no va al commit. |
| `doc/v3/administracion/REQ-014-T11-CIERRE.md` | Este documento. |
| `doc/v3/STATE.md` | Línea de la Tarea 11 y fila de REQ-014. |
| `requerimientos/REQ-014-administracion-cargas-masivas.plan.md` | Tabla de métricas de cierre completada. |
