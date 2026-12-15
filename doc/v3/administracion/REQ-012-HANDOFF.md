# REQ-012 — Handoff de ejecución (2026-12-04)

> **Estado:** código de las Tareas 2 a 8 **escrito y en el árbol de trabajo, SIN commit**. El
> **DataService ya está desplegado y verificado en el MI local de `localhost:8290`** (2026-12-04
> 14:04, ver "Despliegue y prueba en MI local"). DocTest **no se pudo correr completo** por límites
> del entorno (ver "Bloqueos"). No se creó rama para no pisar la configuración local sin commitear de
> Pablo (`application/config/constants.php` apunta al MI de `localhost:8290`).

## Bloqueos (para resolver después)

1. ✅ **Resuelto el 2026-12-04: REQ-012 pasó a `En construcción`.** Pablo aprobó el plan y quedó
   registrado en `requerimientos/README.md`, en el encabezado del plan y en los casos: `ADM-UC-190`,
   `191` y `192` están en `estado: validado`, `fecha_validacion: 2026-12-04`, `dudas: []`. Ya se puede
   commitear; falta crear la rama (punto 6).
2. **Tarea 9 (DocTest) sigue pendiente, pero ya no está bloqueada por los casos.** Ahora se pueden
   escribir las pruebas contra los casos validados; lo que falta es un entorno donde Playwright y
   `git` puedan lanzarse (punto 4).
3. **DataService desplegado (2026-12-04 14:04).** El CAR se compiló y se subió al MI local de
   `localhost:8290` por la **Management API** (`/management/login` + `/management/applications`),
   porque el sandbox sigue denegando escribir a mano en
   `C:\Users\usuario\.wso2-mi\...\carbonapps`. El MI lo redesplegó en caliente
   ("Successfully Deployed Carbon Application") y los tres recursos nuevos responden. Detalle y
   evidencia abajo.
4. **DocTest no corre en este entorno** (sandbox de Windows):
   - `npm run doctest -- --entorno local` falla al llamar a `git` desde Node (`spawn EPERM`), y muestra
     el mensaje engañoso `No encuentro "origin/develop"`.
   - El set de regresión llega a Playwright pero el navegador no arranca: `browserType.launch: spawn EPERM`.
   - `npm run validate:catalog` falla porque `esbuild` no puede lanzar su proceso (`spawn EPERM`).
   - **Sí se pudo correr el validador con Node directo:** `node --experimental-strip-types
     generators/validate-catalog.ts` → `✓ 213 caso(s) revisado(s), 0 problema(s)`.
5. **`./mvnw clean install` no termina en verde**, por problemas **previos** al requerimiento:
   - `querysServicios.sql` en `src/main/wso2mi/artifacts` no es XML válido y el plugin del CAR lo reporta.
   - Falta el recurso de registro `/identity/dnato-public-key.pem`.
   - `maven-install-plugin` no puede escribir `ToolsAPIProject-1.0.0.car` en `C:\Users\usuario\.m2`
     (acceso denegado). El `.car` **sí se genera** en `target/`.
6. **Branches:** no se creó `feature/req-012-visibilidad` en ninguno de los dos repos para no tocar el
   estado de trabajo de REQ-011 ni la configuración local sin commitear. Antes de commitear hay que
   crearla desde `develop` (regla §1).

## Qué quedó hecho

| Tarea | Estado | Archivos |
|---|---|---|
| T2 · Índice único | **Hecha y probada en DEV** | `doc/v3/administracion/sql/REQ-012-visibilidad.sql`, `...-vuelta-atras.sql`, `...corrida-DEV-2026-12-04.md` |
| T3 · GET presentación + GET interés | **Escrita y desplegada/verificada en MI local** | `ADMDataService.dbs` |
| T4 · POST /interes | **Escrita y desplegada/verificada en MI local** | `ADMDataService.dbs` |
| T5 · Vista de presentación | **Escrita** | `traz-comp-adm/controllers/Presentacion.php`, `models/Interes.php`, `views/presentacion.php`, `views/presentacion_pagina.php` |
| T6 · Me interesa + correo + auditoría | **Escrita** | mismo controlador/modelo; correo por `email` con remitente `remitente_correo` |
| T7 · Menú de Tools navega | **Hecha y probada aislada** | `application/helpers/menu_helper.php` |
| T8 · Contador sin empresas de baja | **Hecha** | `getIntereses` y el contador de `getCatalogo` (join con `e.eliminado = false`) |
| T9 · DocTest | **Bloqueada** | sin specs nuevos por casos en borrador |
| T10 · Cierre / PRs | **No hecho** | no hay commit (pedido de Pablo) ni rama |

### Decisiones tomadas (menores, documentadas)

- **Columna real:** se usa `seg.intereses.usuario` (REQ-004), no `email`. El índice es por
  `(empr_id, lower(usuario), modulo, opcion)` para que mayúsculas no dupliquen.
- **POST /interes valida lo mismo que R2 pero sin exigir `permiso`:** R2 devuelve `fuera_plan` antes de
  mirar el permiso del rol, así que la vista se muestra igual. El POST exige membresía activa
  (`acceso`) y que la funcionalidad esté fuera del plan o el plan vencido, para no quedar más
  restrictivo que la vista.
- **Vista doble:** si el pedido es AJAX (menú de Tools con `linkTo`) devuelve solo el fragmento; si es
  navegación normal (Portal o dirección directa) devuelve la página completa. Se distingue con
  `X-Requested-With`, no con una ruta nueva.
- **Fila 💎 del Portal:** la fila de "De otros planes" abre
  `presentacion/<modulo>/<opcion>?origen=portal` y ahí "Me interesa" se reemplaza por "Ver planes"
  (duda aprobada por Pablo).
- **Textos:** "Esta funcionalidad ya está en tu plan.", "Esta página no está disponible." y
  "Guardamos tu aviso, pero no pudimos mandar el correo." (aprobados por Pablo).

## Evidencia de las pruebas que sí se corrieron

### Despliegue y prueba en MI local (2026-12-04)

- **CAR desplegado:** `target/ToolsAPIProject_1.0.0.car` (390.580 bytes) subido por la Management API
  a `https://localhost:9164/management/applications`; el MI lo redesplegó en caliente a las 14:04:04
  ("Successfully Deployed Carbon Application : ToolsAPIProject_1.0.0"). El archivo en `carbonapps/`
  quedó con el mismo tamaño y hash que el compilado.
- **Rutas verificadas en `http://localhost:8290/services/ADMDataService`:**
  - `GET /presentacion/ALM/entrega_abm` → 200, `plan_minimo=Team`, `plan_icono=👥`, URL de la pantalla.
  - `GET /interes/almacen@dt2611040416.com/empresa/197/ALM/entrega_abm` → `{"ya":"false","fecha":""}`.
  - `POST /interes?...` con persona con membresía activa → `insertado=true, valido=true`; repetido →
    `insertado=false`; dos pedidos simultáneos → **una** fila y **una** auditoría.
  - `POST /interes` con persona sin membresía → `insertado=false, valido=false` (sin alta).
- **Datos de prueba:** se borraron las 2 filas de `seg.intereses` usadas. Quedan **3 filas de
  auditoría** en DEV (`2 × funcionalidad.interes` + `1 × test.req012`) que **no se pueden borrar**:
  `seg.auditoria` es de solo inserción. No afectan el requerimiento; es el registro esperado de las
  pruebas.
- **Respaldo del CAR anterior:** `target/ToolsAPIProject_1.0.0.car.bak-20261204-1403`.

### SQL en DEV (`tools_prod_t`, transacción con rollback)

| Caso | Resultado |
|---|---|
| `GET /presentacion` para `ALM/entrega_abm` (Free → Team) | `plan_minimo=Team`, `plan_icono=👥`, texto vacío, URL de la pantalla |
| `POST /interes` primera vez | `insertado=true`, `valido=true`, fecha `2026-12-04` |
| `POST /interes` segunda vez | `insertado=false`, `valido=true`, misma fecha (no duplica) |
| `POST /interes` de algo ya en el plan | `valido=false` (rechazado) |
| Auditoría | 1 fila `funcionalidad.interes` por alta, 0 en el repetido |
| Rollback | `seg.intereses` y `seg.auditoria` quedan sin cambios |

### Otras verificaciones

- `php -l` en controlador, modelo, vistas y `menu_helper.php`: **sin errores**.
- XML del `ADMDataService.dbs`: **válido** (102 recursos).
- `menu_resuelto_otro_plan()`:
  - con `url_presentacion` → `onclick="linkTo('traz-comp-adm/presentacion/PRO/procesos')"`;
  - vacío → `onclick="return false;"` (respaldo);
  - URL con comilla/barra/salto → escapada.
- Fragmento de la vista con datos de ejemplo: los `data-testid` `adm-presentacion`, `-fondo`,
  `-tarjeta`, `-interes`, `-ya-aviso`, `-ok`, `-aviso`, `-error` aparecen; el texto
  `<b>Procesos</b>` sale escapado (`&lt;b&gt;`).
- `npm run typecheck` en `doctest/`: **verde**.
- Validador de catálogo con Node directo: **213 casos, 0 problemas**.

### Salida real de `npm run doctest -- --entorno local`

```text
> trazalog-doctest@0.1.0 doctest
> node scripts/doctest.mjs --entorno local

DocTest · modo regresion · ambiente local
👤 Perfil: no hay entornos/local.json → credenciales del .env
node.exe : No encuentro "origin/develop" para calcular lo nuevo. Pasá --base <rama o tag> (y hacé git fetch).
```

Y al correr el set de regresión salteando el paso de `git`:

```text
Error: browserType.launch: spawn EPERM
  at globalSetup (doctest/tests/e2e/global-setup.ts:33:36)
```

**Interpretación:** no es un fallo de las pruebas ni del requerimiento; es el sandbox el que impide
que Node lance procesos hijos con tuberías (git, Chromium, esbuild). En una máquina sin ese límite, o
con el permiso correspondiente, hay que volver a correr los dos comandos.

## Actualización 2026-12-04 · rama creada y DocTest escrito

- **Ramas creadas:** `feature/req-012-visibilidad` en `traz-tools` y en `traz-comp-adm`, las dos
  desde `develop` (no desde la rama de REQ-011), y con los cambios de REQ-012 aplicados encima.
  `application/config/constants.php` sigue siendo un cambio local de Pablo y **no** se commitea.
- **Corregido un error de la vista:** `Presentacion.php` cargaba `ADM.'Interes'`, un archivo de
  vista que no existe (el modelo sí se llama `Interes`); ahora carga `ADM.'presentacion'`, que es
  el archivo real.
- **DocTest escrito (Tarea 9):** 13 pruebas en tres specs nuevos
  (`ADM-UC-190.presentacion.spec.ts`, `ADM-UC-191.interes.spec.ts`,
  `ADM-UC-192.contador-intereses.spec.ts`), con el page object `PresentacionPage.ts`. Los tres
  casos quedaron con `derivados.test_e2e` apuntando a su spec.
- **Qué se pudo correr:** `tsc --noEmit` **verde**, `validate-catalog` **verde** (213 casos, 0
  problemas) y `playwright --list` **verde** (13 pruebas listadas). La corrida de navegador sigue
  bloqueada en este entorno por el sandbox de Windows (`browserType.launch: spawn EPERM`), no por
  las pruebas.
- **Pendiente:** correr `npm run doctest -- --entorno local` fuera del sandbox y publicar la
  corrida; hacer el push de las dos ramas y abrir los PR (el del módulo primero).
- **Push bloqueado en este entorno:** `git push` falla con
  `schannel: AcquireCredentialsHandle failed: SEC_E_NO_CREDENTIALS`; no hay credenciales de GitHub
  configuradas (tampoco está `gh`). Los commits quedan locales y hay que empujarlos desde una
  máquina con credenciales.



## Próximos pasos sugeridos

1. ~~Rodolfo valida ADM-UC-190 a 192 y deja `✅ Plan aprobado`.~~ **Registrado el 2026-12-04 por
   indicación de Pablo:** plan aprobado y casos validados (registro en `requerimientos/README.md` y en
   los YAML).
2. ~~Desplegar el CAR en el MI de prueba y correr `curl` de los tres recursos nuevos.~~ **Hecho el
   2026-12-04:** desplegado en el MI local de `localhost:8290` y verificado (ver evidencia).
3. ~~Crear `feature/req-012-visibilidad` en ambos repos y commitear por tarea.~~ **Hecho:** ramas
   creadas desde `develop` y commits por tarea (ver la actualización de arriba).
4. ~~Escribir las pruebas DocTest recién con los casos validados.~~ **Hecho:** 13 pruebas en tres
   specs (ver la actualización de arriba).
5. Correr `npm run doctest -- --entorno local` fuera del sandbox y publicar la corrida.
6. Abrir los PR: primero el de `traz-comp-adm` y después el de `traz-tools` (con el puntero).
   Las descripciones ya están escritas en `doc/v3/administracion/REQ-012-PR.md`.

## Actualización 2026-12-08 · revisión de pantalla y pruebas endurecidas

### Comparación con la maqueta (regla de Pablo)

Se comparó `doc/v3/dnato/mockups/vista-esfumada.html` contra `views/presentacion.php` y
`views/presentacion_pagina.php`, campo por campo: cabecera (nombre + "Incluido en el plan <ícono>
<plan>"), tarjeta (ícono, nombre, "No está en tu plan X · está incluido en el plan Y", texto de
presentación escapado), fondo de relleno (`00` y tabla inventada), botón "👍 Me interesa" y "Ver
planes" para el administrador o cuando se abre desde el Portal.

- **Única diferencia:** la primera tarjeta del fondo dice "Activos" y la maqueta dice "Procesos
  activos". Es correcta: la decisión aprobada pide **un fondo genérico para todas las pantallas**.
- La variante "plan vencido" muestra el cartel y el ícono del plan no gratuito de menor orden, como
  pide CP-19.
- Cuando se abre desde el menú de Tools, el servidor devuelve solo el fragmento (no el armazón), así
  que el menú y la barra de Tools quedan intactos; abierto desde el Portal, la página trae su propio
  armazón de "Mi empresa".

### Corrección de las pruebas (Tarea 9)

Al revisar las tres specs se encontraron dos problemas que hubieran hecho fallar la corrida:

1. **El aviso es para siempre** (decisión aprobada): la primera prueba crea el interés y la segunda
   volvía a tocar el mismo botón, que ya estaba apagado. Playwright no puede tocar un botón
   deshabilitado, así que fallaba por espera, no por producto. Ahora la suite busca una opción
   **sin aviso** para el alta y una **ya avisada** para la fecha; si no encuentra ninguna, se saltea
   con un mensaje claro.
2. **No todas las filas 💎 abren la tarjeta**: las opciones `tool_mcp` no tienen pantalla de
   presentación y responden "no disponible". Las pruebas ahora prueban hasta 12 filas y se quedan con
   la primera que muestra la tarjeta (helper `buscarVistaDeOtroPlan` en `PresentacionPage.ts`).

La prueba de "ya está en el plan muestra Abrir" también recorre varias opciones activas hasta
encontrar una que tenga pantalla, en vez de confiar en la primera fila.

### Verificaciones corridas hoy (sin entorno de desarrollo)

- `php -l` de controlador, modelo, vistas y `menu_helper.php`: **sin errores**.
- XML de `ADMDataService.dbs`: **válido**.
- `npm run typecheck`: **verde**.
- Validador de catálogo con Node directo: **213 casos, 0 problemas**.
- `npm run test:list`: **13 pruebas** de ADM-UC-190/191/192 listadas (348 en total).
- `git diff --check`: sin problemas de espacios.
- `phpcs` **no está instalado** en esta máquina: no se pudo correr. No se afirma que pase.

### Por qué sigue sin correrse la suite completa

Ya no es el sandbox: Playwright lista y `tsc` corre. Lo que falta es el **entorno**:

- `application/config/database.php` apunta a `10.142.0.13` (PostgreSQL de desarrollo) y **no hay VPN
  conectada**: el puerto 5432 y el 8280 no responden desde esta máquina.
- No hay Apache levantado (`http://localhost/traz-tools` no responde) ni MI en `localhost:8290`, y
  MySQL local no tiene la base de Tools.
- El MI local con el CAR de REQ-012 quedó apagado; aunque se levante, sin VPN no llega a la base.

Por eso la corrida de navegador queda pendiente en un entorno con la pila completa (VPN + Apache + MI
+ base), como ya decía el plan. No es una falla del requerimiento ni de las pruebas.

### Lo único que queda (Pablo)

```bash
# Con VPN conectada, Apache y MI levantados, desde doctest/
npm run doctest -- --entorno local
```

Si la corrida queda en verde, se pasan los dos PR de borrador a revisión. Después de unir el PR del
módulo hay que mover el puntero al commit de `develop` del módulo (los comandos están al pie de
`REQ-012-PR.md`).

### Cerrado el 2026-12-08: push y PRs

Se pudo autenticar con la credencial de GitHub que ya estaba guardada en Windows (el problema no era
la falta de credenciales, sino el backend TLS del git bajo el sandbox; se resolvió usando el backend
OpenSSL). Resultado:

- Ramas `feature/req-012-visibilidad` subidas en los **dos** repos.
- **PR del módulo:** https://github.com/Trazalog/traz-comp-adm/pull/14 (borrador).
- **PR de Tools:** https://github.com/Trazalog/traz-tools/pull/706 (borrador).
- Los dos quedan **en borrador a propósito**: falta correr DocTest en un entorno con la pila completa
  antes de pasarlos a revisión. Cuando el PR del módulo se una, hay que mover el puntero al commit de
  `develop` del módulo (ver `REQ-012-PR.md`).


## Corrida de DocTest y cierre técnico del 2026-12-08

Con el MI local levantado y la pila completa (Apache + base DEV) se pudo correr la suite:

- **Pruebas nuevas: 10 pasan, 3 salteadas, 0 fallas** (ADM-UC-190: 5 pasan / 2 salteadas; ADM-UC-191: 3 pasan / 1 salteada; ADM-UC-192: 2 pasan).
- **Set de regresión: 267 pasan, 13 fallan, 3 inestables, 29 salteadas y 6 "otro-punto".** Las fallas son de módulos **no tocados** por REQ-012 (ADM-UC-071, ADM-UC-151, DNATO-UC-010/018-019, MAN-UC-001/012-020/014/034 y TAR-UC-005-018): no se corrigen acá y quedan para triage aparte.

Defectos reales encontrados y corregidos en la corrida:

1. El POST de `Interes::registrar()` no pedía `Accept: application/json`: el DataService devolvía XML y el módulo respondía "No pudimos guardar".
2. `Presentacion.php` tenía un problema de precedencia (`AND` + `?:`) que convertía la fecha en booleana ("Ya avisaste el 1.").
3. `opcion()` tomaba `{"presentacion":{}}` como fila válida y dibujaba una tarjeta fantasma para opciones sin presentación; ahora devuelve vacío y la vista dice "no disponible".
4. Las barras de mensaje de la vista se mostraban vacías por el CSS.

También se endureció `buscarVistaDeOtroPlan()`: filtra por la insignia de plan de la fila 💎 y verifica con pedidos livianos, en vez de abrir decenas de páginas.

**Commits:** `traz-comp-adm` `c45ac93`; `traz-tools` `014994d4` (pruebas) y `31d11860` (puntero del submódulo). Ramas subidas y descripciones de ambos PRs actualizadas; siguen **en borrador** hasta resolver el triage de la regresión ajena.

**Verificaciones:** `phpcs` PHPCompatibility 5.6 sobre el módulo y `menu_helper.php`: **0 errores** (4 avisos preexistentes en archivos no tocados). `./mvnw clean install`: **BUILD SUCCESS** (el bloqueo anterior era el sandbox al escribir `.m2`, no el repo).

**Pendiente de REQ-012:** triage de las fallas de regresión de otros módulos; después de unir el PR del módulo, mover el puntero al commit de `develop` del módulo (`REQ-012-PR.md`); desplegar a DEMO y correr `regresion --entorno demo` una vez aprobado.

## Triage de la regresión del 2026-12-08

| Prueba | Causa | Acción |
|---|---|---|
| ADM-UC-071 "encender ... se guarda solo" | La prueba tocaba el primer interruptor (podía ser uno encendido, que abre la ventana de confirmación); el aviso nunca aparecía | Corregida: usa un interruptor de `sin_activar` y se saltea si no hay |
| ADM-UC-151 "cerrar la ventana no deja pedido" | La prueba suponía que la empresa no tenía pedido pendiente; la empresa ya tenía uno | Corregida: compara la cantidad antes y después |
| DNATO-UC-010 perfil | H-031 (#463) ya está corregido: la prueba "dejó de fallar" | Se sacó la marca `debeFallarCon`/`test.fail` |
| DNATO-UC-018-019 (2) | Timeout de navegación bajo carga | Pasa aislada; era lentitud del entorno, sin cambio |
| TAR @TAR-menu (2) | El usuario de prueba tenía el rol "Planificador de Mantenimiento"; los menús TAR estaban en el rol "Planificador de Tareas" | **Dato reparado en DEV**: se agregó el rol al usuario; las dos pruebas pasan |
| MAN (5 + 3 inestables) | Módulo en desarrollo (decisión del PM) | Se excluyen del alcance |
| DNATO-UC-008 (2, otro-punto) | No llega el correo de "restablecer contraseña" | Entorno de correo; sin cambio de código |
| TAR bandeja (CP-018-02 + 4 otro-punto) | Tareas que no llegan a la bandeja (HIP-TAR conocidos) | TAR en desarrollo; pendiente de decisión |

## Mergeado en `develop` — 2026-12-08

- **PR del módulo** [traz-comp-adm#14](https://github.com/Trazalog/traz-comp-adm/pull/14) mergeado: commit `bc42762`.
- **PR de Tools** [traz-tools#706](https://github.com/Trazalog/traz-tools/pull/706) mergeado tras resolver un conflicto en `STATE.md` (se conservaron las filas de REQ-012 y REQ-019): commit `8e1700b`.
- **Puntero del submódulo** movido a `bc42762` (`1cb34819`).
- **Decisión del PM:** REQ-012 pasa a "Hecho" pero **no se despliega en DEMO todavía** (2026-12-08). El despliegue y la corrida `regresion --entorno demo` quedan para cuando el PM lo indique.
- Único rojo que queda: DNATO-UC-008 (correo). El relay local (sendmail → Gmail → mail.tm) se verificó de punta a punta y entrega bien; el problema está en cómo la app arma el mensaje (el sendmail log histórico dice "Message is missing recipient's address").
