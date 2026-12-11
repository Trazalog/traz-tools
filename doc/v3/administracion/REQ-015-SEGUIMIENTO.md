# REQ-015 · Seguimiento de ejecución

Bitácora de la ejecución del plan de **Formularios de la empresa**. Lo pidió Pablo: ejecutar todas
las tareas sin detenerse; las dudas, frenos y desvíos se anotan acá y se resuelven después.

- **Aprobación del plan:** Pablo, por instrucción directa, 2026-12-12 ("pasá el plan a aprobado y
  empezá a ejecutar todas las tareas"), y **Rodolfo lo ratificó** (confirmado por Pablo el
  2026-12-11). El comentario `✅ Plan aprobado` nunca se cargó en el PR, pero la aprobación está
  dada: no se vuelve a pedir.
- **Alcance prohibido (se respeta):** no se toca `application/modules/traz-comp-formularios`,
  `FRMDataService.dbs` ni el disparador `configuracion_inicial_empresa_trg`.

## Entorno real de esta máquina (2026-12-12)

| Cosa | Estado | Consecuencia |
|---|---|---|
| Base de DEMO `10.142.0.11:5432` | **Inalcanzable** | La tarea 1 se hizo contra **TEST/DEV `10.142.0.13`, base `tools_prod_t`**. Queda pendiente repetir Q0, B1 y B8 en DEMO y producción antes de desplegar. |
| Base de TEST/DEV `10.142.0.13` | Alcanzable (PostgreSQL 11.18) | Se usa para leer el esquema y para la corrida de las funciones en transacción con rollback. |
| MI/WSO2 `10.142.0.13:8280` | Responde 200 | Se puede probar el DataService desplegado, pero **no se despliega nada sin pedido**. |
| `gh` (GitHub CLI) | **No instalado**, pero sí `scripts/dev/pr.ps1` (usa el token que git ya tiene guardado) | Los PR se abren con ese script; no hace falta `gh`. |
| `phpcs` / PHPCompatibility | **No instalado** en el checkout | Se usa `php -l` y revisión manual; queda anotado como test-gap. |
| JDK | 17 (el build de APIs usa el wrapper Maven) | `./mvnw` por Git Bash; el build dio **verde**. |
| MI local | Instalado en `~/.wso2-mi`, se levantó con `JAVA_HOME=C:\jdk17` (junction sin espacios) | Se desplegó el CAR local para probar; la app apuntó a `localhost:8290` **solo durante las pruebas** y después se revirtió a TEST `10.142.0.13:8280`. |

## T1 · Retrato de `frm.*` y de los datos

- **Fuente:** `tools_prod_t` en TEST/DEV (`10.142.0.13`), no DEMO.
- **Entregables:**
  - `doc/v3/administracion/sql/frm-schema-test-2026-12-12.sql` (retrato generado por catálogo,
    porque no hay `pg_dump` en esta máquina).
  - `doc/v3/administracion/sql/req015-salida-test-2026-12-12.json` (Q1 a Q6 y B1 a B10).
  - `doc/v3/administracion/REQ-015-RELEVAMIENTO-DATOS.md` (informe).
- **Confirmaciones:**
  - `frm.items.multiple` **existe** (`boolean`, default `false`), igual que en
    `frm.instancias_formularios`.
  - `frm.formularios.nombre` es `varchar(45)`; `descripcion` `varchar(300)`; `eliminado` es
    `smallint` con default `0` (no booleano).
  - `frm.items.eliminado` y `frm.instancias_formularios.eliminado` sí son `boolean`.
  - El `info_id` de las respuestas se asigna por el disparador de sentencia
    `tg_increment_info_id` → `frm.increment_info_id_batch()` y una secuencia. El ABM **no inserta
    respuestas**, así que no lo toca.
  - `frm.items` no tiene largo declarado en `name`, `label`, `tipo_dato` ni `valo_id`.
- **Puntos de uso reales:** las pantallas de Tools leen **tres** claves, no cuatro:
  `formulario_entrega_materiales` (Almacenes), `formulario_salida_herramientas` (Pañol: salida **y
  recepción**) y `formulario_checklist_herramientas` (Pañol). `formulario_recepcion_herramientas`
  **no la lee nadie**. Decisión: se siembran **tres** filas y "Salida y recepción de pañol" queda
  como una sola pantalla, como preveía el plan.
- **Datos (TEST/DEV):**
  - **No hay formularios con `empr_id` nulo** (B1 = 0). En TEST/DEV no hay que asignar ninguno a una
    empresa. **Falta la misma verificación en DEMO y producción.**
  - Formularios por empresa: 1 → 27; 777 → 13 (1 eliminado); 3 → 4; 888 → 1; 999 → 1.
  - Nombres internos repetidos: solo un caso con `name` vacío (form 54, ítems 105 y 144), que son
    campos de diseño; no choca con la regla de "nombre interno único" si se ignoran los vacíos.
  - Nombres de formulario repetidos dentro del mismo ámbito: empresa 1 tiene "Formulario Registro
    Usuario" (71 y 72); empresa 777 tiene "Recepción Neumático" (4 y 35) y "Vulcanizado en
    autoclave" (3 y 38). **No se corrigen**: la regla nueva aplica al guardar; los datos viejos
    quedan como están y la pantalla los muestra con su nombre repetido.
  - Configuraciones de formularios: solo la empresa 1, con las tres claves reales y los formularios
    76 (entrega), 77 (salida) y 78 (checklist). No hay referencias rotas.
  - 46 formularios en total, 15 tipos de campo en uso y 31 valores distintos de `columna` (los
    formularios viejos usan clases de Bootstrap 3 con `col-sm12` y variantes).

## Cierre técnico posterior a la aprobación (2026-12-12)

Después de la aprobación de Pablo se corrigieron dos bloqueos que aparecieron al revisar los PR y
se completaron las verificaciones que faltaban. El detalle y las salidas reales están en
[`REQ-015-CIERRE-TECNICO-2026-12-12.md`](REQ-015-CIERRE-TECNICO-2026-12-12.md).

- **DataServices:** 9 recursos nuevos repetían un parámetro (`:empr_id` o `:usuario`). El EI 6.5 de
  DEMO/producción los rechaza; el MI local no. Se corrigieron con una tabla derivada `param` y el
  control `dbs-validate` quedó en verde.
- **CI de DocTest:** el submódulo `traz-comp-adm` es privado y no está en el checkout de Actions;
  varias pruebas leían sus archivos al cargarse y rompían `test:list`. Se agregó un auxiliar que
  saltea esas pruebas con el motivo cuando el módulo no está. `test:list` lista **579 pruebas** con
  y sin el submódulo.
- **PHP 5.6:** PHPCompatibility **0 errores** en los 26 archivos PHP del módulo.
- **Regresión:** `ALM-UC-010` **5/5 en verde**; PAN no tiene specs automatizados (test-gap).
- **DocTest REQ-015:** **4/4 en verde** con el CAR corregido y la pila local.
- **DEMO y producción:** no se corrieron (pedido de Pablo). Sigue pendiente la verificación §8.5
  antes de desplegar.
- **PRs:** unidos a `develop` (módulo #18, merge `2ae4100`, primero; Tools #716, merge `066dfaa`,
  después) y el puntero del submódulo quedó en el `develop` del módulo (commit `20b6d2a`).
- **Cierre y pasaje:** lo que falta es **desplegar en DEMO y probar**. El runbook con el orden de
  despliegue, los chequeos de solo lectura y la lista de pruebas posteriores está en
  [`doc/despliegue/req-015-formularios-demo.md`](../../despliegue/req-015-formularios-demo.md).
  Pablo lo prueba en DEMO una vez hecho el pasaje.

## Frenos y dudas anotadas (para resolver después)

| # | Tema | Estado / decisión provisoria |
|---|---|---|
| F-01 | DEMO y producción inalcanzables | T1 se hizo contra TEST/DEV. Repetir en DEMO/producción antes de desplegar. |
| F-02 | `gh` no instalado | No se pueden abrir PR desde el agente. Se dejan ramas y textos de PR. |
| F-03 | `phpcs` no instalado | Resuelto en el cierre técnico: PHPCS 3.7.2 + PHPCompatibility 9.3.5 en carpeta temporal, 0 errores en 26 archivos. |
| F-04 | Cuatro claves de la maqueta vs. tres reales | Se adoptan tres filas (salida y recepción comparten pantalla), como autorizaba el plan. |
| F-05 | Formularios viejos con nombres repetidos | No se corrigen datos viejos; la unicidad se valida al guardar. |
| F-06 | Anchos viejos (`col-sm12 col-md-6`, etc.) | El ABM guarda el mapeo nuevo (Completo/Mitad/Un tercio) y conserva el valor viejo al mostrar; al editar, se normaliza. |
| F-07 | Formulario del autorregistro | Se reusa `FORMULARIO_REGISTRO_ID` (72) que ya existe en el módulo, en vez de crear otra constante. |
| F-08 | Tipos avanzados | Solo Consola/superusuario, validado en la función de base y en el módulo. |
| F-09 | Correo al inactivar un global | La baja no se deshace si el correo falla; se registra en el log. |
| F-10 | DocTest E2E | Corrido con pila local (Apache + MI + base): REQ-015 **4/4** y ALM-UC-010 **5/5**. El `globalSetup` de la suite se salteó porque el ingreso por DNATO/BPM se cuelga. |
| F-11 | Guardar "Dónde se usan" no es atómico entre puntos | El controlador guarda un punto por llamada; si una falla, las anteriores ya quedaron. Se informa el error y se puede reintentar. Para una transacción única haría falta un recurso nuevo que reciba el mapa completo. |

## Avance por tarea

| Tarea | Estado | Nota |
|---|---|---|
| T1 | Hecha (TEST/DEV) | Falta DEMO/producción antes de desplegar. |
| T2 | Hecha | Script aditivo + funciones `seg.*` + vuelta atrás. Corrida real en transacción con rollback: **22/22**; reaplicado dos veces (idempotente). Se aplicó además en `tools_prod_t` (TEST/DEV) para poder probar las pantallas. |
| T3-T5 | Hechas | 16 recursos nuevos en `ADMDataService.dbs`; build `./mvnw clean install` en verde; contrato **16/16** con datos reales. |
| T6 | Hecha | Modelo `Formularios` + librería `Formulario_vista`; `php -l` en verde. |
| T7-T11 | Hechas | Pantallas del Portal y menús; pruebas E2E del flujo. |
| T12 | Hecha | Consola, puntos de uso, ficha de empresa y correo de baja; autorregistro en solo lectura. |
| T13 | Hecha | Rechazos en base y controlador; 404 de otra empresa probado. |
| T14 | Hecha | Spec `ADM-UC-250-255.formularios.spec.ts`: **4/4 en verde** con el DataService corregido. Regresión `ALM-UC-010`: **5/5**. PAN no tiene specs automatizados (test-gap). |
| T15 | Hecha y mergeada | PRs [#18](https://github.com/Trazalog/traz-comp-adm/pull/18) y [#716](https://github.com/Trazalog/traz-tools/pull/716) unidos a `develop`; el puntero del submódulo quedó en el `develop` del módulo. |

## PRs y estado final

- **Módulo:** https://github.com/Trazalog/traz-comp-adm/pull/18 (borrador, base `develop`).
- **Tools:** https://github.com/Trazalog/traz-tools/pull/716 (borrador, base `develop`).
- **Mergeado.** El #18 se unió primero (`2ae4100`) y el #716 después (`066dfaa`). El plan está
  aprobado por Pablo y ratificado por Rodolfo; el comentario `✅ Plan aprobado` no se cargó en
  GitHub, pero la aprobación está dada.
- **Puntero del submódulo:** movido en el commit `20b6d2a`, ya mergeado en `develop`: apunta al
  `develop` del módulo.
- **Base:** el script `REQ-015-formularios.sql` quedó aplicado en `tools_prod_t` (TEST/DEV). No se
  aplicó en DEMO ni producción.
- **HOST:** durante las pruebas locales la app apuntó a `http://localhost:8290`; al terminar se
  revirtió a `http://10.142.0.13:8280` (el archivo no quedó modificado).
