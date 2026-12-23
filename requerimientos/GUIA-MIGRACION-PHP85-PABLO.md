# Guía de Pablo — Migración a PHP 8.5, Micro Integrator y DEMO en contenedores

## Objetivo

Instrucciones para que **Pablo**, con la ayuda de DeepSeek, construya y valide paso a paso el plan de
migración aprobado por Rodolfo el 2026-12-23. Se lee completa una vez antes de empezar y se usa después
como hoja de ruta: dice qué requerimiento sigue, qué se le pide a DeepSeek, cómo se comprueba que lo hecho
está bien y cuándo hay que parar. **No** cubre el porqué de las decisiones (está en
[`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md)), la metodología general
([`GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md`](../doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md)) ni
la migración de **producción**, que va en un segundo plan.

> 🔶 = supuesto de quien escribió esto, sin confirmar. Si no coincide con la realidad, avisale a Rodolfo.

---

## 1. Qué vamos a lograr

| Hoy | Al terminar |
|---|---|
| Tools corre en PHP 5.6, sin soporte | Tools corre en **PHP 8.5**, con el mismo framework (CodeIgniter 3, versión de la comunidad) |
| Los servicios corren en WSO2 EI 6.5, sin soporte | Corren en **WSO2 Micro Integrator 4.5** |
| Producción, Pañol y parte de Almacenes no tienen prueba automática | Todos los módulos comunes tienen DocTest |
| El DEMO es una máquina armada a mano | El DEMO es **un servidor nuevo en Google con todo en contenedores** |

**Fuera del plan:** producción, otro proveedor de servidores, DNATO (lo reemplaza Administración) y las
implementaciones a medida DDPE, Residuos y SEIN. El código de esas tres **no se toca**. Yudica sí recibe
las correcciones de código, y se prueba a mano recién en el segundo plan.

**La regla de oro:** hasta que producción se migre, **todo lo que se une a `develop` tiene que andar en PHP
5.6 y también en 8.5**. Nada de sintaxis de PHP 7 u 8.

---

## 2. El camino: 13 requerimientos, de a uno

```mermaid
flowchart TD
    R21["REQ-021<br/>Banco de pruebas"] --> R22["REQ-022<br/>Núcleo"]
    R22 --> R23["REQ-023<br/>Mapa, recorredor y datos"]
    R23 --> R24["REQ-024<br/>Llamadas de riesgo y reportes"]
    R24 --> R26A["REQ-026, pasos 1 a 3<br/>DocTest de Almacenes y Pañol"]
    R26A --> R25["REQ-025<br/>DocTest de Producción"]
    R25 --> R33["REQ-033<br/>Consultas directas a servicios"]
    R33 --> R26B["REQ-026, pasos 4 y 5<br/>Cobertura y corrida de referencia"]
    R26B --> R27["REQ-027<br/>Paquete del Micro Integrator"]
    R27 --> R28["REQ-028<br/>Comparar EI contra MI"]
    R28 --> R29["REQ-029<br/>Prueba de Bonita y PostgreSQL 16"]
    R29 --> R30["REQ-030<br/>Servidor nuevo"]
    R30 --> R31["REQ-031<br/>Prueba general"]
    R31 --> R32["REQ-032<br/>🏁 DEMO nuevo"]
```

| # | Requerimiento | Tareas del plan macro | Días 🔶 | No puede empezar sin |
|---|---|---|---|---|
| 1 | [REQ-021](REQ-021-banco-de-pruebas-php.md) Banco de pruebas de PHP | 0.2, 0.3 | 2,5 a 4 | — |
| 2 | [REQ-022](REQ-022-nucleo-php85.md) Núcleo listo para PHP 8.5 | 1.1 a 1.4 | 6,5 a 9,5 | REQ-021 |
| 3 | [REQ-023](REQ-023-doctest-mapa-recorredor-datos.md) Mapa de cobertura, recorredor y datos | 3.1, 3.2, 3.5 | 7 a 12 | REQ-022 |
| 4 | [REQ-024](REQ-024-llamadas-de-riesgo-y-reportes.md) Llamadas de riesgo, reportes y librerías | 1.5, 1.6, 1.8, 1.9 | 15 a 24 | REQ-022 y REQ-023 |
| 5 | [REQ-026](REQ-026-doctest-almacenes-panol-y-referencia.md) DocTest de Almacenes, Pañol y lo que falta; referencia | 3.4, 3.6 | 16 a 26 | REQ-023. Los pasos 4 y 5, REQ-033 |
| 6 | [REQ-025](REQ-025-doctest-produccion.md) DocTest de Producción | 3.3 | 10 a 16 | REQ-023, y REQ-026 hasta el paso 3 |
| 7 | [REQ-033](REQ-033-pasar-consultas-directas-a-servicios.md) Pasar a servicios las consultas directas a la base | 3.7 | 19 a 31 | REQ-025 |
| 8 | [REQ-027](REQ-027-paquete-micro-integrator.md) Inventario del EI y paquete del MI | 2.1, 2.3 | 3 a 5 | — |
| 9 | [REQ-028](REQ-028-comparar-ei-y-mi.md) Comparar EI y MI, y conectores | 2.4 a 2.6 | 9 a 17 | REQ-026 y REQ-027 |
| 10 | [REQ-029](REQ-029-prueba-bonita-postgresql16.md) Prueba de Bonita sobre PostgreSQL 16 | 6.1 | 2 a 4 | — |
| 11 | [REQ-030](REQ-030-servidor-nuevo-contenedores.md) Servidor nuevo con contenedores | 4.1 a 4.4 | 7 a 12 | REQ-024 y REQ-028 |
| 12 | [REQ-031](REQ-031-prueba-general-bases-demo.md) Prueba general con las bases de DEMO | 5.1 a 5.4 | 11 a 18 | REQ-026 y REQ-030 |
| 13 | [REQ-032](REQ-032-demo-nuevo-en-contenedores.md) DEMO nuevo, todo en contenedores | 6.2 a 6.7 | 18 a 34 | REQ-029 y REQ-031 |

- El orden es una propuesta. Con una sola persona suma **26 a 43 semanas** 🔶. Los que dicen «—» en la última
  columna no dependen de otro. **REQ-029 ya está adelantado:** se hace en los tiempos de espera de REQ-021.
  REQ-027 puede adelantarse si Rodolfo lo decide.
- **Solo se trabaja el que figura «Listo para Pablo»** en el [índice](README.md). Los demás están en Borrador:
  se pueden leer, sin planificar ni programar. Cada uno se revisa con lo aprendido en el anterior.

---

## 3. Preparar la máquina (una sola vez)

**Dónde:** en la máquina de Pablo, terminal parada en la carpeta de Tools (por ejemplo
`C:\xampp\htdocs\traz-tools`). Los comandos de estos documentos van **en una sola línea** y sirven igual en
PowerShell y en Linux. Corré uno por vez.

| # | Qué | Comando | Tiene que dar |
|---|---|---|---|
| 1 | Docker andando | `docker run --rm php:8.5-cli php -v` | `PHP 8.5.x` |
| 2 | También la versión vieja | `docker run --rm php:5.6-cli php -v` | `PHP 5.6.40` |
| 3 | Node | `node -v` | El mismo que ya usás para DocTest |
| 4 | Tools al día | `git checkout develop` y después `git pull origin develop` | Sin errores |
| 5 | Submódulos | `git submodule update --init` | Sin errores. Si uno falla por permisos, avisá |
| 6 | DocTest andando **antes** de tocar nada | en `doctest/`: `npm run doctest -- --entorno local` | Ninguna prueba en `falla`, `otro-punto` ni `dejo-de-fallar` |

- **Si no tenés Docker** 🔶: instalá Docker Desktop. Sin Docker no se puede probar PHP 8.5.
- **Guardá el resultado del paso 6.** Es tu punto de partida: si después algo da rojo, ahí se ve si ya venía así.
- **Bases y servicios de DEV:** hace falta la VPN, y la máquina de PostgreSQL de DEV suele estar **apagada para
  ahorrar**. Avisale a Rodolfo **antes** del día que la necesites.

---

## 4. Cómo se trabaja cada requerimiento

```mermaid
flowchart LR
    A["1. Plan<br/>DeepSeek Pro"] --> B{"Rodolfo:<br/>✅ Plan aprobado"}
    B --> C["2. Una tarea<br/>DeepSeek Flash"]
    C --> D["3. Comprobaciones<br/>Pablo las corre"]
    D -->|rojo| C
    D -->|verde| E["4. Verificación<br/>DeepSeek Pro,<br/>conversación nueva"]
    E -->|observa algo| C
    E -->|aprueba| F["5. Commit"]
    F -->|quedan tareas| C
    F -->|última| G["6. Cierre y<br/>revisión de Rodolfo"]
```

1. **Rama.** `git checkout develop`, `git pull origin develop` y `git checkout -b feature/req-0NN-nombre-corto`.
2. **Plan.** Abrí DeepSeek **Pro** y pegá el **pedido M1**. Deja el plan en `requerimientos/REQ-0NN-….plan.md`.
   Leelo vos antes de mandarlo.
3. **Propuesta de cambio en borrador**, solo con el plan. **No se programa nada** hasta que Rodolfo comente
   `✅ Plan aprobado`.
4. **Una tarea por vez.** Conversación nueva con DeepSeek **Flash** y **pedido M2**.
5. **Corré vos las comprobaciones** de la tarea (sección 6). Lo que DeepSeek dice que anduvo no cuenta: cuenta lo
   que ves en tu terminal.
6. **Verificación cruzada.** Conversación **nueva** con DeepSeek **Pro** y **pedido M3**. Mira el cambio con ojos
   frescos, sin saber qué quiso hacer el otro.
7. **Commit** de esa tarea, solo con todo verde.
8. **Cierre.** Con todas las tareas hechas, **pedido M5**, y pasás la propuesta a «Ready for review» con la tabla
   de evidencia (sección 7). Une Rodolfo, o vos después de su «Approve».

**Si se toca un submódulo** (Almacenes, Pañol, Producción, Mantenimiento y otros), el código va en el
repositorio del módulo: rama con el mismo nombre, propuesta a `develop` **del módulo**, se une primero, y después se
mueve el puntero en `traz-tools`. Detalle: sección 1 de
[`REGLAS-PARA-AGENTES.md`](../doc/metodologia/REGLAS-PARA-AGENTES.md).

> ⚠️ **No uses `scripts/dev/ejecutar-req.ps1` para estos requerimientos.** Está armado para pantallas de
> Administración: prueba solo casos ADM y su modo `-Plan` da los casos por validados, que es tarea de Rodolfo.

---

## 5. Pedidos para DeepSeek, listos para copiar

Reemplazá lo que está entre `<` y `>`.

### M1 — Armar el plan (DeepSeek Pro)

```text
Leé completos, en este orden: CLAUDE.md, doc/metodologia/REGLAS-PARA-AGENTES.md,
requerimientos/GUIA-MIGRACION-PHP85-PABLO.md y requerimientos/<REQ-0NN-archivo.md>.
Escribí el plan en requerimientos/<REQ-0NN-archivo>.plan.md. No programes nada.

- Una sección "### Tarea N — nombre" por tarea, de 1 a 2 horas cada una, en orden.
- Cada tarea dice: qué paso del requerimiento cubre, qué archivos toca, en qué repositorio,
  qué comprobaciones se corren y qué resultado exacto tienen que dar, y cómo se vuelve atrás.
- Antes de listar un archivo o una línea, abrilo y confirmá que existe. Si el requerimiento
  no coincide con el código, anotalo en "Diferencias encontradas" y no lo resuelvas solo.
- Secciones obligatorias al final: "Puertas de aprobación" (todo lo que toca el núcleo, con su
  análisis de impacto), "Ramas y propuestas de cambio", "Supuestos" y "Dudas para Rodolfo".
- Ningún paso del requerimiento puede quedar sin tarea. Cerrá con una tabla paso → tarea.
```

### M2 — Hacer una tarea (DeepSeek Flash)

```text
Leé doc/metodologia/REGLAS-PARA-AGENTES.md y cumplilo. Hacé SOLO la Tarea <N> del plan
requerimientos/<REQ-0NN-archivo>.plan.md. El plan está aprobado.

- El código tiene que andar en PHP 5.6 y en PHP 8.5: sin ??, sin tipos de retorno, sin tipos
  escalares, sin <=>, sin match, sin argumentos con nombre.
- Cambio mínimo. No reordenes, no renombres, no "mejores" lo que no pide la tarea.
- Ninguna función puede devolver algo distinto de lo que devolvía en PHP 5.6.
- No tapes errores con @, ni con try/catch vacíos, ni bajando el nivel de avisos.
- No toques ddpe-tools-pro, traz-tools-resi ni sein-tools-almpantar.
- No hagas commit. No te conectes a ningún servidor.
- Si algo falla dos veces, pará y mostrame el error completo.
Al terminar: lista de archivos tocados, qué cambió en cada uno y qué comprobaciones tengo que correr.
```

### M3 — Verificar con ojos frescos (DeepSeek Pro, conversación NUEVA)

```text
Sos revisor. No programaste esto y no tenés que defenderlo. No modifiques ningún archivo.
Leé requerimientos/<REQ-0NN-archivo.md>, la Tarea <N> de su plan y el resultado de "git diff"
(y "git -C application/modules/<modulo> diff" si toca un submódulo).

Contestá punto por punto, con archivo y línea como evidencia:
1. ¿Hace todo lo que pide la tarea? ¿Hace algo que NO pide?
2. Por cada función cambiada: ¿quién la llama y qué hace con lo que devuelve? ¿Devuelve lo mismo
   que antes con: respuesta vacía, null, un solo elemento, una lista y un texto?
3. ¿Hay algo que no ande en PHP 5.6? ¿Y en PHP 8.5?
4. ¿Se tapó algún error en vez de corregirlo? ¿Se salteó o aflojó alguna prueba?
5. ¿Toca el núcleo sin aprobación? ¿Hay claves, direcciones o datos de una empresa?
6. ¿Qué comprobación falta para estar seguros?
Terminá con APROBADO u OBSERVADO y la lista de lo que hay que corregir. Si no pudiste comprobar
algo, decilo: no lo des por bueno.
```

### M4 — Algo dio rojo (DeepSeek Flash; si falla dos veces, Pro)

```text
Esta comprobación dio rojo. Comando: <comando>. Salida completa: <pegar la salida>.
Antes de cambiar nada decime: qué falla, por qué, y si ya fallaba antes de esta tarea (compará con
develop). Recién después proponé el arreglo más chico. No cambies la prueba ni el caso de uso para
que dé verde. Si es un error que ya existía en develop, no lo arregles: redactá una fila para
doc/hallazgos/REGISTRO.md y avisame.
```

### M5 — Cerrar el requerimiento (DeepSeek Pro)

```text
Armá el cierre de requerimientos/<REQ-0NN-archivo.md>. No programes.
1. Tabla: cada paso del requerimiento, la tarea que lo hizo, la comprobación y su resultado real.
   Si falta una evidencia, escribí FALTA: no la inventes.
2. Actualizá el estado en requerimientos/README.md, la tabla de avance de
   requerimientos/GUIA-MIGRACION-PHP85-PABLO.md y doc/v3/STATE.md.
3. "Lo que aprendimos": qué cambiaría en los requerimientos siguientes, uno por uno.
4. Descripción de la propuesta de cambio: Qué cambia / Por qué / Cómo lo verifiqué.
```

---

## 6. Las comprobaciones de siempre

Los comandos C1 a C5 los construye **REQ-021**; el C8 lo construye **REQ-023**. Hasta entonces no existen.
Se corren en la carpeta de Tools, salvo donde dice `doctest/`.

| # | Qué mira | Comando | Verde es |
|---|---|---|---|
| C1 | Que todo compile en 5.6 y en 8.5 | `node scripts/compat-php/compat.mjs compila` | `0 archivos nuevos que no compilan` |
| C2 | Que las clases no choquen en 8.5 | `node scripts/compat-php/compat.mjs herencia` | `0 choques` |
| C3 | Sintaxis o funciones prohibidas entre 5.6 y 8.5 | `node scripts/compat-php/compat.mjs analizador` | `0 errores nuevos` |
| C4 | Llamadas de riesgo sin revisar | `node scripts/compat-php/compat.mjs riesgo` | El número no sube; en REQ-024 baja hasta 0 |
| C5 | Tools prendido en las dos versiones | `node scripts/compat-php/compat.mjs arranque` | `5.6 OK` y `8.5 OK` |
| C6 | DocTest con Tools en **PHP 5.6** | en `doctest/`: `npm run doctest -- --entorno local` | Nada en `falla`, `otro-punto` ni `dejo-de-fallar` |
| C7 | DocTest con Tools en **PHP 8.5** | El mismo comando, con la dirección del contenedor de 8.5 en `doctest/.env` | **Igual que C6**, prueba por prueba |
| C8 | Que todas las pantallas abran sin error | en `doctest/`: `npm run recorredor -- --entorno local` | `0 pantallas con error` |

**Cuándo se corre cada una**

| Momento | Comprobaciones |
|---|---|
| Después de cada tarea que toca PHP | C1 a C5, y las pruebas de DocTest del módulo tocado |
| Antes de pasar el requerimiento a revisión | Todas, C1 a C8 |
| Si la tarea toca un `.dbs` | Además `python3 scripts/ci/dbs-sin-parametros-repetidos.py` |

- **Una prueba salteada no es verde.** Una prueba que dejó de fallar sola tampoco: hay que entender por qué.
- **Diferencia entre C6 y C7 = trabajo pendiente.** Es exactamente lo que esta migración tiene que dejar en cero.

---

## 7. Qué se pega en la propuesta de cambio

```markdown
| Paso del requerimiento | Tarea | Comprobación | Resultado (salida real) |
|---|---|---|---|
| Paso 1 — … | 1 | C1 | 0 archivos nuevos que no compilan |

DocTest en PHP 5.6: <N> pruebas, <N> bien, <N> errores conocidos, <N> salteadas
DocTest en PHP 8.5: <N> pruebas, <N> bien, <N> errores conocidos, <N> salteadas
Verificación M3: APROBADO (se adjunta la respuesta completa)
Pendiente o no comprobado: <qué y por qué, o "nada">
```

---

## 8. Cuándo parar

| Pasa esto | Qué hacés |
|---|---|
| Flash falla dos veces lo mismo | Pasás a Pro |
| Pro falla dos veces | Pará y mandale a Rodolfo el error completo; lo mira con Claude |
| Hay que tocar el **núcleo**: `core` o `dnato` en la base, `constants.php`, `.dbs`, `_backend/api/`, Bonita, `traz-comp-formularios`, ingreso o registración | Análisis de impacto y **esperar el OK de Rodolfo**. Cada requerimiento marca esas puertas con 🔴 |
| El código no coincide con lo que dice el requerimiento | Pará: puede estar mal el requerimiento |
| Aparece un error que ya existía | Se anota en `doc/hallazgos/REGISTRO.md`. No se arregla de paso |
| Falta un caso de uso | **Pedido C** de la metodología: se redacta en borrador y lo valida Rodolfo |
| Hace falta entrar a un servidor | Entrás vos, que sos administrador. Si solo se mira o se copia, avisás antes. Si se cambia, reinicia o apaga algo, o si es **producción**, esperás el OK de Rodolfo |

**Nunca:**

- 🚫 Darle a DeepSeek acceso, claves o archivos `.env` de un servidor. DeepSeek escribe los comandos; los corre una persona.
- 🚫 Apuntar una prueba a producción.
- 🚫 Subir `.env`, `doctest/entornos/*.json`, `.env.car`, claves ni copias de bases.
- 🚫 Commit directo a `develop` o `master`.

---

## 9. Quién hace qué

| Cosa | Pablo con DeepSeek | Rodolfo |
|---|---|---|
| Planes, código y pruebas | ✅ Hace | Aprueba |
| Análisis de impacto del núcleo | ✅ Escribe | 🔴 Aprueba |
| Casos de uso nuevos | ✅ Propone en borrador | 🔴 Valida |
| Mirar o copiar datos de DEMO | ✅ Pablo por SSH, con aviso previo | Se entera |
| Mirar algo en producción | ✅ Pablo, y solo lectura | 🔴 Da el OK antes |
| Crear la máquina en Google, dominios, reglas de red, claves | Escribe los pasos y los ejecuta Pablo, si tiene permiso en la consola 🔶 | 🔴 Aprueba antes |
| Servicios de WSO2, Bonita y datos de prueba | ✅ Con DeepSeek **Pro** desde el principio | Lo mira con Claude si Pro no puede |
| Encender el DEMO nuevo y apagar el viejo | Prepara | 🔴 Decide |

---

## 10. Avance

Se actualiza al cerrar cada requerimiento (pedido M5).

| REQ | Estado | Propuesta de cambio | DocTest 5.6 | DocTest 8.5 | Fecha |
|---|---|---|---|---|---|
| 021 | Listo para Pablo | | | | |
| 022 | Borrador | | | | |
| 023 | Borrador | | | | |
| 024 | Borrador | | | | |
| 025 | Borrador | | | | |
| 026 | Borrador | | | | |
| 027 | Borrador | | — | — | |
| 028 | Borrador | | | | |
| 029 | Listo para Pablo, en las esperas de 021 | | — | — | |
| 030 | Borrador | | — | | |
| 031 | Borrador | | — | | |
| 032 | Borrador | | — | | |
| 033 | Borrador | | | | |
