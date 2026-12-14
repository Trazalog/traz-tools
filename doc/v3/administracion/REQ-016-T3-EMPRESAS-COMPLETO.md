# REQ-016 · Tarea 3 — Empresas a "Completo" + auditoría (M-3, parte 2)

> **Estado:** implementada el 2026-12-12, **sin commit** (lo decide Pablo). Corresponde a la Tarea 3
> del plan (`requerimientos/REQ-016-administracion-migracion-completa.plan.md`).
>
> 🔴 **Puerta de aprobación:** esta tarea cambia filas existentes de `core.empresas` (núcleo). El script
> queda redactado y probado por contrato, pero **no se corre en ningún ambiente hasta que Rodolfo
> apruebe su análisis de impacto** (el requerimiento ya lo trae). Primero en una copia de DEMO, nunca
> directo en producción.
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo y Rodolfo
> las revisen. No reemplaza al plan: lo complementa.

## Qué se agregó

| Archivo | Qué es |
|---|---|
| `doc/v3/administracion/sql/REQ-016-plan-completo.sql` | Segunda parte de M-3, entre los marcadores `INICIO/FIN TAREA 3`: pasa a "Completo" las empresas con `plan_id` nulo y deja su auditoría. |
| `doctest/tests/e2e/specs/adm/ADM-UC-270.plan-completo.spec.ts` | 10 pruebas de contrato nuevas de la Tarea 3 (las 10 de la Tarea 2 siguen igual), etiqueta `@ADM-UC-270`. |

No se tocó ningún script de REQ-004 a REQ-015, ni el submódulo `traz-comp-adm`, ni el DataService.

## Qué hace el tramo nuevo

Toda empresa de `core.empresas` con `plan_id` nulo pasa al plan **"Completo"**:

| Columna | Valor |
|---|---|
| `plan_id` | el `plan_id` del plan con `codigo = 'completo'` |
| `estado_plan` | `'vigente'` |
| `plan_vence` | `NULL` (sin vencimiento) |
| `uso_plan_gratuito` | `false` |

Por cada empresa migrada deja **una** fila en `seg.auditoria`:

| Columna | Valor |
|---|---|
| `quien` | `current_user` (el usuario de base que corre el script) |
| `empr_id` | el de la empresa |
| `accion` | `empresa.cambiar_plan` |
| `entidad` | `core.empresas` |
| `identificador` | `empr_id` en texto |
| `detalle` | JSON con `origen = 'migracion'`, `plan_anterior = null`, `plan_nuevo = 'completo'`, `plan_id`, `estado_plan`, `plan_vence`, `uso_plan_gratuito` y `empresa` (nombre) |

Al final informa: cuántas empresas pasó, cuántas ya tenían plan (no se tocaron) y cuántas quedaron en
"Completo".

## Decisiones menores tomadas (para revisar)

1. **`quien = current_user`.** El requerimiento pide "quién = el usuario del script". El usuario real que
   corre el script en cada ambiente es el rol de base de la conexión, así que se registra ese, sin agregar
   un parámetro más al archivo. Si Pablo prefiere un texto fijo o un parámetro (`-v quien=...`), se cambia
   en una línea.
2. **El origen `migracion` va dentro de `detalle` (JSON), no en una columna.** `seg.auditoria` no tiene
   columna `origen`; no se inventó una. La vuelta atrás (Tarea 4) puede reconocer lo migrado con
   `accion = 'empresa.cambiar_plan' AND detalle->>'origen' = 'migracion'`.
3. **El `detalle` alcanza para la vuelta atrás.** Guarda `plan_anterior`, `plan_nuevo`, `plan_id` y las
   tres columnas de estado, además del nombre de la empresa, para que la Tarea 4 no dependa de adivinar.
4. **Las empresas dadas de baja también pasan** (`eliminado = true`), como dice el supuesto de
   ADM-UC-270: al recuperarlas ya tienen plan. Por eso el `UPDATE` no filtra por `eliminado`.
5. **El `UPDATE` y la auditoría van en una sola sentencia (CTE).** Si la auditoría falla, la transacción
   entera vuelve atrás: no queda una empresa migrada sin su fila de auditoría (que es justo lo que usa la
   vuelta atrás).
6. **Si el plan "Completo" no existe o está inactivo, el bloque corta con una excepción.** Es más seguro
   que asignar un plan inexistente o apagado, y respeta la regla "se para en el primer error" del orden
   único. Si el plan existe pero alguien lo desactivó, el mensaje dice que hay que activarlo en
   Consola → Planes.
7. **Solo se toca `plan_id` nulo.** Las empresas con plan (por ejemplo la del registro copiado, en Free)
   no cambian. La segunda corrida no encuentra empresas sin plan: no actualiza nada y no agrega
   auditoría.
8. **No recalcula cuota, no activa funcionalidades y no manda correos.** La cuota del plan "Completo" es
   ilimitada (nada que abrir); M-4 es la tarea de funcionalidades; no hay ningún envío en el tramo.
9. **Los marcadores `INICIO/FIN TAREA 3`** separan este tramo de las Tareas 2 y 4 dentro del mismo
   archivo, para que cada prueba verifique solo lo suyo.

## Cómo se verificó (solo esta tarea)

- `node scripts/pw.mjs --grep "@ADM-UC-270 M-3: empresas"` en `doctest/`: **10 pasan, 0 fallan** (1,1
  min), las 10 pruebas nuevas de esta tarea.
- `node scripts/pw.mjs --grep "@ADM-UC-270"` (el caso completo, que también cubre la Tarea 2): **20
  pasan, 0 fallan** (1,2 min). Incluye el ingreso previo de las empresas de prueba del entorno local.
- `npm run typecheck`: **sin errores**.
- No se corrió la suite completa (se corre una sola vez al final, Tarea 7) ni pruebas de otros casos.

## Pendiente (no ejecutado en esta máquina)

La Tarea 3 del plan pide **correrla en una copia de DEMO** y comprobar: (a) cuántas empresas pasó y que
no tocó las que ya tenían plan; (b) que la segunda corrida no tiene efecto ni agrega filas de auditoría.
En esta máquina no hay `psql` ni acceso a la copia, así que la verificación quedó en el contrato del
script y el resultado de DocTest. La corrida real corresponde a quien tenga acceso a la copia, con el
documento de orden de la Tarea 5 y la aprobación de Rodolfo.

> ⚠️ La prueba DocTest es de contrato (lee el `.sql` y verifica sus sentencias), igual que las de la
> Tarea 2 y de ADM-UC-271. La corrida real contra la base se completa cuando exista el orden y la copia.
