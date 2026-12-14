# REQ-016 · Tarea 4 — Vuelta atrás de M-3

> **Estado:** implementada el 2026-12-12, **sin commit** (lo decide Pablo). Corresponde a la Tarea 4
> del plan (`requerimientos/REQ-016-administracion-migracion-completa.plan.md`).
>
> 🔴 **Puerta de aprobación:** la vuelta atrás deshace parte de M-3, que cambia filas existentes de
> `core.empresas` (núcleo). Se corre con la misma aprobación de Rodolfo que el script de ida y
> primero en una copia del ambiente, nunca directo en producción.
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo y Rodolfo
> las revisen. No reemplaza al plan: lo complementa.

## Qué se agregó

| Archivo | Qué es |
|---|---|
| `doc/v3/administracion/sql/REQ-016-plan-completo-vuelta-atras.sql` | Vuelta atrás de M-3: devuelve a "sin plan" solo las empresas que pasó la migración y siguen en "Completo". |
| `doctest/tests/e2e/specs/adm/ADM-UC-270.plan-completo.spec.ts` | 11 pruebas de contrato nuevas de la Tarea 4, etiqueta `@ADM-UC-270`. Las 20 de las Tareas 2 y 3 siguen igual. |

No se tocó ningún script de REQ-004 a REQ-015, ni el submódulo `traz-comp-adm`, ni el DataService.
El archivo de ida (`REQ-016-plan-completo.sql`) no cambió: la vuelta atrás va en un archivo aparte,
como el resto de los requerimientos.

## Qué hace

Devuelve a "sin plan" **solo** las empresas que cumplen las dos condiciones:

1. hoy están en el plan **"Completo"** (`plan_id` = el plan con `codigo = 'completo'`), y
2. tienen una fila de auditoría `empresa.cambiar_plan` con **origen `migracion`** (la que dejó la
   Tarea 3 al pasarlas).

Para esas empresas:

| Columna | Valor |
|---|---|
| `plan_id` | `NULL` (sin plan) |
| `estado_plan` | `'vigente'` (el valor por defecto con el que REQ-004 creó la columna) |
| `plan_vence` | `NULL` |
| `uso_plan_gratuito` | `false` (el valor por defecto con el que REQ-004 creó la columna) |

Al final informa cuántas empresas revirtió, cuántas quedaron en "Completo" sin auditoría de migración
(no se tocan) y cuántas migradas ya no estaban en "Completo". Si no existe el plan "Completo", avisa
que no hay nada que revertir y no hace nada.

## Decisiones menores tomadas (para revisar)

1. **No se borra el plan "Completo" ni sus funcionalidades.** El requerimiento dice "no borra el plan
   si alguna empresa lo eligió después"; acá se toma la versión más conservadora: **no se borra
   nunca**. Razones:
   - la Tarea 2 no audita la creación del plan, así que no hay forma de saber si lo creó M-3 o ya
     existía antes (borrarlo podría eliminar un plan del ambiente);
   - `seg.planes_funcionalidades` tiene `ON DELETE CASCADE`: borrar el plan se llevaría sus
     funcionalidades;
   - alguna empresa pudo haberlo elegido después (esa empresa no tiene auditoría `migracion` y el
     `UPDATE` no la toca; el plan tiene que seguir existiendo para ella).
   Si Pablo/Rodolfo quieren que la vuelta atrás borre el plan cuando no lo use ninguna empresa, hay
   que decidir antes cómo registrar quién lo creó (hoy no se audita).
2. **`estado_plan = 'vigente'` y `uso_plan_gratuito = false`, no `NULL`.** REQ-004 creó esas columnas
   `NOT NULL` con esos valores por defecto y M-3 solo cambia empresas sin plan, así que el estado
   anterior de esas columnas es el valor por defecto. La auditoría de la Tarea 3 guarda los valores
   **nuevos**, no los anteriores; no hay otro dato del que sacar el estado previo. `plan_vence` sí
   vuelve a `NULL` porque la columna lo admite.
3. **El predicado de la auditoría es el de la Tarea 3:** `accion = 'empresa.cambiar_plan'` y
   `detalle->>'origen' = 'migracion'` (el origen va dentro del JSON porque `seg.auditoria` no tiene
   columna `origen`).
4. **Se exige además `detalle->>'plan_id' = v_plan_id::text`.** Evita revertir por una auditoría
   vieja de otra migración con otro `plan_id` (por ejemplo, si el plan se recreó con otro
   identificador después de una vuelta atrás anterior). Se compara como texto para no romper si
   algún `detalle` no trae un número válido.
5. **La vuelta atrás no deja una fila de auditoría propia.** `seg.auditoria` es de solo inserción (el
   disparador de REQ-004 lo impide) y el requerimiento no pide auditar la vuelta atrás. El registro
   de que corrió queda en `seg.migracion_scripts` (lo maneja el ejecutor del orden, Tarea 5). Las
   filas de la migración quedan como historia: no se borran ni se modifican.
6. **El plan base (Free) no se toca.** Lo siguen necesitando las empresas nuevas del registro.
7. **Es idempotente.** La segunda corrida no encuentra empresas en "Completo" con auditoría
   `migracion` (ya quedaron sin plan): no cambia nada y solo deja el aviso.
8. **Las empresas migradas que después cambiaron a otro plan quedan como están.** El `UPDATE` exige
   seguir en "Completo"; el script las cuenta e informa por separado.

## Cómo se verificó (solo esta tarea)

- `node scripts/pw.mjs --grep "@ADM-UC-270"` en `doctest/`: **31 pasan, 0 fallan** (57,8 s).
  Son las 11 pruebas nuevas de la Tarea 4 más las 20 de las Tareas 2 y 3 que llevan la misma
  etiqueta; incluye el ingreso previo de las empresas de prueba del entorno local.
- `npm run typecheck`: **sin errores**.
- No se corrió la suite completa (se corre una sola vez al final, Tarea 7) ni pruebas de otros casos.

## Pendiente (no ejecutado en esta máquina)

La Tarea 4 del plan pide **correr la vuelta atrás en una copia de DEMO** y comprobar que las empresas
migradas vuelven a no tener plan y que la empresa con Free sigue en Free. En esta máquina no hay
`psql` ni acceso a la copia, así que la verificación quedó en el contrato del script y el resultado de
DocTest. La corrida real corresponde a quien tenga acceso a la copia, con el documento de orden de la
Tarea 5 y la aprobación 🔴 de Rodolfo.

> ⚠️ La prueba DocTest es de contrato (lee el `.sql` y verifica sus sentencias), igual que las de las
> Tareas 1 a 3. La corrida real contra la base se completa cuando exista el orden y la copia.
