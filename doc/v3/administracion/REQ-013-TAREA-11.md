# REQ-013 · Tarea 11 — Pruebas DocTest (derivados) + regresión

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la Tarea 11
> del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> Este documento deja escritas las **decisiones menores** y el **estado real de las pruebas** para que
> Pablo y Rodolfo las revisen. No reemplaza al plan ni a los documentos de las Tareas 1 a 10.

## Qué se hizo

La Tarea 11 cierra la parte de pruebas de REQ-013: los casos **ADM-UC-210 a 218** quedan con su
`derivados.test_e2e`, sus specs, sus page objects y los `data-testid` que faltaban.

| Repositorio | Archivo | Qué |
|---|---|---|
| `traz-tools` | `doctest/catalogo/adm/ADM-UC-210.yaml` a `ADM-UC-218.yaml` | `derivados.test_e2e` apuntando al spec que prueba cada caso. |
| `traz-tools` | `doctest/tests/e2e/specs/adm/ADM-UC-210-211-214.auditoria-actividad.spec.ts` | Auditoría de la Consola, Actividad del Portal y contrato de sus dos vistas. |
| `traz-tools` | `doctest/tests/e2e/specs/adm/ADM-UC-212.uso-mensual.spec.ts` | Uso por empresa y por mes (DataService + pestaña Uso). |
| `traz-tools` | `doctest/tests/e2e/specs/adm/ADM-UC-213.base-accesos.spec.ts` | Script de base, `POST /acceso` y "Último acceso" por empresa. |
| `traz-tools` | `doctest/tests/e2e/specs/adm/ADM-UC-215-216.inicio-avisos.spec.ts` | Resumen y avisos (DataService) + Inicio del Portal. |
| `traz-tools` | `doctest/tests/e2e/specs/adm/ADM-UC-217-218.tablero-tools.spec.ts` | Tablero del Administrador de Tools (contrato + pantalla). |
| `traz-tools` | `doctest/tests/e2e/pages/adm/AuditoriaConsolaPage.ts` | Page object de Auditoría y uso. |
| `traz-tools` | `doctest/tests/e2e/pages/adm/ActividadPortalPage.ts` | Page object de Actividad del Portal. |
| `traz-tools` | `doctest/tests/e2e/pages/adm/InicioPortalPage.ts` | Page object del Inicio del Portal. |
| `traz-tools` | `doctest/tests/e2e/pages/adm/TableroToolsPage.ts` | Page object del tablero de Tools. |

No se agregaron `data-testid` nuevos en esta tarea: los que usan los page objects ya estaban en las
vistas de las Tareas 7 a 10. Lo que sí se agregó es la **verificación de contrato** de los testids de
Consola y Actividad, que antes solo se comprobaban en las pruebas funcionales.

## Cobertura por caso

| Caso | Prueba funcional (necesita pila) | Contrato sin pila |
|---|---|---|
| ADM-UC-210 · Auditoría de la plataforma | Entra el superusuario, filtros, "Ver actividad", ficha, fechas invertidas, vacío, CSV, empresa "—", sin permiso | Recursos y SQL de auditoría, paginado, total, testids de la vista |
| ADM-UC-211 · Cada acción auditada | — (ver test-gap) | La Actividad devuelve quién, empresa, acción, entidad, detalle y `superusuario` |
| ADM-UC-212 · Uso por mes | Pestaña Uso, mes elegido, columnas, plan gratuito, CSV | Recurso de uso, conteos, IA con respaldo, orden, solo lectura |
| ADM-UC-213 · Registro de accesos | — (necesita base y login) | Script `seg.accesos` + índices, `POST /acceso`, "Último acceso", respaldo `last_login` |
| ADM-UC-214 · Actividad de la empresa | Empresa de la sesión, textos, "Trazalog", filtros, vacío, CSV, sin permiso | Recurso de actividad, filtros de la maqueta, testids de la vista |
| ADM-UC-215 · Inicio del Portal | Tarjetas, sin KPIs, accesos, "Invitar usuario", sin permiso | Recursos de resumen, testids y textos de la vista |
| ADM-UC-216 · Avisos del Inicio | Avisos por tipo, sin repetir tope, pie, sin permiso | Avisos de funcionalidad, plan e invitación; los de estado salen del resumen |
| ADM-UC-217 · Tarjeta de plan y uso | Tarjeta, plan real, píldora/suscripción, "Ir a Mi empresa" | Modo `tablero`, caída, testids, avisos críticos |
| ADM-UC-218 · Módulos y movimientos | Módulos con conteo, últimos movimientos, no administrador | Módulos desde funcionalidades, actividad de 5 filas, KPI intactos |

Las pruebas de contrato leen el código (`.dbs`, vistas, controladores) y corren **sin Apache, MI, BPM
ni base**. Las funcionales usan las fixtures de siempre (`paginaEmpresa1`, `sesionSuperusuario`,
`sesionDeRol`) y necesitan la pila completa.

## Decisiones menores tomadas (para revisar)

1. **Los specs se agruparon por afinidad, no uno por caso.** 210/211/214 comparten la misma consulta
   de auditoría y sus dos pantallas; 215/216 comparten el Contexto; 217/218 comparten el tablero. Así
   el catálogo puede declarar el mismo `test_e2e` en dos casos sin duplicar archivos.
2. **Cada spec tiene un bloque de contrato y otro funcional.** El de contrato corre siempre y cuida
   que el recurso y la vista sigan existiendo; el funcional se saltea con un motivo visible cuando el
   fixture no tiene el dato (por ejemplo, una empresa sin plan o sin filas de una acción).
3. **Sin `test.fail()` ni marcas de hallazgos.** No se encontró un comportamiento nuevo que merezca
   una marca; los rojos de la corrida son del entorno, no del sistema.
4. **Se agregaron tres pruebas de contrato de vista** (Consola y Actividad) para que un cambio de
   testid falle sin depender de la pila. Se leen el `data-testid` fijo y las expresiones dinámicas
   (el error de la Consola cambia de testid según la pestaña).
5. **No se inventaron datos ni se agregaron seeds.** Las pruebas usan el fixture `dnato_v3_base` y se
   saltean si el dato no está; crear empresas o filas de auditoría queda para `casi-full`/`full`.
6. **No se tocó la suite existente.** La regresión sigue igual; lo nuevo entra por los archivos sin
   commitear y por los `derivados` del catálogo.

## Cómo se verificó

- `npm run typecheck`: **sin errores**.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- `npm run test:list`: **440 tests en 95 archivos**, sin errores de carga.
- Pruebas de contrato de las Tareas 3 a 11 juntas: **60/60 en verde** (se corren con
  `DOCTEST_SALTAR_SESIONES=1` para no pasar por el ingreso).
- **`npm run doctest -- --entorno local`: ROJO antes de los tests**, en el ingreso:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.`
  Es la pila local caída: MI en `localhost:8290` no responde y BPM (`10.142.0.13:8080`) tampoco.
  El riesgo ya estaba anotado en el plan ("DocTest no corrible en local").
- El informe de esa corrida quedó en
  `doctest/corridas/.locales/2026-12-09_1100_regresion_local/` (0 pruebas ejecutadas: cortó el setup).

## Pendiente / límites (test-gap abierto)

- **ADM-UC-211 no se ejecuta de punta a punta.** El caso pide hacer una acción de cada grupo de
  RF-100 y comprobar su fila. Sin MI/BPM/base no se pueden hacer esas acciones. Hoy queda cubierto el
  contrato del recurso que las muestra; el recorrido real queda para una corrida con la pila completa.
- **ADM-UC-213 no se probó contra la base.** El script y el `INSERT` se verificaron por contrato; la
  corrida real en DEV está en `doc/v3/administracion/sql/REQ-013-corrida-DEV-2026-12-09.md`.
- **Las pruebas funcionales de las pantallas no se pudieron correr** en esta máquina. No se marcaron
  como verdes: quedan escritas y se ejecutan cuando el entorno tenga Apache + MI + BPM.
- **La comparación visual fina contra las maquetas** sigue pendiente por el mismo motivo; la
  estructura, los textos y los testids se validaron por contrato.

## Métricas de cierre

- Intentos de la corrida completa: **1** (falló en el ingreso; no se reintentó para no maquillar el
  entorno).
- Escalamientos: **ninguno**; no hubo duda funcional ni de arquitectura.
- Devoluciones de Rodolfo: **ninguna** en esta tarea.
- Despliegues revertidos: **ninguno**.
