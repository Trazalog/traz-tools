# REQ-016 · Tarea 6 — Script de verificación final (informe de solo lectura)

> **Estado:** implementada el 2026-12-12, **sin commit** (lo decide Pablo). Corresponde a la Tarea 6
> del plan ([`REQ-016-administracion-migracion-completa.plan.md`](../../../requerimientos/REQ-016-administracion-migracion-completa.plan.md))
> y cubre **ADM-UC-272**. El requerimiento es
> [`REQ-016-administracion-migracion-completa.md`](../../../requerimientos/REQ-016-administracion-migracion-completa.md);
> el script está en [`sql/REQ-016-verificacion.sql`](sql/REQ-016-verificacion.sql).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo y Rodolfo
> las revisen. No reemplaza al plan ni al requerimiento: los complementa.

## Qué se agregó

| Archivo | Qué es |
|---|---|
| `doc/v3/administracion/sql/REQ-016-verificacion.sql` | El script que arma el informe por ambiente: menú, plan, membresías, funcionalidades, superusuario, variables y herramientas del agente, y termina en "Ambiente listo" o "Ambiente no listo". |
| `doctest/tests/e2e/specs/adm/ADM-UC-272.verificacion.spec.ts` | Pruebas de contrato de la Tarea 6, etiqueta `@ADM-UC-272`. |

No se tocó ningún script de REQ-004 a REQ-015, ni el submódulo `traz-comp-adm`, ni el DataService, ni
el documento de orden de ejecución de la Tarea 5.

## Cómo se lee el informe

El script devuelve **una sola tabla** con cuatro columnas, ordenada para leer de arriba abajo:

| Columna | Qué dice |
|---|---|
| `seccion` | `INFORME`, `MENU`, `PLAN`, `MEMBRESIAS`, `FUNCIONALIDADES`, `SUPERUSUARIO`, `VARIABLES`, `HERRAMIENTAS` o `RESULTADO`. |
| `estado` | `ok`, `falta`, `justificada`, `sin_justificar` o el resultado final. |
| `referencia` | El usuario, la empresa o la clave a la que se refiere la fila. |
| `detalle` | El texto para leer (qué falta, qué diferencia y con qué motivo). |

Primero van **las siete verificaciones resumidas** (una fila `ok`/`falta` por cada una), después el
**detalle de cada diferencia o faltante**, y al final la fila `RESULTADO` con **"Ambiente listo"** o
**"Ambiente no listo"** y la lista de lo que falta.

Se corre con `psql` y se guarda **fuera del repositorio**, porque puede tener correos y nombres de
empresas:

```bash
psql -h <host> -p <puerto> -U <usuario> -d <base> -v ON_ERROR_STOP=1 \
  -f doc/v3/administracion/sql/REQ-016-verificacion.sql \
  > REQ-016-verificacion-<ambiente>-<AAAA-MM-DD>.txt
```

## Qué verifica

1. **Menú v2 = menú v3 (CP-M1):** para cada usuario con membresía activa, compara lo que hoy ve en
   Tools con las opciones `visible` del menú resuelto **predeterminado**. Es la comparación de REQ-009.
2. **Plan:** toda empresa de `core.empresas` tiene `plan_id` (también las dadas de baja, porque M-3 las
   migra).
3. **Membresías:** toda `(correo, "group")` de `seg.memberships_users` tiene fila en
   `seg.membresias_estado`, y se listan los `"group"` que no resuelven una empresa.
4. **Funcionalidades:** toda empresa activa (no eliminada y en estado `activa`) tiene al menos una fila
   `activa = true` en `seg.empresas_funcionalidades`.
5. **Superusuario:** `seg.users` tiene al menos una fila con `superusuario = true`.
6. **Variables:** están las 13 claves fijas (9 de RF-102, 3 de REQ-008 y `menu_resuelto_en_tools` de
   REQ-009) y los `precio_plan_<codigo>` que correspondan.
7. **Herramientas del agente:** las **25 herramientas** del contrato están en `seg.menues` con
   `tipo = 'tool_mcp'`, publicadas y no eliminadas.

## Decisiones menores tomadas (para revisar)

1. **La comparación de menú es una copia literal de REQ-009.** El script
   [`REQ-009-M8-comparacion.sql`](sql/REQ-009-M8-comparacion.sql) no se modifica ni se incluye con
   `\i`: se copian sus CTE y su consulta final, y se marcan con un comentario. Así el informe es **un
   solo archivo** y se puede guardar como texto sin depender de la ruta de otro script. *Decisión mía;
   el costo es que si REQ-009 cambia, hay que actualizar la copia.*
2. **Solo los tres motivos de CP-M1 justifican una diferencia de menú:** regla "todos los hijos",
   opción despublicada y membresía sin empresa. Cualquier otra diferencia queda como
   `sin_justificar` y **frena** el "Ambiente listo". Es la regla que fijó el plan; no se inventan
   motivos nuevos.
3. **La regla "todos los hijos" se detecta sola.** Si la opción es hija, no aparece habilitada en la
   vista vieja y el menú de hoy la muestra, es porque ningún hermano estaba habilitado: se marca
   `regla_todos_los_hijos`. No se marca una diferencia real de permisos.
4. **Las opciones despublicadas se listan aparte.** La comparación de REQ-009 filtra las publicadas,
   así que una opción que la vista vieja todavía devuelve y en el catálogo ya no está publicada no
   aparecería. Se agrega un chequeo que la lista como `opcion_despublicada`, solo si la raíz sigue
   visible en el menú viejo. *Decisión mía, para que el motivo de CP-M1 no quede invisible.*
5. **Las membresías sin empresa se listan en `MEMBRESIAS`,** con su motivo, y no se cuentan como
   faltante (son una diferencia justificada de CP-M1). La comparación por usuario no las puede ver
   porque no resuelven empresa.
6. **"Empresa activa" para funcionalidades** = `eliminado = false` y `estado = 'activa'` (si `estado`
   viniera nulo, se toma `activa`). Una empresa suspendida o dada de baja no se exige. *Decisión mía,
   de sentido común.*
7. **"Toda empresa tiene plan" incluye las dadas de baja.** M-3 las migra a propósito (supuesto de
   ADM-UC-270), así que la verificación las controla igual.
8. **`precio_plan_<codigo>` se exige a todos los planes que se venden.** La lista de RF-102 trae
   `precio_plan_{codigo}` como una clave con forma variable. Se controla para todos los planes activos,
   excepto el plan base y el plan "Completo": la Tarea 2 decidió que esos dos no tienen precio público
   y no llevan variable. La columna `seg.planes.precio` no se usa (REQ-005): el precio vive en la
   variable. *Decisión mía; si Rodolfo quiere precio para "Completo", primero hay que cambiar esa
   decisión.*
9. **La lista de herramientas del agente son las 25 del contrato** (`doc/api/trazalog-operaciones.yaml`,
   las mismas de M-2). Está escrita en el script a propósito: el script no puede leer el XML del
   agente desde la base. Si el agente suma una tool, hay que agregarla a la lista y volver a correr la
   verificación. *Decisión mía; el requerimiento dice "la lista del frente del agente", que hoy es
   esa.*
10. **El script no usa tablas temporales ni escribe nada.** Corre en `BEGIN; SET TRANSACTION READ
    ONLY;` y hace una sola consulta con CTE y `UNION ALL`. Así la comparación "base antes/después" de
    ADM-UC-272 es trivial: no hay ningún cambio.
11. **El informe no enciende `menu_resuelto_en_tools`.** Solo deja el veredicto; encenderla es una
    decisión de Rodolfo (REQ-009) y el corte final es REQ-018. *Está escrito en el encabezado del
    script.*
12. **El documento de orden de la Tarea 5 todavía marca el paso 22 como pendiente.** Ese documento se
    escribió antes de esta tarea; actualizarlo es parte del cierre (Tarea 7/8), no de la Tarea 6. Se
    deja anotado para que no se pierda.

## Cómo se verificó (solo esta tarea)

- `node scripts/pw.mjs --grep "@ADM-UC-272"` en `doctest/`: **20 pasan, 0 fallan** (1,2 min).
- La primera corrida dio **15 pasan, 5 fallan**: eran afirmaciones de la propia prueba de contrato
  (espacios al inicio del SQL normalizado y comillas de más en dos motivos), no del script. Se
  corrigieron las afirmaciones y la segunda corrida dio verde.
- No se corrió la suite completa: se corre una sola vez al final (Tarea 7), como pidió Pablo.

## Pendiente (no ejecutado en esta máquina)

- La corrida real del script **en una copia de DEMO con el orden completo** y la comparación de la
  base antes/después. En esta máquina no hay `psql` ni acceso a la copia; se completa en la Tarea 7,
  con la copia del ambiente.
- La lectura del informe por Rodolfo y la decisión de encender `menu_resuelto_en_tools`.
- La actualización del paso 22 en `REQ-016-orden-ejecucion.md` (Tarea 7/8).
- **Actualización (2026-12-12):** REQ-015 ya está unido a `develop` y su script `REQ-015-formularios.sql` está en el paso 17 del orden; ya no falta ningún script.
  `REQ-011-cuota-agente.sql` ya está terminado y está en el paso 16 del orden.

> ⚠️ La prueba DocTest es de **contrato** (lee el script y el documento, igual que las Tareas 1 a 5).
> La corrida real contra la base se completa con la copia del ambiente y el orden completo.
