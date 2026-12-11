# REQ-015 · Cierre técnico posterior a la aprobación (2026-12-12)

> Continuación de [`REQ-015-SEGUIMIENTO.md`](REQ-015-SEGUIMIENTO.md), después de la aprobación
> del plan por Pablo. **No se corrieron pruebas en DEMO ni en producción** (pedido expreso): todo
> lo de abajo se hizo contra TEST/DEV `10.142.0.13` y una pila local (Apache + MI 4.5.0 + base).

## Qué faltaba y qué se hizo

| Pendiente | Resultado |
|---|---|
| El control de DataServices de GitHub (`dbs-validate`) marcaba 9 recursos nuevos con parámetros repetidos. El EI 6.5 de DEMO/producción los rechaza aunque el MI local los acepte. | **Corregido.** Los 9 recursos ligan cada parámetro una sola vez en una tabla derivada `param` o en un `WITH param`. |
| El control de GitHub `doctest-validate` no podía listar la suite porque el submódulo `traz-comp-adm` es privado y no está en el checkout de Actions. | **Corregido.** Un auxiliar `modulo-adm.ts` lee el módulo si está y las pruebas que dependen de él se saltean con el motivo. `test:list` lista **579 pruebas en 105 archivos** con y sin el submódulo. |
| `phpcs` con PHPCompatibility no se había podido correr. | **Hecho.** PHPCS 3.7.2 + PHPCompatibility 9.3.5 en una carpeta temporal: **0 errores** en los **26** archivos PHP tocados del módulo. |
| La regresión ALM/PAN no se había corrido. | **ALM en verde:** `ALM-UC-010` (entrega de materiales, el flujo que usa el formulario configurado) dio **5/5**. **PAN** no tiene pruebas automatizadas en `doctest/`; queda como test-gap. |
| Repetir la prueba funcional de REQ-015 con el DataService corregido. | **4/4 en verde** con la pila local y el CAR nuevo. |

## La corrección de los 9 recursos

Recursos ajustados en `ADMDataService.dbs` (sin cambiar nombres, columnas ni respuestas):

- `getEmpresaFormularios`
- `getEmpresaListas`
- `getListaValores`
- `getEmpresaFormulariosUso`
- `getEmpresaFormulariosUsosAbm`
- `setFormulario`
- `setFormularioEstado`
- `setFormularioCopia`
- `setPuntoUso`

En las lecturas, la empresa se liga una vez (`param.empr_id`) y se usa en todas las comparaciones.
En las escrituras, el correo de la sesión se liga una vez (`param.usuario`) y la función de base
calcula el superusuario desde esa columna. No se agregó ni se quitó ningún parámetro.

## Verificaciones (salida real)

| Verificación | Comando | Resultado |
|---|---|---|
| Control del EI 6.5 | `python scripts/ci/dbs-sin-parametros-repetidos.py` | `OK: ninguna consulta nueva repite parámetros.` |
| Planificación y ejecución SQL en TEST | consultas extraídas del `.dbs` contra `tools_prod_t` | 9/9 planifican; lecturas: 0, 8, 1, 3 y 29 filas |
| Recursos HTTP en MI local | `GET` de los 7 recursos nuevos | **200** en todos |
| Escrituras en MI local | `PUT /formulario`, `/formulario/estado`, `/empresa/formulario/uso` y `POST /formulario/copia` con datos inválidos | las 4 llegan a la función de base y devuelven el rechazo esperado (no hay error de parámetros) |
| Build del proyecto de APIs | `./mvnw clean install` (JDK 17) | **BUILD SUCCESS**; el `.car` contiene `ADMDataService-1.0.0.dbs` |
| Sintaxis PHP | `php -l` en los 26 archivos del módulo | **26/26 sin errores** |
| PHP 5.6 | `phpcs --standard=PHPCompatibility --runtime-set testVersion 5.6-` | **0 errores** |
| TypeScript | `npm run typecheck` | verde |
| Catálogo | `npm run validate:catalog` | **213 casos, 0 problemas** |
| Carga de la suite | `npm run test:list` con y sin el submódulo | **579 pruebas en 105 archivos**, sin ENOENT |
| DocTest REQ-015 | `node scripts/pw.mjs --grep "ADM-UC-250"` | **4/4 en verde** (3,7 min) |
| Regresión ALM | `node scripts/pw.mjs --grep "ALM-UC-010"` | **5/5 en verde** (8,4 min) |

La app se apuntó a `http://localhost:8290` **solo durante las pruebas** y después se revirtió a
`http://10.142.0.13:8280`. El archivo `application/config/constants.php` quedó sin cambios.

## Pendiente y fuera de alcance

- **DEMO y producción:** no se corrieron. Sigue pendiente repetir Q0, B1 y B8 en DEMO y producción
  antes de desplegar (F-01 del seguimiento). El runbook con el orden de despliegue y la lista de
  pruebas que quedan después del pasaje está en
  [`doc/despliegue/req-015-formularios-demo.md`](../../despliegue/req-015-formularios-demo.md).
- **Merge de los PR:** hecho. Se unió primero `traz-comp-adm#18` (`2ae4100`) y después
  `traz-tools#716` (`066dfaa`), con la aprobación de Pablo ratificada por Rodolfo.
- **Puntero del submódulo:** movido en el commit `20b6d2a`, ya mergeado: apunta al `develop` del
  módulo.
- **PAN:** no hay specs de PAN en `doctest/`; la regresión de ese módulo sigue siendo manual.
