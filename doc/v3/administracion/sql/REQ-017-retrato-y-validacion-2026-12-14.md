# REQ-017 · Retrato del disparador y validación de scripts (2026-12-14)

Continuación del plan [`REQ-017-administracion-formularios-globales.plan.md`](../../../../requerimientos/REQ-017-administracion-formularios-globales.plan.md).
Se ejecutaron las **Tareas 1 y 2** (solo escritura de los scripts en el repo) y se hizo la validación de
sintaxis contra TEST/DEV. **No se desplegó nada** y **no se tocó la base** (todo en transacción con rollback).

## Entorno

- Base **TEST/DEV** `10.142.0.13:5432`, base `tools_prod_t` (PostgreSQL 11.18). Alcanzable.
- Base **DEMO** `10.142.0.11:5432`. **Inalcanzable** desde esta máquina (freno F-01 ya conocido).

## 🔴 Hallazgo del retrato (Tarea 0) — frena antes de desplegar

Comparado `pg_get_functiondef('core.configuracion_inicial_empresa_trg'::regproc)` en TEST/DEV contra
`_backend/database/scripts/versiones/v2.8.1.7/configuracion_inicial_empresa_trg_func.sql` (la referencia
vigente del repo):

1. **El disparador desplegado en TEST/DEV NO tiene el bloque que clona "Entrega Materiales" de la 9000.**
   Tiene los bloques de v2.8.1.7 (menú MAN, pantallas de Tareas, `PROCESO-STANDAR`), pero el bloque del
   clonado `frm.formularios` no está. El `declare` solo declara `v_mensaje` y `v_superadmin` (no
   `v_tmpl_form_id` ni `v_new_form_id`). Esto coincide con la advertencia de
   `v2.8.1.5/configuracion_inicial_empresa_trg_func.sql` ("le falta el bloque que clona … que producción
   tiene desde v2.8.1.3").
2. **En TEST/DEV no existe el formulario "Entrega Materiales" de la empresa 9000** (0 filas con
   `empr_id = 9000 AND nombre = 'Entrega Materiales'`). Solo existen dos con ese nombre: `form_id 14`
   (empresa 777) y `form_id 76` (empresa 1). Por eso el pase mínimo de la Tarea 1 no se puede ejercitar
   contra TEST/DEV: no hay qué pasar a global.

**Consecuencia (regla de freno de la Tarea 0):** antes de desplegar el disparador nuevo y el pase mínimo,
**Pablo (DEMO) y Rodolfo (producción)** tienen que confirmar, en solo lectura, que lo desplegado en esos
ambientes es `v2.8.1.7` (con el bloque del clonado). TEST/DEV **no sirve** como referencia para esta tarea
porque ahí el disparador difiere de v2.8.1.7 y no hay "Entrega Materiales" en la 9000.

## Precondiciones de REQ-015 verificadas en TEST/DEV

- `frm.formularios.estado` existe (`varchar(20) NOT NULL DEFAULT 'publicado'`, CHECK
  `formularios_estado_chk`). ✓
- `frm.formularios.copiado_de` existe. ✓
- `seg.formularios_puntos_uso` existe con las 3 claves (`formulario_entrega_materiales`,
  `formulario_salida_herramientas`, `formulario_checklist_herramientas`), las tres con `form_id_alta`
  nulo. ✓
- `core.tablas` con columnas `tabla`, `valor`, `valor2`, `valor3`, `descripcion`, `fec_alta`, `usuario`,
  `eliminado`, `empr_id` y el trigger `set_tabla_id_bui` (`core.set_tabla_id_trg()`). ✓

## Scripts entregados (Tarea 1 y Tarea 2)

En `_backend/database/scripts/versiones/v2.8.1.8/`:

| Archivo | Qué hace |
|---|---|
| `configuracion_inicial_empresa_trg_func.sql` | `CREATE OR REPLACE` de la función, idéntica a v2.8.1.7 salvo el bloque del clonado, que ahora apunta la configuración de cada punto de uso a su "Global al alta" (insert-select sobre `seg.formularios_puntos_uso` join `frm.formularios`, sin crear formularios/ítems/listas) |
| `formularios_globales_pase_minimo.sql` | Pase mínimo de "Entrega Materiales" de la 9000 a global + `form_id_alta` de `formulario_entrega_materiales`. Idempotente |
| `formularios_globales_pase_minimo.rollback.sql` | Devuelve la fila a la 9000 y vacía `form_id_alta` |

## Validación (salida real, en transacción con rollback)

| Verificación | Resultado |
|---|---|
| `CREATE OR REPLACE FUNCTION` del disparador nuevo | **compila sin error** (se revirtió) |
| Consulta del bloque nuevo (resolución de nombres contra el schema real) | **válida**, 0 filas (ningún `form_id_alta` cargado) |
| `DO` del pase mínimo | informa `REQ-017: no se encontró el formulario "Entrega Materiales" de la empresa 9000` (esperado en TEST/DEV) |
| `DO` de la vuelta atrás | **sin error** (no hay `form_id_alta` → no-op) |
| La función desplegada quedó intacta | 1 definición, **sin** el bloque "clona el formulario" (no se modificó nada) |

## Qué falta (puertas y despliegue)

Por decisión de Pablo (2026-12-15): la Tarea 0 en DEMO/producción, la prueba funcional en copia de DEMO y
el despliegue quedan para el pasaje / después del pasaje. El plan y el análisis de impacto ya están
aprobados por Rodolfo (2026-12-15).

1. **Tarea 0 en DEMO y producción** (Pablo y Rodolfo): confirmar que lo desplegado es `v2.8.1.7` — **en el pasaje**.
2. **Aprobación del análisis de impacto** (sección "Análisis de impacto en Tools" del requerimiento) y
   **`✅ Plan aprobado`** de Rodolfo — **aprobados** (2026-12-15).
3. **Prueba funcional** en una **copia de DEMO** (alta de una empresa → apunta al global y no crea
   formularios; vuelta atrás; el pase mínimo corre una vez y es idempotente) — **en el pasaje**. No se
   puede hacer contra TEST/DEV por el hallazgo de arriba.
4. **Despliegue** en el orden de la sección "Dependencias" del plan: script de base de REQ-015 → (vii)+(viii)
   juntos en una transacción → (vi) — **después del pasaje**.
5. **Regresión pendiente en la copia de DEMO**: la regresión que pedía el plan (ALM-UC-010 entregar contra
   pedido, ALM-UC-011 entrega directa y PAN de `regresion`) **no se corrió en la pasada final**; hay que
   incluirla en la copia de DEMO junto con las funcionales de ADM-UC-291/292 y DNATO de alta.

---

## Tareas 3, 4 y 5 (2026-12-15) — construcción y validación estática

El plan quedó **aprobado** por instrucción directa de Pablo el 2026-12-15 y se ejecutaron las tareas
3, 4 y 5. **No se desplegó nada** (ni base ni DataService): la consulta nueva solo está en el repo y
en el `.car` compilado; el disparador y los scripts de la 9000 siguen sin aplicarse.

### Tarea 3 — `FRMDataService.getFormularios`

- Consulta modificada en `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/FRMDataService.dbs`:
  propios **o** globales, `eliminado != 1`, `coalesce(estado, 'publicado') = 'publicado'`, nombre con
  `' (global)'` para los sin empresa, orden propios primero y por nombre dentro de cada grupo.
- `./mvnw clean install`: **BUILD SUCCESS** (14 s; se repuso el wrapper `mvnw`/`mvnw.cmd` solo en el
  checkout porque está en `.gitignore`). El `.car` generado contiene `FRMDataService-1.0.0.dbs` con
  `"(global)"` y el filtro de estado. Se repiten los dos avisos preexistentes del empaquetador
  (`querysServicios.sql` no es XML y falta `identity/dnato-public-key.pem`); no frenan el build.
- **Validación real contra TEST/DEV (`tools_prod_t`, 10.142.0.13)** dentro de una transacción con
  rollback, ejecutando el SQL extraído del `.dbs` con PDO:
  - empresa con P-9 publicado, P-10 borrador y P-DEL eliminado → devuelve **P-9**, luego **G-1 (global)**
    y **G-2 (global)**; las claves son exactamente `form_id`, `nombre`, `descripcion` y la descripción
    viaja;
  - otra empresa con P-1 publicado → P-1 primero y después G-1/G-2; no ve P-9;
  - empresa sin propios → solo G-1/G-2 publicados;
  - G-3 borrador, G-4 inactivo y P-DEL eliminado no aparecen;
  - rollback OK, **0 filas residuales** con el sello de prueba.
- No se tocó `esb/dataservices/FRMDataService.xml`.

### Tarea 4 — DocTest

- Spec nuevo `doctest/tests/e2e/specs/adm/ADM-UC-290-292.formularios-globales.spec.ts` con:
  - 7 pruebas de contrato estático (DataService, disparador y scripts del pase/rollback);
  - preparación de fixtures P-9/P-10/P-1/G-1..G-4 con `DOC-REQ017-` + sello;
  - combos en tareas estándar, subtareas y etapas; empresa sin propios;
  - alta de Nueva SA/Otra SA/Tercera SA, "Dónde se usan" del Portal, entrega directa y Global al alta
    en pañol; global al alta no publicado; administrador que ve el global sin editarlo;
  - pase mínimo verificado en Consola (global publicado + punto de uso).
- Page objects nuevos: `FormulariosAdmPage`, `ConsolaEmpresasPage`, `EtapaAbmPage`,
  `EntregaDirectaPage`; ampliado `TareasEstandarPage`; `auth-super.ts` suma
  `sesionSuperusuarioEnEmpresa`. Helper `fixtures/empresa-globales.ts` compartido con DNATO.
- Ampliados `DNATO-UC-002-005.alta-de-empresa.spec.ts` (autorregistro) y
  `DNATO-023.alta-empresa.spec.ts` (alta desde administración) con la comprobación de ADM-UC-291.
- `ADM-UC-290/291/292.yaml`: `derivados.test_e2e` apunta al spec nuevo y `referencias_codigo`
  actualizada (v2.8.1.8 y scripts del pase).
- Verificación ejecutable en esta máquina:
  - `npm run typecheck`: **OK**;
  - `npm run validate:catalog`: **213 casos, 0 problemas**;
  - `node scripts/pw.mjs --list`: **594 tests en 106 archivos**, los nuevos incluidos;
  - **7/7 pruebas de contrato en verde** (`--grep "Consulta getFormularios|Disparador de alta|Pase mínimo"`);
  - **no se pudo correr la suite funcional local** en esa primera pasada: el checkout
    `traz-tools-wt017` tenía los submódulos sin inicializar (las rutas `/traz-comp-adm` y
    `/traz-comp-tareasestandar` respondían 404/500 en `http://localhost/traz-tools-wt017`), y además
    la consulta nueva no estaba desplegada en el MI de TEST/DEV.

### Prueba funcional local (2026-12-15)

Se levantó la pila local para correr lo que no depende de los cambios de base pendientes:

- Se copiaron los submódulos ya presentes en `C:\xampp\htdocs\traz-tools\application\modules` al
  worktree `traz-tools-wt017` (las rutas de `traz-comp-adm` y `traz-comp-tareasestandar` ya responden
  200 en `http://localhost/traz-tools-wt017`).
- Se desplegó el `.car` compilado (con `FRMDataService.dbs` nuevo) en el MI local
  `~/.wso2-mi/micro-integrator/wso2mi-4.5.0` (respaldo del `.car` anterior en
  `ToolsAPIProject_1.0.0.car.bak-20261215`), se levantó con `JAVA_HOME=C:\jdk17` (arrancó en 54,5 s,
  `http://localhost:8290/services/FRMDataService?wsdl` → 200).
- La app apuntó a `http://localhost:8290` **solo durante la prueba** (`HOST` de
  `application/config/constants.php`); al terminar se revirtió a `http://10.142.0.13:8280`.
- `npm run typecheck`: **OK**.
- Spec `ADM-UC-290-292.formularios-globales.spec.ts`:
  - `preparación` (crea P-9, P-10, P-1, G-1..G-4 y los inactiva/borrador según corresponde): **en verde**;
  - `ADM-UC-290 los combos de tarea, subtarea y etapa muestran propios y globales publicados`: **en
    verde** (los tres combos muestran los propios primero y los globales publicados con "(global)";
    no aparecen P-10, G-3, G-4 ni P-1; la tarea guarda el global elegido). **2 passed (3.4 min)**.
  - Se corrigió un defecto del page object nuevo `EtapaAbmPage`: el bloque "Nueva Etapa Productiva"
    (con `#form_id`) está `hidden` hasta tocar `#botonAgregar`; `abrir()` ahora hace el clic antes de
    esperar el combo. Sin ese ajuste la prueba fallaba por el page object, no por el producto.
- **No se corrieron** las funcionales de ADM-UC-291 y ADM-UC-292 que dependen del disparador
  v2.8.1.8 y del pase mínimo: no están aplicados en TEST/DEV (y TEST/DEV no tiene "Entrega Materiales"
  en la 9000). Tampoco se corrió DNATO de alta de empresa por la misma dependencia. Quedan para la
  copia de DEMO con REQ-015 y (vii)+(viii) aplicados, **después del pasaje**.
- Los datos de prueba con prefijo `DOC-REQ017-` y sello quedaron en TEST/DEV (mismo criterio que el
  resto de DocTest).

### Tarea 5 — Cierre

- `git diff`: sin cambios en `application/modules/` ni en `esb/`; sin marcadores de conflicto; sin
  secretos en los archivos tocados.
- `./mvnw clean install`: **BUILD SUCCESS**; `typecheck` y `validate:catalog`: verdes.
- **Commit y PR (2026-12-15, pedido de Pablo):** se commiteó por tarea en la rama
  `feature/req-017-administracion-formularios-globales` y se abrió el [PR #724](https://github.com/Trazalog/traz-tools/pull/724) a `develop` listo para revisión.
  Rodolfo aprobó el PR y se mergeó en `develop` el 2026-12-15 (merge `deed0599`).
  Los scripts `scripts/dev/ejecutar-req.ps1` y `scripts/dev/pr.ps1` que ya estaban sin trackear en el
  checkout no se tocaron.
- Pendientes para el pasaje/después: la Tarea 0 en DEMO/producción, la suite funcional en la copia de
  DEMO (ADM-UC-291/292 y DNATO de alta), la **regresión ALM-UC-010/011 y PAN** (no se corrió en la pasada
  final) y el despliegue en el orden REQ-015 → (vii)+(viii) en transacción → (vi). Rodolfo aprobó el plan
  y el análisis de impacto (2026-12-15).
- **Freno de la Tarea 0 vigente**: antes de desplegar hay que confirmar en DEMO y producción que el
  disparador desplegado es v2.8.1.7 con el bloque de clonado (TEST/DEV difiere; ver arriba).
