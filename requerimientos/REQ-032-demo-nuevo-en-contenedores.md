# REQ-032 · DEMO nuevo, con todo en contenedores

## Objetivo

Requerimiento para meter en el servidor nuevo lo que todavía vive en el DEMO viejo —bases, Bonita, AssetPlanner y
avisos—, encenderlo como **el** DEMO y dejar escrito el plan de producción. Con esto termina el plan macro. Lo lee
Pablo para armar el plan con DeepSeek y Rodolfo, que decide el cambio. **No** toca producción. La forma de trabajar está
en la [guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-029 y REQ-031 |
| Origen | Tareas 6.2 a 6.7 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md); secciones 8.5, 8.6 y 9.3 |
| Repos | `traz-tools` (`deploy/`, `_backend/`, `doc/`) |
| Riesgo | 🔴 Bases de datos y procesos. Se trabaja con **copias**: el DEMO viejo queda intacto hasta el final |
| Esfuerzo 🔶 | 18 a 34 días |
| Costo 🔶 | Máquina de 16 GB, unos US$ 98 por mes. El DEMO viejo se paga en paralelo hasta apagarlo |

> Conviene usar DeepSeek **Pro** en los pasos 1 a 4.

---

## Qué tiene que hacer

### Paso 1 — PostgreSQL en contenedor 🔴

- **Qué:** el motor que decidió Rodolfo con el informe de REQ-029 (el 16, si anduvo), con datos en disco propio, clave
  segura y **sin puerto abierto hacia afuera**.
- **Qué puede fallar al pasar Tools de la 11 a la 16:** funciones, extensiones, consultas de los `.dbs`, permisos sobre
  el esquema `public` (cambiaron en la 15) y el enlace de la bandeja a Bonita.
- **Los cambios de funciones y `.dbs` tienen que andar también en la 11**, que sigue en producción.
- **Dónde:** se ensaya primero en la máquina de Pablo y después en el servidor nuevo.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Restaurar la copia | Sin errores, o cada uno explicado |
| `scripts/deploy/comparar-bases.mjs` (a construir): tablas, filas por tabla, funciones, vistas, disparadores, índices y próximo número de cada contador | **Iguales** origen y destino |
| Comparador de lecturas de REQ-028: base vieja contra base nueva | `0 diferencias`. Ojo con el **orden de los textos**: puede cambiar entre versiones |
| Pantallas con más datos | No más lentas que antes. Después de restaurar hay que correr `ANALYZE` |

### Paso 2 — Bonita en contenedor 🔴

- **Qué:** la misma versión 7.7, con la configuración que funcionó en REQ-029.
- **Regla:** las bases de Tools y de Bonita se copian **en el mismo momento**. Un pedido de Tools guarda el número de caso
  de Bonita: si no coinciden, las tareas apuntan a otra cosa.
- **Direcciones:** revisar en los procesos y en `bpmconf.xml` toda dirección al DEMO viejo.
- **Comprobación:** las 9 pruebas de REQ-029. Además, un cruce entre las dos bases: **cada caso abierto en Tools existe en
  Bonita**, y al revés.

### Paso 3 — MariaDB y AssetPlanner 🔴

- **Qué:** MariaDB en contenedor, en la misma versión que hoy. **AssetPlanner va solo si todavía se usa** (lo confirma
  Rodolfo), tal cual está, con PHP 5.6 en su propio contenedor y apuntado al Micro Integrator.
- **Cuidado:** AssetPlanner manda avisos desde disparadores de la base. Hay que confirmar a qué dirección llaman.
- **Comprobación:** `comparar-bases.mjs` da iguales. DocTest de Mantenimiento en verde. Si va AssetPlanner: ingreso y una orden
  de trabajo completa.

### Paso 4 — Streaming Integrator

- **Qué:** los avisos (`AvisosPush.siddhi`, `PuenteAsset.siddhi`) en contenedor. Tango, según lo que haya salido de REQ-028.
  Los de clientes (`Yudi`, `Jlmi`) **no** se prenden en DEMO.
- **Comprobación:** un aviso llega **una sola vez** al teléfono de prueba.

### Paso 5 — Que nadie quede mirando al servidor viejo

- **Qué:** un control que corre al arrancar. Compara qué base y qué Bonita ve cada pieza y **frena el arranque** si no son
  las del mismo ambiente.
- **Por qué:** una pieza que quedó apuntando al viejo no da error: responde con datos equivocados.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Buscar la dirección del DEMO viejo en toda la configuración, las bases y los procesos | No aparece |
| Apuntar a propósito el integrador a otra base | El control frena el arranque y dice cuál está mal |
| 🔴 **Cortar la red hacia el DEMO viejo** y correr la batería completa | Todo sigue andando. **Es la prueba definitiva** |

### Paso 6 — Batería completa, con todo adentro

- `npm run doctest -- full --entorno demo-nuevo`, el recorredor y la comparación con la referencia: **`0 diferencias`, dos veces
  seguidas**. Después, la revisión a mano de REQ-031, paso 4, acortada a impresiones, avisos y agentes.

### Paso 7 — Respaldo y volver a levantar de cero

- **Qué:** respaldo diario automático, guardado **fuera del servidor**, con aviso si falla. Se guardan 7 diarios y 4 semanales 🔶.
  Incluye las tres bases, los archivos subidos y la configuración.
- **Vigilancia:** aviso si se cae un contenedor, si se llena el disco o si vence un certificado.
- **Comprobación, la única que vale:** en una máquina vacía, siguiendo solo `doc/infra/servidor-nuevo-demo.md`, levantar todo desde las
  imágenes y el respaldo. DocTest corto en verde. **Anotar cuánto tardó:** sirve para producción.

### Paso 8 — Encender el DEMO nuevo 🔴

- **Lista para el día** (`doc/infra/cambio-a-demo-nuevo.md`), con hora, responsable y cómo se vuelve atrás en cada renglón:

| Orden | Qué | Quién |
|---|---|---|
| 1 | Avisar a los usuarios de DEMO | Rodolfo |
| 2 | Dejar el DEMO viejo sin uso y **apagar sus tareas programadas** | Pablo, con el OK de Rodolfo |
| 3 | Copia final de las bases y de los archivos, en el mismo momento | Pablo |
| 4 | Comparar bases y correr el recorredor | Pablo |
| 5 | Cambiar el dominio al servidor nuevo | Rodolfo decide y Pablo ejecuta 🔶 |
| 6 | Apuntar el conector MCP y el motor de agentes al DEMO nuevo | Pablo |
| 7 | **Prender las tareas programadas** en el nuevo | Pablo |
| 8 | DocTest y una prueba a mano | Pablo |

- **Hasta el renglón 5** se vuelve atrás sin perder nada. Después, lo cargado en el nuevo no está en el viejo.
- **El DEMO viejo se apaga y no se borra.** Queda guardado 30 días.

### Paso 9 — Escribir el segundo plan

- **Qué:** `doc/v3/plan-migracion-produccion.md`, con lo aprendido: tiempos reales de copia, errores que aparecieron, la prueba corta
  de solo lectura para producción, Yudica a mano, la limpieza y las capas de seguridad (sección 8.6 de la estrategia).
- Lo revisa y aprueba Rodolfo. **No se ejecuta nada de producción en este requerimiento.**

---

## Qué NO hace

- No toca producción ni actualiza Bonita.
- No mueve los servidores del conector MCP ni del motor de agentes: solo cambia a dónde apuntan.
- No busca otro proveedor.

## Puertas de aprobación 🔴

1. Agrandar la máquina a 16 GB.
2. Cada cambio de funciones de la base, `.dbs` o procesos.
3. Cortar la red hacia el DEMO viejo.
4. **El día del cambio**, y apagar el DEMO viejo a los 30 días.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿AssetPlanner se sigue usando en ese momento? | Rodolfo | Si la migración a Mantenimiento terminó, no se lleva |
| ¿Quién usa DEMO hoy, fuera del equipo? | Rodolfo | Saberlo antes de fijar el día |

## Terminado cuando

- [ ] DocTest da `0 diferencias` con la referencia, con la red al DEMO viejo cortada.
- [ ] Se levantó todo desde cero con la guía y un respaldo.
- [ ] El dominio de DEMO apunta al servidor nuevo y pasaron 30 días sin usar el viejo.
- [ ] El segundo plan está escrito.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
