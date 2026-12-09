# REQ-013 · Tarea 6 — DataService de resumen y avisos de la empresa

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la Tarea 6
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
| `GET /empresa/{empr_id}/resumen` | `getEmpresaResumen` | Inicio del Portal y tarjeta del tablero (ADM-UC-215): plan, lugares, pedido pendiente y cuota en **una** lectura |
| `GET /empresa/{empr_id}/avisos` | `getEmpresaAvisos` | Inicio y tablero (ADM-UC-216): restricciones del plan actual e invitaciones sin aceptar de los últimos 30 días |

Los dos son **solo lectura**: no hay `INSERT`, `UPDATE` ni `DELETE`; tampoco crean tablas ni índices.

## Contrato de los recursos

### `GET /empresa/{empr_id}/resumen`

`empr_id` es obligatorio y sale de la **sesión** (el controlador nunca toma el del navegador). Devuelve
**una fila** por empresa vigente (`core.empresas.eliminado = false`); si la empresa no existe o está
dada de baja, no devuelve filas.

| Clave | Qué trae |
|---|---|
| `empr_id`, `empresa` | Empresa |
| `plan_id`, `plan_codigo`, `plan_nombre`, `plan_icono`, `plan_orden`, `plan_gratuito`, `plan_periodo` | Plan actual (`seg.planes`). Empresa sin plan: `plan_id = 0` y textos vacíos |
| `plan_tope_usuarios`, `plan_cuota_mcp` | Tope y cuota del plan, con 0 cuando no hay plan |
| `lugares_ilimitado` | `"true"` si `tope_usuarios` es nulo (sin tope) |
| `ia_ilimitado` | `"true"` si `cuota_mcp` es nulo (IA ilimitada) |
| `ia_sin_ia` | `"true"` si `cuota_mcp = 0` (el plan no incluye IA) |
| `estado_plan`, `plan_vence` | Estado (`vigente` / `pendiente` / `vencido`) y vencimiento (`YYYY-MM-DD`) |
| `lugares_usados`, `lugares_tope`, `invitaciones_sin_aceptar` | Lugares ocupados, tope y membresías en estado `invitado` |
| `pedido_id`, `pedido_plan_id`, `pedido_plan`, `pedido_fecha` | Último pedido `pendiente` (`seg.pedidos_plan`) y nombre del plan pedido |
| `cuota_consumidas`, `cuota`, `cuota_bonificacion`, `cuota_total` | Período de cuota **en curso** (`seg.cuota_periodos`) |
| `cuota_inicio`, `cuota_fin`, `cuota_hay_periodo` | Rango del período y si existe. Sin período: `"false"` |

### `GET /empresa/{empr_id}/avisos`

Mismo `empr_id` de la sesión. Devuelve **una fila por aviso**, del más nuevo al más viejo:

| Clave | Qué trae |
|---|---|
| `tipo` | `funcionalidad_quitada`, `plan_restringido` o `invitacion` |
| `fecha` | Cuándo pasó (o cuándo se envió la invitación), `YYYY-MM-DD HH24:MI:SS` |
| `accion`, `identificador` | Acción de auditoría y su identificador |
| `funcionalidad_texto` | Texto de la funcionalidad quitada (`seg.menues`); si no está, el identificador |
| `plan_codigo`, `plan_nombre` | Plan actual de la empresa (el que se restringió) |
| `tope_usuarios`, `cuota_mcp`, `periodo` | Valores **de hoy** del plan, para el texto "ahora permite…" |
| `persona_email`, `persona_nombre` | Persona invitada (nombre y apellido; si no hay, el correo) |
| `invitacion_vence` | Vencimiento de la invitación vigente |

## Decisiones menores tomadas (para revisar)

1. **El resumen junta las cuatro lecturas en una sola fila.** Es lo que pide el plan para no sumar
   llamadas al tablero: plan, lugares, pedido y cuota viajan juntos. No reutiliza `/plan`, `/lugares`,
   `/pedido-pendiente` ni `/cuota` (los tres primeros siguen existiendo tal cual).
2. **Los lugares se cuentan igual que en `getEmpresaLugares`:** membresías de `seg.memberships_users`
   cuyo estado no es `baja`. Se suman las membresías en estado `invitado` como
   `invitaciones_sin_aceptar`, que es lo que muestra la tarjeta Lugares.
3. **El pedido pendiente es el último** (`order by pedido_id desc limit 1`). Si no hay, las claves
   vuelven vacías o en 0 y el módulo no dibuja la línea.
4. **La cuota no se inventa cuando REQ-011 no está desplegado.** `seg.cuota_periodos` existe desde
   REQ-004, pero REQ-011 todavía no abre períodos ni escribe consumos. Sin período en curso,
   `cuota_hay_periodo = "false"` y el módulo muestra **"—"**. La consulta ya está lista para cuando
   REQ-011 escriba datos, sin tocarla. *Supuesto mío, de sentido común.*
5. **Ilimitado y "sin IA" se deciden por banderas y no por el 0.** El plan puede tener `cuota_mcp`
   nulo (ilimitado) o 0 (sin IA); con un solo número los dos casos se confunden. Por eso van
   `ia_ilimitado` e `ia_sin_ia`, y lo mismo `lugares_ilimitado` para el tope nulo.
6. **La fecha de la cuota viaja en UTC**, igual que `seg.cuota_periodos`, y el módulo la pasa a
   `zona_horaria_cuotas` al mostrarla (mismo criterio que las Tareas 3 y 5).
7. **Los avisos del recurso son solo los que salen de la actividad:** funcionalidad quitada del plan
   actual, plan editado del plan actual e invitaciones sin aceptar de los últimos 30 días. Los avisos
   de estado (cuota agotada, vencimiento próximo, plan vencido y tope alcanzado) **no se duplican
   acá**: el Contexto (Tarea 10) los arma con el resumen, como dice la sección "Avisos" del
   requerimiento ("un solo cálculo en el módulo"). Así la regla queda en un solo lugar y la prueba de
   contrato no fija dos veces el mismo texto.
8. **`plan.editar` incluye todas las ediciones del plan actual, no solo las restrictivas (F2 del
   impacto).** La auditoría de REQ-005 no guarda el tope ni la cuota anteriores/nuevos, así que no se
   puede saber si una edición bajó el tope. Se devuelven todas las ediciones de los últimos 30 días
   con el tope/cuota **de hoy** y el módulo decide el texto. **Límite conocido:** una edición que no
   cambió el tope también puede generar el aviso. Queda para la decisión funcional de Rodolfo (F2:
   agregar los valores a la auditoría o sacar el aviso).
9. **La invitación se toma del último enlace sin usar de los últimos 30 días** (`seg.tokens`), y no de
   la fila de auditoría. Así se muestra la fecha de envío y el vencimiento reales, y al reenviar la
   invitación el aviso pasa a mostrar la fecha nueva. Si la membresía ya no está `invitado` (se
   aceptó, se baneó o se dio de baja), el aviso desaparece. El corte de 30 días se mide en **UTC**,
   igual que las fechas de la base.
10. **El texto de la funcionalidad sale de `seg.menues`** (`modulo.opcion` = identificador de la
    auditoría). Si la opción ya no existe en el catálogo, se muestra el identificador, nunca vacío.
11. **Las restricciones se atan al plan que la empresa tiene hoy**, igual que la Actividad de la
    Tarea 3 (F7): si la empresa cambia de plan, las restricciones del plan anterior dejan de
    mostrarse. Es el supuesto de ADM-UC-214.
12. **Orden de los avisos:** del más nuevo al más viejo. El "plan vencido primero" que pide
    ADM-UC-216 lo aplica el Contexto, que es quien conoce ese aviso.

## Cómo se verificó

- XML del `.dbs`: bien formado; las consultas `getEmpresaResumen` y `getEmpresaAvisos` y los recursos
  `GET /empresa/{empr_id}/resumen` y `GET /empresa/{empr_id}/avisos` existen.
- Prueba de contrato DocTest nueva (`ADM-UC-215-216.inicio-avisos.spec.ts`): **12/12 en verde**.
- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **0 problemas** (213 casos revisados).
- `./mvnw clean install`: **BUILD SUCCESS** (con los avisos que ya traía el proyecto:
  `querysServicios.sql` y `identity/dnato-public-key.pem`; no frenan el build).
- Las cuatro pruebas de contrato de REQ-013 juntas (Tareas 3, 4, 5 y 6): **44/44 en verde**.
- `npm run doctest -- --entorno local`: **rojo en el ingreso, antes de ejecutar las pruebas**:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila
  local (BPM + MI) caída, el riesgo ya anotado en el plan. La prueba nueva se corrió aparte, sin
  login, y dio 12/12 en verde.

## Pendiente / límites

- No se pudieron hacer los `curl` del resumen y de cada aviso contra el MI local: la pila (BPM + MI)
  no está levantada. Quedan para la Tarea 9/10, cuando existan las pantallas y el Contexto.
- Los avisos de estado (cuota, vencimiento, plan vencido, tope) son la **Tarea 10** (Contexto), con
  los datos de este resumen. La pieza de cuota espera a REQ-011 "Hecho".
- El aviso "plan restringido" queda limitado por **F2** (no se sabe si la edición fue restrictiva);
  la decisión funcional es de Rodolfo.
- La prueba funcional de ADM-UC-215 y ADM-UC-216 en pantalla es la **Tarea 11**.
