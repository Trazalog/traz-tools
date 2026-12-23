# REQ-024 · Llamadas de riesgo, reportes y librerías en PHP 8.5

## Objetivo

Requerimiento para corregir, módulo por módulo, lo que en PHP 5.6 daba un aviso y en 8.5 corta la página; probar
los reportes de KoolReport y actualizar las librerías copiadas en Administración. Lo lee Pablo para armar el
plan con DeepSeek y Rodolfo para aprobarlo. **No** cubre el núcleo ([REQ-022](REQ-022-nucleo-php85.md)) ni las
implementaciones DDPE, Residuos y SEIN. La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-023 |
| Origen | Tareas 1.5, 1.6, 1.8 y 1.9 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools` y los submódulos de la tabla del paso 1 |
| Riesgo | 🟡 Muchos cambios chicos. 🔴 en Formularios y en el ingreso |
| Esfuerzo 🔶 | 15 a 24 días |
| Casos de uso | Los existentes de cada módulo, más el recorredor |

---

## El problema, con un ejemplo

```php
$pedidos = wso2($url);              // el servicio no devolvió nada: $pedidos['data'] es null
$cantidad = count($pedidos['data']); // PHP 5.6: aviso, da 0.   PHP 8.5: corta la página
```

**La corrección tiene que dar lo mismo que daba 5.6.** Ojo, que no siempre es cero:

| Llamada en 5.6 | Devolvía | Error típico al corregir |
|---|---|---|
| `count(null)` | `0` | — |
| `count("texto")`, `count($objeto)` | **`1`** | Poner `0` y cambiar un `if` |
| `reset(null)`, `current(null)`, `key(null)` | **`null`** | Poner `false` o `""` |
| `in_array($x, null)` | `null` | — |
| `implode(',', null)` | `null` | — |
| `array_merge(null, $a)`, `array_values(null)`, `array_keys(null)`, `array_filter(null)`, `array_map(…, null)` | **`null`**, no una lista vacía | Poner `[]` y que un `if ($x)` posterior cambie |

Tabla comprobada en PHP 5.6 el 2026-12-23. Ante la duda se comprueba: `docker run --rm php:5.6-cli php -r "var_dump(count('a'));"`.

---

## Qué tiene que hacer

### Paso 1 — Riesgo alto: 65 llamadas

La lista completa, con archivo y línea, está en
[`adjuntos/REQ-021/inventario-riesgo-2026-12-23.tsv`](adjuntos/REQ-021/inventario-riesgo-2026-12-23.tsv). Los
números de línea se mueven: se regenera con `node scripts/compat-php/compat.mjs riesgo`.

| Orden | Módulo | Alto | Medio | Dónde se concentra el riesgo alto |
|---|---|---|---|---|
| 1 | Pañol (`traz-comp-pan`) | 1 | 46 | `helpers/wso2_helper.php` (lo resuelve REQ-022) |
| 2 | Tareas (`traz-comp-tareasestandar`) | 2 | 5 | `controllers/Tarea.php` |
| 3 | Raíz de Tools y agente | 3 | 67 | `Dash.php`, `Agente.php` y `wso2_helper.php` (REQ-022) |
| 4 | Procesos (`traz-comp-bpm`) | 4 | 12 | `Pedidotrabajos.php`, `Procesos.php`, `Pedidotrabajo.php` |
| 5 | Producción (`traz-prod-trazasoft`) | 8 | 29 | `controllers/general/Etapa.php`, `tabla_helper.php` |
| 6 | Almacenes (`traz-comp-almacenes`) | 13 | 25 | `controllers/Notapedido.php` |
| 7 | Mantenimiento (`traz-tools-man`) | 14 | 54 | `Componente.php`, `Parametro.php` |
| 8 | Administración (`traz-comp-adm`) | 14 | 143 | `Portal.php`, `Main.php` 🔴 y `Register.php` 🔴 |
| 9 | Yudica (`yudi-tools-almproc`) | 6 | 11 | Sin prueba automática: revisión más cuidadosa |
| 10 | Formularios 🔴 y Calendario | 0 | 11 | |
| | **Total** | **65** | **403** | |

- **Una tarea del plan por módulo, o por mitad de módulo si es grande.** Nunca dos módulos en la misma tarea.
- **Por cada llamada, tres respuestas posibles:** se corrige; se marca `revisada` en la línea de base con el
  motivo ("el modelo siempre devuelve lista, ver línea 40"); o se anota como duda.
- **Comprobación por módulo:**

| Comprobación | Resultado esperado |
|---|---|
| `node scripts/compat-php/compat.mjs riesgo --modulo traz-comp-pan` | `alto: 0 sin revisar` |
| DocTest del módulo, en 5.6 y en 8.5 | Igual en los dos |
| Recorredor en 8.5, pantallas del módulo | `0 pantallas con error` |
| Pedido M3, pregunta 2 | Confirma, función por función, que devuelve lo mismo que en 5.6 |

### Paso 2 — Riesgo medio: 403 llamadas

- **Qué:** mismo procedimiento, después de tener el riesgo alto en cero. La mayoría va a ser "revisada, está
  bien": el listado es una búsqueda automática y trae falsos positivos.
- **Atajo permitido:** si el recorredor y DocTest pasan por esa línea en 8.5 con datos **y también sin datos**,
  vale como revisión y se anota la prueba. En **Yudica no hay atajo**.
- **Administración (143):** varias están en código que ya tiene su prueba en verde. Empezar corriendo su DocTest en 8.5.
- **Comprobación:** `node scripts/compat-php/compat.mjs riesgo` da `alto: 0 sin revisar` y `medio: 0 sin revisar`.

### Paso 3 — Reportes de KoolReport: 18

> La estrategia decía 31. Se recontaron: 13 son de Residuos y DDPE, que están fuera del plan.

| Módulo | Reportes (carpeta `reports/`) |
|---|---|
| Almacenes (8) | Primer_Reporte, articulos_vencidos, asignacion_de_recursos, historico_articulos, ingresos, prodResponsable, produccion, salidas |
| Producción (7) | Primer_Reporte, asignacion_de_recursos, historico_remitos, ingresos, prodResponsable, produccion, salidas |
| Pañol (2) | Primer_Reporte, historico_panoles |
| Tareas (1) | Indicadores |

- **Primero, ver cuáles se usan:** varios parecen copias del mismo ejemplo. El que no se abre desde ninguna
  pantalla se anota y **no se corrige**.
- **Qué:** abrir cada uno en 5.6 y en 8.5 con el mismo filtro y comparar título, columnas, cantidad de filas,
  totales y gráfico. Probar también la exportación a Excel o PDF, si la tiene.
- **Si la falla está dentro de la librería** y no en el reporte: pará después de medio día y avisá. Puede hacer
  falta actualizarla en todos los módulos, y es una decisión de Rodolfo.
- **Comprobación:** tabla de reportes con "igual / distinto / no se usa" y una captura de cada versión.

### Paso 4 — Librerías copiadas en Administración 🔴

- **Qué:** revisar en 8.5 las librerías de `traz-comp-adm` que manejan contraseñas, correo, captcha y la
  credencial de los agentes. Reemplazar solo la que falle, por una versión que ande en 5.6 y en 8.5.
- **Lo que no puede cambiar:** una contraseña guardada con 5.6 tiene que servir en 8.5 y **al revés**, y la
  credencial de los agentes tiene que salir con los mismos datos ([ADR-020](../doc/adr/ADR-020-emisor-credencial-en-administracion.md)).
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Usuario creado en 5.6 entra en 8.5, y al revés | Entra en los dos casos |
| Cambiar la clave en 8.5 y entrar en 5.6 | Entra |
| Recuperar la clave y registrar una empresa en 8.5 | Llega el correo (casilla de prueba) y el enlace anda |
| Credencial emitida en 5.6 y en 8.5 para el mismo usuario | Mismos campos y valores, salvo fechas e identificador |

### Paso 5 — Avisos de funciones viejas

- **Qué:** quedan funciones que en 8.5 andan pero avisan (`utf8_encode`, `curl_close`, `htmlentities` sin
  opciones). **No se corrigen acá**: van en el segundo plan. Solo hay que comprobar que esos avisos vayan al log y
  **no se vean en pantalla ni ensucien una respuesta JSON**.
- **Comprobación:** el recorredor en 8.5 no encuentra `Deprecated:` en ninguna pantalla.

---

## Qué NO hace

- No toca `ddpe-tools-pro`, `traz-tools-resi` ni `sein-tools-almpantar`.
- No reordena ni mejora código que no esté en la lista.
- No corrige errores que ya existían en 5.6: se anotan como hallazgo.

## Puertas de aprobación 🔴

- Formularios (`traz-comp-formularios`): cambio mínimo, con análisis de quién llama a cada función.
- Ingreso, registración y librerías de Administración (`Main.php`, `Register.php`, paso 4).
- Actualizar KoolReport.

## Para revisar sin ahogar a Rodolfo

Una propuesta de cambio por submódulo, porque son repositorios distintos, y **una sola** en `traz-tools` con todos los
punteros. En cada una, primero la tabla de llamadas: corregida, revisada o duda.

## Vuelta atrás

Volver el puntero del submódulo al commit anterior.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Yudica puede probar sus pantallas en 5.6 después del cambio, antes del segundo plan? | Rodolfo | Unir los cambios de Yudica al final y sin desplegarlos hasta definirlo |

## Terminado cuando

- [ ] `riesgo` da cero sin revisar, en alto y en medio.
- [ ] DocTest da **lo mismo** en 5.6 y en 8.5.
- [ ] El recorredor no encuentra en 8.5 ningún error que no esté en 5.6.
- [ ] Los 18 reportes tienen resultado, y el ingreso funciona cruzado entre versiones.
- [ ] Verificación M3 aprobada en cada módulo y tabla de evidencia en la propuesta.
