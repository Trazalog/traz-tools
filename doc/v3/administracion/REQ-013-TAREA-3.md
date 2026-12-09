# REQ-013 · Tarea 3 — DataService de Auditoría y Actividad

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la Tarea 3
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
| `GET /consola/auditoria` | `getConsolaAuditoria` | Consola → Auditoría (ADM-UC-210) |
| `GET /empresa/{empr_id}/actividad` | `getEmpresaActividad` | Portal → Actividad (ADM-UC-214) y datos que recorre ADM-UC-211 |

Los dos son **solo lectura**: no hay `INSERT`, `UPDATE` ni `DELETE` sobre `seg.auditoria`.

## Contrato de los recursos

### `GET /consola/auditoria`

| Parámetro | Qué recibe | Cómo se interpreta |
|---|---|---|
| `empresa` | `empr_id` | `""` o `"0"` = todas las empresas |
| `grupo` | `"plan.*"`, `"plan"`, `"miembro.*"`, … | Prefijo de acción; se descarta el `*` y se compara `accion like 'plan.%'` |
| `persona` | texto | Parte de `quien` **o** de `identificador` (la historia completa del supuesto de ADM-UC-210) |
| `desde` | `YYYY-MM-DD` | Inclusivo |
| `hasta` | `YYYY-MM-DD` | Inclusivo (se compara contra `hasta + 1 día`) |
| `pagina` | número | 1 por defecto |
| `limite` | número | 50 por defecto; **0 = sin paginar** (exportación) |

Devuelve una fila por registro con `auditoria_id`, `fecha`, `quien`, `empr_id`, `empresa`, `accion`,
`entidad`, `identificador`, `detalle`, `empresas_afectadas` y `total`.

### `GET /empresa/{empr_id}/actividad`

| Parámetro | Qué recibe | Cómo se interpreta |
|---|---|---|
| `empr_id` | `empr_id` de la **sesión** | Obligatorio; el controlador nunca debe tomar el del navegador |
| `filtro` | texto | `""`/`"todas"`, `"usuarios"`, `"menus"`, `"plan"` o `"funcionalidades"` |
| `desde` / `hasta` | `YYYY-MM-DD` | Opcionales, inclusivos |
| `pagina` | número | 1 por defecto |
| `limite` | número | 50 por defecto; el tablero pide **5** y la exportación **0** |

Devuelve `auditoria_id`, `fecha`, `quien`, `quien_nombre`, `superusuario`, `accion`, `entidad`,
`identificador`, `detalle` y `total`.

## Decisiones menores tomadas (para revisar)

1. **50 filas por página.** La maqueta no fija el tamaño. Se eligió 50 y `limite = 0` para exportar
   todo el filtro sin una segunda consulta. *Supuesto mío, de sentido común.*
2. **La empresa y el grupo aceptan vacío o `"0"` como "todas".** Así el módulo puede mandar el valor
   del selector sin traducirlo.
3. **Persona = coincidencia parcial sobre `quien` o `identificador`.** Es lo que pide la maqueta
   ("🔍 usuario" y "ana@"). Quien no tenga correo (por ejemplo `proceso`) se puede buscar igual.
4. **Las fechas salen en UTC** con formato `YYYY-MM-DD HH24:MI:SS`; el módulo las pasa a
   `zona_horaria_cuotas` al mostrarlas (igual que el resto del módulo). El filtro `desde`/`hasta` se
   aplica sobre el valor UTC guardado. Si más adelante se quiere filtrar por día local exacto, el
   módulo tiene que mandar los extremos ya convertidos a UTC.
5. **El total viaja en cada fila** (`count(*) over()`). Evita una segunda consulta para el pie y el
   CSV. Si la página pedida queda fuera del rango, no hay fila y no hay total; el módulo puede mostrar
   la página anterior.
6. **Actividad: la empresa sale del `empr_id` que recibe el recurso** (el controlador lo toma de la
   sesión). Si la empresa no existe o está dada de baja, no devuelve filas.
7. **Restricciones del plan actual:** se suman las filas con `empr_id` nulo cuyo
   `detalle->>'plan_id'` es el plan de hoy (`plan.funcionalidad.quitar`) o cuyo `identificador` es el
   código del plan de hoy (`plan.editar`). Si la empresa cambia de plan, las restricciones del plan
   anterior dejan de mostrarse, como dice el supuesto de ADM-UC-214 (F7 del análisis de impacto).
8. **`plan.editar` no distingue si fue restrictivo** (F2 del impacto). La consulta incluye **todas**
   las ediciones del plan actual y el módulo decide el texto. Queda pendiente la decisión funcional de
   Rodolfo: agregar los valores anteriores/nuevos a la auditoría (opción A) o sacar el aviso "plan
   restringido" (opción B).
9. **`empresas_afectadas` se calcula hoy, no históricamente** (F3 del impacto): para
   `plan.funcionalidad.quitar` se cuentan las empresas que **hoy** tienen ese plan. Si Rodolfo quiere
   el número del momento de la acción, hay que agregarlo al detalle en REQ-005 (opción B de F3).
10. **`quien_nombre` y `superusuario` vienen resueltos** para que el módulo no haga una llamada por
    fila. La regla "Trazalog" para superusuarios (y para `quien` sin correo, como `proceso`) queda en
    el módulo, que es quien arma el texto.
11. **No se reutiliza** `GET /consola/empresa/{empr_id}/auditoria` de REQ-008: ese recurso sigue
    igual, limitado a 30 filas.

## Cómo se verificó

- XML del `.dbs`: bien formado, con las dos consultas y los dos recursos.
- Prueba de contrato DocTest: **10/10 en verde** (`ADM-UC-210-211-214.auditoria-actividad.spec.ts`).
- `npm run validate:catalog`: **0 problemas**.
- `npm run typecheck`: sin errores.
- `./mvnw clean install`: **BUILD SUCCESS** (con los avisos que ya traía el proyecto:
  `querysServicios.sql` y `identity/dnato-public-key.pem`; no frenan el build).
- `npm run doctest -- --entorno local`: **rojo en el ingreso**, antes de ejecutar las pruebas:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila local
  (BPM + MI) caída, el riesgo ya anotado en el plan. La prueba nueva se corrió aparte, sin login, y
  dio **10/10 en verde**.

## Pendiente / límites

- No se pudieron hacer los `curl` de cada filtro contra el MI local: la pila local (BPM + MI) no está
  levantada. Queda para la Tarea 7/8, cuando exista la pantalla y un entorno con MI.
- F2 y F3 necesitan la decisión funcional de Rodolfo antes de la Tarea 6 (avisos).
- `plan.editar` restrictivo y `empresas_afectadas` históricas no se pueden resolver solo con la
  auditoría actual.
