# Prueba de los agentes · ronda 2 (bloques A a D)

## Objetivo

- 📌 Es el **registro de lo que opinó el PM en la ronda 2** de la prueba manual de los agentes (2026-12-02) y **qué se hizo con cada opinión**.
- 🕐 Sirve para saber, en la ronda 3, por qué cambió cada función del guion.
- 🚫 **No cubre** el guion en sí ([guion-prueba-agentes.md](../guion-prueba-agentes.md)) ni el detalle de los errores ([hallazgos.md](../hallazgos.md)). La ronda anterior está en [ronda-1.md](ronda-1.md).

- Las opiniones se copiaron de la planilla de la ronda 2 (https://claude.ai/artifact/XHB5dquPqkkhqvaxBeMU6v, colección `opiniones`) el 2026-12-02.
- El PM llegó hasta el bloque D y no pudo seguir: el experto no veía **Capturar conocimiento** (H-16). Pidió hacer todo lo que había opinado y volver con una ronda 3.

## Opinión por opinión

| F | Estado | Lo que dijo el PM | Qué es | Qué se hizo |
|---|---|---|---|---|
| F01 | ❌ media | «Agente Minero no debería abrir ninguna página, simplemente desplegar sus menús hijos» | Pedido | «Agente Minero» quedó sin dirección, como los demás padres del menú. Se sacó la página «Tus asistentes» |
| F02 | ✏️ baja | «Necesito que también haga un ruidito. Si el panel estaba abierto cuando entro en Artículos, no aparecen las sugerencias» | Pedido + error | Doble «tic» al llegar sugerencias, con su casilla en 🔊. Error H-17: ahora se buscan también al cambiar de pantalla |
| F03 a F07 | ✅ | «Sí, ok», «Genial» | — | — |
| F08 | ✅ | «A Mis Tareas deberíamos ponerle un iconito también» | Pedido | Ícono de tareas en **Mis Tareas** |
| F09 a F12 | ✅ | — | — | — |
| F13 | ❌ | «No» | Pedido (igual que F01) | Igual que F01 |
| F14 | ✏️ | «Me parece que sí [que Kuntur aparezca solo], sobre todo la primera vez que se loguea el administrador» | Pedido | Mientras la empresa no esté configurada, el panel se abre solo en Kuntur, una vez por sesión |
| F15 | ✏️ | «No me queda claro qué configurás con esto, estaría bueno que lo explique» | Pedido | Cada pregunta dice para qué sirve, y la invitación lista lo que se configura |
| F16, F17 | ✅ | — | — | — |
| F18 | ✏️ | «Kuntur debe insistir hasta que cargue sus depósitos, o le diga "voy a usar solo el depósito por defecto"… ¿generamos un depósito por defecto?» | Pedido + pregunta | **No se genera**: en desarrollo, las empresas recién dadas de alta tienen 0 depósitos (las de DocTest que tienen «Deposito 1» lo cargaron después). Por eso no hay «usar el de por defecto»: «Cargar tus depósitos» va primero, sin «No me interesa», con **Cargar uno ahora** (propone un «Depósito principal») y **Más tarde** (vuelve al día siguiente) |
| F19 | ✅ | — | — | — |
| F20 | ✏️ media | «¿Por qué habla de taxonomías? ¿Y por qué solo de órdenes de trabajo? Realmente no se entiende» | Pedido | El criterio es el del diseño original, pero el texto estaba en jerga. Decisión del PM: el sistema propone el orden y el experto lo puede cambiar. Va con el replanteo de Faustino |
| F21, F23 a F25 | ✅ | — | — | — |
| F22 | ✏️ alta | «No es la intención que los administradores respondan las preguntas… El requerimiento original es que un experto de Trazalog haga eso… tengo que poder subir pdf, excel, doc… esos temas debería poder ir diseñándolos el experto» | **Error de planteo mío** (H-18) | Replanteo en [plan-faustino-consola-trazalog.md](../plan-faustino-consola-trazalog.md): Faustino y la curaduría pasan a Dnato, con roles Experto y Curador Trazalog. Los bloques D y E del guion quedan suspendidos |
| F48 | ✅ | «Estaría bueno que si lo agrando comprima el menú, ¿a eso te referís con empuje?» | Pedido | Al agrandar, el menú de la izquierda se achica solo y vuelve al achicar o cerrar |
| F49 | ✅ | — | — | — |
| General | — | «Las letras y la imagen de Quirqui están muy pequeñas… agrandar o achicar fuentes con algún control al lado del volumen» | Pedido | **A−** y **A+** en la cabecera; imagen de la cabecera de 32 a 44 px |
| General | — | «En los links de ayuda, no está bueno que pierda foco, sería genial abrir un modal en la misma pantalla que no ocupe todo» | Pedido | La ayuda se abre en una ventana al costado del panel. Las citas `ayuda/…html` de las respuestas ahora son enlaces |
| Bloque D | — | «No pude probar porque la opción Capturar conocimiento no aparece» | Error de Tools | H-16: arreglado en la rama, **pendiente de aprobación** ([análisis](../analisis-impacto-menu-H16.md)). En DEV, además, se reordenó el menú |

## Qué se prueba de nuevo en la ronda 3

- Todo el guion, del bloque A al J.
- Funciones nuevas: **F50** (tamaño de letra) y **F51** (los depósitos insisten).
- En el guion, lo que cambió desde la ronda 2 está marcado con 🆕.
