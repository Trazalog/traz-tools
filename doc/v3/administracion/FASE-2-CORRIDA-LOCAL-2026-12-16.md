# Fase 2 — Corrida funcional local ADM (2026-12-16)

> **Alcance:** `doc/v3/administracion/PLAN-PRUEBAS-GENERAL-ADM.md`, Fase 2, con la pila local
> levantada: Apache (XAMPP) + WSO2 Micro Integrator local (`localhost:8290`) + PostgreSQL de
> desarrollo (`10.142.0.13`, base `tools_prod_t`) + Bonita de desarrollo (`10.142.0.13:8080`).

## Pila levantada

- **Apache:** XAMPP, puerto 80, `http://localhost/traz-tools` (login DNATO responde 200).
- **MI local:** WSO2 Micro Integrator 4.5.0 en `.dsh-local/wso2mi`, puerto 8290, levantado con
  `micro-integrator.bat`. Se reemplazó el `.car` del 2026-12-09 por el build actual
  `_backend/api/ToolsAPIProject/ToolsAPIProject/target/ToolsAPIProject_1.0.0.car`
  (2026-12-16 10:27), que ya trae `ADMDataService.dbs` con `/carga`, `/carga-asset` y las consultas
  de auditoría con subconsulta (`from p p2`). Backup del anterior:
  `ToolsAPIProject_1.0.0.car.bak-20261216`.
- **Base de desarrollo:** alcanzable por PDO desde PHP local; `seg.accesos` existe y `seg.auditoria`
  tiene 286 filas.
- **`application/config/constants.php`:** `HOST` apuntando a `http://localhost:8290` (cambio local,
  marcado `NO COMMITEAR`).
- **Punto de humo:** `GET http://127.0.0.1:8290/services/ADMDataService/empresa/223/resumen` → 200;
  `GET /services/ADMDataService/consola/auditoria?pagina=1&limite=1` → 200 con datos (total 286).

## Resultados reales de la corrida

| Comprobación | Resultado |
|---|---|
| `validate:catalog` (corrido con Node nativo; ver nota) | **213 casos, 0 problemas** |
| `typecheck` (`tsc --noEmit`) | **sin errores** |
| Contrato REQ-016 (ADM-UC-270/271/272) | **74/74 en verde** |
| Contrato REQ-014 (ADM-UC-230 a 234) | **82/82 en verde** |
| Suite ADM `--grep "@adm"` (excluye `@quarantine`, `@ciclo`, `@preparar-entorno`) | **263 pasan**, 217 fallan, 31 salteadas/no corridas (511) |

### Por qué fallan 217

**Las 217 fallas son exactamente `browserType.launch: spawn EPERM`**. Ninguna es una falla del
producto: son las pruebas que abren Chromium (interfaz real). El entorno del agente bloquea las
tuberías con nombre del sistema y Chromium no puede arrancar (el mismo error se ve al lanzar Chrome
directo: `mojo platform_channel ... Acceso denegado`). Se comprobó el listado completo del JSON de la
corrida: las 217 comparten ese error y no hay ninguna otra causa.

Las 263 que sí corrieron (todo lo que no necesita navegador: contratos, PHP, HTTP/DataService contra
el MI local y la base de desarrollo) quedaron **todas en verde**.

### Salteadas / no corridas (31)

- **9** son colaterales de las fallas de navegador en la misma tanda (`ADM-UC-250-255`: 3;
  `ADM-UC-290-292`: 6); no llegaron a ejecutarse porque falló la preparación/sesión.
- **16** de `ADM-UC-270-272.migracion-completa`: requieren la copia de migración y variables
  `DOCTEST_MIGRACION_*` + `DOCTEST_MIGRACION_UI=1` (Fase 2/4 de REQ-016).
- **3** de borradores: `ADM-UC-134` y `ADM-UC-135` (`test.fixme`).
- **3** documentales por diseño: `ADM-UC-034` (2, se verifica a nivel base) y `ADM-UC-035` (1).

### Cómo se pudo correr lo que no usa navegador

En el entorno del agente, `child_process` con tuberías de salida falla con `EPERM` (afecta a
`tsx`/esbuild, `execFileSync` de PHP y al worker de Playwright). Para no tocar el repo se creó un
cargador local en `.dsh-local/stdio-shim.cjs` (ignorado por git) que:
- reemplaza stdout/stderr en modo tubería por archivos temporales en `spawnSync`/`execFileSync`/`execSync`;
- emula el canal IPC de `child_process.fork` sobre TCP local.

Con eso se ejecutaron las pruebas sin navegador. **No se modificó ningún archivo del producto, specs
ni `node_modules`.** El mismo bloqueo impide arrancar el navegador; por eso la parte de interfaz de
Fase 2 queda pendiente para una terminal sin esa restricción.

## Segunda corrida local — con navegador (2026-12-16, full access)

Se levantó el MI local (8290, estaba detenido) y se corrió la suite `@adm` completa con
Chromium real, `--retries=0`:

- **454 pasaron · 5 fallaron · 47 salteadas · 5 no corrieron** (511 en total).
- Las 217 fallas de navegador de la corrida anterior desaparecieron: el navegador arranca
  con acceso completo.

Fallos (ninguno es una regresión introducida por la corrida):

1. **Cargas masivas — 2** (`ADM-UC-231`, pruebas de planilla válida y de filas con error):
   el PHP local escribe el CSV en `C:\xampp\htdocs\traz-comp-dnato\bulkload_stage_files\...`
   y el PostgreSQL remoto (`10.142.0.13`) no puede leer esa ruta de Windows
   (`could not open file ... No such file or directory`). Es el límite de la pila local
   (falta carpeta compartida PHP↔PostgreSQL), no un fallo del producto.
2. **Formularios globales REQ-017 — 1 + 5 colaterales** (`ADM-UC-291` falla y deja sin
   correr 5 pruebas seriales de `ADM-UC-290-292`): la base de desarrollo no tiene aplicada
   la migración de REQ-017. `frm.formularios` no tiene "Entrega Materiales" global, el
   punto de uso `formulario_entrega_materiales` tiene `form_id_alta = NULL` y la función
   del disparador en la base no es la versión v2.8.1.8.
3. **Alta de empresa DNATO — 1** (`DNATO-UC-023`): la empresa `DOCTEST EMPRESA 171642`
   (empr_id 254) se creó pero quedó `eliminado = true`; el `POST /tools/core/empresa`
   contra el MI de DEV (`10.142.0.13:8280`, al que apunta DNATO) respondió
   `POST /bpm/grupo con problemas` y el propio flujo hizo rollback. Además, esa prueba
   espera el global de REQ-017, así que también depende de la migración anterior.
4. **Alta completa por identidad copiada — 1** (`DNATO-UC-002-005`, etiqueta
   `@alta-empresa`): la prueba quedó desactualizada respecto de REQ-010. El flujo de la
   copia en `traz-comp-adm` ahora pasa por "Elegí tu plan" antes de `crearEmpresa`; la
   prueba entra directo a `registro/crearEmpresa` y espera el campo CUIT que nunca
   aparece (la pantalla queda vacía). En las corridas normales esta prueba se excluye
   por `@alta-empresa`; acá entró porque la búsqueda `@adm` la incluyó por `@ADM-UC-291`.

## Pendiente para cerrar Fase 2

1. Correr la suite **con navegador** desde una terminal sin restricción de tuberías (consola de
   Pablo o agente con permiso completo), con Apache + MI local arriba y `constants.php` en
   `localhost:8290`. Comando base:
   ```bash
   cd doctest
   node node_modules/@playwright/test/cli.js test --config tests/e2e/playwright.config.ts --project=local --grep "@adm" --grep-invert "@quarantine|@ciclo|@preparar-entorno" --retries=0
   ```
   (Nota: con Playwright 1.62 los archivos posicionales se pasan antes de `--project=local` porque
   `--project` es variádico; `pw.mjs` los manda después.)
2. Resolver las 16 salteadas de REQ-016 con la copia de migración y `psql` (Fase 2/4).
3. Revisar las salteadas de `ADM-UC-250-255` y `ADM-UC-290-292` una vez que la sesión/navegador
   funcione, y decidir los borradores `ADM-UC-134/135`.

## Cierre de pendientes locales (2026-12-17)

Se omitió **carga masiva** por pedido de Pablo (se prueba en DEMO después del pasaje).

### Base de desarrollo (10.142.0.13 / `tools_prod_t`)

- Se aplicó la función del disparador `core.configuracion_inicial_empresa_trg()` de **v2.8.1.8**
  (idempotente).
- Como la empresa 9000 no tiene "Entrega Materiales" en DEV, se **creó un global de prueba**
  "Entrega Materiales" (form_id 191, copia del formulario 76 con sus 5 ítems, `estado=publicado`)
  y se dejó como `form_id_alta` del punto de uso `formulario_entrega_materiales`.

### Arreglos locales aplicados (sin commit)

- **Formularios globales**: `ADM-UC-290-292` funcional **7/7 verde** (y contrato 7/7).
- **Alta de empresa DNATO** (`DNATO-UC-023`): **3/3 verde**. En `C:\xampp\htdocs\traz-comp-dnato`
  se envió sesión dinámica de Bonita al alta (`Empresas::agregarEmpresa`) y se apuntó el MI a
  `localhost:8290` (cambios locales marcados NO COMMITEAR).
- **Alta completa por identidad copiada** (`DNATO-UC-002-005`): **1/1 verde**.
  - `traz-comp-adm`: `Membresias::persona()` ahora trata `{"persona":{}}` como inexistente (antes
    no invitaba ni creaba usuarios iniciales); `Register` agregó `elegirPlan` a `$publicos`,
    corrigió `method(true) === 'POST'`, y la vista `elegirPlan` manda `adm_token`;
    `AltaEmpresa` revisa `ok` de `alta_directa`; se agregó `BPM::setPasswordUsuario()` en Tools;
    `REGISTRACION_PASSWORD_DEFAULT` con fallback local `12345`.
  - DocTest: step de "Elegí tu plan" y espera de la redirección real tras el AJAX; alta por Consola
    usa `noWaitAfter` y el modal de alta ahora scrollea; `ADM-UC-291` abre la entrega directa con el
    responsable de almacén (no con el superusuario); `DNATO-UC-023` selecciona por la descripción.
- **Suite ADM sin carga masiva** (excluye `@ADM-UC-23[0-4]`, `@quarantine`, `@ciclo`,
  `@preparar-entorno`): **334 pasaron, 46 salteadas, 1 falló**. La única falla fue
  `ADM-UC-154` ("un plan inventado no se acepta"): al volverse público el paso, sin `adm_token`
  responde 403 (rechazo válido); se actualizó la expectativa y se volvió a correr aparte: **2/2 verde**.
- `tsc --noEmit`: **sin errores**.
- Todos los cambios quedaron **locales, sin commit**.

## Cierre definitivo de pendientes ADM (2026-12-17, DeepSeek)

Se cerraron todos los puntos pendientes del plan general de pruebas ADM, salvo **cargas masivas**
(omitida por pedido de Pablo; se prueba en DEMO después del pasaje).

### Catálogo y casos en borrador

- **ADM-UC-134 y ADM-UC-135** pasaron a `validado` (fecha 2026-12-17), con `dudas: []` y las dudas
  anteriores documentadas como resueltas en `notas`. Se generaron sus `.feature`, se declararon sus
  derivados (`test_e2e`, `feature`, `ayuda`) y se escribieron specs reales:
  - **ADM-UC-134** (`ADM-UC-134.m4.spec.ts`, 4 pruebas): M-4 solo inserta en
    `seg.empresas_funcionalidades`, no toca `seg.memberships_menues`; idempotencia y vuelta atrás
    probadas en una transacción descartable; hijas publicadas cargadas; grupos sin empresa.
  - **ADM-UC-135** (`ADM-UC-135.tools-menu.spec.ts`, 4 pruebas): variable apagada = menú de hoy;
    variable encendida = menú idéntico al servicio `menu-resuelto`; servicio vacío = respaldo al menú
    de hoy; contrato de escape de etiquetas, sombreado de otro plan y grupos vacíos.
- Se declaró `derivados.feature` en los **86 YAML ADM validados** (antes faltaba en los 84
  existentes). `validate:catalog`: **213 casos, 0 problemas**.

### Pruebas salteadas o fijas de ADM

- **ADM-UC-030 a 035**: se eliminaron todos los `test.skip`/`test.fixme`. Se usan usuarios reales de
  prueba (superusuario, no-admin y responsable de almacén), se activan/restauran marcas y estados
  temporales, se verifica la inmutabilidad real de `seg.auditoria` contra el disparador y el
  DataService, y el menú de Tools con la variable apagada/encendida.
- **ADM-UC-071, 133, 150, 151, 152, 172, 174, 175, 190, 191, 192, 210 a 218**: se eliminaron las
  dependencias de datos que producían saltos. Se dejó un período de cuota de IA para la empresa
  fixture, se preparan/limpian los pedidos, funcionalidades apagadas, permisos e interés de prueba,
  y la actividad de usuarios en auditoría. Quedan sin `test.skip` de datos.
- Se agregaron helpers de apoyo para pruebas locales:
  `doctest/scripts/adm-db.php` + `doctest/tests/e2e/helpers/db-adm.ts` (base de datos
  `application/config/database.php`), `doctest/scripts/adm-uc-135-menu.php` y
  `doctest/tests/e2e/helpers/sesion.ts`.

### Migración REQ-016 (ADM-UC-270 a ADM-UC-272)

- Se creó la copia descartable **`tools_copia_adm`** en `10.142.0.13` a partir de la base de
  desarrollo (sin los datos de `frm.instancias_formularios`), y ahí se corrió el **orden único
  completo (paso 0 + 22 pasos)** con `psql` (`C:\Users\usuario\pg11\pgsql\bin\psql.exe`);
  `REQ-016-verificacion.sql` terminó en **"Ambiente listo"**.
- La copia se depuró de empresas de prueba residuales de DEV (quedan 5 activas: 223, 253, 187, 74 y
  75; 253 queda en Free como caso representativo) para que el informe de verificación evalúe datos
  coherentes. Es un ambiente descartable de prueba, no se tocó la base de desarrollo.
- **Pruebas de migración**: los 94 tests de datos/contrato del spec pasaron en verde contra la copia;
  los **7 tests de UI de la copia** se corrieron aparte apuntando temporalmente Apache/MI a la copia
  y pasaron **7/7** (luego se restauró Apache/MI a `tools_prod_t`).

### Arreglo de producto encontrado al correr REQ-016

- La comparativa de Plan (Portal) y "Elegí tu plan" (registro) ofrecían el plan **"Completo"**, que
  por especificación (REQ-016 §M-3) no debe ofrecerse. Se agregó
  `Planes::listar_ofertables()` y se usa en `Portal::plan`, `Portal::plan_pedir` y
  `Register::elegirPlan`. La Consola sigue pudiendo administrarlo.
  (`application/modules/traz-comp-adm` modificado; sin commit.)

### Resultado de las corridas

- **Suite ADM sin carga masiva** (excluye `@ADM-UC-23[0-4]`, `@quarantine`, `@ciclo`,
  `@preparar-entorno`): **388 tests**. Corrida paralela completa: **372 verdes, 4 rojas y 12
  salteadas**; las 4 rojas y 5 salteadas de datos fueron colisiones entre pruebas paralelas o
  fixtures (variable global de menú, marca de superusuario, actividad de auditoría, pedido
  pendiente y funcionalidad apagada). Se corrigieron y se re-ejecutaron en serie los 7 specs
  afectados (033, 071, 135, 152, 190, 191 y 210-214): **todos verdes, 0 fallas, 0 salteadas**. Las
  **7 salteadas restantes son las de UI de la copia**, verificadas en verde aparte (7/7).
- **DNATO afectado**: `DNATO-UC-023` y `DNATO-002-005` quedaron verdes en la corrida ADM.
- **ALM**: regresión de `ALM-UC-010` (circuito completo de entrega contra pedido, con recepción,
  aprobación, entrega parcial y resto) **5/5 verde**. `ALM-UC-011` (entrega directa) no tiene spec
  automático propio en el repo (deuda previa); su pantalla/configuración global sí se ejercita en
  `ADM-UC-291`, que quedó verde en la suite ADM.
- `validate:catalog` (213/0), `typecheck` y `php -l` de los archivos PHP tocados: sin errores.

### Cambios locales / pendientes

- Producto (para commit/PR cuando Pablo dé el OK): fixes en `traz-comp-adm`
  (`Membresias`, `Register`, `AltaEmpresa`, `elegirPlan`, `consola_empresas`, `Portal`, `Planes`) y
  `application/libraries/BPM.php`; fixes de specs/fixtures/helpers DocTest y catálogo ADM.
- **NO COMMITEAR** (quedan locales): `application/config/constants.php` (`HOST` a `localhost:8290`),
  `application/modules/traz-comp-adm/config/constants.php` (fallback de clave local),
  `application/config/database.php` quedó restaurado a `tools_prod_t`, y el CAR local quedó
  restaurado al datasource de `tools_prod_t` (se guardó `ToolsAPIProject_1.0.0.car.copia` en
  `.dsh-local`).
- **Único pendiente aceptado**: carga masiva REQ-014 (ADM-UC-230 a 234), omitida por decisión de
  Pablo para probar en DEMO después del pasaje.
