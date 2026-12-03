# REQ-009 · Resultado de pruebas

Fecha: 2026-12-03. Todo lo que dice "OK" se ejecutó de verdad; lo que no se pudo
ejecutar queda dicho con el error real.

## 1. Base de datos (DEV `tools_prod_t` @ 10.142.0.13)

| Prueba | Resultado |
|---|---|
| Aplicar `REQ-009-menus.sql` en una transacción | **OK** |
| Aplicar `REQ-009-M4-hijas.sql` | **OK** — 3.015 filas nuevas, 3.979 totales |
| Variable `menu_resuelto_en_tools` | **OK** — creada con `no` |
| R3 de una persona (empresa 223) | **OK** — 17 opciones |
| R3 de un rol (empresa 223) | **OK** — 17 opciones |
| R3 predeterminado / "todos" (empresa 223) | **OK** — 17 opciones en los dos modos |
| R3 de una persona (empresa 172) | **OK** — 14 opciones |
| Crear menú, asignar a rol, resolver, duplicar y dar de baja (transacción + `ROLLBACK`) | **OK** — todas las funciones `ok`, auditoría escrita |
| Vuelta atrás M-4 dentro de transacción | **OK** — `3.015 → 0`; con `ROLLBACK` quedaron las 3.015 |
| Vuelta atrás base dentro de transacción | **OK** — 0 columnas, 0 funciones, 0 variable; con `ROLLBACK` volvió todo |
| M-8 en DEV | **43 diferencias, todas explicadas**: 15 `apagada_en_empresa`, 28 `otro_plan`; 0 `revisar_acceso_r2` |

Detalle de la corrida: `doc/v3/administracion/sql/REQ-009-corrida-DEV-2026-12-03.md`.
Listado de las 43 diferencias de M-8: `doc/v3/administracion/sql/REQ-009-M8-resultado-DEV-2026-12-03.md`.

## 2. DataService (`ADMDataService.dbs`)

| Prueba | Resultado |
|---|---|
| XML del DataService | **OK** — parsea, 80 queries, 82 recursos, sin rutas duplicadas |
| SQL de `getMenus`, `getMenu`, `getEmpresaRoles`, `getEmpresaPersonasMenus`, `getMenusAsignaciones`, `getMenusCon`, `getMenuResueltoPersona`, `getMenuResueltoRol`, `getMenuResueltoPredeterminado` contra DEV | **OK** — todas devuelven filas o vacío sin error |
| `.car` generado | **OK** — `target/ToolsAPIProject_1.0.0.car`; se verificó que adentro está el `ADMDataService.dbs` con las consultas nuevas |
| `./mvnw clean install` | **FALLA** por el entorno: `maven-install-plugin` no puede escribir `C:\Users\usuario\.m2\...\ToolsAPIProject-1.0.0.car` (`Acceso denegado`). Es una restricción del aislamiento, no del código. |
| Desplegar el `.car` al MI local | **NO SE PUDO** — la copia a `~/.wso2-mi/.../carbonapps/` también da `Acceso denegado`. El DataService nuevo **no está desplegado**. |
| `scripts/dev/rebuild-and-deploy-mi.sh` | **NO SE PUDO EJECUTAR** — Windows `bash.exe` y Git Bash fallan al arrancar: `couldn't create signal pipe, Win32 error 5` (aislamiento del entorno). |
| Despliegue en DEV (WSO2 EI 6.5, `:9443`) | **OK** — servicio desplegado y responde **200** en `?wsdl`, `/empresa/223/menus` y `/menu-resuelto/{email}/empresa/223`. La causa del error anterior era el mapeo de `getMenu`: la cabecera tenía un arreglo `item` adentro. **Corregido:** la cabecera se repite en cada fila y `Menus::obtener()` la arma una vez. |
| Mapeos JSON de todos los `result` | **OK** — los 79 mapeos pasan el parser de DataServices de WSO2; el mapeo viejo de `getMenu` reproducía el error exacto. |
| Guardar menú (`POST/PUT /menu`) en DEV | **FALLÓ** — `DATABASE_ERROR` con `NullPointerException` al bindear `cast(:items as jsonb)`. Es una limitación de EI 6.5, no del SQL. **Corregido:** `seg.menu_guardar` tiene una sobrecarga que recibe texto y `seg.auditoria_agregar` hace lo mismo con la auditoría. Las funciones ya se aplicaron en DEV; falta redeployar el `.dbs`. |

> Consecuencia: las pruebas de R3 se hicieron llamando a las funciones de base
> directamente, no por HTTP contra el MI. Falta redeployar el `.dbs` corregido y
> repetir el smoke por HTTP.

## 3. Módulo (`traz-comp-adm`)

| Prueba | Resultado |
|---|---|
| `php -l` de `Portal.php`, `Servicios.php`, `Menus.php`, `MenuResuelto.php`, `portal_menus.php`, `portal_funcionalidades.php` | **OK** |
| `Portal::menus` arma roles/personas/menús/panel | **No ejecutado por HTTP** — no hay Apache local |
| `GET servicios/menu-resuelto` | **No ejecutado por HTTP** — no hay Apache local |
| Aviso de Funcionalidades (modal) | **No ejecutado por navegador** — no hay Apache local |

## 4. DocTest

| Prueba | Resultado |
|---|---|
| `npm run typecheck` | **OK** |
| `npm run validate:catalog` | **NO SE PUDO** — `tsx/esbuild` lanza `spawn EPERM` por el aislamiento del entorno |
| `npm run doctest -- --entorno local` | **NO SE PUDO** — no hay Apache local (`localhost/traz-tools` no responde) ni MI en `:8290` |

Specs nuevos (escritos, **no verdes**):

| Caso | Spec | Estado del caso |
|---|---|---|
| ADM-UC-130 | `ADM-UC-130.menus-constructor.spec.ts` | `borrador` |
| ADM-UC-131 | `ADM-UC-131.menus-asignaciones.spec.ts` | `borrador` |
| ADM-UC-132 | `ADM-UC-132.menus-ver-como.spec.ts` | `borrador` |
| ADM-UC-133 | `ADM-UC-133.funcionalidades-aviso.spec.ts` | `borrador` |
| ADM-UC-134 | `ADM-UC-134.m4.spec.ts` | `borrador` — `fixme` (operativo, copia de DEMO) |
| ADM-UC-135 | `ADM-UC-135.tools-menu.spec.ts` | `borrador` — `fixme` (núcleo ya implementado; falta el ambiente y validar el caso) |

**Por qué no están en verde:** los seis casos siguen en `borrador` en el catálogo; la
regla del repo dice que una prueba no cuelga de un caso en borrador, y la validación
la hace Rodolfo. ADM-UC-135 ya tiene la Tarea 13 implementada, pero falta el ambiente
con Apache + MI para correrla.

## 5. Lo que falta para poder decir "REQ-009 terminado"

1. ~~Aprobación del análisis de impacto y del comodín `TODOS`.~~ **Aprobados por
   Pablo el 2026-12-03.**
2. ~~Implementar la Tarea 13 (núcleo de Tools).~~ **Implementada** (ver sección 6).
   Falta la prueba funcional de ADM-UC-135 en un ambiente real.
3. Validar los casos 130 a 135 y correr DocTest contra DEV (el servicio ya está
   desplegado y responde 200).
4. Probar las pantallas del módulo (Menús, Asignaciones, “Ver como…” y el aviso de
   Funcionalidades) con un menú propio y una persona/rol de prueba.
5. Correr M-8 en una copia de DEMO y que Rodolfo autorice encender la variable.
   Hoy `menu_resuelto_en_tools` sigue en `no`.

## 6. Tarea 13 (núcleo) — verificación local

| Prueba | Resultado |
|---|---|
| `php -l` de `Dash.php`, `Dashs.php`, `menu_helper.php` | **OK** |
| Render de `menu_resuelto()` con grupos, opciones visibles, opción de otro plan, ícono emoji y etiqueta con `<script>` | **OK** — 1.611 bytes, HTML bien formado |
| `menu()` de respaldo conserva su estructura y suma `data-origen="respaldo"` | **OK** |
| Escape de etiquetas e íconos | **OK** — `<script>` sale como `&lt;script&gt;` |
| Menú vacío devuelve cadena vacía (para forzar respaldo) | **OK** |
| `Dash::index` con la variable en `no` | **No ejecutado por HTTP** — no hay Apache local |
| `Dash::index` con la variable en `si` y servicio caído (respaldo + log) | **No ejecutado por HTTP** — no hay MI local desplegado con este recurso |

**Decisión técnica:** el pedido al servicio usa cURL directo con 3 s, no
`REST::callAPI`, porque esa librería corta la página ante un fallo de conexión y acá
el requisito es dibujar el menú de hoy. Queda anotado en el commit y en
`REQ-009-DECISIONES.md`.

## 7. Flujo completo en MI local (2026-12-03)

Se levantó una copia del MI 4.5 con el `.dbs` corregido y un datasource propio
apuntando a la base de DEV. Resultados:

| Operación | Resultado |
|---|---|
| `GET /version` | **200** — `adm-afc512aa` |
| `POST /menu` (crear) | **200** — menú creado |
| `GET /empresa/{id}/menus` | **200** — lista con el menú |
| `GET /menu/{id}/empresa/{id}` | **200** — `{"menu":{"item":[...]}}`, cabecera repetida por fila |
| `PUT /menu/asignacion` (rol) | **200** — asignación creada |
| `GET /menu-resuelto/rol/...` | **200** — origen `rol`, opción visible |
| `GET /menu-resuelto/{email}/...` | **200** — resuelve por el rol de la persona |
| `POST /menu/copia` | **200** — copia creada |
| `PUT /menu/baja` | **200** — baja lógica |
| `POST /auditoria` | **200** — `ok` |

Con esto el backend de menús queda probado de punta a punta. Lo que falta es que
DEV cargue este mismo `.dbs` (hoy sigue con el artefacto viejo) y la validación de
las pantallas con un usuario real.

## 8. Validación manual y DocTest (2026-12-03)

- **Pantallas de Menús, Asignaciones y “Ver como…”**: revisadas por Pablo en DEV;
  guardar, asignar y el formulario desde el Constructor funcionan.
- **Casos ADM-UC-130 a 133**: pasados a `validado` por decisión de Pablo.
- **ADM-UC-134 y 135**: siguen en borrador; necesitan una copia de DEMO, M-4 y M-8.
- **DocTest E2E**: **no se pudo ejecutar en esta sesión**. Al lanzar Chromium,
  Playwright falla con `browserType.launch: spawn EPERM` (restricción del entorno).
  `npm run typecheck` está en verde; `validate:catalog` también falla por
  `esbuild spawn EPERM`.
- Para correrlo fuera de este entorno:
  `cd doctest && npm run doctest -- nuevos --entorno local`.
