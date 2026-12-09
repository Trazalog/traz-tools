# REQ-013 · Tarea 5 — DataService de uso por empresa y por mes

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la Tarea 5
> del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente al programar el
> DataService, para que Pablo y Rodolfo las revisen. No reemplaza al plan ni al análisis de impacto:
> los complementa.

## Qué se agregó

En `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`,
**solo agregando** (no se tocó ningún recurso existente):

| Recurso | Consulta | Para qué |
|---|---|---|
| `GET /consola/uso/{anio_mes}` | `getConsolaUso` | Consola → Auditoría y uso → pestaña Uso (ADM-UC-212) |

Es **solo lectura**: no hay `INSERT`, `UPDATE` ni `DELETE`; tampoco crea tablas ni índices.

## Contrato del recurso

`anio_mes` viene en la ruta con formato `YYYY-MM`. Vacío = mes actual.

Devuelve una fila por **empresa vigente** (`core.empresas.eliminado = false`), ordenadas por
`accesos` de mayor a menor y, en empate, por nombre:

| Clave | Qué trae |
|---|---|
| `empr_id`, `nombre` | Empresa |
| `plan_id`, `plan`, `plan_icono`, `plan_orden`, `plan_gratuito`, `plan_periodo` | Plan actual (`seg.planes`); `plan_gratuito` sirve para el "(prueba)" de la maqueta y `plan_periodo` para "(semana)" |
| `usuarios_activos` | Correos **distintos** con al menos un acceso a esa empresa en el mes (`seg.accesos`) |
| `accesos` | Cantidad de accesos a esa empresa en el mes (`seg.accesos`) |
| `ia_usadas` | Consultas `ok` del período en curso (`seg.cuota_periodos.consumidas`) o, si no hay período, las `ok` del mes (`seg.consumos_mcp`) |
| `ia_cuota`, `ia_bonificacion` | Cuota y bonificación del período en curso; `ia_cuota` vacío si no hay período |
| `ia_ilimitado` | `true` si el plan tiene `cuota_mcp` nulo |
| `ia_periodo` | `true` si hay un período de cuota en curso para la empresa |
| `mas_usado` | Vacío a propósito (ver decisión 3) |
| `total` | Cantidad de empresas del listado, para el pie y el CSV |

## Decisiones menores tomadas (para revisar)

1. **El rango del mes es [primer día 00:00 UTC, primer día del mes siguiente)**, igual que
   `seg.accesos.fecha` y `seg.consumos_mcp.fecha`, que se guardan en UTC. El módulo muestra el mes
   con la zona `zona_horaria_cuotas`; el corte exacto por zona local queda para cuando se decida
   (mismo criterio que la Auditoría de la Tarea 3). *Supuesto mío, de sentido común.*
2. **`anio_mes` vacío = mes actual.** El módulo siempre manda un mes, pero así el recurso no falla si
   se lo llama sin el dato. Un valor con formato inválido sí devuelve error de base.
3. **"Más usado" vacío (`mas_usado = ""`).** No hay registro por opción; el supuesto de ADM-UC-212
   dice mostrar "—". No se inventa un dato ni se consulta el catálogo.
4. **La IA no se inventa cuando REQ-011 no está desplegado.** Las tablas `seg.cuota_periodos` y
   `seg.consumos_mcp` existen desde REQ-004, pero REQ-011 todavía no abre períodos ni escribe
   consumos. En ese caso `ia_periodo = "false"`, `ia_cuota` y `ia_bonificacion` vuelven vacíos y el
   módulo debe mostrar **"—"** (la clave nueva queda lista para cuando REQ-011 escriba datos, sin
   tocar la consulta).
5. **Con período en curso, "IA usadas" son las `consumidas` del período, no las del mes completo.**
   Es lo que pide ADM-UC-212 para una cuota semanal ("21 / 30 (semana)"); sumar el mes mezclaría
   semanas. Para meses pasados no hay período "en curso": se cuenta lo consumido en ese mes y la
   cuota queda vacía (no se reconstruye una cuota histórica que la base no guarda).
6. **Ilimitado se decide por `seg.planes.cuota_mcp` nulo**, no por una fila de período: un período
   con `cuota = 0` puede ser "sin IA" o "ilimitado" según el plan, y la tabla no distingue.
7. **El plan viaja resuelto** (`plan`, `plan_icono`, `plan_gratuito`, `plan_periodo`) para que el
   módulo arme la columna sin una llamada por fila.
8. **El total de empresas viaja en cada fila** (`count(*) over()`), como en Auditoría. Evita una
   segunda consulta para el pie y el CSV. Si no hay empresas, no hay fila ni total: el módulo
   muestra "0 empresas".
9. **No se reutiliza** el recurso de empresas de REQ-008: ese listado trae otros datos (lugares,
   pendientes) y no cuenta accesos por mes.

## Cómo se verificó

- XML del `.dbs`: bien formado; la consulta `getConsolaUso` y el recurso
  `GET /consola/uso/{anio_mes}` existen.
- Prueba de contrato DocTest nueva (`ADM-UC-212.uso-mensual.spec.ts`): **10/10 en verde**.
- Las tres pruebas de contrato de REQ-013 juntas (Tareas 3, 4 y 5): **32/32 en verde**.
- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **0 problemas** (213 casos revisados).
- `./mvnw clean install`: **BUILD SUCCESS** (con los avisos que ya traía el proyecto:
  `querysServicios.sql` y `identity/dnato-public-key.pem`; no frenan el build).
- `npm run doctest -- --entorno local`: **rojo en el ingreso, antes de ejecutar las pruebas**:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila
  local (BPM + MI) caída, el riesgo ya anotado en el plan. La prueba nueva se corrió aparte, sin
  login, y dio 10/10 en verde.

## Pendiente / límites

- No se pudieron hacer los `curl` del mes actual, de un mes sin datos y del orden contra el MI
  local: la pila (BPM + MI) no está levantada. Queda para la Tarea 7, cuando exista la pantalla.
- La pestaña "Uso" y el "⬇ CSV" son la **Tarea 7**. Esta tarea deja solo el recurso.
- La pieza de IA queda a la espera de REQ-011 "Hecho" para mostrar números reales; mientras tanto el
  módulo muestra "—" y la prueba funcional completa de ADM-UC-212 queda como test-gap de la Tarea 11.
