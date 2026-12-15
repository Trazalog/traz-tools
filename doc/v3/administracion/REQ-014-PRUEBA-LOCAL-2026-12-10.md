# REQ-014 · Prueba local después del cierre (2026-12-10)

> **Contexto:** REQ-014 ya está mergeado en `develop` (PR #711 de Tools y PR #16 del módulo) y
> **no se desplegó en DEMO**. Pablo pidió seguir probando **solo en local**, sin desplegar.
>
> **Entorno de la prueba:** Apache y PHP de XAMPP en esta máquina, **MI local en `localhost:8290`**
> con el paquete de REQ-014, y la base de DEV `tools_prod_t` en `10.142.0.13`. La app apunta al MI
> local con un cambio **local y sin commit** en `application/config/constants.php` (línea 234).

## Resumen para Pablo

- ✅ **127 pruebas en verde · 2 en rojo · 1 salteada** (4,6 min) al correr ADM-UC-230 a 234.
- ✅ Se destrabaron las **5 fallas por el acento** y las **3 por la redirección 302/303**.
- ✅ Se encontraron y corrigieron **dos defectos reales** de la pantalla nueva:
  1. el módulo pedía la carga sin pedir respuesta JSON, así que el servicio contestaba XML y la
     pantalla mostraba "No pudimos procesar la carga";
  2. el aviso del tope de usuarios no aparecía porque el código buscaba un `id` que la vista no tenía.
- ✅ La **carga real funciona**: probada por el endpoint con un archivo puesto del lado de la base,
  devolvió `estado: ok`, cargó 1 fila y la guardó en el historial (`carga_id 20`).
- ⚠️ Las **2 pruebas en rojo no son un defecto del producto**: la base de DEV está en otra máquina y
  **no puede leer la carpeta de paso** que arma este Apache. En DEMO esa carpeta está compartida entre
  la aplicación y la base; acá no. El detalle está abajo.
- 🚫 **No se desplegó nada en DEMO y no se hizo commit.**

## Qué se corrigió

### 1. Catálogo: "Artículos" con acento (3 filas)

La base tenía `Articulos`, `Mantenimiento Articulos` y `Stock Articulos` sin acento; la maqueta y las
pruebas usan "Artículos". Se actualizaron las tres etiquetas en `sta.entidades_negocio` (solo el
nombre visible; el procedimiento no se toca). Quedó con vuelta atrás:

- `doc/v3/administracion/sql/REQ-014-catalogo-articulos-acento.sql`
- `doc/v3/administracion/sql/REQ-014-catalogo-articulos-acento-vuelta-atras.sql`

### 2. La carga de Tools no podía leer la respuesta del servicio

`Cargas::post()` llamaba al servicio sin `Accept: application/json`. El DataService contestaba
SOAP/XML y el módulo no podía decodificar el JSON de `seg.ejecutar_carga`; la pantalla mostraba
"No pudimos procesar la carga. Probá de nuevo en un rato." Se agregó el encabezado en el modelo
(`application/modules/traz-comp-adm/models/Cargas.php`).

### 3. El aviso del tope de usuarios no aparecía

La vista dibujaba el aviso con `data-testid="adm-cargas-aviso-tope"`, pero el JavaScript lo buscaba
con `getElementById('adm-cargas-aviso-tope')`. Faltaba el `id`, así que el aviso quedaba siempre
oculto. Se agregó el `id` en `views/portal_cargas.php`.

### 4. Pruebas

- Las tres comprobaciones que esperaban **302** ahora aceptan **302 o 303** (el envío es POST y la
  redirección correcta después del envío es 303).
- La prueba del aviso del tope ahora comprueba que esté **oculto** con Artículos (el aviso se dibuja
  una sola vez y se muestra solo con Usuarios), en vez de exigir que no exista en la página.
- La planilla válida usa valores reales del catálogo de la empresa de prueba: unidad **`unidad`** y
  tipo **`Materia prima`**. Antes usaba `UN` y `ART`, que no existen en esa empresa. Las filas malas
  siguen siendo tres: código vacío, código repetido y unidad inexistente.

## Resultado de la corrida

```text
node scripts/pw.mjs --grep "@ADM-UC-230|@ADM-UC-231|@ADM-UC-232|@ADM-UC-233|@ADM-UC-234" --retries=0
```

```text
127 passed
2 failed
1 skipped
(4.6m)
```

- La salteada es la del caso "sin servicio", que ahora corresponde saltear porque el servicio está
  arriba.
- Las dos rojas son las dos cargas reales de Artículos (la válida y la de fila con error).

## Por qué las dos cargas reales no pueden pasar en este esquema local

La prueba arma un `.xlsx`, el módulo lo convierte a CSV en **esta máquina** y le pasa al DataService
una ruta de Windows:

```text
C:\xampp\htdocs\traz-comp-dnato\bulkload_stage_files\adm_bulkload_....csv
```

La base de DEV corre en **otra máquina** (Linux, `10.142.0.13`). Cuando `sta.bulkload_articulos`
hace `COPY ... FROM` de esa ruta, el archivo no existe del lado de la base:

```text
could not open file "C:\xampp\...\adm_bulkload_....csv" for reading:
No such file or directory
```

Es un límite del entorno local, no del módulo: en DEMO la carpeta de paso está compartida entre la
aplicación y la base.

### Prueba directa de que la carga funciona

Para separar el límite del entorno del funcionamiento del producto, se puso un CSV del lado de la
base (`/tmp/adm-prueba-ok.csv`, escrito con `COPY ... TO`) y se llamó al mismo endpoint. Resultado:

```json
{"estado": "ok", "mensaje": "Listo: se cargaron 1 filas.", "carga_id": 20,
 "filas_bien": 1, "filas_error": 0}
```

La fila quedó en `alm.alm_articulos` de la empresa 223 (`SRV-20261210142240`) y la carga quedó en
`seg.cargas_resultados` (`carga_id 20`). Es decir: catálogo, conversión, endpoint, función de base,
procedimiento e historial funcionan; lo único que falta en local es que la base vea el archivo.

## Archivos que se tocaron en esta prueba

| Archivo | Qué cambió |
|---|---|
| `application/modules/traz-comp-adm/models/Cargas.php` | `Accept: application/json` en los POST al DataService. |
| `application/modules/traz-comp-adm/views/portal_cargas.php` | `id="adm-cargas-aviso-tope"` para que el JavaScript muestre el aviso. |
| `doctest/tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts` | 302/303, aviso oculto y valores reales de unidad/tipo. |
| `doctest/tests/e2e/specs/adm/ADM-UC-230-234.permisos-rechazos.spec.ts` | 302/303. |
| `doc/v3/administracion/sql/REQ-014-catalogo-articulos-acento*.sql` | Etiquetas con acento y vuelta atrás. |
| `application/config/constants.php` | **Solo local, sin commit:** `HOST` apunta a `localhost:8290` para la demo. |
| `doc/v3/administracion/REQ-014-PRUEBA-LOCAL-2026-12-10.md` | Este documento. |

## Pendientes

> **Actualización 2026-12-12 (respuesta de Pablo a esta lista):**

1. **Salteado.** Pablo prueba las dos cargas reales en DEMO; la planilla de referencia es
   `ALM-Carga-masiva-artículos.xlsx`. No hace falta repetirlas en este entorno local.
2. **Sigue pendiente.** La carga real de Usuarios y de AssetPlanner no se corrió contra la pila;
   quedan cubiertas por las pruebas de contrato y los apoyos PHP.
3. **Resuelto el 2026-12-12.** `sta.bulkload_solicitantes_transporte` pasó a **todo o nada** (ver
   `REQ-014-solicitantes-todo-o-nada.sql`); ya no queda la carga parcial.
4. **Resuelto.** Los arreglos del módulo y de las pruebas se commitearon en una rama y se abrió el
   PR; el puntero de Tools se movió a ese commit.
