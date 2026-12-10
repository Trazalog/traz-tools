# REQ-014 · Tarea 8 — Pantalla Cargas masivas + menú + `data-testid`

> **Fecha:** 2026-12-12 · **Repositorio:** `traz-comp-adm` (submódulo) · **Rama:**
> `feature/req-014-cargas-masivas` · **Estado:** hecha, sin commit (lo decide Pablo). **No se desplegó.**
> **Qué es:** la pantalla `traz-comp-adm/portal/cargas`, el acceso "🗂️ Cargas masivas" bajo
> "Datos" y los `data-testid` que usan las pruebas. Es la Tarea 8 del plan REQ-014.

## Resumen para Pablo

- ✅ La pantalla quedó armada con el mismo circuito de DNATO: entidad → plantilla → archivo →
  resultado, más el historial de la empresa de la sesión.
- ✅ Se agregó "🗂️ Cargas masivas" bajo **Datos** en las siete vistas del Portal que muestran el
  menú, y el acceso en el Inicio (`adm-inicio-acceso-cargas`).
- ✅ El catálogo sale de `GET /cargas/entidades`; si el servicio no responde **no hay lista de
  prueba**, se muestra "No pudimos cargar las entidades. Probá de nuevo en un rato." y el botón
  "Procesar carga" queda deshabilitado.
- ✅ "Usuarios" se suma como entidad del módulo. Las de Mantenimiento se ven con
  "(AssetPlanner)". El aviso del tope aparece solo al elegir "Usuarios" y solo si el plan tiene tope.
- ✅ La plantilla de "Usuarios" es un `.xlsx` real con Correo, Nombre, Apellido y Rol. Las del
  catálogo se bajan de la dirección `template` elegida por **nombre**, no por posición.
- ✅ El controlador usa las piezas de las Tareas 6 y 7 (`Carga_masiva`, `Carga_usuarios`) y una
  pieza nueva para AssetPlanner (`Carga_asset`), siempre por el `ADMDataService`. La empresa y el
  correo salen de la sesión; el archivo se borra siempre.
- 🧪 **Prueba DocTest:** 12 pruebas nuevas (contrato de la vista + render real + plantilla +
  AssetPlanner + una funcional de apertura). Al correr los casos asignados a esta tarea:
  **94/94 en verde**.
- 🚫 No se hizo commit ni se desplegó. La prueba funcional contra el MI/BPM y la carga real son la
  Tarea 10.

## Qué se construyó

| Pieza | Dónde | Qué hace |
|---|---|---|
| Pantalla | `views/portal_cargas.php` | Título, subtítulo, "Nueva carga", "Historial de cargas" y "Resultado" con los `data-testid` del plan. |
| Controlador | `controllers/Portal.php` | `cargas`, `carga_plantilla`, `carga_procesar` y `carga_exportar`. |
| Modelo | `models/Cargas.php` | Único lugar que habla con los recursos nuevos del `ADMDataService` (catálogo, historial, resultado, carga de Tools, guardado y AssetPlanner). |
| AssetPlanner | `libraries/Carga_asset.php` | Vínculo, pendientes, mapeo del encabezado por nombre, armado de lotes y guardado del resultado. |
| Plantilla | `libraries/Carga_masiva.php` | Método nuevo `generar_xlsx()` con `ZipArchive`, sin PhpSpreadsheet. |
| Menú | siete vistas del Portal | "🗂️ Cargas masivas" bajo "Datos"; el Inicio suma el acceso. |
| Usuarios | `libraries/Carga_usuarios.php` | Devuelve `carga_id` al guardar el resultado, para que la pantalla abra el detalle recién cargado. |

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **Modelo `Cargas` + librería `Carga_asset` en vez de meter todo en el controlador** | El controlador queda de orquestador y las llamadas al DataService en un solo lugar; se puede probar la lógica de AssetPlanner sin la pila. |
| **La plantilla de Usuarios se genera como `.xlsx` real** | El requerimiento pide `.xlsx` y la misma extensión que acepta la carga. Se arma con `ZipArchive`, que ya usa la conversión de DNATO; no se agrega PhpSpreadsheet. |
| **Las plantillas del catálogo se bajan por el servidor y se renombran `<entidad>.xlsx`** | La dirección `template` puede ser externa o tener otro nombre; el usuario ve el nombre de la entidad. Se elige por nombre, nunca por posición. |
| **El selector arranca con "Elegí una entidad"** | Permite el flujo "sin entidad" de ADM-UC-231. La plantilla y el aviso se actualizan al elegir, sin recargar. |
| **El aviso del tope se dibuja solo si el plan tiene tope (`tope > 0`)** | ADM-UC-233 dice que una empresa sin tope no ve el aviso. |
| **"Mantenimiento · Equipos (AssetPlanner)" sí; "(PostgreSQL)" no** | La tabla del requerimiento pide marcar las de Mantenimiento; el motor PostgreSQL de las demás es un detalle técnico que la pantalla no necesita (RNF-09). |
| **Los nombres de AssetPlanner se normalizan a `Mantenimiento Equipos` / `Mantenimiento Articulos`** | El DataService compara contra esos dos nombres fijos. El nombre sigue saliendo del catálogo; solo se normaliza para que un punto o un acento no elijan la tabla equivocada. |
| **El paso de solicitantes corre solo si la carga terminó `ok`** | Si el procedimiento cargó fila por fila, la función devuelve `parcial`; crear empresas por solicitantes en ese estado consolidaría una carga incompleta. La puerta de la Tarea 1 sigue pendiente de Rodolfo. |
| **La carga de AssetPlanner se parte en lotes de 1000 filas** | Es el tope del recurso del DataService (`seq_1_to_1000`). No hay máximo total fijado por el requerimiento. |
| **El resultado de AssetPlanner no tiene detalle por fila** | Los procedimientos de MariaDB devuelven mensajes de avance, no una fila por error. En éxito el detalle va vacío; si falla el transporte, queda una fila general con el error. Es un test-gap para la Tarea 10. |
| **El CSV del resultado se llama `carga-<id>.csv` y tiene Fila, Nivel y Mensaje** | Es el mismo detalle que se ve en pantalla y que quedó guardado en el historial. |
| **El botón "Procesar carga" queda deshabilitado si falló el catálogo** | "Si el servicio no responde, no se deja procesar" (ADM-UC-230). |
| **La fecha del historial y del resultado se muestra `d/m H:i`** | Es el formato de la maqueta; el servicio devuelve `YYYY-MM-DD HH:MI`. |

## Cómo se verificó

En `doctest/`, con el entorno local:

```text
node scripts/pw.mjs --grep "@ADM-UC-230|@ADM-UC-231|@ADM-UC-232|@ADM-UC-233"
```

Resultado real:

| Qué | Resultado |
|---|---|
| Pruebas nuevas de la Tarea 8 | 12/12 en verde |
| Pruebas de las Tareas 2 a 7 con las etiquetas de esta tarea | 82/82 en verde |
| **Total del comando** | **94 passed (59.1 s)** |

La prueba nueva ejecuta de verdad:
- el render de la vista con catálogo, historial y resultado;
- la generación y lectura del `.xlsx` de Usuarios (SimpleXLSX lee el encabezado);
- el mapeo del encabezado de AssetPlanner y el lote con `char(30)`/`char(31)`;
- la apertura real de la pantalla con la sesión de la empresa 1.

También:

- `npm run typecheck`: sin errores.
- `php -l` sobre los archivos nuevos y modificados: sin errores.
- **`phpcs` no está instalado en este checkout** (no hay comando global ni `vendor/bin/phpcs`). Se revisó a mano PSR-12/PHP 5.6: sin `??`, sin tipos de retorno, sin tipos escalares, sin `<=>` ni clases anónimas.
- No se corrió la suite completa (la corre Pablo una sola vez al final).
- El `ADMDataService` nuevo **no está desplegado** en el MI local: la pantalla real muestra el aviso de catálogo y el botón deshabilitado, que es el comportamiento pedido para ese caso. Las cargas reales de Tools/AssetPlanner/Usuarios quedan para T10.

## Riesgos y test-gaps que hereda esta tarea

1. **La carga real no se probó con el MI/BPM**: catálogo, historial, plantillas del catálogo,
   `POST /carga`, `POST /carga/resultado` y la carga de AssetPlanner. Es la Tarea 10.
2. **El `CALL` de AssetPlanner con varios result sets** sigue sin probarse contra el MI 6.5 (riesgo
   de T5). Si el MI falla al ejecutarlo, la pantalla muestra el error general y el historial queda
   con 0 ok y N con error; no se distingue "cargó y falló el transporte".
3. **La plantilla real del catálogo** depende de que la dirección `template` sea accesible desde el
   servidor de Tools. En local no se pudo probar porque el catálogo no está desplegado.
4. **El archivo `.xls`** se acepta por extensión, pero la conversión falla igual que en DNATO (ya
   documentado en T6). La pantalla muestra el mensaje de conversión.
5. **La compensación de Usuarios y el correo real** siguen como test-gap de T7; esta tarea solo los
   dispara desde la pantalla.
6. **El historial no se pagina**: el plan no lo pide y es por empresa. Si crece, se agrega en otra
   tarea.
7. **La carga de solicitantes en estado `parcial` no ejecuta el paso**. Si Rodolfo decide otra cosa
   al cerrar la puerta de T1, hay que cambiar `procesar_solicitantes_si_corresponde()`.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `application/modules/traz-comp-adm/controllers/Portal.php` | Métodos `cargas`, `carga_plantilla`, `carga_procesar`, `carga_exportar` y apoyos. |
| `application/modules/traz-comp-adm/models/Cargas.php` | Modelo nuevo. |
| `application/modules/traz-comp-adm/libraries/Carga_asset.php` | Librería nueva de AssetPlanner. |
| `application/modules/traz-comp-adm/libraries/Carga_masiva.php` | `generar_xlsx()` nuevo. |
| `application/modules/traz-comp-adm/libraries/Carga_usuarios.php` | Devuelve `carga_id` al guardar el resultado. |
| `application/modules/traz-comp-adm/views/portal_cargas.php` | Vista nueva. |
| `application/modules/traz-comp-adm/views/portal*.php` | Menú "Cargas masivas"; el Inicio suma el acceso. |
| `doctest/tests/e2e/specs/adm/ADM-UC-230-233.cargas-pantalla.spec.ts` | Spec nuevo (12 pruebas). |
| `doctest/tests/e2e/pages/adm/CargasPage.ts` | Page object nuevo. |
| `doctest/scripts/adm-uc-230-233-pantalla.php` | Apoyo PHP: render, `.xlsx` y AssetPlanner. |
| `doc/v3/STATE.md` | Línea de la Tarea 8 y fila de REQ-014. |

## Pendientes que hereda esta tarea

1. **Tarea 9:** el rechazo de entidad desconocida en el módulo ya está; falta el enganche fino de
   permisos y envío falsificado de ADM-UC-234. El controlador base ya rechaza al no administrador.
2. **Tarea 10:** corrida funcional contra el MI/BPM, carga real de Tools, AssetPlanner y Usuarios,
   plantilla real del catálogo, CSV del resultado y limpieza del staging.
3. **Rodolfo:** sigue pendiente la respuesta a la puerta de la Tarea 1 por
   `sta.bulkload_solicitantes_transporte`.
4. **Pablo:** el CSV se puede abrir en Excel; si quiere BOM para acentos, es un cambio menor.

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura de la pantalla + 1 del modelo/librería + 3 ajustes de la prueba (textos y rutas de archivos), sin rehacer la lógica |
| Escalamientos | 0; la decisión de Solicitantes sigue pendiente de la Tarea 1 |
| Test-gap abiertos | 5: carga real contra el MI, `CALL` con varios result sets, plantilla externa, `.xls` y compensación/correo real |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 2 (las dos primeras corridas del spec nuevo fallaron por aserciones de texto; se corrigieron; después 94/94) |
| Despliegues revertidos | 0 (no hubo despliegue) |
