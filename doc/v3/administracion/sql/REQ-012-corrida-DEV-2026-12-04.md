# REQ-012 — Corrida del script de base en DEV (2026-12-04)

## Ambiente

- PostgreSQL del entorno DEV (`tools_prod_t`, host `10.142.0.13:5432`), el mismo que usa el MI local
  de Pablo.
- Ejecutado con `psql` equivalente vía PHP PDO (`pgsql`).
- La tabla `seg.intereses` **ya existía** (REQ-004) con las columnas `interes_id`, `empr_id`,
  `usuario`, `modulo`, `opcion`, `fecha` y **sin** índice único. Tenía **0 filas**.

## Qué se corrió

1. `doc/v3/administracion/sql/REQ-012-visibilidad.sql` → **OK**.
2. `doc/v3/administracion/sql/REQ-012-visibilidad-vuelta-atras.sql` → **OK** (el índice desapareció).
3. Se volvió a aplicar el script → **OK** (idempotente).

## Verificación

| Momento | Índice `seg.intereses_unico_persona_funcionalidad` |
|---|---|
| Antes | no existía |
| Después de aplicar | `CREATE UNIQUE INDEX ... (empr_id, lower((usuario)::text), modulo, opcion)` |
| Después de la vuelta atrás | no existía |
| Aplicado de nuevo | presente |

Filas en `seg.intereses` al terminar: **0** (no se cargaron datos).

## Observaciones

- **Columna real:** `seg.intereses.usuario` (REQ-004), no `email` como proponía REQ-012. No se
  renombra; el recurso `POST /interes` escribe en `usuario` (misma decisión que REQ-011 con
  `seg.consumos_mcp.usuario`).
- **Duplicados previos:** no había. Si en otro ambiente hubiera, el índice falla y hay que decidir
  con el equipo qué fila conservar; el script no borra filas.
- **Concurrencia explícita:** la prueba de dos `POST /interes` simultáneos queda para la Tarea 4
  (necesita el recurso desplegado). El índice es la garantía de base.
