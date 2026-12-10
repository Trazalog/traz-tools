# Impacto — reemplazo de `getProduccion` por la consulta corregida

**Fecha:** 2026-11-30
**Origen:** `C:\Users\usuario\Downloads\getProduccion_CORREGIDA.sql` (recibida del PM)
**Alcance:** `PRDEtapaDataService.getProduccion` — reporte **Producción** (`Reportes/produccion`)
**Carpeta/rama verificadas:** `C:\xampp\htdocs\traz-tools-soporte`, rama `develop`

> Documento de análisis. Cambiar un DataService es tocar núcleo (regla 5 de
> `doc/metodologia/REGLAS-PARA-AGENTES.md`): requiere OK funcional y prueba previa en un entorno,
> nunca deploy directo a producción. **Aprobado por el PM e implementado en el mismo PR**, con las
> definiciones del punto 5.

---

## 1. Qué cambia

La consulta actual (`PRDEtapaDataService.dbs`, query `getProduccion`) se reemplazaría por la
recibida. Devuelve **las mismas 10 columnas, en el mismo orden** (`fecha`, `producto`, `barcode`,
`cantidad`, `unidad_medida`, `etapa`, `orden`, `equipo`, `batch_id`, `lote_id`), así que el contrato
con el reporte y con el `result` JSON no cambia. Se puede reemplazar el `<sql>` sin tocar el resto
del DataService ni el PHP.

## 2. Qué hace distinto (verificado contra la base)

Pruebas ejecutadas en `tools_prod_t` (PostgreSQL 11), sesión de sólo lectura, con `empr_id = 1` y
sin filtros (625 lotes, 727 aristas, 507 filas en `alm.alm_lotes`):

| | Consulta actual | Consulta corregida |
|---|---|---|
| Filas | 140 | 157 |
| Batches distintos | 114 | 157 |
| Suma de `cantidad` | 2.422 | 2.945 |
| Tiempo | ~0,6–1,6 s | ~0,6–1,0 s |
| Filas duplicadas (mismo batch repetido) | Sí (140 filas / 114 batches) | No (157/157) |

Diferencias funcionales:

1. **Fecha.** La actual fecha con `prd.lotes.fec_alta` del **lote en depósito**. La corregida fecha
   con `fec_alta` del **lote productivo de origen**. Es un cambio de significado, no cosmético:
   con filtro de fechas 2025 la actual devuelve 29 filas y la corregida 1.
2. **Sube varios niveles.** La actual sólo mira un salto (`hijo → padre`). La corregida sube por la
   cadena hasta la primera etapa productiva (`etap_id < 1000`), atravesando DEPOSITO/TRANSPORTE,
   con tope de 20 saltos y guarda de ciclo. Esto recupera lotes que pasaron por transporte.
3. **Ignora lotes anulados.** La actual cuenta depósitos cuyo lote productivo padre está
   `ANULADO`; la corregida exige `estado <> 'ANULADO'` y `eliminado = 0` en el origen. En los datos
   de prueba eso saca los lotes de prueba anulados de la etapa "eliminarprueba" (eran 32 filas).
4. **Deduplica padres múltiples.** Con un lote que tiene 2+ padres (DAG), la actual repite la fila
   (por eso 140 filas para 114 batches). La corregida elige un solo origen por lote (`DISTINCT ON`).
5. **Ya no resuelve la etapa por nombre.** Elimina las subconsultas `WHERE e.nombre = 'DEPOSITO'`
   / `'TRANSPORTE'`, que son la bomba de tiempo documentada en `doc/specs/PRD-modulo-produccion.md`
   §14.B4. Usa los ids reservados (1000 / 2000).

## 3. Riesgos / puntos a confirmar

- **Fecha del reporte.** Si el usuario espera ver la fecha de ingreso a depósito, el cambio (1)
  altera el reporte. Si espera la fecha de producción, hoy está mal y el cambio lo corrige.
- **Lotes intermedios.** La corregida cuenta todo lote con `etap_id >= 1000` que tenga padre,
  incluidos los que además tienen hijos (76 depósitos y 24 transportes en los datos de prueba).
  Si esos lotes son movimientos de depósito a depósito, la misma mercadería aparece dos veces.
  Si son fraccionamientos (el padre queda en depósito y los hijos son el producto fraccionado),
  contarlos es correcto. Hay que definirlo.
- **Filtro `empr_id`.** Corre dentro del `SELECT` final, no dentro de `prod`. En bases grandes la
  recursión se calcula para todas las empresas antes de filtrar. Sugerencia: agregar
  `AND lo.empr_id = CAST(:empr_id AS integer)` en `prod` para acotar el trabajo.
- **Duplicados en `lotes_hijos`.** El `DISTINCT ON` toma el camino más corto y, si hay dos padres a
  igual distancia, elige por `batch_id` (arbitrario). Con datos sucios puede atribuir el lote a un
  origen distinto del esperado.
- **Copia duplicada.** La misma query existe también en `esb/dataservices/PRDEtapaDataService.xml`
  (carpeta legada). Si el deploy sale del proyecto Maven `_backend/...`, sólo hay que tocar el
  `.dbs`; si no, hay que sincronizar ambas.

## 4. Recomendación

La consulta corre, respeta el contrato y corrige defectos reales (anulados, duplicados, transporte,
B4). Antes de aplicarla hay que cerrar dos definiciones funcionales:

1. ¿La fecha del reporte es la de **producción** (origen) o la de **ingreso a depósito**?
2. ¿Los lotes intermedios de DEPOSITO/TRANSPORTE con hijos deben aparecer?

Con esas dos respuestas, el cambio es de una línea de XML en `PRDEtapaDataService.dbs`, más la
prueba en desarrollo y el PR a `develop`. No requiere cambios de PHP.

## 5. Definiciones del PM (2026-12-10)

- **Fecha del reporte:** la de **origen** (producción), no la de ingreso al depósito.
- **Lotes intermedios** de DEPOSITO/TRANSPORTE: **sí deben aparecer**.

Por lo tanto se aplica la consulta corregida **tal como se recibió**: no se colapsan las
continuaciones ni se mueve el filtro `empr_id`. Verificada contra `tools_prod_t` ya dentro del
DataService: 157 filas, 157 batches distintos, las mismas 10 columnas y el filtro por etapa
funcionando (`Finca` = 113 filas).
