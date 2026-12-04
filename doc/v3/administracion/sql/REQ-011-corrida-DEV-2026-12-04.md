# REQ-011 — Corrida del script de base en DEV (2026-12-04)

## Ambiente

- PostgreSQL **11.18**, `10.142.0.13:5432`, base `tools_prod_t` (DEV), usuario `postgres`.
- Ejecutado con `psql` equivalente vía PHP PDO (`pgsql`).

## Qué se corrió

- `doc/v3/administracion/sql/REQ-011-cuota-agente.sql` → **OK** (idempotente, en una transacción).
- Vuelta atrás: escrita y revisada; **no** se ejecutó para no dejar sin funciones el ambiente (se probó
  que el script es idempotente y se volvió a correr sin efecto).

## Verificación de estructura

Columnas nuevas confirmadas:

- `seg.cuota_periodos`: `plan_id`, `aviso_umbral`, `aviso_total` (además de las de REQ-004).
- `seg.consumos_mcp`: `periodo_id` (la persona sigue en `usuario`).

Funciones nuevas confirmadas en `seg`: `consumir_cuota`, `periodo_de`, `renovar_cuotas`,
`recalcular_periodo`.

## Prueba funcional de `seg.consumir_cuota` (transacción con datos sintéticos, rollback)

Empresa `MinTest_SJ` (empr_id 187, plan Free: 40 por semana, renueva lunes), persona
`admin@mintest-sj.local`, herramienta `man_get_equipos`.

| Caso | Resultado |
|---|---|
| 1.ª llamada | `ok`, `restantes` 39, `fin_periodo` 2026-12-07 03:00 UTC |
| 2.ª llamada | `ok`, `restantes` 38 |
| herramienta fuera del plan (`man_get_ots`) | `fuera_plan` 403 |
| persona ajena (`nadie@x.com`) | `sin_acceso` 401 |
| al llegar al tope (40/40) | `sin_cuota` 429 con el mensaje completo ("… Se renueva el lunes 07/12 a las 00:00 …") |
| con 5 bonificadas | `ok`, `restantes` 4 |
| avisos | `aviso_umbral = pendiente` al pasar el 80 %; `aviso_total` en `no` porque no llegó al total |

El período se abrió al vuelo (2026-11-30 → 2026-12-07, lunes 00:00 San Juan = 03:00 UTC). El descuento
es atómico (una sola sentencia `UPDATE … WHERE consumidas < cuota + bonificacion`).

## Observaciones

- **Dato de DEV, no de código:** ningún plan tiene las herramientas MCP cargadas en
  `seg.planes_funcionalidades` (solo ALM). Por eso, sin configurar el plan, R5 responde `fuera_plan` —
  es el comportamiento correcto. Para el camino `ok` hay que cargar las tools en el plan (configuración de
  REQ-005 / dato de operación).
- **Pendiente:** la prueba de concurrencia explícita (20 pedidos simultáneos, CP-81) y la medición de
  tiempo (< 50 ms) no se corrieron en esta pasada; quedan para la verificación de la Tarea 3.
