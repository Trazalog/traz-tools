# Modelos de IA de los agentes

## Objetivo

Qué es: qué modelo de IA usa cada tipo de tarea de Quirqui, Kuntur y Faustino, a cuáles pasa si ese se cae o tarda, y cómo se revisa la lista cuando cambian los precios.
Para quién: el PM, que aprueba la lista, y quien opere o cambie el motor.
Cuándo leerlo: antes de cambiar un modelo, al revisar los gastos de IA o cuando llegue la propuesta de la revisión mensual.
Qué NO cubre: cómo instalar el motor (ver [instalar-y-operar.md](instalar-y-operar.md)) ni el modelo de la búsqueda en el conocimiento, que no cambia acá (ver más abajo).

Fecha de la última revisión: **2026-12-17** · Tarea: AGENTE-MODELOS-01

## La lista

La lista vive en **`agente/modelos-ia.toml`**, versionada en el repositorio. Cada cambio entra por propuesta de cambio, así queda la historia.

- Es la configuración **del motor**, no de Tools (`constants.php`). A la IA la llama el motor, y los avisos automáticos corren en el motor sin pasar por Tools.
- El motor la vuelve a leer si el archivo cambia: no hace falta reiniciarlo.

| Tipo de tarea | Qué incluye | Principal | Respaldos, en orden | Razonamiento |
|---|---|---|---|---|
| `consulta_datos` | Quirqui y los avisos automáticos (eventos, mediciones): preguntas sobre los datos de la empresa | DeepSeek V4 Flash | Claude Haiku 5.5 → Qwen 3.7 Flash | apagado |
| `carga_planilla` | Kuntur con una planilla subida | DeepSeek V4 Flash | Claude Haiku 5.5 → Qwen 3.7 Flash | apagado |
| `plan_y_metas` | Todo lo demás de Kuntur: planes, metas, configuración, desvíos de indicadores | Kimi K3.1 Pro | Claude Sonnet 5.5 → Claude Haiku 5.5 | medio |
| `entrevista_preguntas` | Faustino abre la entrevista y hace la pregunta siguiente | DeepSeek V4 Flash | Claude Haiku 5.5 → Qwen 3.7 Flash | apagado |
| `entrevista_ordenar` | Faustino pasa la entrevista a frases cortas para que el experto las revise | Claude Haiku 5.5 | DeepSeek V4 Flash → Kimi K3.1 Pro | apagado |

**Cómo se elige el tipo:** por el agente. Quirqui es `consulta_datos`. Kuntur es `carga_planilla` si hay una planilla en juego y `plan_y_metas` en cualquier otro caso. Faustino usa uno u otro según el paso de la entrevista.

## Qué se manda en cada pregunta

| Parámetro de OpenRouter | Valor | Por qué |
|---|---|---|
| `reasoning` | según la lista: `{"enabled": false}` o `{"effort": "low"/"medium"/"high", "exclude": true}` | Antes no se mandaba nada y la mayoría de los modelos «pensaban» por su cuenta, y eso se cobra. En una pregunta simple, Haiku gastaba 66 de 69 palabras-token en pensar |
| `provider.data_collection` | `"deny"` | Solo proveedores que no guardan ni usan las preguntas. Se apaga con `proveedores_sin_guardar_datos = false` |
| `provider.require_parameters` | `true` | Solo proveedores que soportan todo lo pedido (herramientas, razonamiento) |
| `provider.allow_fallbacks` | `true` | Si un proveedor de ese modelo se cae, OpenRouter prueba otro proveedor del **mismo** modelo |
| `max_tokens` | según la lista (1500 a 6000) | Tope de la respuesta por tipo de tarea |
| `usage.include` | `true` | Para registrar el costo de cada corrida (ya estaba) |

## Respaldos: qué pasa si algo falla

```mermaid
flowchart LR
  P["Pregunta"] --> M1["Modelo principal"]
  M1 -->|"un proveedor se cae"| PR["OpenRouter prueba<br/>otro proveedor<br/>del mismo modelo"]
  M1 -->|"el modelo falla<br/>o tarda más de 60 s"| M2["Respaldo 1"] -->|falla| M3["Respaldo 2"] -->|falla| E["Error: avisa<br/>qué modelos fallaron"]
```

- **Pasa al respaldo** si el modelo devuelve error, si contesta vacío o con un error adentro, o si no contesta en `segundos_max` (60 s). Antes se esperaban 120 s y no había a quién pasar.
- **No pasa al respaldo** con clave inválida (401) ni sin saldo (402), porque fallaría igual con todos.
- **Modelos que no dejan apagar el razonamiento** (Sonnet, GLM): si devuelven ese error, se reintenta el mismo modelo sin pedirlo.
- **Queda registrado** en los controles de cada corrida (`agente.interaccion`, control `modelo`): el tipo de tarea, qué modelo contestó, qué proveedor y, si hubo respaldo, cuáles fallaron y por qué.
- `GET /salud` del motor muestra el principal y los respaldos de cada tarea.

## Para probar un modelo puntual

`AGENTE_MODELO=<modelo>` en el entorno del motor **pisa la lista**: ese modelo para todo y sin respaldos. Sirve para pruebas. En demo y producción va vacía.

## De dónde salió la lista: la comparativa del 2026-12-17

Siete modelos hicieron las mismas 4 pruebas con la IA real, sobre la empresa 191 de la base de prueba manual:
- la pregunta de stock bajo a Quirqui;
- F41, la planilla en dos vueltas;
- el plan para las chancadoras;
- ordenar una entrevista de cambio de mantos.

| Modelo | Quirqui | Planilla | Plan | Ordenar entrevista | Tiempo de las 4 | Costo de las 4 (US$) |
|---|---|---|---|---|---|---|
| Nemotron 3 Ultra `:free` (el de antes) | ✅ | ✅ | ❌ no terminó | ✅ | 193 s | 0 |
| Qwen 3.7 Flash | ✅ | ✅ | ⚠️ plan repetido; sin datos inventó uno «de memoria» | ✅ | 113 s | 0,003 |
| DeepSeek V4 Flash | ✅ | ✅ | ⚠️ plan repetido; cifras inventadas que el guardián frenó | ✅ | 95 s | 0,007 |
| GLM 5.3 | ✅ | ✅ | ⚠️ buen plan, pero repetido | ❌ no devolvió nada | 153 s | 0,05 |
| Kimi K3.1 Pro | ✅ | ✅ | ✅ vio que ya había un plan en curso | ✅ | 124 s | 0,26 |
| Claude Haiku 5.5 | ✅ | ✅ | 🟡 no armó plan: los datos de fallas y las órdenes no coincidían | ✅ | 56 s | 0,02 |
| Claude Sonnet 5.5 | ✅ | ✅ | ✅ vio que ya había un plan en curso | ✅ | 65 s | 0,43 |

- «Plan repetido»: en la base ya había un plan de chancadoras en curso (el que el PM aceptó en F35). Lo correcto era avisar, no proponer otro igual.
- Con la lista ya armada, las mismas 4 pruebas costaron **US$ 0,08** en total; casi todo eso fue el plan de Kuntur.
- **Razonamiento para ordenar la entrevista:** con Haiku y DeepSeek, 5 corridas por nivel. Pensar más no armó mejores frases y sí costó más, así que quedó apagado.
- ⚠️ Fue una sola corrida por modelo en cada prueba, y la IA no responde siempre igual: son resultados orientativos.

**Precios de OpenRouter el 2026-12-17**, en US$ por millón de palabras-token, entrada / salida:
- DeepSeek V4 Flash: 0,09 / 0,18
- Qwen 3.7 Flash: 0,03 / 0,13
- Claude Haiku 5.5: 0,10 / 0,50
- GLM 5.3: 0,07 / 1,40
- Kimi K3.1 Pro: 0,21 / 8,10
- Claude Sonnet 5.5: 2,00 / 10,00

## A futuro: modelos en servidores propios

Las tareas simples (`consulta_datos`, `carga_planilla`, `entrevista_preguntas`) andan bien con modelos chicos y baratos. Son las primeras candidatas a un modelo de código abierto en servidores propios. `plan_y_metas` es la última, porque hoy solo un modelo grande la hace bien.

Supuesto, sin verificar todavía: DeepSeek, Qwen y Kimi publican sus modelos para descargar, así que lo que se prueba hoy por OpenRouter se podría llevar después a un servidor propio. Hay que confirmarlo para cada versión.

## La búsqueda en el conocimiento (embeddings) no cambia acá

Sigue con `AGENTE_MODELO_EMBEDDINGS` (hoy, `nvidia/nemotron-3.5-embed-1b`, pago: OpenRouter dio de baja la versión gratuita `:free` en diciembre de 2026; es el mismo modelo). Cambiarlo **obliga a recargar todo el conocimiento**, porque los vectores de un modelo no sirven con otro. Queda como decisión aparte.

## La revisión periódica

Los precios y los modelos cambian seguido, así que una vez por mes se repite la comparación y se propone una lista nueva. **Nunca cambia nada sola**: abre una propuesta de cambio y el PM la aprueba o la rechaza.

```mermaid
flowchart LR
  G["🎙️ grabar<br/>(local, a veces)"] --> B["📦 casos grabados<br/>agente/revision-banco/"]
  B --> R["🔄 revisar<br/>(tarea mensual de Claude)"]
  P["💲 precios del día<br/>de OpenRouter"] --> R
  R --> I["📄 informe<br/>doc/agente/revisiones/"]
  R --> L["📋 lista propuesta<br/>agente/modelos-ia.toml"]
  I & L --> PR["Propuesta de cambio<br/>→ el PM aprueba"]
```

### Los casos de prueba

Son seis, con las mismas preguntas de la comparativa del 2026-12-17:

| Caso | Tarea | Qué se controla solo, sin juez |
|---|---|---|
| `quirqui_stock` | consulta_datos | Consultó el stock y nombró los 3 artículos |
| `planilla_preguntar` | carga_planilla | Pidió el tipo, no propuso la carga todavía y fue corto |
| `planilla_cargar` | carga_planilla | Propuso la carga con EPP ×3 e Insumo ×2 |
| `plan_chancadoras` | plan_y_metas | Contestó dentro de 8 vueltas |
| `entrevista_pregunta` | entrevista_preguntas | Una sola pregunta, corta |
| `entrevista_ordenar` | entrevista_ordenar | Al menos 3 frases, sin perder 250 / 40 / 8 ni agregar cifras |

En todos los casos, además:
- **El guardián de cifras**, el mismo control del motor: si la respuesta tiene un número que no sale de los datos, no aprueba.
- **Un juez:** otro modelo de IA, configurado en `agente/revision-candidatos.toml`, le pone nota de 1 a 5 según lo que se espera de cada caso.
- **Para aprobar** hace falta pasar los controles y sacar nota 4 o más, en **todas** las repeticiones.

### Cómo arma la propuesta

- **Candidatos:** los modelos de la lista actual, más los 2 más nuevos de cada empresa de `revision-candidatos.toml` que:
  - aceptan herramientas;
  - no superan el tope de precio;
  - no son gratuitos ni variantes de imagen o de código.
- **Por cada tarea:**
  - el **principal** es el más barato que aprobó todos los casos de esa tarea sin pasar de 60 s;
  - los **respaldos** son los siguientes que aprobaron, de **otra empresa**, para que una caída de un proveedor no tumbe a los tres;
  - si ninguno aprueba, la tarea queda como estaba, con un aviso 🔴.
- **Tope de gasto** (`--tope-usd`, 5 dólares por defecto): si se alcanza, no se prueban más candidatos.

### Los comandos

**Grabar los casos.** Se corre en la terminal local, en la carpeta del repositorio, con la base de pruebas automáticas `agente_minero` y el MI de prueba levantados. Solo hace falta cuando cambian los prompts o las herramientas:

```
set -a; . ~/.agente-minero.env; . ~/.agentes-prueba.env; set +a
AGENTE_DB_NAME=agente_minero AGENTE_MODELO= .venv-agente/bin/python -m agente.revision grabar
```

Corre los casos de verdad con 3 modelos y junta lo que devolvió cada herramienta. Cada caso usa un usuario `revision.grabacion.*` y sus propuestas quedan vencidas. Después hay que revisar el diff de `agente/revision-banco/`: no puede tener claves ni datos de clientes reales, solo los de la empresa de prueba 191.

**Revisar.** Corre en cualquier lado; solo necesita `OPENROUTER_API_KEY` y `pip install httpx`:

```
python -m agente.revision revisar --escribir
```

Deja el informe en `doc/agente/revisiones/AAAA-MM-DD.md` y, con `--escribir`, la lista nueva en `agente/modelos-ia.toml`. Sin `--escribir` solo arma el informe.

### La tarea mensual de Claude

Es una tarea programada de Claude Code en la nube, que corre el primer día hábil de cada mes. Lo que tiene que hacer:
1. Partir de la rama de integración (`develop`, desde que los agentes se unieron ahí el 2026-12-21) y crear la rama `chore/AGENTE-MODELOS-revision-AAAA-MM`.
2. `pip install httpx` y `python -m agente.revision revisar --escribir --tope-usd 4.5`. El tope queda por debajo del límite de la clave (5 dólares por mes): si la revisión llegara al límite de OpenRouter, las últimas pruebas fallarían por falta de saldo en vez de cortar prolijo.
3. Guardar el informe y la lista (si cambió) en un solo commit.
4. Abrir una propuesta de cambio contra esa rama, con la tabla «Propuesta» del informe en la descripción. **Nunca unirla**: la aprueba el PM.

**La clave:** usa una clave de OpenRouter **aparte de la del motor y con tope de gasto mensual**. El PM ya la creó, con un tope de 5 dólares.
- La crea el PM en la página de OpenRouter, sección de claves (Keys).
- La carga como variable `OPENROUTER_API_KEY` en la configuración del entorno de la tarea en claude.ai/code.
- Nunca se escribe en archivos del repositorio.

⚠️ La tarea necesita que esta parte ya esté unida a la rama de integración. Hasta entonces, la revisión se corre a mano con los comandos de arriba.
