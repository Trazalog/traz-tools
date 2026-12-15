# REQ-013 · Tarea 10 — Contexto ampliado + tablero de Tools (núcleo)

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la
> Tarea 10 del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente al programar, para
> que Pablo y Rodolfo las revisen. No reemplaza al plan, al requerimiento ni al análisis de
> impacto (`doc/v3/administracion/IMPACTO_TABLERO_REQ013.md`).

## Qué cambió

| Repositorio | Archivo | Qué |
|---|---|---|
| `traz-comp-adm` (submódulo) | `models/Contexto.php` | Modo nuevo `obtener('tablero')`: suma módulos activos y las cinco últimas acciones. **Todas las lecturas pasan a cURL propio con 2 s de conexión / 3 s totales** y devuelven `null` ante cualquier falla (F1 del impacto). |
| `traz-tools` | `application/controllers/Dash.php` | `index()` registra el acceso (`POST /acceso`) una vez por sesión y empresa. `dashboard()` pide el Contexto en modo `tablero`, reemplaza suscripción, módulos y movimientos solo si es administrador y hay plan, y mantiene la caída a los valores de hoy. |
| `traz-tools` | `application/views/dashboard/admin_dashboard.php` | Tarjeta "Tu plan y uso", píldora y "Suscripción" con el plan real, módulos con su conteo y "Últimos movimientos de tu cuenta". Todos los `data-testid` del requerimiento. Los KPI no se tocan. |
| `traz-tools` | `doctest/` | Catálogo ADM-UC-217/218 con su `test_e2e`, page object `TableroToolsPage` y spec de contrato + pantalla. |
| `traz-tools` | `application/modules/traz-comp-adm` | El puntero del submódulo **no se movió**: no hay commit. |

## Cómo queda el tablero

- **Con plan y contexto OK:** tarjeta a todo el ancho entre el saludo/empresa y las tres cajas:
  `🥉 Free`, `Lugares 5 de 5` con barra, `Consultas de IA · esta semana` (o `—` hasta REQ-011),
  `⏳ Pedido pendiente: Team` si hay, los avisos críticos y "🏢 Ir a Mi empresa →".
- **Píldora y caja "Suscripción":** el plan real (`<ícono> <nombre>`). Sin plan asignado:
  "Sin plan asignado".
- **Módulos habilitados:** los que tienen al menos una funcionalidad activa, con "`N` activas".
  Los nombres y colores salen de `config/dashboard.php`; un módulo que no está ahí se dibuja gris
  con su código. Sin datos, quedan los tres de siempre.
- **Últimos movimientos:** cinco filas con la misma redacción de Actividad del Portal y
  "Ver toda la actividad →". Sin actividad: "Todavía no hay actividad registrada.".
- **Caída:** si el Contexto falla, el módulo no está montado o la persona no es administradora,
  no aparece ninguna pieza nueva: `Freemium`, MAN/ALM/HER, sin movimientos y los KPI iguales.

## Registro de accesos

- Se dispara en `Dash::index()`, después del control de sesión y antes de cargar la vista.
- La sesión guarda `adm_accesos` (array de `empr_id`). Si la empresa ya está, no se repite; si el
  POST falla, no se anota y la próxima carga lo reintenta.
- Es un `POST /acceso` con los parámetros en la dirección, cURL directo, 2 s de conexión / 3 s
  totales, sin reintentos. Cualquier falla deja una línea en el log y la página sigue.
- No se registra si el módulo no está montado.

## Decisiones menores tomadas (para revisar)

1. **Modo `tablero` separado de `completo`.** El Inicio del Portal sigue pidiendo solo
   plan/lugares/pedido/avisos; el tablero suma módulos y movimientos. Así el Inicio no paga dos
   lecturas que no usa.
2. **Todos los GET del Contexto usan cURL propio.** Se sacó `REST::callAPI` del Contexto y también
   la lectura del nombre de la empresa (antes vía modelo `Empresas`), porque esa librería corta la
   página con `trigger_error(E_USER_ERROR)` ante un fallo de conexión. Es el arreglo F1 que el
   análisis marcó como condición para prometer la caída.
3. **Módulos: se excluyen las funcionalidades `tool_mcp`.** No son un módulo operativo del tablero
   y el panel de "Funcionalidades activas" del Portal también las separa. *Supuesto mío, de sentido
   común.*
4. **Avisos críticos: solo `plan_vencido`, `vence_pronto` y `tope_alcanzado`.** Es la lista que
   valida ADM-UC-217. `cuota_agotada`, `funcionalidad_quitada`, `plan_restringido` e `invitacion`
   siguen en "Requiere tu atención" del Inicio, no en la tarjeta del tablero.
5. **La tarjeta "Tu plan y uso" aparece también sin plan asignado**, con el texto
   "Sin plan asignado" y la IA en "—". Lo pide el flujo alternativo de ADM-UC-218; la tarjeta solo
   desaparece si el resumen no responde o la persona no es administradora.
6. **Si falla solo la actividad, la sección no se dibuja.** No se deja un contenedor vacío ni se
   afirma "no hay actividad" cuando en realidad el servicio no respondió. La tarjeta de plan sigue.
7. **Los textos de los movimientos se delegan en el modelo `Actividad`.** No se copió la redacción
   en Tools. Solo se leen los catálogos que esas cinco filas necesitan (planes, personas, matriz de
   funcionalidades), para no sumar lecturas al pedo.
8. **El plan real se muestra completo, con ícono, tanto en la píldora como en la caja
   "Suscripción".** No se agregó un campo nuevo al Contexto: se usa `plan.icono` + `plan.nombre`.
9. **La tarjeta no se refresca sola.** Se dibuja una vez al abrir el tablero, como pedía el
   requerimiento para no romper la espera de `networkidle` del ingreso.
10. **El JS de los KPI y `config/dashboard.php` no se tocaron.** La configuración sigue siendo el
    respaldo de módulos y el orden de las cajas de indicadores.

## Pruebas DocTest

- Nuevo `doctest/tests/e2e/specs/adm/ADM-UC-217-218.tablero-tools.spec.ts`:
  - **7 pruebas de contrato** (corren sin pila): modo `tablero`, caída con cURL propio, registro
    de accesos una vez por sesión, testids y textos, avisos críticos, KPI intactos y catálogo.
  - **6 pruebas funcionales** (necesitan Apache + MI + BPM): tarjeta, plan real, módulos, últimos
    movimientos, "Ir a Mi empresa" y no administrador.
- Se actualizó una aserción de la prueba de contrato de la Tarea 9 para la condición nueva del
  Contexto (`completo` o `tablero`).

## Cómo se verificó

- `php -l` de `Dash.php`, `admin_dashboard.php` y `Contexto.php`: **sin errores**.
- Render de la vista con datos de ejemplo (arnés PHP fuera del repo): **sin errores**, con la
  tarjeta, los testids y los textos esperados.
- Pruebas de contrato de ADM (Tareas 6 a 10 juntas): **13/13 en verde**.
- `npm run typecheck`: **sin errores**.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- **`npm run doctest -- --entorno local`: ROJO antes de los tests**, en el ingreso:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila
  local caída (MI en `localhost:8290` y BPM no responden), el riesgo ya anotado en el plan.

## Pendiente / límites

- **No se pudieron correr las pruebas funcionales ni los `curl` por HTTP**: el MI local y BPM no
  están levantados.
- La pieza de cuota sigue con "—" hasta REQ-011 "Hecho".
- No se midió el tiempo del tablero en DEMO (objetivo del análisis: +0,5 s como máximo).
- `phpcs` no está instalado en esta máquina; la revisión de PHP 5.6 fue manual y con `php -l`.
- La comparación visual fina contra `tools-barra-superior.html` queda para cuando la pila esté
  arriba; la estructura, los textos y los testids se validaron con el render.
