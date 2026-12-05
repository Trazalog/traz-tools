# Prueba de los agentes · ronda 1 (bloque A)

## Objetivo

- 📌 Es el **registro de lo que opinó el PM en la ronda 1** de la prueba manual de los agentes (2026-12-02, bloque A) y **qué se hizo con cada opinión**: error arreglado, pedido nuevo o queda así.
- 🕐 Sirve para saber, en la ronda 2, por qué cambió cada función del guion.
- 🚫 **No cubre** el guion en sí ([guion-prueba-agentes.md](../guion-prueba-agentes.md)) ni el detalle de los errores ([hallazgos.md](../hallazgos.md)).

- Las opiniones se copiaron de la planilla de la ronda 1 (https://claude.ai/artifact/Ngo64wtGK3TB7jjUQoBKwA, colección `opiniones`) el 2026-12-02.
- El PM probó solo el bloque A, encontró errores que bloqueaban la prueba y pidió corregir antes de seguir. La ronda 2 vuelve a probar todo.

## Decisiones que tomó el PM al leer el resultado

| Tema | Decisión |
|---|---|
| A · Quirqui no veía las órdenes (F07) | Lo que use menos memoria. Se resolvió con un puente liviano 8290 → 8301 (H-12) |
| B · Panel y pantalla completa (F01, F05, F13) | Franja a la derecha que se agranda. Sugerencias plegables: se abren con el mouse, se fijan con un clic, titilan al llegar. Sin chat de pantalla completa. **Sonidos** al abrir, cerrar, pensar y responder, **configurables** |
| C · «No sabe pero responde» (F12) | C1: dice que no lo tiene registrado y **ofrece** la práctica general; la cuenta solo si le dicen que sí |
| D · Botón de inicio (F08) | Hacerlo ahora: **Inicio** con una casita, igual que tocar el logo |
| H-1 y H-3 (permisos del operario) | Se ven después |

## Opinión por opinión

| F | Estado | Lo que dijo el PM | Qué es | Qué se hizo |
|---|---|---|---|---|
| F01 | ✏️ media | «No entiendo esta pantalla de Agente Minero, ¿no la reemplaza el chat de Quirqui?» | Pedido | Decisión B: el menú ya no abre un chat aparte, abre el panel agrandado |
| F02 | ✅ | «¿Son fijas o variables?» | Pregunta | Son variables: salen de los datos del momento y de la pantalla |
| F03 | ✅ | «Es configurable, ¿no? Dejar documentado dónde» | Pregunta | Sí: `AGENTE_SUGERENCIAS_MAX` y `AGENTE_SUGERENCIA_SILENCIO_DIAS`. Quedó escrito en F03 del guion; ya estaba en [instalar-y-operar.md](../instalar-y-operar.md) |
| F04 | ✅ | — | — | — |
| F05 | ✏️ alta | «La tabla se ve como texto, toda cortada. Las propuestas tapan el chat; la ventana tiene que ser más grande…» | Error + pedido | Error H-13: el panel no armaba tablas. Pedido: decisión B |
| F06 | — | «Los datos están ok, pero veo los mismos inconvenientes de F05» | Igual que F05 | Igual que F05 |
| F07 | ✏️ alta | «Me respondió "No hay órdenes de trabajo cargadas". Además no veo el menú de Mantenimiento» | Error del entorno + datos de prueba | H-12 (puente). El operario de prueba ahora tiene Mantenimiento |
| F08 | ✏️ media | «Poner Inicio al lado de Mis Tareas. Me llevó a la bandeja, no al tablero» | Pedido + error del guion | Decisión D: botón **🏠 Inicio**. El guion mandaba al operario al Tablero, que es del administrador: F08 se reescribió |
| F09 | ✏️ alta | «El alta se abre en una ventana y no se puede tocar Quirqui. Si abro Quirqui antes, explica la pantalla de atrás» | Error | H-14: el panel queda por encima, se puede escribir, y Quirqui sabe qué ventana está abierta |
| F10 | — | «No la pude hacer» | Error del guion | H-15: el guion pedía el motivo «Incompleta», que el panel no tenía. Se agregó el botón |
| F11 | ✅ | — | — | — |
| F12 | ✏️ alta | «Es confuso: no sabe, pero responde» | Pedido | Decisión C1, en las instrucciones de Quirqui. Probado con la IA real el 2026-12-02 |
| F13 | ❌ | «Esta pantalla no me gusta, es confusa» | Pedido | Decisión B: se sacó el chat de pantalla completa |

## Qué se prueba de nuevo en la ronda 2

- Todo el guion, del bloque A al J: los cambios del panel afectan a todos los bloques.
- Funciones nuevas: **F48** (agrandar y ensanchar el panel) y **F49** (sonidos).
- En el guion, lo que cambió está marcado con 🆕.
