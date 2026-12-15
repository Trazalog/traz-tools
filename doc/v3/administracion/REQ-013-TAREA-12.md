# REQ-013 · Tarea 12 — Cierre: revisar, mover el puntero y abrir los PR

> **Estado:** ejecutada el 2026-12-09, **sin commit** (lo pidió Pablo). Corresponde a la Tarea 12
> del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> **Aclaración importante:** la Tarea 12 **no agrega código ni una prueba nueva**. El plan la define
> como el cierre del requerimiento: revisar, correr la última prueba y dejar listos el puntero y los
> pull requests. Por eso acá no hay una pantalla ni un recurso nuevo: la "prueba de la tarea" es la
> **corrida final de DocTest** y las comprobaciones de cierre. Lo que no se pudo hacer sin commit
> (mover el puntero y abrir los PR) queda detallado abajo con los pasos exactos.

## Qué se revisó

| Chequeo | Resultado |
|---|---|
| Secretos en los cambios | **Sin secretos.** El único cambio local sensible es `application/config/constants.php` (`HOST` apuntando a `localhost:8290`), que ya viene marcado `LOCAL-PABLO (NO COMMITEAR)`. **Excluirlo del commit.** |
| Marcadores de conflicto | **Ninguno** en los archivos cambiados (`git diff` de Tools y del submódulo). |
| Archivos del núcleo | Solo `Dash.php` y `admin_dashboard.php`. **No se tocaron** `config/dashboard.php`, `Dashs.php`, `Admin.php:497`, el JS de KPI, `kpi.*` ni `ToolsKPIDataService`. |
| PHP 5.6 (PHPCompatibility) | **0 errores** en los 19 archivos PHP cambiados del módulo y de Tools. Se usó PHPCS 3.7.2 + PHPCompatibility 9.3.5 en una carpeta temporal, sin instalar nada en el repo. |
| `php -l` (PHP 7.1 local) | **Sin errores** en todos los archivos PHP cambiados. |
| `./mvnw clean install` | **BUILD SUCCESS** (32 s). El `.car` generado contiene los cinco recursos nuevos (`/consola/auditoria`, `/acceso`, `/consola/uso/{anio_mes}`, `/resumen`, `/avisos`) y la consulta de personas ampliada. Quedan dos avisos del empaquetador que ya existían y no son de REQ-013: `querysServicios.sql` no es XML y falta `resources/identity/dnato-public-key.pem`. |
| `npm run validate:catalog` | **213 casos, 0 problemas.** |
| `npm run typecheck` | **Sin errores.** |
| `npm run test:list` | **443 pruebas en 95 archivos.** |
| DocTest completa `--entorno local` | **Roja antes de las pruebas**, en el ingreso: `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila local caída (MI en `localhost:8290` y BPM en `10.142.0.13:8080` no responden). Informe: `doctest/corridas/.locales/2026-12-09_1108_regresion_local/` (0 pruebas ejecutadas). |
| Pruebas de contrato de REQ-013 | **60/60 en verde** (ADM-UC-210 a 218), corridas con `DOCTEST_SALTAR_SESIONES=1`, que no necesitan Apache/MI/BPM. |
| PR del plan | **#710**, en borrador, con el comentario `✅ Plan aprobado` de Pablo (3 veces, 2026-12-09). El PR del módulo **todavía no existe**. |

## Qué falta y por qué

La Tarea 12 pedía mover el puntero del submódulo y abrir los PR. **No se hizo porque Pablo pidió no
hacer commit**, y esas dos cosas no se pueden hacer sin commits:

1. **El submódulo tiene todos los cambios de las Tareas 7 a 11 sin commitear.** Su rama es
   `feature/req-013-actividad-auditoria`, pero el working tree está sucio. El puntero de Tools sigue
   en `bc42762` (el `develop` del módulo).
2. **Sin commit del módulo no hay PR del módulo**, y sin ese PR unido no se puede mover el puntero
   (la regla del repo es: primero se une el PR del módulo, después se mueve el puntero a ese commit
   de `develop`).
3. **El PR #710 de Tools sigue en borrador** con solo el plan. Cuando estén los commits, se completa
   la descripción, se mueve el puntero y se pasa a "Ready for review".

## Pasos exactos para cerrar (cuando Pablo decida commitear)

### 1. Módulo `traz-comp-adm`

```powershell
cd application/modules/traz-comp-adm
git status
git add controllers models views
git commit -m "feat(adm): auditoria, actividad, inicio y tablero del administrador [REQ-013]"
git push origin feature/req-013-actividad-auditoria
```

Abrir el PR del módulo a `develop`, con enlace al PR #710 de Tools. **Unirlo primero** (con la
aprobación de Rodolfo).

### 2. Tools: commits y puntero

Antes de commitear, **sacar `application/config/constants.php`** del commit (tiene el `HOST` local de
Pablo). También quedan afuera los archivos sueltos que no son de REQ-013 (`_dudas_req010.txt`,
`assets/fotos/...`, `assets/koolreport_assets/...`, `scripts/dev/...`).

```powershell
cd C:\xampp\htdocs\traz-tools
git status
git add _backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs application/controllers/Dash.php application/views/dashboard/admin_dashboard.php doc/v3/STATE.md doc/v3/administracion requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md doctest/catalogo/adm doctest/tests/e2e/specs/adm doctest/tests/e2e/pages/adm
git commit -m "feat(core): tablero del administrador y recursos de actividad y auditoria [REQ-013]"
```

Con el PR del módulo ya unido, traer su `develop` y mover el puntero:

```powershell
cd application/modules/traz-comp-adm
git fetch origin
git checkout develop
git pull origin develop

cd C:\xampp\htdocs\traz-tools
git add application/modules/traz-comp-adm
git commit -m "chore(adm): puntero del submodulo con REQ-013 [REQ-013]"
git push origin feature/req-013-actividad-auditoria
```

### 3. PR de Tools

Completar la descripción del PR #710 con el formato del repo (`## Qué cambia`, `## Por qué`,
`## Cómo lo verifiqué`), pegar el resultado real de DocTest y pasarlo a "Ready for review". No unirlo
sin la aprobación de Rodolfo.

### 4. Orden de despliegue (importante)

`ADMDataService.dbs` **amplía una consulta existente** (`getEmpresaPersonas`) para leer
`seg.accesos`. Por eso, en cualquier ambiente:

1. Primero se corre `doc/v3/administracion/sql/REQ-013-actividad-auditoria.sql`.
2. Después se despliega el DataService.

Si se despliega el DataService sin la tabla, la pantalla de Usuarios del Portal falla. El script es
aditivo, idempotente y tiene vuelta atrás. El requerimiento **no agrega APIs ni tareas programadas**.

## Decisiones menores tomadas (para que revise Pablo)

1. **La Tarea 12 no lleva prueba nueva.** Es cierre; la prueba es la corrida final. No se inventó un
   caso de uso ni un spec para "tener algo que correr".
2. **PHP 5.6 se midió con PHPCompatibility descargado en una carpeta temporal**, porque en esta
   máquina no hay `phpcs` instalado y Composer 2.3 no corre con PHP 7.1. No se agregó nada al repo.
3. **No se hicieron commits, puntero ni PRs.** Se priorizó la instrucción de Pablo. Los comandos
   quedaron arriba para que los ejecute él o el próximo agente.
4. **El PR #710 queda en borrador.** No se pasa a "Ready" mientras no tenga los commits de las
   Tareas 1 a 11.
5. **La corrida completa de DocTest no se reintentó.** Se cortó en el ingreso porque la pila local
   está caída; reintentarla no cambia el resultado y el riesgo ya estaba anotado en el plan. Las 60
   pruebas de contrato sí se corrieron y quedaron verdes.
6. **`constants.php` no se toca.** El cambio de `HOST` es de Pablo para probar contra su MI local y
   está marcado `NO COMMITEAR`.
7. **Los archivos sueltos ajenos a REQ-013 no se incluyen** en los pasos de commit (dudas de REQ-010,
   assets generados y scripts de desarrollo).

## Métricas de cierre (guía §2.15)

- **Tareas con más de dos intentos:** ninguna en la implementación. La corrida completa de DocTest
  se intentó en cada tarea y siempre cortó en el ingreso por la pila local caída.
- **Escalamientos a Pro/Claude:** ninguno.
- **Test-gap abiertos:** ADM-UC-211 sin recorrido real de acciones; ADM-UC-213 sin prueba contra la
  base (solo contrato); las pruebas funcionales de pantalla quedan escritas y sin correr.
- **Devoluciones de Rodolfo:** ninguna todavía (el plan está aprobado; falta su revisión del PR).
- **Corridas de DocTest en rojo:** todas las completas locales, siempre por el ingreso (MI/BPM
  caídos), no por las pruebas de REQ-013.
- **Despliegues revertidos:** ninguno.

---

## Segunda corrida — 2026-12-09 12:00 (servicios arriba)

Pablo avisó que los servicios ya estaban arriba. Se reintentó el cierre y apareció un defecto real que la
corrida anterior no había mostrado porque la pila estaba caída.

### Qué se encontró

1. **El MI local no estaba corriendo** (se había caído junto con la sesión anterior). Se levantó de nuevo
   (`micro-integrator.bat`, puerto 8290) y quedó arriba en 48 s.
2. **Las dos consultas nuevas de auditoría devolvían 500.** PostgreSQL rechaza referencias a columnas
   dentro de `LIMIT`/`OFFSET`:

   ```text
   ERROR: argument of OFFSET must not contain variables
   ```

   El `limit case when p.limite > 0 then p.limite ... offset case when p.limite ...` usaba columnas del
   CTE `p`, y eso no es válido. Se probaron cuatro formas contra la base real: la actual falla; la que
   funciona es la subconsulta sobre `p` (`limit (select ... from p p2) offset (select ... from p p2)`),
   que además conserva el `limite = 0` = "sin paginar" para la exportación. Se corrigió
   `getConsolaAuditoria` y `getEmpresaActividad`, y se dejó el porqué escrito al lado de cada consulta
   para que no se vuelva a "simplificar".
3. **`seg.accesos` no existía en DEV**: la corrida de la Tarea 2 se había hecho con `rollback`. Se aplicó
   el script aditivo en DEV (`tools_prod_t`): 11 sentencias OK, tabla y 6 índices creados, las **173**
   filas de auditoría intactas, y una segunda corrida confirmó que es idempotente.

### Qué se verificó contra la pila real

| Prueba | Resultado |
|---|---|
| `GET /consola/auditoria` (sin filtros y `pagina=2&limite=5`) | 200, total 173, paginado correcto |
| `GET /consola/auditoria?grupo=plan`, `?persona=admin`, `limite=0` | 200, totales 48 y 135, sin paginar |
| `GET /empresa/223/actividad` (5 filas) y `?filtro=plan&limite=0` | 200, total 24 y 1 |
| `GET /empresa/203/personas` | 200, trae `ultimo_acceso` (cae a `last_login` si no hay accesos) |
| `GET /empresa/223/resumen` y `/avisos` | 200, con plan, lugares, pedido y avisos |
| `GET /consola/uso/2026-12` | 200, una fila por empresa |
| `POST /acceso` con la **misma** petición que hace `Dash::registrar_acceso()` | 200 `{"resultado":"ok"}`, fila insertada, contada por `/consola/uso` (`usuarios_activos` = 1); la fila de prueba se borró después |
| `npm run typecheck` | sin errores |
| `npm run validate:catalog` | 213 casos, 0 problemas |
| `php -l` sobre 79 archivos PHP del módulo y del núcleo | 0 errores |
| `./mvnw clean install` | empaqueta el `.car` (contiene las dos consultas corregidas), pero el paso que copia a `%USERPROFILE%\.m2` da "Acceso denegado" por el permiso de escritura del entorno, no por el código |

### Lo que sigue sin poder correrse

**La corrida completa de DocTest sigue sin ejecutarse, pero por otra razón:** el entorno de esta sesión
no permite lanzar el navegador de Playwright (`browserType.launch: spawn EPERM`, el navegador abre una
tubería interna) ni los procesos hijos con salida capturada que usa el runner (git). Se reprodujo con un
solo spec: falla al abrir Chromium, antes de cualquier prueba. No es la pila de Pablo (MI, Bonita y
Apache responden), es el permiso del agente. Hay que correrla con un agente que tenga permiso completo
(como el que usa `scripts/dev/ejecutar-req.ps1`, `danger-full-access`) o desde la consola de Pablo.

### Estado del cierre

- El defecto de las consultas quedó corregido y probado contra la base real.
- El script de base quedó **aplicado en DEV** (antes estaba solo probado con rollback). Falta aplicarlo
  en TEST/PROD al desplegar, siempre **antes** del DataService.
- No se hizo commit, ni se movió el puntero, ni se abrieron PRs: sigue la instrucción de Pablo.
- El MI local quedó levantado al terminar.
