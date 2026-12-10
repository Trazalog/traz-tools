# REQ-014 · Tarea 2 — Función de base `seg.ejecutar_carga`

> **Fecha:** 2026-12-09 · **Repositorio:** `traz-tools` · **Rama:** `feature/req-014-cargas-masivas`
> **Estado:** hecha, sin commit (lo decide Pablo). **No se dejó aplicada en la base.**
> **Qué es:** la función nueva, aditiva, que envuelve la carga masiva de Tools en una sola sesión de
> base. No modifica tablas, procedimientos ni funciones existentes.

## Resumen para Pablo

- ✅ La función nueva está escrita y probada en una transacción contra la base de DEV/DEMO: carga
  válida, fila con error (no carga nada), entidad desconocida (no ejecuta nada), archivo inexistente,
  conteo de respaldo y vuelta atrás.
- 📄 Los dos scripts están en `doc/v3/administracion/sql/REQ-014-ejecutar-carga.sql` y
  `...-vuelta-atras.sql`. La corrida real quedó en `.../REQ-014-corrida-2026-12-09.md`.
- 🧪 La prueba DocTest es de **contrato** (lee los scripts y verifica la firma, el catálogo, el
  historial, la limpieza y la vuelta atrás), como la de ADM-UC-213. La prueba E2E de la pantalla es
  Tarea 8 y la funcional completa, Tarea 10.
- 🧩 **Ajuste de la Tarea 6:** la función ahora devuelve también `sotr_ids`, porque el paso de
  solicitantes de transporte del módulo necesita saber qué solicitantes acaba de crear. Sin ese dato
  no podía crearles la empresa ni pegarles el `empr_id`. Es una clave **nueva** en el JSON de una
  función nueva que todavía no se aplicó en la base; no cambia nada existente.
- ⚠️ Sigue abierta la puerta de la Tarea 1: **Solicitantes de Transporte carga fila por fila**. La
  función lo informa como `parcial`, pero no puede deshacer lo que el procedimiento ya insertó. Hace
  falta la decisión de Rodolfo antes de ofrecer esa entidad en la pantalla.
- 🚫 No se hizo commit y no se aplicó el SQL en la base.

## Qué hace la función

`seg.ejecutar_carga(p_entidad, p_archivo, p_empr_id, p_email)` devuelve **texto JSON** y, en una sola
sesión de base:

1. busca el procedimiento en `sta.entidades_negocio` por **nombre de entidad** y motor `postgresql`;
2. si no está, devuelve `entidad_desconocida` **sin ejecutar nada ni escribir en el historial**;
3. llama a `sta.ejecutar_carga_masiva(procedimiento, archivo, empr_id)` **sin modificarla**;
4. lee `temp_log_messages` y arma el detalle;
5. guarda la fila en `seg.cargas_resultados` (empresa, usuario, entidad, fecha, filas ok/error, detalle);
6. limpia `temp_log_messages` y devuelve resumen y detalle.

Contrato de salida:

```json
{
  "estado": "ok | error | parcial | entidad_desconocida",
  "mensaje": "texto listo para mostrar",
  "carga_id": 123,
  "filas_bien": 2,
  "filas_error": 0,
  "detalle": [{"fila": 1, "nivel": "ERROR", "mensaje": "..."}],
  "sotr_ids": "41, 42"
}
```

`sotr_ids` viene vacío salvo en Solicitantes de Transporte. Lo usa la Tarea 6 para el paso que crea
una empresa por solicitante.

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| Devuelve **texto JSON**, no `TABLE` | Es el patrón que ya usa `ADMDataService` para las funciones de `seg.*` (`select ... as resultado`). T4 lo expone como un escalar y el módulo lo decodifica. |
| `fila` es el **orden del mensaje** en `temp_log_messages`, no la fila del Excel | Los procedimientos de la base no informan el número de fila de la planilla. Inventar un número sería peor que decir qué es. |
| Si el resultado dice `Fallidos > 0`, el estado es **`parcial`** | Queda como red de seguridad para cualquier procedimiento que todavía se trague un error. Desde el 2026-12-12 Solicitantes de Transporte es todo o nada y ya no usa esta rama. |
| Si el procedimiento devuelve `boolean`, `filas_bien` se cuenta por las **filas del archivo** | Herramientas y Stock no informan cantidades; sin esto el historial diría 0 ok. |
| La función es **SECURITY INVOKER** (sin `SECURITY DEFINER`) | El DataService se conecta como `postgres`; no hace falta escalar privilegios. Si más adelante se usa con un rol acotado, se ajustan los permisos en la migración. |
| El intento con archivo o empresa faltante **sí queda en el historial** | Es una carga de una entidad válida; el requerimiento pide que cada carga quede registrada. La entidad desconocida no queda (no se ejecuta nada). |
| Se agrega **`sotr_ids`** al JSON de salida (Tarea 6) | El paso de solicitantes de transporte necesita los IDs que devuelve el procedimiento. Se extraen del texto de `v_resultado` y se devuelven aparte; **no** se guardan en el historial. |

## Cómo se verifica

- **Prueba de base:** `doc/v3/administracion/sql/REQ-014-corrida-2026-12-09.md` (transacción con
  rollback; 7 casos, todos en verde).
- **Prueba DocTest de contrato:** `doctest/tests/e2e/specs/adm/ADM-UC-231-234.funcion-carga.spec.ts`
  (12 pruebas, 12 en verde). Declarada en `derivados.test_e2e` de ADM-UC-231 y ADM-UC-234.
- **TypeScript:** `npm run typecheck` sin errores.
- **Catálogo:** `npm run validate:catalog` → 213 casos, 0 problemas.
- **Regresión:** `npm run doctest -- --entorno local` (resultado real en el reporte final).

## Pendientes que hereda esta tarea

1. **Tarea 4:** `POST /carga` en `ADMDataService.dbs` con `select seg.ejecutar_carga(:entidad,
   :archivo, :empr_id, :email) as resultado`. La empresa y el correo salen de la sesión.
2. **Tarea 6:** ✅ toma `sotr_ids` de esta función para el paso de solicitantes. **Tarea 8:** decidir
   cómo se muestra `estado = parcial` (Solicitantes de Transporte) y cómo se rotula `fila` en el
   resultado.
3. **Tarea 10:** la prueba E2E completa de ADM-UC-231/234; la de esta tarea es solo de contrato.
4. **Puerta de la Tarea 1: resuelta el 2026-12-12.** `sta.bulkload_solicitantes_transporte` pasó a
   todo o nada con `sql/REQ-014-solicitantes-todo-o-nada.sql`; ya no se informa `parcial` para esa
   entidad.

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura del SQL + 2 ajustes menores (detalle y vuelta atrás), sin rehacer |
| Escalamientos | 0 (la decisión de Solicitantes sigue pendiente de la Tarea 1, no se tomó acá) |
| Test-gap abiertos | 1: el detalle por fila no puede mostrar las 3 filas malas del ejemplo de ADM-UC-231 porque el procedimiento corta en el primer error |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 1 corrida completa (se informa el resultado real aparte) |
| Despliegues revertidos | 0 (no hubo despliegue) |
