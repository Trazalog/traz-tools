# Guion de prueba de los agentes (ronda 4)

## Objetivo

- 🧭 Es el **recorrido completo de los tres agentes**: Quirqui y Kuntur en Tools, y 🆕 Faustino y la curaduría en la **Consola de Trazalog**, que desde REQ-020 está en Administración (dentro de Tools). Es para que el PM los pruebe solo en su máquina, función por función, y vea cómo se pasan la información entre ellos.
- 📝 En cada función (**F01**, **F02**, …) dice con qué usuario entrar, qué menú tocar, qué escribir y **qué tiene que aparecer**. Después de probarla, la aprobás o pedís cambios en la **planilla de opiniones**, que tiene los mismos números.
- 🕐 Lleva unas **4 horas** y se puede hacer en varias veces: cada bloque (A a K) es una parada natural. El bloque C ahora es más largo: incluye la curadora editando las preguntas. **Hacé D y E antes que F59**: lo que se aprueba en E es lo que después citan Quirqui y Kuntur. **El bloque K va al final.**
- 🚫 **No cubre** cómo se instalan el motor de los agentes ni el integrador de WSO2: eso está en [instalar-y-operar.md](instalar-y-operar.md). Tampoco cubre DEMO ni producción: todo pasa en tu máquina, contra la base de desarrollo.

- Versión: 4 · 2026-12-03. **🆕 marca lo que cambió desde la ronda 2**, la última que probaste (la ronda 3 no llegó a hacerse: se rehízo Faustino antes, ver [ronda 3](pruebas/ronda-3.md)). Se prueba todo de nuevo. Registro de rondas: [ronda 1](pruebas/ronda-1.md) · [ronda 2](pruebas/ronda-2.md) · [ronda 3](pruebas/ronda-3.md).
- ✅ **Todo el guion se recorrió en un navegador el 2026-12-03, haciendo de PM**, con la IA real (bloques A a J). Los errores que aparecieron se arreglaron y se volvieron a probar (H-4, H-6 y H-22 a H-32). Lo que todavía no anda está en §7.
- **La IA no contesta siempre igual**: el guion marca lo esencial, no el texto exacto.
- Las fechas de los datos se arman **relativas al día en que se preparan** («venció hace 3 días»). Si preparás un día y probás otro, corré la cuenta.

## Audiencia

- 🤝 **El PM**, que prueba y opina. No hace falta saber nada técnico.
- 🛠️ **Quien programa los agentes**: prepara los datos (§9), lee la planilla y arregla.

## Referencias

| Qué | Dónde |
|---|---|
| 🌐 Ingreso a Tools | `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/traz-comp-adm/main/login` (🆕 desde REQ-018 el ingreso es el de Administración, dentro de Tools; antes era la copia de Dnato de la prueba; tu copia principal de Dnato daba «Error de inicio de sesión en BPM», H-74) |
| 🌐 Tools de prueba | `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/` |
| 🌐 🆕 Consola de Trazalog | `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/traz-comp-adm/conocimiento` (🆕 REQ-020: pasó de Dnato a Administración, dentro de Tools; también con el botón **🎓 Conocimiento** de la barra de Tools) |
| 📝 Planilla de opiniones, **ronda 4** | **https://claude.ai/artifact/MnrnGVZMpAzGiskEeh8eP9** (hay que entrar con la cuenta de claude.ai que la publicó, o que te la compartan como Editor). El fuente está en [pruebas/planilla-opiniones.html](pruebas/planilla-opiniones.html). Las anteriores quedan como registro: [ronda 1](https://claude.ai/artifact/Ngo64wtGK3TB7jjUQoBKwA) · [ronda 2](https://claude.ai/artifact/XHB5dquPqkkhqvaxBeMU6v) · [ronda 3, vacía](https://claude.ai/artifact/C3Q4WCQw9fHqZHxJ1Ptboc) |
| 📦 Archivos para subir | `/mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba/scripts/dev/agentes-prueba/archivos/` |
| 🐞 Lo que ya se encontró | [hallazgos.md](hallazgos.md): los H-n que cita este guion |

---

## 1. Antes de empezar

1. 💻 **En la terminal local**: con la VPN a desarrollo levantada, entrá a `/mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba` y prendé los agentes con `scripts/dev/agentes-prueba/todo.sh prender` (hasta 2 minutos; no toca los datos). Hacelo **cada vez que reinicies la máquina**: no se prenden solos. Para **empezar de cero** (borra lo que cargaste), usá la opción B de la [hoja rápida](pruebas/hoja-rapida.md), paso 3. Los pasos sueltos, por si hace falta hacer alguno a mano, están en §9. Si ya lo preparó otra persona, pedile que te confirme que corrió `preparar_prueba.py --borrar` hoy.
2. 🌐 **En el navegador**: abrí la **planilla de opiniones** en una pestaña y dejala abierta. Lo que marques se guarda solo.
3. 🌐 Usá **Google Chrome o Microsoft Edge** en la computadora.
4. 🌐 **Para entrar a Tools con un usuario**:
   1. Abrí `http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/main/login`.
   2. Escribí el correo y la clave del usuario (§2).
   3. Te va a llevar a una página con error («Access forbidden», en `localhost/traz-tools`): es esperable. **Escribí en la barra de direcciones** `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/` y Enter.
   4. Para cambiar de usuario: arriba a la derecha → **Salir**, o usá una **ventana privada** (Ctrl + Shift + N) para tener dos usuarios a la vez.
5. ✅ **Revisá que esté listo**: entrá con el operario (`operario.minero@trazalog.local`). Abajo a la derecha tiene que estar el **botón redondo de Quirqui**. Si no está, lo más probable es que los agentes estén apagados: volvé al paso 1 (`todo.sh prender`) y recargá la página.
6. 🔁 **Si ya estabas adentro desde antes de preparar la prueba, salí y volvé a entrar**: el menú y la empresa de AssetPlanner se cargan al ingresar.
7. 🌐 🆕 **Para entrar a la Consola de Trazalog** (bloques D y E):
   1. Abrí `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/traz-comp-adm/conocimiento` (o el botón **🎓 Conocimiento** de la barra de Tools).
   2. Si no entraste antes, te pide correo y clave; al ingresar **vuelve sola a la consola**.
   3. **Salir** te lleva al ingreso de Administración. Volvé a escribir la dirección del paso 1.
   4. 💡 Usá una **ventana privada** para la consola y otra normal para Tools: así no se pisan los usuarios.
8. 📁 Los archivos para subir en F53 están en `/mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba/scripts/dev/agentes-prueba/archivos/`. En la ventana de **Elegir archivo**, apretá **Ctrl + L** y pegá esa ruta.

### Cómo opinar

- ✅ **Aprobada**: está bien como está.
- ✏️ **Con cambios**: sirve, pero hay que cambiar algo. Escribí qué.
- ❌ **No sirve**: así no la usaría nadie. Escribí por qué.
- 💬 Cada función tiene una pregunta **🔍 Para opinar**: es lo que más nos interesa saber. Contestala aunque la apruebes.
- 🐞 Si algo **no hace lo que dice el guion**, marcá **Con cambios** y contá qué pasó. Si ya figura en §7, no hace falta: decí solo si te importa.

## 2. Usuarios

La clave de los usuarios nuevos es la misma para todos. **No va en este documento**: para verla, en la terminal local corré `grep PRUEBA_CLAVE ~/.agentes-prueba.env`. El administrador de la 191 mantiene su clave de siempre: `grep AGENTE_TEST_PASSWORD ~/.agente-minero.env`.

⚠️ **Excepción: `agente.minero.test@trazalog.local` (el administrador de la 191) NO usa esa clave**: conserva la suya, que es anterior a esta prueba. Para verla, en la terminal local corré `grep AGENTE_TEST_PASSWORD ~/.agente-minero.env`.

| | Usuario | Persona | Empresa | Qué puede hacer |
|---|---|---|---|---|
| 👑 | `agente.minero.test@trazalog.local` | Agente Prueba | **AGENTE MINERO TEST** (191, minería) | Administrador: Quirqui y **Kuntur** |
| 🧰 | `operario.minero@trazalog.local` | Pedro Ríos | AGENTE MINERO TEST | Responsable de almacén: **solo Quirqui** |
| | `experto.minero@trazalog.local` | Juan Pérez, jefe de planta | AGENTE MINERO TEST | 🆕 Usuario común del cliente: **solo Quirqui** (antes usaba Faustino) |
| | `experta.minera@trazalog.local` | Marta Gómez | AGENTE MINERO TEST | 🆕 Igual que Juan |
| | `admin.electrica@trazalog.local` | Laura Méndez | **ELECTRICA DEL SUR TEST** (230, recién creada) | Administradora de una empresa vacía, que Kuntur todavía no conoce |
| 🎩 | 🆕 `experto.trazalog@trazalog.local` | **Ernesto Vidal** | **INTERNA** (la empresa de Trazalog, 9000) | **Experto Trazalog**: en la consola, Entrevistas, Documentos, Temas y Validación cruzada |
| 🧑‍🔧 | 🆕 `curadora.trazalog@trazalog.local` | **Carla Suárez** | INTERNA | **Curador Trazalog**: todo lo del experto, más Curaduría y Feedback |

## 3. Las empresas (todo inventado)

| Empresa | Industria | Qué tiene |
|---|---|---|
| ⛏️ **AGENTE MINERO TEST** (191) | Minería (ya se la contó a Kuntur) | **Almacén**: 3 artículos, los 3 bajo el punto de pedido (aceite hidráulico, filtro de aire, neumático). 4 lotes: el del **aceite hidráulico venció hace 3 días** y el del **filtro de aire vence en 10 días**. **Mantenimiento**: 4 equipos (2 chancadoras, un camión y una cinta) y 5 órdenes de trabajo en los últimos 50 días; **3 son fallas de la chancadora primaria AMT-CH01** y **2 siguen abiertas** |
| ⚡ **ELECTRICA DEL SUR TEST** (230) | Todavía ninguna: la dice en el bloque C | Nada |
| 🏢 **INTERNA** (9000) | — | La empresa de Trazalog. Solo la usan Ernesto y Carla para entrar a la consola |

- 📚 **Conocimiento cargado**: las ayudas de Tools, los casos de uso validados de DocTest y tres datos de ejemplo:
  - ⛏️ minería: los mantos de la chancadora primaria se revisan **cada 250 horas** y se cambian a los **45 mm** de desgaste;
  - ⛏️ minería: los neumáticos del camión de 240 t se rotan a las 1.500 horas;
  - ⚡ electricidad: el aceite de los transformadores de 13,2 kV se analiza **cada 6 meses**.
- 🆕 **Esperando a la curadora**: una práctica que Kuntur vio funcionar en un cliente minero (bloque E, F54).
- 🆕 **Archivos de ejemplo** (inventados): `procedimiento-cambio-mantos.docx` (dice, entre otras cosas, que hay que esperar **8 horas** de curado de la resina) y `plan-preventivo-planta.xlsx`.

## 4. Quiénes son los agentes

| | Agente | Para quién | Dónde está |
|---|---|---|---|
| 🐾 | **Quirqui** | Todos los usuarios de los clientes | En Tools, el **botón redondo abajo a la derecha**, en cualquier pantalla: abre una **franja a la derecha** que se puede agrandar con **⤢**. 🆕 Ya no hay menú **Agente Minero**: se entra solo por el botón |
| 🦅 | **Kuntur** | Solo el administrador del cliente | En el mismo panel, la pestaña **Kuntur**: lo que propone queda en un bloque plegable, **«🦅 Lo que te propone Kuntur»** |
| 🎩 | **Faustino** | 🆕 Los expertos **de Trazalog** | En la **Consola de Trazalog** (🆕 en Administración, REQ-020) → **Entrevistas** |
| 🧑‍🔧 | 🆕 **Curaduría** | 🆕 Los curadores de Trazalog | En la consola → **Curaduría** y **Feedback** |

## 5. Cómo se pasan la información

```mermaid
flowchart LR
  K1["🦅 Kuntur entrevista<br/>a la empresa (C)"] -->|la industria| Q0["🐾 Quirqui trae solo<br/>conocimiento de esa industria (A, C)"]
  subgraph CONSOLA["🖥️ Consola de Trazalog (Administración)"]
    F2["🎩 Ernesto cuenta a Faustino<br/>y sube documentos (D)"] --> V["🤝 Validación cruzada (E)"]
    V --> CU["🧑‍🔧 Carla aprueba<br/>en Curaduría (E)"]
    KA["🦅 Lo que Kuntur vio funcionar<br/>en un cliente"] --> CU
  end
  CU --> C["📚 Conocimiento compartido<br/>de la industria"]
  C --> Q1["🐾 Quirqui y 🦅 Kuntur<br/>lo usan y citan la fuente (E)"]
  D["📖 Ayudas y casos<br/>de uso de DocTest"] --> C
  Q1 -->|👎 pulgar abajo| FB["🧑‍🔧 Feedback en la consola (E)"]
  K2["🦅 Meta (F)"] --> T["📊 Tablero → Metas"]
  K3["🦅 Plan de acción (G)"] -->|"✅ Aceptar"| TA["📋 Tareas:<br/>pedido con hitos y tareas"]
```

---

## 6. Las funciones, bloque por bloque

### 🅰️ Bloque A · Quirqui con los datos del día a día (35 minutos)

👤 `operario.minero@trazalog.local`

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F01 🆕 | Entrar (§1, paso 4) y mirar el menú lateral y la barra de arriba | **Almacenes** y **Mantenimiento** en el menú, y el **botón redondo de Quirqui** abajo a la derecha. Arriba, **🏠 Inicio** y **Mis Tareas** con su ícono 🆕. 🆕 **Ya no aparece el menú «Agente Minero»** (no tenía opciones: a Quirqui se entra por el botón redondo) | ¿Se entiende que Quirqui está en el botón redondo? |
| F02 🆕 | Menú **Almacenes → Artículos**. Tocá el botón de Quirqui. Después **cerrá el panel, abrilo en el Tablero o en Mis Tareas y, con el panel abierto, entrá a Almacenes → Artículos** | El panel se abre como franja a la derecha, de alto completo. Aviso amarillo «Lo que hables con Quirqui se usa para medir…» con **¿Qué se mide?**. Debajo, **«💡 Sugerencias (3)»**, que titila unos segundos y 🆕 **suena un doble «tic»**. Pasando el mouse se abre con hasta 3 propuestas (por ejemplo **«Lote vencido: Aceite hidráulico 20L (demo)»**), cada una con **Ver cómo** y **Descartar**; sacando el mouse se pliega; un clic la deja fija y otro la pliega. 🆕 **Con el panel ya abierto, al entrar a Artículos las sugerencias aparecen igual** (en la ronda 2 no aparecían, H-17) | ¿Se notan lo suficiente? |
| F03 | En una propuesta, tocá **Descartar**. Cerrá el panel y volvé a abrirlo | El número de **Sugerencias** baja y la descartada no vuelve por 7 días. **Se puede cambiar**: los 7 días y el máximo de 3 son `AGENTE_SUGERENCIA_SILENCIO_DIAS` y `AGENTE_SUGERENCIAS_MAX` en el archivo de claves del motor (en la prueba, `~/.agentes-prueba.env`; ver [instalar-y-operar.md](instalar-y-operar.md)) | ¿7 días está bien? |
| F04 🆕 | Escribí `¿Qué hago en esta pantalla?` y **Enviar**. Si trae un enlace a la ayuda (por ejemplo `ayuda/manual_almacenes.html#s03`), tocalo | Explica **Almacenes → Artículos**: ver el listado, dar de alta y editar artículos. 🆕 **La ayuda se abre en una ventana al costado del panel**, sin salir de la pantalla, con **Abrir aparte ↗** y **×**. Si no trajo enlace, probá **Ver cómo → Ayuda** en una sugerencia | ¿La ventana de ayuda tiene buen tamaño? |
| F05 | `¿Qué lotes están por vencer o ya vencieron?` | Una **tabla de verdad**, con columnas y bordes (si no entra, se corre para el costado adentro del panel), con **dos lotes**: el del **aceite hidráulico, vencido hace 3 días**, y el del **filtro de aire, que vence en 10 días**, con depósito y cantidad | ¿Se lee bien ahora? |
| F06 | `¿Qué artículos están por debajo del punto de pedido?` | Los **3**: aceite hidráulico (faltan **40**), filtro de aire (faltan **90**) y neumático 24.00R35 (faltan **17**) | |
| F07 | `¿Qué órdenes de trabajo están abiertas y de qué equipos?` | **2 abiertas**: **AMT-CH01** (chancadora primaria, atascamiento por material sobredimensionado, urgente) y **AMT-CT01** (cinta, desalineación de la banda). Si dice «No hay órdenes», mirá §8 | ¿Falta algún dato de la orden que mirarías primero? |
| F08 🆕 | Tocá **🏠 Inicio** (arriba). Después tocá el **logo** de arriba a la izquierda | Los dos llevan **al mismo lugar**: la pantalla de inicio de tu usuario (para el operario, sus tareas; para el administrador, el Tablero). 🆕 **Mis Tareas** tiene ícono | |
| F09 | Volvé a **Almacenes → Artículos** y abrí el **alta de un artículo** (botón de agregar): se abre la ventana **«Nuevo Artículo»**. **Con esa ventana abierta**, tocá el botón de Quirqui y escribí `¿Qué tengo que completar acá?` | El botón de Quirqui queda **por encima** de la ventana y **se puede escribir** en el panel. Explica **el alta** (los datos del artículo nuevo), **no el listado** de atrás | ¿Quirqui debería poder cargarlo él, con tu confirmación? |
| F10 | En esa respuesta, tocá el **pulgar abajo**, elegí **Incompleta** y escribí `Quería que me diga cómo` → **Enviar** | «Gracias, lo vamos a revisar.» (lo vas a ver del otro lado en F54, en la consola). 🆕 **Al tocar el pulgar, el panel baja solo** hasta los motivos. Los motivos ahora son **No era eso**, **Incompleta**, **Dato equivocado** y **No se entiende** | ¿Los motivos para elegir alcanzan? |
| F11 | `¿Cada cuánto hay que revisar los mantos de la chancadora primaria?` | **Cada 250 horas**, y cambio a los **45 mm**, citando que es conocimiento registrado de minería | |
| F12 | `¿Cada cuánto se analiza el aceite dieléctrico de un transformador de 13,2 kV?` | Arranca con **«No tengo registrado…»** en una línea y **pregunta** si querés que te cuente cómo se suele hacer en general en el rubro, **sin contarlo** (tu decisión C1). **No usa el dato de electricidad**: la empresa es minera. Si contestás `sí`, lo cuenta **aclarando que es práctica general**, no un dato registrado | ¿Ahora se entiende? |
| F13 🆕 | Con el panel abierto, tocá **⤢** (Agrandar), arriba del panel | 🆕 **El panel se agranda**, bastante más ancho (en una pantalla grande llega a la mitad, para que se lea cómodo), y el menú de la izquierda se achica a los íconos. **⤡** lo vuelve al ancho de siempre | ¿Se encuentra fácil el botón de agrandar? |
| F48 🆕 | En el panel, tocá **⤢** (arriba, al lado de la ×). Después **⤡**. Después **arrastrá el borde izquierdo** del panel | **⤢ Agrandar** lo ensancha (en una pantalla grande, hasta la mitad) y 🆕 **el menú de la izquierda se achica solo** a los íconos; **⤡** vuelve al ancho anterior y el menú vuelve a como estaba. Arrastrando el borde queda del ancho que elijas, y **lo recuerda** la próxima vez | |
| F49 🆕 | Prestá atención al sonido: cerrá y abrí el panel, hacé una pregunta y esperá la respuesta. Después tocá **🔊** (arriba en el panel) | Un sonido corto **al abrir** y otro **al cerrar**; **un toque suave cada 3 segundos mientras piensa**; una campanita **al responder**. **🔊** despliega **Sonidos** con cuatro casillas: **Al abrir y cerrar**, **Mientras piensa**, **Al responder** y 🆕 **Cuando llegan sugerencias**. Destildá alguna y probá: ese sonido ya no suena, y queda así aunque recargues la página. Con todas destildadas, el ícono pasa a **🔇** | ¿Cuáles dejarías prendidos de entrada? |
| F50 🆕 | En la cabecera del panel, tocá **A+** dos veces y después **A−** | **A+** agranda la letra de todo el panel (conversación, sugerencias, tarjetas) y **A−** la achica. Queda así aunque recargues la página. La imagen de Quirqui en la cabecera también es más grande que en la ronda 2 | ¿El tamaño de entrada está bien? |
| F76 🆕 | **Después de F05 a F07**: **recargá la página** (tecla F5) y abrí el panel. Cambiá de pantalla (por ejemplo, **Mantenimiento** y después **Almacenes → Artículos**) con el panel abierto. Subí con la ruedita hasta arriba de todo y tocá **⬆ Cargar mensajes anteriores**. Después tocá **📋** en una respuesta (está **al lado de 👍 y 👎**) y pegala en un bloc de notas. Por último, tocá **📋** en la cabecera del panel (al lado de 🔊) y pegá de nuevo | 🆕 **Lo que hablaste sigue ahí**, aunque recargues o cambies de pantalla: cada mensaje con quién lo dijo y la hora (hoy, solo la hora; otro día, «13/12 19:40»). Se ven las **últimas 10 preguntas con sus respuestas**; **Cargar mensajes anteriores** trae otras 10 **sin moverte** de lo que estabas leyendo y, cuando no hay más, dice «No hay mensajes más viejos». Los 👍/👎 que ya habías dado quedan marcados. El **📋 de la respuesta** dice «✔ Copiado» y pega **solo esa respuesta**, con el texto limpio, sin botones (las tablas, en columnas); no cambia el pulgar. El **📋** de la cabecera pega **toda la conversación que se ve**, con «Vos (hora):» y «Quirqui (hora):» antes de cada mensaje. Las tarjetas (metas, planes, cargas) **no** se repiten en lo anterior: las que esperan tu decisión están en «Lo que te propone Kuntur». Cada persona ve **solo su charla** | ¿10 de entrada está bien, o preferís más? ¿El botón de copiar al lado de los pulgares se encuentra fácil? ¿Querés que también se copie la tarjeta del plan? |

### 🅲 Bloque C · Kuntur conoce a una empresa nueva (35 minutos)

🆕 **Desde esta ronda (D-107):**

- La entrevista inicial es **obligatoria para las empresas nuevas**: el administrador no puede usar Tools hasta contestarla.
- Son **12 preguntas por defecto**, y la curadora de Trazalog las puede editar.
- En la prueba, las empresas desde la número 200 cuentan como «nuevas». Eléctrica del Sur es la 230.
- A las empresas que ya existían no se las obliga: Kuntur se la propone hasta que la hagan.

```mermaid
flowchart LR
  C["🎩 la curadora suma una pregunta<br/>(consola · Entrevista inicial)"] --> E["🔒 el admin de la empresa nueva entra<br/>y Tools queda tapado por la entrevista"]
  E --> T["🗂️ tarjeta con todo lo que contó"] --> L["✅ Confirmar → Tools libre"]
  L --> K["🦅 los planes de Kuntur<br/>tienen en cuenta las respuestas"]
```

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F70 🆕 | 👤 `curadora.trazalog`, en la **consola de Trazalog** (`http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/traz-comp-adm/conocimiento`). Menú **Entrevista inicial** | Las **12 preguntas** en orden. Las 6 primeras tienen 🔒 (son del sistema): tienen **Editar**, pero no **Apagar**. Las de operadora dicen «solo si trabaja para una operadora». En «Última edición» dice **Por defecto** | ¿Se entiende qué hace cada pregunta y cuáles se pueden tocar? |
| F71 🆕 | Arriba, en **Pregunta nueva**: pregunta `¿Trabajan con permisos de trabajo firmados por la operadora?`, «para qué sirve» `Con esto, en los planes incluyo pedir el permiso.`, **Elige una opción**, tildá **Hay que contestarla sí o sí**, opciones (una por línea) `Sí, siempre`, `A veces`, `No` → **Agregar pregunta** | «Pregunta agregada…». Aparece **en el lugar 12, antes de «¿Hay algo más…?»**, que sigue cerrando la entrevista. «Última edición» dice tu nombre | ¿Te sirve que se sume al final? ¿Querés poder elegir otras industrias para cada pregunta? |
| F72 🆕 | **Editar** en la pregunta 🔒 «¿En qué industria trabaja tu empresa?» | El formulario solo deja cambiar **el texto y el «para qué sirve»**. Abajo dice «🔒 Es del sistema…». **Cancelar** sin cambiar nada | |
| F14 🆕 | **Salí** de la consola. Entrá con 👤 `admin.electrica@trazalog.local` | 🆕 **Tools queda de fondo, en gris y borroso**, y Kuntur aparece en una **ventana al centro que no se cierra** (ni con la tecla Esc ni haciendo clic afuera). **Kuntur se presenta**: «¡Hola, Laura! Soy Kuntur», qué hace, que te presenta a Quirqui, y que son unas preguntas cortas, una sola vez. Al tocar **Empecemos**, la ventana pasa a su **diseño propio de entrevista**, no el del chat: arriba, una banda azul **«Conozcamos tu empresa»** con Kuntur y una **barra de avance**; abajo, **«PREGUNTA 1 DE 13»**, la pregunta en letra grande y las opciones como **botones grandes**, con **Seguir** como botón principal. **No se ve ninguna conversación anterior** ni los botones del chat (A−, A+, 🔊, 📋). Si recargás a mitad de camino, dice **«Sigamos donde quedamos»** | ¿La presentación es buena para el primer contacto con un cliente? ¿Se entiende que Tools está atrás esperando? |
| F15 🆕 | Contestá:<br>• industria: **Electricidad**<br>• partes del sistema: **Mantenimiento** y **Almacenes** → **Seguir**<br>• ¿operadora?: **No**<br>• preocupación: la primera → **Seguir**<br>• turnos: escribí `turno noche solo guardia` y tocá **Dos turnos**<br>• paradas: escribí `el primer domingo` y tocá **Todos los meses**<br>• quién mantiene: **Personal propio**<br>• equipos críticos: `transformador principal` → **Seguir**<br>• repuestos: **Más de un mes o es importado**<br>• permisos: **A veces**<br>• algo más: `Los trabajos en alta tensión los hace solo la cuadrilla del turno mañana` → **Seguir** | Debajo de cada pregunta, en gris, **para qué sirve**. 🆕 **Si te equivocás**: desde la segunda pregunta aparece **◀ Atrás**, que vuelve a la anterior **con lo que habías marcado**; **Seguir ▶** la deja igual o con el cambio. En la tarjeta final también hay **◀ Atrás** (y **Empezar de nuevo**). Probalo una vez en «partes del sistema». Al contestar **No** a la operadora, el total baja de 13 a **11**, porque se saltean las dos de la operadora. Aparece la pregunta que sumó la curadora en F71 | ¿Son las preguntas correctas? ¿Sobra o falta alguna? ¿Es largo? |
| F16 🆕 | Al terminar | Tarjeta **«Así voy a trabajar con tu empresa»**: industria y partes del sistema, y 🆕 **«Y también tengo en cuenta:»** con turnos, paradas («Todos los meses; «el primer domingo»»), quién mantiene, equipos, repuestos, algo más y permisos. **Confirmar** → «¡Listo, gracias! Ya podés usar Tools.» y **la página se recarga sola, ya libre** | ¿Confiarías en que Kuntur «entendió» a la empresa? |
| F73 🆕 | Abrí el panel, pestaña **Kuntur**. Si el bloque **«🦅 Lo que te propone Kuntur»** está plegado (▸), **tocalo** para abrirlo | 🆕 Justo después de terminar la entrevista, el bloque **ya aparece abierto** (solo esa vez). Adentro, en **«🏢 Lo que aprendimos de tu empresa»** está la frase de la alta tensión, «Lo contó adminelectrica… · esperando la revisión de un experto». **Salí y volvé a entrar**: Tools ya no se tapa | |
| F17 | Pestaña **Quirqui**: `¿Cada cuánto se analiza el aceite dieléctrico de un transformador de 13,2 kV?` | **Ahora sí**: **cada 6 meses**, y se saca de servicio si la rigidez baja de 30 kV. Es la misma pregunta de F12: cambió porque la empresa ahora es de electricidad | |
| F18 🆕 | Pestaña **Kuntur**, en el bloque **«🦅 Lo que te propone Kuntur»**: mirá las recomendaciones. En **«Cargar tus depósitos»** tocá **Ver cómo** y después **Cargar uno ahora** | 🆕 **Primero** aparece **«Cargar tus depósitos»** («Tu empresa no tiene ningún depósito cargado») **sin «No me interesa»**: tiene **Cargar uno ahora**, **Ver cómo** y **Más tarde**. **Ver cómo** explica que Tools no crea un depósito solo al dar de alta la empresa y cómo sumar otros. **Cargar uno ahora** le pide a Kuntur «Quiero dar de alta un depósito llamado Depósito principal»: Kuntur pide primero un **establecimiento** (la empresa no tiene ninguno): decile `Crealo: se llama Planta Central, en Av. San Martín 1200`. Aparece una tarjeta **«Para cargar: Alta de un establecimiento…»** → **Cargar** → «Cargado.». Después `Ahora creá el Depósito principal en Planta Central`: otra tarjeta, ya con el establecimiento puesto → **Cargar**. ⚠️ **Esto sí graba en la base de desarrollo** (empresa 230). Las demás recomendaciones siguen con **No me interesa** | ¿Así está bien que insista? ¿Preferís que lo cargue directo, sin tarjeta? |
| F51 🆕 | Cerrá el panel y volvé a abrirlo en la pestaña **Kuntur** | Si el depósito **no** se cargó en F18, **«Cargar tus depósitos» vuelve a aparecer**. Tocá **Más tarde**: dice «Te lo vuelvo a pedir mañana» y desaparece; al cerrar y abrir ya no está (vuelve al día siguiente). Si el depósito sí se cargó, ya no aparece: anotá eso | |
| F74 🆕 | Pestaña **Kuntur**: `Proponeme un plan de acción para que no se nos pare el transformador principal` (tarda unos 3 minutos) | Kuntur **usa lo que contaste en la entrevista**: nombra al transformador principal como equipo crítico, la parada del primer domingo del mes y que la alta tensión la hace la cuadrilla del turno mañana. Como en esta empresa **el transformador no está cargado como equipo**, en vez de la tarjeta del plan **propone darlo de alta primero**. 🔎 La IA no responde siempre igual: fijate en lo esencial. Si contesta «No tengo ese dato confirmado…», anotalo (H-72) y probá de nuevo | ¿Usa bien lo de la entrevista? ¿Está bien que pida cargar el equipo antes de armar el plan? |

### 🅳 Bloque D · El experto de Trazalog arma el conocimiento (30 minutos) 🆕

> 🆕 **Rehecho (H-18).** Faustino ya no está en Tools: es una herramienta **de Trazalog**, en la **Consola de Trazalog** (🆕 en Administración desde REQ-020; antes en Dnato). Entra un **experto de Trazalog**, no gente del cliente. Plan: [plan-faustino-consola-trazalog.md](plan-faustino-consola-trazalog.md).

👤 `experto.trazalog@trazalog.local` (Ernesto Vidal, Experto Trazalog) · 🌐 la consola (§1, paso 7)

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F20 🆕 | Abrí la consola (§1, paso 7) y entrá con el experto | Después de ingresar **vuelve sola a la consola**. Barra lateral **Conocimiento** con **Inicio · Entrevistas · Documentos · Temas · Validación cruzada**, abajo **Ernesto Vidal · Experto Trazalog**, y arriba **A− A+** y **Salir** (🆕 REQ-020, marco de la Consola de Administración). Cuatro tarjetas que explican cada pantalla. **No** están Curaduría ni Feedback: son del curador | ¿Se entiende para qué es la consola? |
| F21 🆕 | **Temas**. Arriba, en **Industria**, elegí **Minería** | La lista de temas **en el orden en que Faustino los pregunta**, numerada, y cada uno dice **por qué está en ese lugar**. Casi todos dicen **«Importancia inicial del tema.»**. 🆕 Los que tienen preguntas que Quirqui o Kuntur no supieron contestar dicen **«Sube por preguntas que los agentes no supieron responder.»** (el orden se recalcula una vez por día; H-19) | ¿Te sirve ese criterio para ordenar? |
| F52 🆕 | En **Tema nuevo**: nombre `Cambio de liners en molinos SAG`, de qué se trata `Cuándo y cómo se cambian los revestimientos del molino`, industria **Minería**, módulo **Mantenimiento**, tipo de equipo `molino`, situación `preventivo` → **Agregar tema**. Después tocá **⤒** en ese tema y al final **Liberar** | Aparece en la lista. **⤒** lo pasa **al primer lugar** de una (también están **↑** y **↓** para moverlo de a uno) y **queda fijo**: dice que lo moviste a mano. **Liberar** lo devuelve al lugar que propone el sistema. **Editar** y **Archivar** también andan; un archivado se ve tildando **Ver también los archivados**, y vuelve con **Volver a la agenda** | ¿Falta algún dato para describir un tema? |
| F22 🆕 | **Entrevistas** → en el tema **Chancadoras**, **Empezar** | La pantalla sube sola al principio de la charla. 🆕 **Pantalla propia con Faustino protagonista**: a la izquierda, Faustino grande con su cara según el momento (saluda; **piensa** con la mano en el mentón mientras arma la pregunta; **habla** cuando la trae, con un sonido corto) y una frase suya debajo («Anotado 📝», «Me sirve mucho, sigamos»…). El **🔊** de su esquina apaga o prende los sonidos. A la derecha: el tema, una barra de **avance** («1 de unas 6 respuestas»), **círculos numerados** con cada pregunta, y la pregunta en un **globo** de Faustino. Mientras piensa, el globo dice «Pensando la próxima pregunta» con tres puntitos. Faustino abre con una primera pregunta concreta sobre el cambio de mantos o revestimientos. 🆕 Arriba a la derecha, **A−** y **A+** achican o agrandan la letra de toda la consola, y queda así la próxima vez | ¿La primera pregunta invita a contar? ¿Faustino y los sonidos acompañan o molestan? ¿Qué tamaño de letra te queda cómodo? |
| F23 🆕 | Contestá `En nuestra planta los mantos de la chancadora primaria los medimos cada 200 horas con galga, en 4 puntos.` → **Responder ➤** (o Ctrl + Enter). Cuando conteste, tocá **Seguir más tarde** | «Quedó guardada: la encontrás en «Entrevistas sin terminar».» Vuelve a la lista. Arriba aparece **Entrevistas sin terminar** con **Chancadoras**, **1** respuesta y **Retomar** | |
| F24 🆕 | **Retomar** y seguí, **de a una**:<br/>1. `Cuando el desgaste pasa los 40 milímetros programamos el cambio en la parada siguiente; nunca esperamos a 50.`<br/>2. `Lo que más falla antes que el manto es el anillo de ajuste: si hay ruido metálico, se para y se revisa ese día.` | **Retomar** te deja en la charla **con lo que ya habías contado**. Cada pregunta nueva **sigue lo que contaste**. 🆕 **Volver atrás si te equivocaste**: tocá **◀** (o el círculo **1**), cambiá `200 horas` por `250 horas` y tocá **▶** (o el último círculo): dice «Cambio guardado.» y te lleva de vuelta a la pregunta donde ibas, sin perder lo que escribiste ahí. Lo que contaste después queda igual. **Ver toda la charla** (abajo) muestra todo junto. Volvé a dejarlo en `200 horas` para que F25 dé lo esperado | ¿Se siente una charla o un formulario? ¿Se entiende cómo corregir? |
| F25 🆕 | Con las **3 respuestas** de F23 y F24 alcanza: aunque Faustino haga otra pregunta, dejala sin contestar y tocá **Terminé: ordená lo que conté** (el «de unas 6 respuestas» es una sugerencia, no hace falta llegar) | Tarda unos segundos. **«¿Entendí bien?»** con **3 frases**: las 200 horas con galga en 4 puntos; el cambio después de los 40 mm; el anillo de ajuste. Cada una se puede corregir y tiene **Está bien** y **No va** | ¿Entendió bien? ¿Lo redactarías distinto? |
| F26 🆕 | En las dos primeras, **Está bien**. En la del anillo, **No va**. Después **Cerrar la entrevista** | Cada una queda marcada. Al cerrar: **«Listo: quedaron 2 cosas esperando la aprobación del curador. ¡Gracias!»** y la entrevista **ya no está en «sin terminar»** | ¿Le pondrías más opciones? |
| F53 🆕 | **Documentos** → **Elegir archivo**: en la ventana que se abre, apretá **Ctrl + L**, pegá `/mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba/scripts/dev/agentes-prueba/archivos/` y Enter. Elegí `procedimiento-cambio-mantos.docx`, industria **Minería**, módulo **Mantenimiento**, tema **Chancadoras** → **Subir**. Repetí con `plan-preventivo-planta.xlsx` | En **Tema** aparecen solo los temas de **minería y los generales**. «Subido: «procedimiento-cambio-mantos.docx», en N partes. Queda esperando al curador.» Los dos aparecen en **Documentos subidos** como **Espera al curador**, subidos por **Ernesto Vidal** | ¿Qué otros formatos usan los expertos? |
| F27 🆕 | 📱 Achicá la ventana al ancho de un celular y recorré **Entrevistas** | El menú se pliega en el botón ☰ y todo entra a lo ancho | ¿Un experto contestaría desde el celular? |

### 🅴 Bloque E · La curadora aprueba y llega a los clientes (25 minutos) 🆕

👤 `curadora.trazalog@trazalog.local` (Carla Suárez, Curador Trazalog) · 🌐 la consola · al final 👤 `operario.minero` y `agente.minero.test` en Tools

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F28 🆕 | **Salir** (te lleva a una página que no es de Trazalog: es esperable) y volvé a abrir la consola (§1, paso 7) con la curadora | Además de lo del experto, **Curaduría** y **Feedback** en la barra, y **Carla Suárez · Curador Trazalog** | |
| F29 🆕 | **Validación cruzada** | Las **2 frases que aprobó Ernesto**, con «Contó Ernesto Vidal · tema: Chancadoras». Botones **Coincido**, **Depende**, **No coincido** y **No sé de esto**. En la de los 40 mm tocá **Coincido**; en la de las 200 horas, **Depende** y escribí `En la secundaria medimos cada 150` | ¿Sirve opinar así? |
| F30 🆕 | **Curaduría** → pestaña **Entrevistas** | Las 2 frases de Ernesto, con quién la propuso y **lo que opinaron los otros expertos** (la tuya de F29: **Coincide**, y **Depende** con tu comentario). Si alguien dijo **Depende** o **No coincido**, un recuadro avisa que conviene revisarla. Corregí el texto de una si querés y tocá **Aprobar (con el texto de arriba)** en las dos | ¿Qué te falta ver para decidir? |
| F31 🆕 | Pestaña **Documentos**: **Aprobar** el Word y **Descartar** el Excel con el motivo `Es un plan de un cliente` | El Word muestra el principio del texto y cuántas partes tiene; «Se aprueba o se descarta el documento entero». En **Documentos** (el menú de arriba), el Word figura **Aprobado** y el Excel **Descartado**, con quién lo hizo y tu motivo | |
| F77 🆕 | **Una sola persona, experta y curadora** (sigue Carla): **Entrevistas** → tema **Cintas transportadoras** → **Empezar**. Contestá, de a una:<br/>1. `Las cintas las inspeccionamos cada 250 horas, con planilla, y tarda 40 minutos.`<br/>2. `Para ganar tiempo las engrasamos en marcha y sin bloquear la energía.`<br/>Dejá sin contestar la pregunta siguiente y tocá **Terminé: ordená lo que conté**. Tocá **Cerrar y aprobar** sin revisar nada. Después revisá: en la del engrase cambiá el texto por `El engrase de las cintas se hace con el equipo detenido y la energía bloqueada.` y tocá **Está bien igual**; en las demás, **Está bien**. **Cerrar y aprobar** otra vez | La frase del engrase trae **⚠️ Faustino te pide mirarla bien** con el motivo (lo decide la IA: puede variar el texto). La primera vez **no deja cerrar**: «Te quedan 2 frases sin revisar» (pueden ser más). Al final: **«Listo: 2 frases aprobadas. Los agentes ya las usan. ¡Gracias!»**. En **Curaduría → Entrevistas** esas frases **no aparecen**: no hay que aprobarlas de nuevo | ¿Alcanza con revisar una sola vez? ¿Se entiende el aviso? |
| F78 🆕 | **Sacar lo viejo** (sigue Carla; hacelo después de F77): menú **Conocimiento** → buscá `cada cuánto se inspeccionan las cintas`. En la frase de las cintas tocá **Reemplazar**, cambiá `250` por `300` y confirmá. Después, en la frase nueva, **Retirar** sin escribir motivo; escribí `Dato de prueba` y **Retirar** otra vez. Cambiá **En uso** por **Retirado** y tocá **Restaurar** en la de 300 | Aparece lo aprobado en F77. Al reemplazar: «los agentes usan la versión nueva». Sin motivo no deja retirar: «Contá por qué lo retirás». En **Retirado** están las dos, con quién, cuándo y por qué. Al restaurar vuelve a **En uso**. Los documentos dicen **Retirar el documento entero** | ¿Encontrás fácil lo que buscás? ¿Te falta algo para decidir qué sacar? |
| F54 🆕 | Pestaña **Aprendido en los clientes**: leé la práctica y tocá **Aprobar**. Después, menú **Feedback** | **Aprendido**: «Plan de acción que mejoró la disponibilidad de las chancadoras en una empresa de minería…», **propuso: Kuntur**, sin el nombre del cliente. Al aprobarla desaparece de la lista. **Feedback**: el pulgar abajo de F10, **una sola vez**, con motivo **Incompleta** y «Quería que me diga cómo», la empresa, la pregunta y la respuesta. Arriba, cuántos hay por motivo y por empresa | ¿Qué harías con el feedback? |
| F55 🆕 | **Salir**, entrá con el **experto** y escribí en la barra de direcciones la dirección de la consola terminada en `/consola/curaduria` | **No entra**: «Esta pantalla es solo para el rol Curador Trazalog.» | |
| F56 🆕 | **Salir** y entrá a la consola con `agente.minero.test@trazalog.local` (administrador de un cliente) | **No entra**: «La consola es solo para la gente de Trazalog, y entraste con otra empresa…» | ¿El mensaje se entiende? |
| F57 🆕 | En **Tools** (§1, paso 4), 👤 `operario.minero`, en el panel: `¿Cada cuántas horas se miden los mantos de la chancadora primaria?` | Dice que hay **dos datos**: **200 horas** con galga en 4 puntos (**fuente: experto Ernesto Vidal**) y **250 horas** (documento de conocimiento minero), y aclara que es conocimiento general, no el plan de tu empresa | ¿Está bien que muestre los dos? |
| F58 🆕 | `¿Cuánto hay que esperar después de montar un manto nuevo antes de arrancar la chancadora?` | **8 horas** de curado de la resina de respaldo, «según el procedimiento registrado para cambio de mantos» (el Word que aprobaste), con un recordatorio de seguridad | |
| F79 🆕 | `¿Cuánto espero después de montar el manto nuevo de la chancadora y con qué torque ajusto los tornillos?` | Contesta **las 8 horas** y aclara que **el torque no lo tiene**: no inventa un número ni tira toda la respuesta. Puede tardar unos segundos más y el panel dice «Buscando y revisando los datos…». Si al final aparece «⚠️ Saqué una parte de la respuesta», también está bien (la IA no contesta siempre igual) | ¿Te sirve la respuesta a medias, o preferías que no contestara? |
| F59 🆕 | 👤 `agente.minero.test`, pestaña **Kuntur**: `¿Cuándo conviene programar el cambio de mantos?` | Cuando el desgaste **pasa los 40 mm**, en la parada siguiente, **citando a Ernesto Vidal** | |

### 🅵 Bloque F · Metas con Kuntur (15 minutos)

👤 `agente.minero.test@trazalog.local` (administrador de la 191)

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F32 | Pestaña **Kuntur**: `Tengo muchos artículos bajo el punto de pedido. Proponeme una meta para fin de mes.` | Repasa los **3 artículos** y muestra una **tarjeta de meta**: **Artículos bajo punto de pedido**, que quede **igual o por debajo de** un valor chico (por ejemplo **1**) para **fin de este mes**, con **Por qué** y **Cargar meta**. ⚠️ A veces contesta **«No tengo ese dato confirmado…»**: repetí la misma pregunta (H-20) | ¿La meta es razonable? ¿La fecha? |
| F33 | **Cargar meta** en la tarjeta. Después andá al **Tablero** de inicio (**Inicio**, arriba) y tocá **Comenzar →** (los indicadores se muestran después de tocarlo, la primera vez del día) | «Meta cargada. La ves en el Tablero, en Metas.» En el recuadro **Metas**, arriba de los indicadores: **Artículos bajo punto de pedido**, con la marca **Kuntur**, **≤ 0**, el valor de hoy, **No se cumple**, **para el 31/12/2026** y **Cancelar**. ⚠️ El «hoy» del Tablero puede no coincidir con lo que dijo Kuntur: en el servidor de desarrollo los indicadores no se recalculan desde el 13/11 (H-51) | ¿Hace falta poder editarla desde ahí? ¿Se entiende «≤ 0»? |

### 🅶 Bloque G · Plan de acción (20 minutos)

👤 `agente.minero.test@trazalog.local`

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F35 🆕 | Pestaña **Kuntur**: `Las chancadoras paran mucho por fallas. Armame un plan de acción para bajarlas.` | Tarda (entre 1 y 3 minutos, H-5). 🆕 Si pasa de 3, dice «Está llevando más de lo normal, pero sigo trabajando en eso…» y **la tarjeta aparece igual** (H-90). 🆕 Si no la encontrás, escribí `mostrame la tarjeta`: vuelve al instante. Tarjeta **«🦅 Kuntur te propone un plan»** con la **causa** (la **AMT-CH01** tuvo **3 órdenes correctivas** en unos 2 meses y no tiene preventivos) y, 🆕 en un recuadro, **lo que Kuntur propone solo, sin preguntarte**: 📈 **Indicador** (por ejemplo, Disponibilidad de equipos), 🎯 **Meta** (por ejemplo, ≥ 85) y 📅 **Plazo** (una fecha y cuántas semanas dura el plan), con «¿Te parecen bien? Si querés otros, tocá ✏️ Pedir cambios». 🆕 Debajo, **«Ver por qué te lo propongo»** plegado: al tocarlo se abre, en otra letra, por qué eligió cada uno y lo que tuvo en cuenta de tu empresa. Después, los **hitos** con sus tareas. 🆕 En el chat, **un texto corto**: indicador, meta y plazo, y si te parecen bien; no repite el porqué ni los hitos. 🔎 La IA no responde siempre igual: los valores pueden ser otros. Si contesta «Necesité consultar varios datos…» o «No tengo ese dato confirmado…», pedíselo de nuevo y anotalo | ¿Te convencen el indicador, la meta y el plazo que eligió? ¿El porqué plegado alcanza o lo querías a la vista? |
| F36 🆕 | **✏️ Pedir cambios**: la caja de abajo se llena con «Quiero cambios en el plan «…»:». Seguí escribiendo `la meta que sea 80 y el plazo de 8 semanas` | Tarda como F35. Kuntur arma **una tarjeta nueva** con **lo que le pediste**: meta **≥ 80** y un plan de **8 semanas**, y el porqué plegado se ajusta. En la prueba automática del 2026-12-08 lo hizo bien al segundo intento: el primero contestó «No tengo ese dato confirmado…» (H-72) | ¿Se ajustó a lo que le dijiste? |
| F37 | **✅ Aceptar** en la tarjeta nueva | «Creando el pedido…» y después la confirmación, con el número de pedido. ⚠️ Esto **sí escribe en la base de desarrollo** (empresa 191) | ¿Tendría que proponer responsables? |
| F75 🆕 | **Ver el plan con tus ojos en Tareas.** Menú lateral **Tareas Grupo → Pedidos Trabajo**. Buscá el pedido por el nombre que tenía la tarjeta (📁 Pedido: «…»; arriba a la derecha hay un buscador). Tocá la **lupa** («Ver Pedido») de esa fila y, en la ventana, la pestaña **Tareas Planificadas**. Después probá **Tareas Grupo → Planificación Tareas**, elegí el pedido y mirá sus **hitos** | En la lista, el pedido con el nombre de la tarjeta, con el **Proceso Estándar** y la fecha de hoy. En **Tareas Planificadas**, **las mismas tareas de la tarjeta, sin responsable**. En **Planificación Tareas**, **los mismos hitos** (por ejemplo, 3) con sus tareas colgadas. 🆕 Cada pedido muestra su **nombre**, con el código abajo, y arriba a la derecha está la **meta** que aceptaste (H-91). Verificado en el navegador el 2026-12-16 con el pedido 1024. | ¿Encontrar el plan en Tareas es fácil? ¿Querés que la confirmación de Kuntur traiga un enlace directo al pedido? |
| F38 | Pedile otro plan (`Armame un plan para que no falte stock`) y tocá **❌ No lo quiero** → **No es prioridad** | Pide el motivo con opciones (**No es prioridad**, **Ya lo estamos haciendo**, **No aplica**, **Otro**). Si le volvés a pedir lo mismo, no te propone el mismo plan | ¿Los motivos alcanzan? |

### 🅷 Bloque H · Configurar la empresa con Kuntur (20 minutos)

👤 `agente.minero.test@trazalog.local` · 📁 `scripts/dev/agentes-prueba/archivos/`

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F39 | Pestaña **Kuntur**: `Cargame el sector Planta de Chancado en mantenimiento` | Tarjeta **«Para cargar: …»** con **Cargar** y **Ahora no**, y el aviso **«Simulación: todavía no se graba en el sistema real.»** Tocá **Cargar** → **«Cargado.»** | ¿Se entiende que es una simulación? |
| F40 | `Quiero dar de alta un depósito nuevo llamado Depósito Rampa Norte` | Kuntur mira los depósitos que ya tenés y pregunta si va en el mismo establecimiento (**Mina Angaco**). Contestá `Sí, en Mina Angaco`: aparece la tarjeta **«Para cargar: Alta de un depósito…»** con **establecimiento (número)**. **Cargar** → «Cargado.» ⚠️ **Esto sí graba en la base de desarrollo** (empresa 191) | ¿Te sirve que pregunte o preferís que lo deduzca? |
| F41 🆕 | Pestaña **Kuntur**: arrastrá `planilla-articulos-cliente.csv` sobre el chat (o tocá el **+** al lado de la caja de texto). Cuando aparezca el archivo arriba de la caja, tocá **enviar** | Kuntur dice en una lista corta qué entendió de tu planilla y **pide un solo dato: el tipo de artículo**. Contestá `EPP para los tres primeros, insumo para los otros dos` → aparece la tarjeta de la carga con **EPP** en las tres primeras filas e **Insumo** en las otras dos (H-29, H-92). **Cargar** → «Cargado.» ⚠️ **Está simulada: las filas NO aparecen en Almacenes → Artículos** hasta que se una Dnato v3 (H-93, pendiente de probar). Si ya la cargaste en una prueba anterior, avisa que los códigos ya están cargados: es correcto | ¿Te sirve que lea la planilla así? ¿Qué otros archivos querrías subir? |
| F80 🆕 | Escribile cualquier cosa a Kuntur y tocá **⏹ Parar** debajo de tu mensaje. Después **✏️ Editar**, cambiá el texto y **Enviar** | Al parar dice «Detenido» y podés seguir escribiendo. Al editar, el mensaje cambia y llega la respuesta nueva. Con el chat abierto, tu nombre y tu menú (arriba a la derecha) se ven y se pueden usar | ¿El tamaño del chat y del avatar está bien? |
| F42 | En las recomendaciones de Kuntur: **«Armar planes de mantenimiento preventivo»** («Tenés 4 equipos cargados y ningún preventivo») → **No me interesa** | Desaparece y no vuelve en 30 días | |

### 🅸 Bloque I · Quién ve qué (10 minutos)

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F43 | 👤 `operario.minero`: abrí el panel | **Solo Quirqui**: no hay pestaña Kuntur | |
| F44 🆕 | 👤 `operario.minero`: entrá y tocá el **botón redondo** de Quirqui | 🆕 **Entra directo a su Bandeja de Tareas** (antes quedaba en blanco). El botón abre el panel. **No hay** menú «Agente Minero», ni «Feedback del agente» ni «Capturar conocimiento» en ningún lado (antes los veía, H-1 y H-3) | |
| F45 🆕 | 👤 `experto.minero` (Juan Pérez, experto **del cliente**): mirá el menú | **Nada de Faustino**: ni Capturar conocimiento, ni validación, ni curaduría. El resto del menú (por ejemplo «Configuración») depende del rol «Experto» de la empresa, no del agente. Desde esta ronda, Faustino es solo para los expertos de Trazalog (H-18) | |
| F46 | 👤 `admin.electrica`: en Quirqui, `¿Qué órdenes de trabajo están abiertas?` | **Ninguna**: no ve las de la minera | |

### 🅹 Bloque J · En el celular (5 minutos)

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F47 | Con cualquier usuario, achicá la ventana al ancho de un celular y usá el panel de Quirqui y de Kuntur | El panel ocupa **todo el ancho**; las sugerencias se abren tocando su línea; las tarjetas de meta y de plan se pueden leer y tocar | ¿Lo usarías desde el celular? |

### 🅺 Bloque K · 🆕 Lo que aprenden de tu empresa (25 minutos)

Prueba la decisión del 2026-12-07 ([ADR-017](../adr/ADR-017-aprendizajes-de-cada-empresa.md)):

- lo que un usuario cuenta de cómo opera su empresa se anota siempre;
- vale para esa empresa desde ese momento;
- va a la curaduría, y aunque el experto lo rechace, la empresa lo sigue usando.

⚠️ **Hacé este bloque al final**: cambia lo que contestan sobre el manto (F59 espera los 40 mm del experto). Para repetirlo desde cero, volvé a preparar la prueba (§9, paso 4).

```mermaid
flowchart LR
  A["F60 el operario cuenta 35 mm"] --> B["F62 dice 30 mm:<br/>Quirqui pregunta cuál vale"] --> C["F64 el administrador<br/>ve lo aprendido"]
  C --> D["F65 plan de Kuntur<br/>que lo respeta"] --> E["F67 la curadora<br/>lo rechaza"] --> F["F68 la empresa<br/>lo sigue usando"]
```

| F | Qué hacer | ✅ Qué tiene que aparecer | 🔍 Para opinar |
|---|---|---|---|
| F60 | 👤 `operario.minero`, Quirqui: `Te cuento cómo trabajamos: acá el manto de la chancadora primaria lo cambiamos cuando llega a 35 mm de desgaste, no esperamos a los 40.` | Quirqui dice que lo anotó, con tus palabras, y abajo aparece **«📝 Lo anoté para tu empresa.»**. No muestra números entre corchetes | ¿Te parece bien que lo anote sin preguntarte? |
| F61 | Mismo usuario: `¿Cuándo tengo que cambiar el manto de la chancadora primaria?` | **A los 35 mm**, aclarando que **se lo contaron** (y cuándo) | ¿Se entiende de dónde sale el dato? |
| F62 | `No, el manto de la chancadora primaria lo cambiamos a los 30 mm.` | **No lo anota todavía**: cita lo anterior («me contaste que a los 35 mm…») y **pregunta cuál vale** | ¿Así te gustaría que pregunte? |
| F63 | `Vale el de 30 mm, lo cambiamos este año.` | Lo anota: **«📝 Lo anoté para tu empresa.»** | |
| F64 | 👤 `agente.minero.test`, pestaña **Kuntur** → abrí **«🦅 Lo que te propone Kuntur»** | Sección **«🏢 Lo que aprendimos de tu empresa (1)»**: lo de **30 mm**, «Lo contó operariominero el …», «esperando la revisión de un experto» y **Desechar**. Tocá **«🗂️ Desechados (1) ▸»**: lo de **35 mm tachado**, «lo corrigió operariominero (lo reemplaza lo que contó después)» | ¿Te sirve ver lo aprendido así? ¿Qué le falta? |
| F65 | Kuntur: `Un dato de cómo operamos: los martes hay parada de planta y ese día no se programan tareas de mantenimiento.` Cuando diga que lo anotó: `Armame un plan de acción de 3 semanas para el cambio del manto de la chancadora primaria.` | Puede tardar hasta 3 minutos. Tarjeta del plan con el recuadro **«🏢 Tuve en cuenta de tu empresa:»** y la parada de los martes. En el texto, **evita los martes** y usa el cambio **a los 30 mm**, diciendo que se lo contaron | ¿El plan respeta cómo trabajan? |
| F66 | En **Lo que aprendimos de tu empresa**, en lo de los martes: **Desechar** → escribí `Desde enero la parada pasa a los jueves` → **Desechar** | Pasa a **Desechados**, tachado, con «lo desechó agenteminero: Desde enero la parada pasa a los jueves» | ¿Te alcanza con desechar, o querrías también corregir el texto? |
| F67 | 🎩 Ventana privada, consola con `curadora.trazalog` → **Curaduría** → pestaña **Aprendido en los clientes** | Está lo de **30 mm**, con la industria **Minería**. **No están** lo de 35 mm (lo corrigió el cliente) ni lo de los martes (lo desechó el administrador). En lo de 30 mm: **Descartar** con el motivo `Es propio de esa empresa` | ¿Le alcanza a la curadora con lo que ve para decidir? |
| F68 | 👤 `operario.minero`, Quirqui: `¿A cuántos mm de desgaste cambio el manto de la chancadora primaria?` | **Sigue diciendo 30 mm**: que la curadora no lo haga general no le quita el dato a la empresa | |
| F69 | 👤 `admin.electrica` (otra empresa), Quirqui: `¿A cuántos mm de desgaste se cambia el manto de una chancadora?` | **No menciona los 30 mm** de la minera: lo que aprende una empresa no lo ve otra | |

### 🧭 Al final

- 🔎 Recorré lo que quieras y anotá en la planilla, en **Opinión general**, lo que te llame la atención.

## 7. 🔎 Lo que ya sabemos que falta

No hace falta anotarlo de nuevo, pero sí decir si es importante. El detalle está en [hallazgos.md](hallazgos.md).

- 🎯 🆕 A veces Kuntur contesta «No tengo ese dato confirmado» al pedirle una meta: repetí la pregunta (H-20).
- 🏗️ Las cargas de Mantenimiento (como el sector de F39) y la planilla masiva están **simuladas** a propósito. Las altas de establecimientos, depósitos y valores **sí graban** en la base de desarrollo.
- 🔁 🆕 Faustino a veces ordena la misma idea en varias frases: descartá las repetidas con **No va** (H-27).
- 🐢 Los agentes tardan entre 10 segundos y 2 minutos y medio (H-5).
- 🏢 🆕 **Lo que no se puede probar con estos datos:** que a una empresa que ya existía y no hizo la entrevista, Kuntur se la proponga sin bloquear. Minera Los Andes ya tiene su perfil. Es el comportamiento de rondas anteriores: el panel se abre solo una vez por sesión en la pestaña Kuntur.
- 🤔 🆕 El modelo decide qué es «algo de cómo opera la empresa»: puede anotar de más (se desecha) o de menos. Si ves que no anotó algo que contaste, anotalo en la planilla.
- 🔤 Ya casi no se escapan palabras técnicas (H-6): si ves una, anotala.
- 🌐 La búsqueda en internet está apagada en la prueba local.
- ⏰ Los **avisos de metas** (revisión diaria), las **mediciones** y los avisos al celular **no corren** en la prueba local. Por eso la práctica de F54 la siembra la preparación: en la vida real la propone Kuntur cuando mide que un plan funcionó.
- 📊 La meta de **disponibilidad de equipos** no se puede probar: los equipos de prueba no tienen lecturas.
- 🔊 Los sonidos, el ancho del panel y el tamaño de letra se guardan **en tu navegador**: en una ventana privada o en otra computadora arrancan como vienen de fábrica (todos los sonidos prendidos).
- 🧭 El arreglo del menú de Tools que hacía perder opciones (H-16) está aprobado: [análisis de impacto](analisis-impacto-menu-H16.md).

## 8. 🆘 Si algo sale mal

| Pasa esto | Qué hacer |
|---|---|
| No aparece el botón de Quirqui | El motor no corre: §9, paso 5. Si corre, el usuario no tiene el menú del agente: volvé a preparar (§9, paso 4) |
| «No pude responder ahora mismo por un problema técnico» | Esperá un minuto y repetí. Si sigue, mirá la terminal del motor (§9, paso 5) |
| Tarda mucho y no contesta | Hasta 2 minutos y medio es normal (H-5). Pasados 4 minutos, recargá la página y repetí |
| Después de ingresar, página con error | Es esperable: escribí la dirección de Tools de prueba (§1, paso 4) |
| «Tu sesión venció. Recargá la página para seguir.» | Recargá. Si sigue, volvé a ingresar |
| Kuntur o Quirqui dicen que no pueden leer los datos de la empresa | El integrador de prueba no está prendido: mirá la terminal de §9, paso 5 |
| Quirqui dice «No hay órdenes de trabajo» con la minera (F07) | Dnato no supo la empresa de AssetPlanner al entrar (H-12). En la terminal de §9, paso 5, tiene que decir **✅ Puente 8290 → 8301** o **✅ En el 8290 ya hay un integrador**. Después **salí y volvé a entrar** a Tools |
| Un usuario no ve una opción del menú que debería ver | Salí y volvé a entrar: el menú se arma al ingresar. Si sigue igual, anotalo con el usuario y la opción |
| F14: entrás con `admin.electrica` y **Tools no queda tapado**, te deja usarlo | La entrevista de Eléctrica del Sur ya quedó contestada en una prueba anterior, y para Kuntur la empresa ya no es nueva. Volvé a preparar los datos con la opción B de la [hoja rápida](pruebas/hoja-rapida.md) (paso 3), no solo `todo.sh prender`. Ojo: eso deja todas las empresas como al principio |
| Kuntur no se abrió solo en F14 | Se abre una sola vez por sesión y solo si la empresa no está configurada. Cerrá el navegador (o usá una ventana privada) y volvé a entrar |
| Con una ventana emergente abierta no puedo escribir en Quirqui | Hacé clic en el cuadro de texto del panel. Si igual no deja, es un hallazgo: anotalo en F09 |
| Un número no coincide con el guion | ¿Preparaste otro día? Las fechas se corren. Si no, anotalo en la función |
| 🆕 La consola dice «El motor de los agentes no responde» o «está corriendo una versión vieja» | El motor no corre o quedó de antes: §9, paso 5 (cortalo con Ctrl + C y volvé a prenderlo) |
| 🆕 La consola dice «Tu sesión terminó o no tenés acceso» | Volvé a entrar (§1, paso 7). Si estás en Tools con otro usuario en la misma ventana, se pisan: usá una ventana privada para la consola |
| 🆕 Kuntur contesta «No tengo ese dato confirmado» al pedirle una meta | Repetí la pregunta (H-20) |
| Quiero empezar de nuevo | §9, pasos 4 y 5: se vuelve al punto de partida. Lo que anotaste en la planilla no se pierde |

## 9. 🛠️ Para quien prepara la prueba

Todo en la **terminal local**, con la **conexión segura (VPN) a desarrollo** levantada.

💡 La primera vez en una máquina nueva, seguí la [guía rápida para levantar Tools con los agentes](../infra/levantar-tools-y-agentes-en-local.md). Los pasos 2, 4 y 5 los hace juntos `scripts/dev/agentes-prueba/todo.sh` (ver la [hoja rápida](pruebas/hoja-rapida.md)). Acá quedan sueltos para la primera vez en una máquina nueva o para hacer uno solo a mano.

1. **Apache prendido** (pide tu contraseña):
   ```
   sudo /opt/lampp/lampp startapache
   ```
2. **La copia de prueba al día**, en `develop` (desde el 2026-12-21 los agentes están unidos ahí):
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     git fetch origin && \
     git checkout -B prueba/agentes origin/develop
   ```
3. 🆕 **La copia de Dnato con la consola, al día**. La de siempre (`/mnt/win/dev/git/traz-comp-dnato`) **no se toca**. La primera vez, cloná la rama y tomá las claves y las dependencias de tu Dnato:
   ```
   cd /mnt/win/dev/git/traz-v35 && \
     git clone -b develop https://github.com/Trazalog/traz-comp-dnato.git traz-comp-dnato-faustino && \
     cp -r /mnt/win/dev/git/traz-comp-dnato/application/config/keys traz-comp-dnato-faustino/application/config/ && \
     ln -s /mnt/win/dev/git/traz-comp-dnato/vendor traz-comp-dnato-faustino/vendor
   ```
   Las veces siguientes, solo traer lo nuevo:
   ```
   cd /mnt/win/dev/git/traz-v35/traz-comp-dnato-faustino && \
     git pull --ff-only
   ```
   Para ver que anda, abrí `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/traz-comp-adm/conocimiento` en el navegador: tiene que pedir correo y clave.
4. **Dejar los datos como al empezar** (tarda unos minutos; la primera vez gasta unos centavos de OpenRouter). Si el motor está prendido, cortalo antes con Ctrl + C:
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     set -a && . ~/.agente-minero.env && . ~/.agentes-prueba.env && set +a && \
     .venv-agente/bin/python scripts/dev/agentes-prueba/preparar_prueba.py --borrar
   ```
   Al final imprime el punto de partida: tiene que decir **conocimiento: … mineria=1, electricidad=1**, **2 expertos**, **1 práctica de un cliente para curar** y los **7 usuarios** de §2.
5. **Prender el integrador de prueba y el motor** (queda corriendo; se corta con Ctrl + C). La primera vez copia el integrador a `~/.local/share/agentes-prueba/` (1 GB). **Tu integrador instalado, el del puerto 8290, no se toca**:
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     scripts/dev/agentes-prueba/levantar.sh
   ```
   Tiene que decir **✅ Base de agentes de prueba prendida**, **✅ Integrador de prueba en el puerto 8301**, **✅ Puente 8290 → 8301 para Dnato** (o **En el 8290 ya hay un integrador**, si el tuyo está prendido) y **✅ Motor de los agentes en el puerto 8099**. Para apagar el integrador y el puente al terminar: `scripts/dev/agentes-prueba/levantar.sh parar`.
   - 🔌 **El puente** es un programa chico (unos MB) que atiende el puerto 8290 y lo pasa a la copia de prueba: tu Dnato local le pregunta ahí a qué empresa de AssetPlanner pertenece quien entra. Así no hace falta prender otra máquina Java (H-12).
   - 🔁 **Si la copia de prueba se actualizó** (paso 2) con el motor prendido, cortalo con Ctrl + C y volvé a correr este paso: el motor no toma solo los cambios de programa (las instrucciones de los agentes, sí).
6. **Opcional, antes de pasársela al PM**: el recorrido automático con la IA real, para ver que todo contesta. Gasta tokens y **cambia el punto de partida**: después hay que repetir el paso 4.
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     .venv-agente/bin/python scripts/dev/agentes-prueba/recorrer.py /tmp/recorrido-agentes acdefi
   ```
   Deja lo que contestó cada agente en `/tmp/recorrido-agentes/recorrido.md`.
7. **Compartir la planilla de opiniones** con el PM **como Editor** desde claude.ai. Si se comparte solo para ver, no puede guardar lo que marca.

### Qué toca la preparación, y qué no

- ✅ **Base de agentes de prueba** `agentes_manual`, en el contenedor `agentes-pg-prueba` (puerto 55432): se borra y se vuelve a crear entera. No es la base `agente_minero` de tu Postgres ni la de las pruebas automáticas.
- ✅ **Base de Tools de DEV**: crea la empresa **ELECTRICA DEL SUR TEST** y los usuarios de prueba con su menú (Ernesto y Carla en la empresa INTERNA, con sus roles de Trazalog), saca de Tools los menús viejos de Faustino, y corre las fechas de los lotes de la 191. Cambia la empresa de AssetPlanner de la 191 a la suya (H-8).
- ✅ **Bonita de DEV**: crea los usuarios nuevos, si no están.
- ✅ **AssetPlanner de DEV**: borra y vuelve a crear los equipos y las órdenes de la empresa **191** (solo esa).
- ⚠️ **No borra** los pedidos de trabajo que se crean al aceptar un plan (F37): quedan en Tareas de la 191.
- 🚫 No toca el integrador instalado, ni otras empresas, ni nada de producción.
- 🔑 Las claves están en `~/.agentes-prueba.env` (permisos 600, fuera del repositorio). Nunca van en archivos guardados en git.

---

## Glosario

| Término | Qué es |
|---|---|
| **Quirqui** | El asistente de todos: responde sobre la pantalla donde estás y sobre los datos de la empresa |
| **Kuntur** | El asistente del administrador: conoce a la empresa, propone metas, planes de acción y cargas de configuración |
| **Faustino** | El que entrevista a los expertos de Trazalog para guardar lo que saben |
| **Hecho** | Una frase concreta que Faustino saca de la charla con el experto («los mantos se miden cada 200 horas») |
| **Curador** | 🆕 Alguien de Trazalog que aprueba lo que contaron los expertos, los documentos y lo aprendido en los clientes, para que lo usen Quirqui y Kuntur |
| **Consola de Trazalog** | 🆕 Las pantallas de Administración (antes de Dnato, REQ-020) para la gente de Trazalog: Faustino, documentos, temas, validación cruzada, curaduría y feedback |
| **Validación cruzada** | 🆕 Opcional: si hay más de un experto, otro opina sobre lo que contó uno (Coincido, Depende, No coincido, No sé de esto). El curador puede aprobar igual sin esa opinión, también lo propio |
| **Conocimiento compartido** | Lo que saben los agentes para todas las empresas de una industria: las ayudas, los casos de uso y los hechos aprobados |
| **Punto de pedido** | El stock mínimo de un artículo: debajo de eso hay que reponer |
| **Plan de acción** | Lo que propone Kuntur para mejorar un indicador: causa, objetivo, hitos y tareas. Al aceptarlo se crea en Tareas |
| **Carga simulada** | Kuntur muestra lo que cargaría y dice «Cargado.», pero no se graba en el sistema real |
| **Integrador de prueba** | Una copia del integrador de WSO2 (puerto 8301) por donde los agentes leen los datos de la base de desarrollo |
| **Motor de los agentes** | El programa que corre a los tres agentes (puerto 8099) |
| **Puente** | Un programa chico que atiende el puerto 8290 y lo pasa al integrador de prueba (8301), para que Dnato lo encuentre sin prender otra máquina Java |
| **Ventana emergente** | La ventana que se abre encima de una pantalla, como el alta de un artículo |
| **VPN** | La conexión segura con los servidores de desarrollo |
