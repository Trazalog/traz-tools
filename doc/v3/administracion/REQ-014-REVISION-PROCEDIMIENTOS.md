# REQ-014 · Tarea 1 — Revisión de los procedimientos de carga contra la base

> **Fecha:** 2026-12-09 · **Repositorio:** `traz-tools` · **Rama:** `feature/req-014-cargas-masivas`
> **Qué es:** la puerta 🔴 de la Tarea 1 del plan. No se programó nada del módulo ni se cambió ningún
> procedimiento: solo se leyó la base, se comparó con el repositorio y se versionó la versión que vale.

> **Actualización 2026-12-12 — puerta resuelta:** Pablo aceptó dejar el procedimiento como está y
> que "Solicitantes de Transporte" quede con **carga parcial** informada. No se modifica ningún
> procedimiento; el resto de la pantalla sigue siendo todo o nada.

## Resumen para Pablo (lo que necesitás saber)

- ✅ Se revisaron los **4 procedimientos de Tools del catálogo** (PostgreSQL), el de Etapas de la misma
  familia (hoy fuera del catálogo) y **2 de AssetPlanner** (MariaDB), más las funciones que usan.
- 🔴 **Hay un procedimiento que carga fila por fila: `sta.bulkload_solicitantes_transporte`.** Las filas
  buenas quedan cargadas y las malas se cuentan. Eso choca con la regla “todo o nada” de REQ-014, así que
  **la puerta se frena acá**: hay que consultarle a Rodolfo antes de seguir con las tareas del módulo.
- ✅ Los otros 3 procedimientos del catálogo de Tools, el de Etapas y los 2 de AssetPlanner **sí son todo
  o nada** (por lectura de la definición; no se ejecutó ninguna carga en DEMO).
- 📄 Se versionó el retrato de la base en dos archivos nuevos. **No** se modificó ningún procedimiento, no
  se ejecutó SQL de escritura y **no se hizo commit** (lo decide Pablo).

## Qué se revisó y cómo

**Fuente (solo lectura):**

| Motor | Servidor | Base | Cómo se leyó |
|---|---|---|---|
| PostgreSQL 11.18 | `10.142.0.13:5432` | `tools_prod_t` | `pg_get_functiondef()` y catálogos del sistema |
| MariaDB 10.1.48 | `10.142.0.13:3306` | `assetv2` | `SHOW CREATE PROCEDURE` e `information_schema` |

> ⚠️ **Supuesto mío, a confirmar por Pablo:** el plan dice “base de DEMO”. La única base de Tools que este
> repositorio documenta y que el MI local usa es `tools_prod_t` en `10.142.0.13`, a la que varios
> documentos del repo llaman **DEV**. Es la que se usó (nunca producción). Si Pablo se refería a otra copia
> de DEMO, hay que repetir la lectura contra esa copia; el método y los archivos ya quedan listos.

Se leyó **la definición**, no se ejecutó ninguna carga ni se llamó a los procedimientos. El veredicto
“todo o nada / fila por fila” sale de cómo está escrito el manejo de errores y transacciones, no de una
corrida con datos reales.

## El catálogo hoy (`sta.entidades_negocio`)

| Entidad | Procedimiento | Motor | Plantilla |
|---|---|---|---|
| Artículos | `sta.bulkload_articulos` | postgresql | `ALM-Carga-masiva-artículos.xlsx` |
| Herramientas | `sta.bulkload_herramientas` | postgresql | `PAN-Carga-masiva-herramientas.xlsx` |
| Mantenimiento Articulos | `bulkload_articulos` | mariadb | `ASSET-articulos-carga_masiva.xlsx` |
| Mantenimiento Equipos | `bulkload_equipos` | mariadb | `ASSET-Equipos-carga_masiva.xlsx` |
| Solicitantes de Transporte | `sta.bulkload_solicitantes_transporte` | postgresql | enlace de Google Sheets |
| Stock Articulos | `sta.bulkload_alm_lotes` | postgresql | `ALM-stock-articulos.xlsx` |

No hay entidad “Usuarios” en la tabla (es del módulo, como dice el requerimiento) y no se agregó nada.

## Veredicto por procedimiento

| Procedimiento | ¿Todo o nada? | Evidencia |
|---|---|---|
| `sta.bulkload_articulos` | **Sí** | Bloque `BEGIN … EXCEPTION WHEN OTHERS` que envuelve el `COPY`, el cursor y los `INSERT`; ante cualquier error borra el staging sin procesar y **relanza**. PostgreSQL deshace todo lo insertado en el bloque. Además valida código, descripción, unidad, tipo y duplicados antes de insertar cada fila. |
| `sta.bulkload_herramientas` | **Sí** | Cuenta primero las filas con campos obligatorios vacíos y, si hay alguna, lanza excepción **antes de insertar**. Todo el cuerpo está en un bloque con `EXCEPTION` que limpia el staging y relanza. |
| `sta.bulkload_alm_lotes(p_archivo, p_empr_id)` | **Sí** | Lanza excepción si el artículo no existe, si el depósito no existe o si ya hay stock; el bloque de excepción limpia el staging y relanza. |
| `sta.bulkload_articulos_etapas` | **Sí** (con un matiz) | Bloque con `EXCEPTION` que limpia y relanza. Los `unique_violation` de cada fila se atrapan y se omiten: no deja filas a medias, pero **salta duplicados en silencio**. No está en el catálogo hoy. |
| `sta.bulkload_solicitantes_transporte` | **NO — fila por fila** 🔴 | Dentro del bucle, cada fila tiene su propio `BEGIN … EXCEPTION WHEN OTHERS`: suma `v_registros_fallidos`, guarda el error y **sigue con la próxima**. Las filas buenas quedan insertadas. Al final devuelve “Procesados / Exitosos / Fallidos”. |
| `assetv2.bulkload_articulos` (MariaDB) | **Sí** | `START TRANSACTION` antes del bucle, `COMMIT` al final y `EXIT HANDLER FOR SQLEXCEPTION` con `ROLLBACK`. |
| `assetv2.bulkload_equipos` (MariaDB) | **Sí** | Igual: transacción única, `ROLLBACK` ante excepción y `SIGNAL` si no puede traducir marca/sector/grupo/criticidad/área/proceso. |

### El freno: `sta.bulkload_solicitantes_transporte`

Es el procedimiento de la entidad **“Solicitantes de Transporte”**. Su forma de trabajo es explícitamente
parcial:

```sql
loop
    fetch ...;
    ...
    begin
        ... inserta el solicitante y sus tipos de residuo ...
    exception
        when others then
            v_registros_fallidos := v_registros_fallidos + 1;
            v_errores := v_errores || 'Error en CUIT ' || v_cuit_aux || ': ' || SQLERRM || '; ';
            PERFORM sta.insert_log_message('ERROR', ...);
    end;

    UPDATE sta.solicitantes_transporte
    SET procesado = TRUE, fec_proceso = NOW()
    WHERE cuit = v_cuit_aux;
end loop;
```

Consecuencias:

- Una planilla con 3 filas malas y 10 buenas termina con **10 solicitantes cargados** y 3 contados como
  error. Eso es exactamente lo que la regla 10 del requerimiento prohíbe.
- El `UPDATE … WHERE cuit = v_cuit_aux` marca como procesadas **todas** las filas del staging que tengan
  el mismo CUIT, no solo la que se acaba de leer (otro efecto lateral a tener en cuenta).
- La función de arriba (`sta.ejecutar_carga_masiva`) **no va a revertir** esas filas: el procedimiento no
  lanza excepción, así que para ella la carga terminó bien.

**Decisión (resuelta el 2026-12-12):** el requerimiento dice que si un procedimiento de la base carga
fila por fila, se para y se consulta. **Pablo aceptó la opción 3: dejar el procedimiento como está y aceptar
la carga parcial solo para esta entidad.** "Solicitantes de Transporte" queda disponible en la pantalla y
su resultado se informa como **`parcial`** (las filas buenas quedan cargadas y las malas se cuentan), a
diferencia del resto de las entidades, que son todo o nada.

Con esto **la puerta de la Tarea 1 queda cerrada** y el procedimiento
`sta.bulkload_solicitantes_transporte` **no se modifica**.

## Diferencias contra lo que hay en el repositorio

En `traz-tools` había **muy poco** versionado de esta familia:

| Objeto | En el repositorio | En la base | Diferencia |
|---|---|---|---|
| `sta.bulkload_articulos` | `database/sta/sta_objects.sql:31` | Función con columnas `codigo`, `descripcion`, `unidad_medida`, `tipo`, `punto_pedido`; valida duplicados y catálogos | **Muy distinta.** La del repo es un `PROCEDURE` viejo, con columnas `"Código"`, `"Descripción"`, `"U. Medida"`, `id` y `"Etapa"`; usa `COMMIT`/`ROLLBACK` dentro del cuerpo y no valida duplicados ni catálogos. No es la que corre en DEMO. |
| `sta.bulkload_articulos_etapas` | `database/sta/sta_objects.sql:130` | Función `boolean`, sin `COMMIT`, con limpieza y relanzamiento | Cambia el tipo (`PROCEDURE` → `FUNCTION`) y el manejo de transacción. El resto del cuerpo es casi igual. |
| `sta.bulkload_herramientas` | **No está** | Función `boolean` | Falta en el repo. |
| `sta.bulkload_solicitantes_transporte` | **No está** | Función `text`, fila por fila | Falta en el repo. |
| `sta.bulkload_alm_lotes` | **No está** | Dos sobrecargas (`2 args` y `1 arg`) | Falta en el repo. La de 1 argumento es legacy y está rota (`p_archivo` sin declarar); la que usa el catálogo es la de 2. |
| `sta.ejecutar_carga_masiva` | **No está** | Función `text`, `SECURITY DEFINER` | Falta en el repo. |
| `sta.insert_log_message`, `sta.calcula_*`, `sta.determinar_*`, `sta.obtener_*`, `sta.guarda_formulario_dinamico` | **No están** | Funciones usadas por los procedimientos | Faltan en el repo. |
| `assetv2.bulkload_articulos`, `assetv2.bulkload_equipos` | **No están** en este repo | Procedimientos MariaDB | Viven en el repositorio de AssetPlanner/DNATO, que no está montado acá. |

**Conclusión:** el repositorio estaba atrasado. La versión que vale es la de la base y es la que se
versionó. No se reemplazó `database/sta/sta_objects.sql` para no borrar el antecedente; el retrato nuevo
es el que debe tomarse como referencia de ahora en adelante.

## Lo que se versionó (archivos nuevos, sin commit)

| Archivo | Qué contiene |
|---|---|
| `database/sta/sta_procedimientos_demo_2026-12-09.sql` | Retrato de las 19 funciones de PostgreSQL revisadas: helpers, los 5 `bulkload_*` (con las dos sobrecargas de `bulkload_alm_lotes`), `insert_log_message` y `ejecutar_carga_masiva`. Generado con `pg_get_functiondef`, sin editar el cuerpo. |
| `_backend/database/scripts/assetplanner/REQ-014-procedimientos-carga-assetv2-2026-12-09.sql` | Retrato de `bulkload_articulos` y `bulkload_equipos` de MariaDB, generado con `SHOW CREATE PROCEDURE`. |

> ⚠️ **Pendiente:** el plan dice que los procedimientos de AssetPlanner se versionan en **su** repositorio.
> Ese repositorio no está montado en este workspace, así que el retrato quedó guardado acá como evidencia.
> Cuando Pablo lo tenga a mano, hay que copiarlo/commitearlo en el repositorio de AssetPlanner; no se
> commiteó nada en `traz-tools` (por pedido de Pablo).

## Observaciones que afectan a las tareas siguientes (no se cambiaron)

1. **`sta.ejecutar_carga_masiva` se traga las excepciones.** Su bloque interno `EXCEPTION WHEN OTHERS`
   arma el mensaje `ERROR: …` y **no relanza**. Para T2, `seg.ejecutar_carga` va a tener que interpretar
   el texto que devuelve (o llamar al procedimiento de otra forma) para saber si la carga falló. No es un
   cambio de T1, es una restricción de diseño para T2.
2. **La tabla temporal `temp_log_messages` la crea `sta.insert_log_message`.** Si una carga no llama a esa
   función (o falla antes), la lectura de logs puede no encontrar la tabla. T2 tiene que contemplarlo.
3. **`sta.ejecutar_carga_masiva` resuelve el procedimiento por nombre y exige dos argumentos**
   (`SELECT sta.<nombre>($1, $2)`). Con `bulkload_alm_lotes` eso elige la sobrecarga de 2 argumentos; la de
   1 argumento nunca se usa desde el catálogo.
4. **Hay un `sta.ejecutar_carga_masiva2` duplicado** (dos procedimientos, uno `SECURITY DEFINER`) que no
   usa nadie del catálogo. No se versionó porque no participa del circuito; si se quiere limpiar, es otra
   decisión.
5. **Las plantillas del catálogo apuntan a `http://localhost/...`** (y la de Solicitantes a un Google
   Sheets). Para T8, la descarga de plantilla en DEMO puede no funcionar tal como está. No se tocó.
6. **`bulkload_articulos` de MariaDB tiene un error de copiado:** en el `EXIT HANDLER` hace
   `ROLLBACK; DELETE FROM sta_equipos …` (debería ser `sta_articulos`). No se cambió. No afecta el
   veredicto todo o nada de los datos, pero deja filas de staging de artículos sin limpiar y el error se
   devuelve como un `SELECT`, sin `SIGNAL`.

## Cómo se verifica esta tarea (sin DocTest nuevo)

La Tarea 1 **no tiene flujo de usuario**, así que no lleva un caso nuevo de DocTest: su resultado
comprobable es este documento y el retrato versionado. Se corrieron las comprobaciones que sí aplican:

- lectura de la base en modo solo lectura (consultas de catálogo, sin escrituras);
- comparación objeto por objeto contra `database/sta/sta_objects.sql`;
- verificación de que las 21 definiciones del retrato están **textualmente** en las bases (19 de
  PostgreSQL y 2 de MariaDB): 21/21, sin diferencias;
- `npm run validate:catalog`: **213 casos, 0 problemas**;
- `npm run typecheck`: **sin errores**;
- `npm run doctest -- --entorno local` como regresión del repo.

**Resultado real de DocTest (corrida `2026-12-09_1514_regresion_local`, 177 minutos):**

| Total | Pasan | Errores conocidos | Fallas | Otro punto | Inestables | Salteadas |
|---|---|---|---|---|---|---|
| 422 | 305 | 12 | **39** | **15** | 1 | 50 |

La corrida quedó **en rojo**, pero por pruebas que **no tocan nada de REQ-014** (ni la pantalla, ni el
módulo, ni los procedimientos): hay fallas en ADM-UC-210/214/217/218 (REQ-013), DNATO-UC-001/008/015/
018-019 y en las suites de MAN y TAR. No se corrigió ninguna porque no son de esta tarea. El detalle
queda en el informe de la corrida y en el reporte final para Pablo.

> Lo que sí importa para T1: el catálogo valida, el TypeScript compila y el retrato coincide 21/21 con
> la base. La regresión general ya venía con problemas ajenos a este requerimiento.

> **Nota de entorno:** antes de esta corrida el submódulo `traz-comp-adm` estaba en un checkout viejo
> (`bc42762`, REQ-012) y le faltaba la vista `consola_auditoria.php`, así que la suite ni siquiera
> cargaba. Se lo dejó en el commit que la rama ya esperaba (`b5d6129`, REQ-013). Es solo el estado del
> submódulo: no se commiteó ni se cambió código del módulo.

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 lectura de base + 1 generación de retrato; sin reintentos de código |
| Escalamientos | **1**: el freno por `bulkload_solicitantes_transporte` (decisión de Rodolfo) |
| Test-gap abiertos | 0 (T1 no lleva caso de DocTest) |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 1 corrida completa (422 pruebas): 39 fallas y 15 “otro punto”, todas en suite ajena a T1 (REQ-013, DNATO, MAN, TAR) |
| Despliegues revertidos | 0 (no hubo despliegue) |
