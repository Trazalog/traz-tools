# REQ-022 · Núcleo de Tools listo para PHP 8.5

## Objetivo

Requerimiento para que el corazón de Tools ande en PHP 8.5 sin dejar de andar en 5.6: el framework, el cargador
de módulos, la función que llama a los servicios y el manejo de errores de la base. Lo lee Pablo para armar el
plan con DeepSeek y Rodolfo para aprobar el análisis de impacto. **No** cubre las llamadas de riesgo repartidas
en los módulos ([REQ-024](REQ-024-llamadas-de-riesgo-y-reportes.md)). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-021 |
| Origen | Tareas 1.1 a 1.4 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools`, `traz-comp-almacenes`, `traz-comp-pan`, `traz-prod-trazasoft`, `yudi-tools-almproc` |
| Riesgo | 🔴 Lo usa **toda** pantalla. Cuatro cambios chicos, con aprobación previa, unidos de a uno |
| Esfuerzo 🔶 | 6,5 a 9,5 días |
| Casos de uso | Los de ingreso (ADM-UC-010 a 014) y la regresión completa |

---

## Qué tiene que hacer

### Paso 1 — Análisis de impacto (antes de tocar nada) 🔴

- **Qué:** `doc/analisis/req-022-nucleo-php85.md`, con los cuatro cambios de abajo. Por cada uno: cómo está en
  `master`, quién lo usa, qué puede romper y cómo se vuelve atrás.
- **Comprobación:** Rodolfo comenta el OK. **Sin eso no se sigue.**

### Paso 2 — Framework: de la 3.1.10 a la 3.4.9 de la comunidad

- **Qué:** reemplazar la carpeta `system/` completa por la de `pocketarc/codeigniter`, etiqueta **`3.4.9`**
  (`https://github.com/pocketarc/codeigniter`). La actual es idéntica a la 3.1.10 original, así que no se pierde
  ningún cambio propio. No se toca nada de `application/`, salvo lo que indique la guía de actualización.
- **Dónde:** terminal local. Descargar la etiqueta en una carpeta aparte, copiar solo `system/` y anotar en
  `system/VERSION-TRAZALOG.md` de dónde salió.
- **Qué vigilar: la sesión.** Es lo que más cambió por dentro.
- **Comprobación, en 5.6 y en 8.5:**

| Prueba | Resultado esperado |
|---|---|
| `git grep -n "const CI_VERSION" -- system/core/CodeIgniter.php` | La versión nueva 🔶 |
| `node scripts/compat-php/compat.mjs compila` | `Profiler.php` **deja** la lista de conocidos |
| Entrar, salir, clave equivocada y cambiar de empresa | Igual que antes |
| Entrar, borrar la cookie `ci_session` y pulsar cualquier opción del menú | Vuelve al ingreso, sin página en blanco |
| Sesión abierta con el `system/` viejo, y después se cambia al nuevo | Sigue adentro, o pide ingresar. **Nunca** un error |
| Archivos nuevos en `application/logs/` después de la prueba | Ningún `ERROR` que no estuviera antes |

### Paso 3 — `each`, que ya no existe en PHP 8

- **Dónde está:** línea 83 de `application/third_party/MX/Modules.php` y línea 83 de
  `application/modules/traz-prod-trazasoft/third_party/MX/Modules.php`.
- **Qué:** hoy dice `list($module, $params) = each($module)`. Tiene que quedar igual en resultado: clave y valor
  del primer elemento. `key()` y `current()` lo hacen en las dos versiones.
- **Cuidado:** confirmar si la segunda copia se usa. Si no la carga nadie, se corrige igual y se anota.
- **Comprobación:** `git grep -n "each(\$module)" -- application/third_party` no devuelve nada (en PowerShell usar
  comillas simples). El tablero, que carga módulos por este camino, abre en 8.5.

### Paso 4 — `wso2()`: que una respuesta vacía no corte la página 🔴

> ⚠️ **Este paso cambió respecto de la estrategia.** El plan macro decía "unificar las 6 copias". Al compararlas
> se vio que **no hacen lo mismo**, y unirlas cambiaría el comportamiento. Se corrige cada una en su lugar.

| Copia | Qué tiene de propio |
|---|---|
| `application/helpers/wso2_helper.php` | Si la dirección contiene `bpm`, devuelve la respuesta sin desempaquetar |
| `traz-comp-pan/helpers/wso2_helper.php` | Desempaqueta siempre |
| `traz-comp-almacenes`, `traz-prod-trazasoft` y `yudi-tools-almproc` (iguales entre sí) | Corrigen barras dobles en la dirección, y si la respuesta trae `session` la guardan como `bpm_token` |
| `sein-tools-almpantar` | Igual a las anteriores. **No se toca** |

- **Por qué importa cuál es cuál:** todas están dentro de `if (!function_exists('wso2'))`. Gana **la primera que
  se carga** en cada pedido, así que un módulo puede estar usando la de otro.
- **Qué:** el error está en `reset(reset(...))`: en 5.6, si la respuesta no es una lista, avisa y sigue con
  "nada"; en 8.5 corta la página. En las **5 copias** de los módulos dentro del plan, desempaquetar solo cuando
  hay una lista u objeto y devolver, en los demás casos, **exactamente lo mismo que devuelve hoy en 5.6**.
- **Primero la foto, después el cambio:** antes de tocar, un programa en `scripts/compat-php/` llama a cada copia
  en PHP 5.6 con las respuestas de abajo y guarda lo que devuelve. Después del cambio se corre en 5.6 y en 8.5, y
  las tres tablas tienen que ser **idénticas**.

| Respuesta a probar |
|---|
| Vacía (`""`), `null`, `{}`, `[]` |
| Un texto y un número sueltos |
| `{"a":{"b":[{"x":1},{"x":2}]}}` (lista) |
| `{"a":{"b":{"x":1}}}` (un solo elemento) |
| `{"a":null}` y `{"a":""}` |
| `{"session":"abc"}` |
| Texto que no es JSON (una página de error) |
| Llamada fallida (`status` en falso) |
| Cada una, con una dirección que contiene `bpm` y con una que no |

### Paso 5 — Errores de la base de datos

- **Dónde:** `application/config/database.php`, línea 84: `'db_debug' => (ENVIRONMENT !== 'production')`; la línea
  108 (`asset_db`) lo tiene fijo en `TRUE`.
- **Qué pasa:** desde PHP 8 el motor avisa de los errores de otra forma y cortan la página, en vez de devolver
  "falso" como hoy. Hay que conservar el comportamiento de 5.6 y dejar el error **anotado en el log**. El archivo
  va distinto en cada servidor: el cambio tiene que servir sin que Rodolfo edite nada a mano. Si no se puede,
  se lo dice en el análisis del paso 1.
- **Comprobación:** con una consulta mal escrita a propósito, en una copia local, 5.6 y 8.5 muestran lo mismo y
  las dos dejan la línea en el log. **Ningún error puede quedar sin anotar.**

### Paso 6 — Regresión completa

| Comprobación | Resultado esperado |
|---|---|
| C1 a C5 de la guía | Verde. `arranque` ahora da `5.6 OK` y `8.5 OK` |
| C6, DocTest en 5.6 | Igual que tu punto de partida |
| C7, DocTest en 8.5 | Se corre **por primera vez** y se guarda. Puede tener rojos: cada uno se anota con su causa y el requerimiento que lo resuelve. Los que sean de este requerimiento se corrigen acá |

---

## Qué NO hace

- No unifica las copias de `wso2()` ni cambia lo que devuelven.
- No agrega las opciones nuevas del framework (`cookie_samesite`, `sess_samesite`): van con la seguridad, en el
  segundo plan.
- No toca `traz-comp-formularios`.

## Puertas de aprobación 🔴

1. Análisis de impacto (paso 1).
2. Los pasos 2 y 4, **por separado**: cada uno en su propio commit, para poder volver atrás uno solo.
3. **Despliegue en DEMO:** lo decide Rodolfo. Conviene que el núcleo nuevo pase unos días en DEMO, todavía con
   PHP 5.6, antes de seguir 🔶.

## Vuelta atrás

`git revert` del commit de cada paso. Las sesiones abiertas pueden pedir ingresar de nuevo.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Cuántos días tiene que estar en DEMO antes de seguir? | Rodolfo | Cinco días hábiles, mientras Pablo avanza con REQ-023 |

## Terminado cuando

- [ ] Tools entra, navega y sale en `localhost:8085` (PHP 8.5).
- [ ] La tabla de respuestas de `wso2()` es idéntica antes y después, en 5.6 y en 8.5.
- [ ] DocTest en 5.6 da igual que antes de empezar.
- [ ] Está la lista de lo que falla en 8.5, con su causa.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
