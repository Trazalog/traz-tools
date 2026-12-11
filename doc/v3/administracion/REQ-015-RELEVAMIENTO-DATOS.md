# REQ-015 · Relevamiento real de `frm.*` y de los datos (Tarea 1)

> **Qué es:** el retrato de la estructura real de `frm.*` y del estado de los datos, hecho con
> consultas de **solo lectura** antes de escribir el script aditivo (tarea 0 / F-5 del requerimiento).
> **Dónde se corrió:** `tools_prod_t` en **TEST/DEV `10.142.0.13`** (PostgreSQL 11.18), el
> 2026-12-12. **DEMO `10.142.0.11` no es alcanzable desde esta máquina**, así que no se pudo correr
> en DEMO ni en producción; queda anotado como freno **F-01** en
> [`REQ-015-SEGUIMIENTO.md`](REQ-015-SEGUIMIENTO.md).
> **Qué NO se hizo:** ningún `insert`, `update`, `delete`, DDL ni `pg_dump` que escriba en la base.
> **Entregables:**
> - [`sql/frm-schema-test-2026-12-12.sql`](sql/frm-schema-test-2026-12-12.sql): retrato del esquema.
> - [`sql/req015-salida-test-2026-12-12.json`](sql/req015-salida-test-2026-12-12.json): Q1 a Q6 y B1 a B10.

## 1. Estructura real del esquema `frm`

La base tiene **cuatro tablas** (`formularios`, `items`, `instancias_formularios`, `utl_tablas`) y
**cinco secuencias**. No hay funciones propias en `frm` salvo la del disparador de `info_id`.

### `frm.formularios`

| Columna | Tipo | Nulo | Default |
|---|---|---|---|
| `form_id` | `integer` | NO | `nextval(frm.formularios_form_id_seq)` |
| `nombre` | `varchar(45)` | SÍ | — |
| `descripcion` | `varchar(300)` | SÍ | — |
| `eliminado` | `smallint` | SÍ | `0` |
| `fec_alta` | `timestamp` | SÍ | `now()` |
| `usuario` | `varchar` | NO | `CURRENT_USER` |
| `empr_id` | `integer` | SÍ | — |

**Diferencia con el requerimiento:** `eliminado` es `smallint` (0/1), no booleano. El ABM **no lo
toca**: la baja lógica nueva usa la columna `estado`.

### `frm.items`

Columnas: `item_id` (PK, secuencia), `label`, `name`, `tipo_dato`, `valo_id`, `orden`, `variable`,
`form_id`, `fec_alta`, `eliminado` (boolean), `requerido` (boolean), `valor varchar(500)`,
`columna varchar(50)`, **`multiple` boolean default false**.

- `name`, `label`, `tipo_dato` y `valo_id` son `varchar` sin largo declarado.
- `form_id` tiene clave foránea a `frm.formularios`.
- **`multiple` existe**, como pedía el plan; también existe en `instancias_formularios`.

### `frm.instancias_formularios`

Columnas: `inst_id` (PK), `label`, `name`, `valor`, `tipo_dato varchar(50)`, `requerido`,
`valo_id`, `info_id integer default currval(...)`, `form_id`, `orden`, `variable`, `fec_alta`,
`eliminado boolean`, `valor4_base64 bytea`, `columna varchar(50)`, `multiple boolean`.

- El `info_id` lo asigna el disparador **de sentencia** `tg_increment_info_id`
  (`BEFORE INSERT ... EXECUTE PROCEDURE frm.increment_info_id_batch()`), con la secuencia
  `frm.instancias_formularios_info_id_batch_seq`.
- El ABM **no inserta respuestas** (la vista previa tampoco), así que no hay que tocar ese mecanismo.

### Disparadores, índices y restricciones

- Solo un disparador no interno: `tg_increment_info_id` en `instancias_formularios`.
- Índices: PK de cada tabla y `ix_bandeja_inst_form_info` sobre `(info_id::varchar)`.
- Restricciones: PK de cada tabla y `items_fk` (`items.form_id → formularios.form_id`).
- No hay `UNIQUE` sobre nombre ni sobre `(form_id, name)`: la unicidad que pide el requerimiento
  **se valida en la función nueva**, no existía antes.

## 2. Estado de los datos (B1 a B10)

### B1 · Formularios sin empresa (verificación §8.5)

**Cero** formularios con `empr_id IS NULL` en TEST/DEV. En esta base no hay que asignar formularios
de clientes a su empresa. **Falta correr B1 en DEMO y producción** (freno F-01).

### B2 · Formularios por empresa

| Empresa | Formularios | Eliminados |
|---|---|---|
| 1 | 27 | 0 |
| 777 (Yúdica) | 13 | 1 |
| 3 | 4 | 0 |
| 888 | 1 | 0 |
| 999 | 1 | 0 |
| **Total** | **46** | **1** |

### B3 · Inventario

46 formularios con sus campos activos. Los más grandes son "Registro Usuarios" (2 campos), "Detalles
Etapa" (8), "Uno de Barrera" (14) y "Recepción Neumático" (777, 4 activos). Hay formularios viejos con
campos dados de baja lógica (`eliminado = true`), que se conservan.

### B4 · Tipos de campo realmente usados (ítems activos)

| Tipo | Ítems |
|---|---|
| `input` | 65 |
| `select` | 21 |
| `textarea` | 15 |
| `image` | 13 |
| `radio` | 12 |
| `date` | 9 |
| `titulo3` | 5 |
| `file` | 5 |

El resto de los tipos del helper se usan menos; la paleta del constructor los ofrece todos.

### B5 · Anchos (`columna`) realmente guardados

31 valores distintos. Los más frecuentes: vacío (27), `col-sm12 col-md-6` (18),
`col-sm12 col-md-12` (17), `col-md-6 center-block` (13), `col-sm-12 col-md-12` (12),
`col-sm-12 col-md-6` (11), `col-md-12` (8), `col-sm-12 col-md-4` (8).

**Decisión:** el constructor guarda el mapeo del plan (Completo `col-md-12`, Mitad `col-md-6`, Un
tercio `col-md-4`). Al abrir un formulario viejo, se reconoce el ancho por el `col-md-*` que
contenga; al guardar, se normaliza. No se reescriben formularios que no se editen.

### B6 · Nombres internos repetidos

Un solo caso: formulario 54, `name` vacío en los ítems 105 y 144 (campos de diseño). La regla de
"nombre interno único" se aplica **solo a nombres no vacíos**; los ítems de diseño pueden repetir el
vacío. No hace falta corregir datos.

### B7 · Nombres de formulario repetidos en el mismo ámbito

| Ámbito | Nombre | Formularios |
|---|---|---|
| Empresa 1 | `formulario registro usuario` | 71, 72 |
| Empresa 777 | `recepción neumático` | 4, 35 |
| Empresa 777 | `vulcanizado en autoclave` | 3, 38 |

**No se corrigen** (son datos viejos y cambiarlos puede romper quien los busca por nombre). La regla
de unicidad se valida **al guardar**: un formulario nuevo o editado no puede repetir nombre en su
ámbito, pero los existentes se muestran y editan con su nombre actual.

### B8 · Qué pantalla usa qué formulario

Solo la empresa 1 tiene configuraciones de formularios:

| Empresa | Punto de uso | `form_id` | Formulario |
|---|---|---|---|
| 1 | `formulario_checklist_herramientas` | 78 | CheckList Herramientas |
| 1 | `formulario_entrega_materiales` | 76 | Entrega Materiales |
| 1 | `formulario_salida_herramientas` | 77 | Salida Herramientas |

No hay referencias rotas ni formularios de otra empresa. **La clave
`formulario_recepcion_herramientas` no existe y ningún código la lee**: la recepción de pañol usa
`formulario_salida_herramientas` (`traz-comp-pan/controllers/Movimientoherramientas.php:32,121,132`).
Por eso la carga inicial de `seg.formularios_puntos_uso` lleva **tres** filas y "Salida y recepción de
pañol" es una sola pantalla (freno F-04, ya previsto en el plan).

### B9 · Listas de opciones

Las listas se guardan en `core.tablas` con `tabla = '<empr_id>-<nombre>'` (el disparador
`core.set_tabla_id_trg` antepone el `empr_id`) y `tabl_id = tabla || valor`. Las globales van con
`empr_id` nulo y `tabla = '<nombre>'`.

- `frm.items.valo_id` guarda el **nombre sin prefijo** (por ejemplo `parches_yudica`).
- Tools resuelve las opciones con `empresa()."-".$id` (`Forms::obtenerValores`), así que **una lista
  global se ve vacía en Tools** hasta REQ-017 (F-1 prohibido). La vista previa del módulo sí la
  muestra y la marca "(global · en Tools se ve vacía)".
- Listas usadas: `parches_yudica` (5 ítems), `marca_yudica` (3), `medidas_yudica` (2),
  `banda_yudica` (2), `oficina_tecnica` (2); las de registro (`reg-como_enteraste`,
  `reg-actividad_empresa`, `reg-cantidad_empleados`) en la empresa 9000.

### B10 · Respuestas por formulario

| Formulario | Empresa | Respuestas | Filas |
|---|---|---|---|
| 1 · Registro Usuarios | 1 | 1.068 | 1.800 |
| 35 · Recepción Neumático | 777 | 454 | 2.798 |
| 2 · Detalles Etapa | 1 | 449 | 3.592 |
| 11 · Escaneo Documentación | 1 | 389 | 2.227 |
| 12 · Ingreso en Barrera | 1 | 309 | 4.103 |
| 69 · Acta Manual | 888 | 267 | 267 |
| 72 · Formulario Registro Usuario | 1 | 250 | 1.000 |
| 52 · SEIN- Pedido Trabajo | 3 | 132 | 747 |

El formulario 72 (autorregistro) tiene 250 respuestas: **no se puede editar su nombre interno ni el
tipo de sus ítems**, y en la Consola va en solo lectura.

## 3. Formulario del autorregistro

El alta de empresa usa `FORMULARIO_REGISTRO_ID = 72` (`traz-comp-adm/config/constants.php`), y sus
ítems (172 a 175) son los del formulario "Formulario Registro Usuario". **Se reusa esa constante**
en vez de crear `ADM_FORM_AUTORREGISTRO` (freno F-07): una sola fuente de verdad.

## 4. Diferencias contra el requerimiento y cómo se resuelven

| Punto del requerimiento | Realidad | Resolución |
|---|---|---|
| Cuatro claves de puntos de uso (maqueta) | Tres claves leídas por Tools; recepción comparte salida | Tres filas; una pantalla "Salida y recepción de pañol" |
| `frm.items.multiple` "hoy en ningún script" | Existe en la base | Se usa tal cual; el script aditivo no la crea |
| Nombre único de formulario | No hay restricción y hay repetidos viejos | Se valida por función al guardar; no se corrigen datos |
| Nombre interno único | Hay dos ítems con `name` vacío | Se ignoran los vacíos; el resto se valida |
| `eliminado` de formularios booleano | Es `smallint` | No se toca; la baja usa `estado` |
| Anchos `col-md-*` | Hay muchas variantes viejas | Se reconoce el `col-md-*` y se normaliza al guardar |
| Formularios sin empresa | Cero en TEST/DEV | Falta verificar DEMO/producción antes de desplegar |

## 5. Conclusión de la puerta T1

La estructura real **coincide** con lo que el plan necesita: `multiple` existe, el `info_id` se
asigna por disparador y el ABM no lo escribe, los largos son 45/300 y los puntos de uso son tres.

**La puerta queda abierta con una salvedad:** el retrato es de TEST/DEV, no de DEMO ni de producción.
Antes de aplicar el script hay que repetir B1 y B8 en DEMO y producción (freno F-01). Nada de lo
observado en TEST/DEV obliga a cambiar el diseño del script de la Tarea 2. El runbook con el orden de
despliegue y los chequeos de solo lectura listos para correr está en
[`doc/despliegue/req-015-formularios-demo.md`](../../despliegue/req-015-formularios-demo.md).
