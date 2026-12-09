# REQ-013 — Corrida del script de base en DEV (2026-12-09)

## Ambiente

- PostgreSQL del entorno DEV (`tools_prod_t`, host `10.142.0.13:5432`), el mismo que usa el MI local.
- Ejecutado con `psql` equivalente vía PHP PDO (`pgsql`), dentro de **una transacción** con `rollback`
  al final: no quedó ningún cambio en la base.
- Estado inicial: `seg.accesos` **no existía**; `seg.auditoria` tenía **173 filas** y solo su índice
  primario (`auditoria_pkey`). Zona horaria del servidor: **UTC**.
- `seg.users.email` es `varchar(100)` y `seg.auditoria.fecha` es `timestamp without time zone`, así que
  `seg.accesos` sigue esos tipos.

## Qué se corrió

1. `doc/v3/administracion/sql/REQ-013-actividad-auditoria.sql` → **OK** (11 sentencias).
2. Se insertó una fila de prueba en `seg.accesos` para comprobar el `DEFAULT` de la fecha.
3. Se volvió a aplicar el script de ida → **OK** (idempotente: no duplica índices).
4. `doc/v3/administracion/sql/REQ-013-actividad-auditoria-vuelta-atras.sql` → **OK** (borró la tabla y
   los seis índices).
5. Se volvió a aplicar la vuelta atrás → **OK** (idempotente).
6. Se reaplicó el script de ida → **OK**.
7. `rollback` de la transacción → la base quedó como estaba.

## Salida real

```text
auditoria filas antes: 173
seg.accesos antes: no existe
  auditoria_fecha_idx antes: no existe
  auditoria_empr_id_fecha_idx antes: no existe
  auditoria_accion_fecha_idx antes: no existe
  auditoria_quien_fecha_idx antes: no existe

== Aplicar ida ==
sentencias ejecutadas: 11
tabla seg.accesos: OK
  columna acce_id:bigint:NO:nextval('seg.accesos_acce_id_seq'::regclass)
  columna email:character varying:NO:
  columna empr_id:integer:NO:
  columna fecha:timestamp without time zone:NO:timezone('utc'::text, now())
  indice accesos_empr_id_fecha_idx: OK
  indice accesos_email_empr_id_idx: OK
  indice auditoria_fecha_idx: OK
  indice auditoria_empr_id_fecha_idx: OK
  indice auditoria_accion_fecha_idx: OK
  indice auditoria_quien_fecha_idx: OK
  insercion de prueba: acce_id=1 fecha=2026-12-09 12:33:46.859733

== Aplicar ida de nuevo (idempotencia) ==
sentencias ejecutadas: 11
  indice duplicado? no

== Aplicar vuelta atras ==
sentencias ejecutadas: 5
tabla seg.accesos: OK (borrada)
  indice accesos_empr_id_fecha_idx: OK (borrado)
  indice accesos_email_empr_id_idx: OK (borrado)
  indice auditoria_fecha_idx: OK (borrado)
  indice auditoria_empr_id_fecha_idx: OK (borrado)
  indice auditoria_accion_fecha_idx: OK (borrado)
  indice auditoria_quien_fecha_idx: OK (borrado)

== Aplicar vuelta atras de nuevo (idempotencia) ==
sentencias ejecutadas: 5

== Reaplicar ida ==
sentencias ejecutadas: 11
tabla seg.accesos: OK

== Despues del rollback ==
seg.accesos: OK (no quedo nada)
  indice accesos_empr_id_fecha_idx: OK (no quedo nada)
  indice accesos_email_empr_id_idx: OK (no quedo nada)
  indice auditoria_fecha_idx: OK (no quedo nada)
  indice auditoria_empr_id_fecha_idx: OK (no quedo nada)
  indice auditoria_accion_fecha_idx: OK (no quedo nada)
  indice auditoria_quien_fecha_idx: OK (no quedo nada)
auditoria filas despues: 173 (sin cambios)
```

## Verificación

| Momento | `seg.accesos` | Índices nuevos | Filas de `seg.auditoria` |
|---|---|---|---|
| Antes | no existía | ninguno | 173 |
| Después de aplicar | existe, 4 columnas | los 6 | 173 |
| Después de la vuelta atrás | no existe | ninguno | 173 |
| Aplicado de nuevo | existe | los 6 | 173 |
| Después del `rollback` | no existe | ninguno | 173 |

La fila de prueba se insertó **dentro** de la transacción y desapareció con el `rollback`: la tabla
quedó sin datos.

## Decisiones menores (para revisar)

- **Fecha UTC explícita:** `fecha timestamp NOT NULL DEFAULT (now() AT TIME ZONE 'utc')`, en vez de
  `now()` a secas. En DEV el servidor ya está en UTC y el resultado es el mismo, pero así la tabla
  cumple "fecha (UTC)" aunque un ambiente tenga otra zona. Se mantiene `timestamp without time zone`
  para no mezclar tipos con `seg.auditoria`.
- **Sin clave foránea a `core.empresas`:** igual que `seg.auditoria`. Una baja de empresa no debe
  bloquear el registro ni obligar a borrar historial.
- **Sin restricción de unicidad:** una persona puede entrar varias veces a la misma empresa en
  sesiones distintas. La deduplicación por recarga la resuelve la sesión de Tools (Tarea 10), como pide
  el plan.
- **Nombres de índices:** `<tabla>_<columnas>_idx`. Se verificó que no existieran antes en DEV.
- **La vuelta atrás borra `seg.accesos` con sus datos.** Es lo correcto para deshacer la funcionalidad,
  pero en un ambiente con uso real hay que respaldar la tabla antes (el script lo advierte).
- **Comentarios en la base:** se agregaron `COMMENT ON` para tabla y columnas. No cambian datos ni
  estructura; ayudan a quien consulte el esquema.
- **Prueba DocTest de la tarea:** `doctest/tests/e2e/specs/adm/ADM-UC-213.base-accesos.spec.ts` verifica
  el contrato del script (columnas, índices, idempotencia y vuelta atrás). La prueba funcional de
  ADM-UC-213 (registro del acceso y "Último acceso") va en la Tarea 11, cuando existan las Tareas 4 y
  10; no se puede probar por pantalla todavía porque nada usa `seg.accesos`.
