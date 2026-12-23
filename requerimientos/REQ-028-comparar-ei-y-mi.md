# REQ-028 · Comparar el EI con el Micro Integrator, y pasar Tools

## Objetivo

Requerimiento para demostrar que el Micro Integrator (MI) 4.5 responde lo mismo que el WSO2 EI 6.5 y que Tools
funciona completo contra él. Lo lee Pablo para armar el plan con DeepSeek y Rodolfo para aprobar las correcciones de
servicios. **No** despliega en DEMO ni apaga el EI: eso llega con [REQ-031](REQ-031-prueba-general-bases-demo.md) y
[REQ-032](REQ-032-demo-nuevo-en-contenedores.md). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-026 y REQ-027 |
| Origen | Tareas 2.4 a 2.6 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools` |
| Riesgo | 🔴 Puede haber que corregir servicios (`.dbs`) y APIs que usa producción |
| Esfuerzo 🔶 | 9 a 17 días |
| Casos de uso | Todos los de DocTest |

> Conviene usar DeepSeek **Pro** en todo este requerimiento: es capa de servicios.

---

## Qué tiene que hacer

### Paso 1 — Comparador de lecturas

- **Qué:** `scripts/wso2/comparar.mjs`. Saca de los `.dbs` la lista de consultas de lectura (unas 627 según la
  estrategia), pide cada una al EI y al MI **sobre la misma base**, y compara.

> 🔴 **Solo pide recursos con método `GET`. Es una regla del programa, con su propia prueba.** El 2026-12-23 se
> revisaron los servicios y hay **55 recursos `POST` y `PUT` que por dentro empiezan con `SELECT`, y escriben**:
> llaman a funciones como `crear_lote_noco`, `cambiar_recipiente` o `finalizar_lote`. Elegir las lecturas
> mirando el texto de la consulta crearía lotes de verdad.
>
> Hay además recursos `GET` que llaman a funciones de la base (`obtener_existencia_batch`, `menu_resuelto`,
> `tablero_de_empresa`, `desvios`, `objetivos_de` y otras). Antes de incluirlos, abrir cada función y confirmar que no escribe.

- **Qué lado es cuál:** el EI de **DEMO** y un MI en contenedor local con el paquete armado para DEMO (REQ-027). Los
  dos leen la base de DEMO. Hace falta VPN. 🔶 Confirmar con Rodolfo que desde la máquina de Pablo se llega a esas bases.
- **Con qué datos:** `scripts/wso2/parametros.json`, con valores reales de las empresas **de prueba** para cada
  parámetro. Por consulta: un caso con resultados, uno sin resultados y uno con un valor raro (acentos, espacio, barra).
- **Qué compara:** código de respuesta, campos, **tipo** de cada valor (el texto `"1"` contra el número `1`),
  cantidad de filas y contenido. El orden cuenta solo si la consulta tiene `ORDER BY`. Presta atención a:

| Diferencia típica 🔶 | Por qué importa |
|---|---|
| Lista vacía contra `null`, o contra nada | Es lo que `wso2()` desempaqueta |
| Un solo resultado: objeto contra lista de uno | Cambia el recorrido en PHP |
| Fechas y decimales con otro formato | Se ven distinto en pantalla |
| Acentos | |

- **No sobrecargar DEMO:** de a 4 pedidos a la vez como máximo, fuera del horario de uso.
- **Informe:** `doc/infra/comparacion-ei-mi.md`: igual, distinta (con el ejemplo, **sin datos de clientes**) o no
  probada (con el motivo).
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Comparar el EI contra sí mismo | `0 diferencias`. Si da alguna, es una consulta que cambia sola (la hora, por ejemplo): se anota aparte |
| Al revés: cambiar un alias en una copia local de un `.dbs` | La marca como distinta |
| Contar filas de 10 tablas antes y después 🔶 | Iguales |
| Todas las consultas clasificadas | Ninguna sin mirar |

### Paso 2 — Corregir las diferencias 🔴

- **Una por una, con análisis de impacto corto** y agrupadas por causa: seguramente pocas causas expliquen muchas
  diferencias.
- **La corrección tiene que servir en los dos**, porque el EI sigue en producción hasta el segundo plan. Por eso
  además se corre `python3 scripts/ci/dbs-sin-parametros-repetidos.py`: el EI no acepta parámetros repetidos y el MI sí.
- **Comprobación:** repetir el comparador. `0 diferencias`, o diferencias aceptadas por Rodolfo una por una.

### Paso 3 — Tools en PHP 5.6 contra el MI

- **Por qué en 5.6:** para cambiar una sola cosa por vez.
- **Qué:** el contenedor `tools56` con `HOST` apuntando al MI local (puerto 8290), en su copia de `constants.php` que
  no se sube. **Todo contra DEV**, porque acá sí se escribe.
- **Cuidado:** buscar direcciones del integrador que no pasen por `HOST`:
  `git grep -n ":8280"`, y lo mismo en cada submódulo.
- **Esto prueba las 514 operaciones que escriben** y los procesos de Bonita.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| `npm run doctest -- full --entorno local` con el integrador de DEV | Corrida A |
| El mismo comando, con el MI en contenedor | Corrida B |
| `npm run referencia:comparar -- <corrida A> <corrida B>` | `0 diferencias` |
| El recorredor | `0 pantallas con error` nuevas |

⚠️ El integrador compartido de DEV puede ser ya un MI 🔶, y con recursos viejos. En ese caso la corrida A sirve
para Tools, pero **la comparación con el EI es la del paso 1**.

### Paso 4 — Lo que DocTest no cubre

- **Qué:** de las 514 operaciones que escriben, la lista de las que **ninguna prueba ejecutó**. Sale de cruzar el
  registro de accesos del MI durante la corrida con los `.dbs`.
- Por cada una: ¿la llama alguien? Si la llama una pantalla del plan, falta un caso (pedido C). Si no la llama nadie,
  se anota.
- **Comprobación:** ninguna operación usada por una pantalla del plan queda sin ejecutar.

### Paso 5 — Tools en PHP 8.5 contra el MI

- **Comprobación:** DocTest y recorredor en `localhost:8085` con el MI: `0 diferencias` con la corrida B. Es el
  primer ensayo del servidor nuevo, en la máquina de Pablo.

### Paso 6 — Firebase y Tango

- **Qué:** los dos conectores aparte del paquete. Ver cuáles funcionan **hoy** y dejar cada uno desplegable en el MI.
- **Comprobación:** un aviso llega a un teléfono de prueba. Con Tango, **solo** contra una base de prueba; si no hay,
  se deja escrito qué falta y se prueba en el segundo plan. **Nunca** contra el Tango de un cliente.

---

## Qué NO hace

- No toca el EI de DEMO ni el de producción.
- No pasa los servicios de Residuos, DDPE ni SEIN, ni la báscula.
- No mejora consultas: solo iguala respuestas.

## Puertas de aprobación 🔴

1. Correr el comparador contra DEMO: día y hora.
2. Cada corrección de `.dbs`, API o secuencia, con su análisis.
3. Cada diferencia que se acepte sin corregir.

## Vuelta atrás

Volver `HOST` al integrador de DEV. Las correcciones de servicios se revierten por commit.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Hay una base de Tango de prueba? | Rodolfo | Si no hay, Tango pasa al segundo plan |

## Terminado cuando

- [ ] Todas las lecturas comparadas y sin diferencias sin explicar.
- [ ] DocTest completo da igual contra el integrador de DEV y contra el MI, y también en PHP 8.5.
- [ ] No queda ninguna operación usada sin probar.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
