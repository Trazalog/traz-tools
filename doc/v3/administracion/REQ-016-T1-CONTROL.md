# REQ-016 · Tarea 1 — Control de la migración (`seg.migracion_scripts`)

> **Estado:** implementada el 2026-12-12, **sin commit** (lo decide Pablo). Corresponde a la Tarea 1
> del plan (`requerimientos/REQ-016-administracion-migracion-completa.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo y Rodolfo
> las revisen. No reemplaza al plan: lo complementa.

## Qué se agregó

| Archivo | Qué es |
|---|---|
| `doc/v3/administracion/sql/REQ-016-control.sql` | Paso 0 del orden: crea `seg.migracion_scripts` (cambio aditivo, idempotente, sin vuelta atrás). |
| `doctest/tests/e2e/specs/adm/ADM-UC-271.control-migracion.spec.ts` | Prueba DocTest de contrato del script (9 pruebas), etiqueta `@ADM-UC-271`. |
| `doctest/catalogo/adm/ADM-UC-271.yaml` | Se declaró el `derivados.test_e2e` que apunta al spec nuevo. |

No se tocó ningún script de REQ-004 a REQ-015, ni el submódulo `traz-comp-adm`.

## La tabla

| Columna | Tipo | Para qué |
|---|---|---|
| `script` | `varchar(200) NOT NULL PRIMARY KEY` | Nombre del archivo; una fila por script. |
| `requerimiento` | `varchar(20) NOT NULL` | Quién lo definió (por ejemplo `REQ-004`). |
| `fecha` | `timestamp NOT NULL DEFAULT (now() AT TIME ZONE 'utc')` | Última ejecución, en UTC. |
| `resultado` | `varchar(10) NOT NULL` + CHECK `ok`/`error` | Si terminó bien o se cortó. |
| `detalle` | `text` (opcional) | Qué hizo o el texto del error. |
| `usuario` | `varchar(100) NOT NULL DEFAULT current_user` | Usuario de base que lo corrió. |

Sin claves foráneas y sin dependencias de `core`, `dnato` o `sta`: tiene que poder correrse antes que
todo el resto del orden.

## Decisiones menores tomadas (para revisar)

1. **`script` es clave primaria, no un `UNIQUE` aparte.** La unicidad por script queda garantizada por
   la base y el ejecutor puede hacer `INSERT ... ON CONFLICT (script) DO UPDATE` al reintentar. *Supuesto
   mío, de sentido común: el plan dice "única por script" pero no dice si es PK o UNIQUE.*
2. **`fecha` es `timestamp` UTC sin zona (no `timestamptz`).** Es la misma convención que `seg.accesos` y
   `seg.auditoria` (REQ-004/REQ-013): el registro no cambia de sentido según la zona del servidor.
3. **`usuario` por defecto es `current_user` (usuario de base).** El script se corre por terminal, no
   desde Tools, así que no hay correo de sesión que guardar. *Supuesto mío: el plan dice "usuario (de
   base)".*
4. **`resultado` tiene CHECK `ok`/`error`.** Evita que un ejecutor distinto invente estados y rompa la
   consulta del orden. Es la única restricción además de la clave.
5. **`detalle` queda nulo cuando no hay nada que informar.** No se guarda texto vacío.
6. **No se agregó un índice por `fecha`.** La tabla tiene ~22 filas (una por script); la clave primaria
   alcanza para buscar el script y leer el registro completo es un recorrido trivial.
7. **No se agregó una función `seg.registrar_migracion(...)`.** El plan dice que el control vive en el
   ejecutor, no dentro de cada script; esta tarea solo crea la tabla.
8. **No lleva archivo de vuelta atrás.** Es un registro histórico: borrarlo haría perder qué se corrió y
   en qué orden, que es lo que ADM-UC-271 pide auditar. La prueba verifica que el archivo no exista.
9. **`CREATE TABLE IF NOT EXISTS` + comentarios idempotentes.** Si la tabla ya existe, la estructura no
   cambia; los `COMMENT ON` vuelven a dejar el mismo texto.

## Cómo se verificó (solo esta tarea)

- `node scripts/pw.mjs --grep "@ADM-UC-271"` en `doctest/`: **9 pasan, 0 fallan** (1,2 min; incluye el
  ingreso previo de las empresas de prueba).
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- `npm run typecheck`: **sin errores**.

## Pendiente (no ejecutado en esta máquina)

La Tarea 1 del plan también pide **correr el script en una copia de DEMO dentro de una transacción**, con
un `INSERT`/`SELECT` de prueba y `rollback`. En esta máquina no hay `psql` ni acceso a la copia de DEMO, así
que la verificación quedó en el contrato del script. La corrida real corresponde al cierre (Tarea 8) o a
quien tenga acceso a la copia, con el documento de orden de la Tarea 5.

> ⚠️ La prueba DocTest es de contrato (lee el `.sql`), igual que las de ADM-UC-213 y ADM-UC-231 en sus
> primeras tareas. La corrida real contra la base se completa cuando exista el orden y la copia (Tareas 5
> a 8).
