# Plan · Faustino y la curaduría en la consola de Trazalog

## Objetivo

- 📌 Es el **replanteo de Faustino** después de la ronda 2 de la prueba manual (F22, 2026-12-02): Faustino y la curaduría son **herramientas internas de Trazalog**, no del cliente.
- 👤 Para el PM, que lo aprueba antes de programar, y para quien lo construya.
- 🚫 **No cubre** a Quirqui ni a Kuntur (siguen en Tools, ver [guion-prueba-agentes.md](guion-prueba-agentes.md)), ni el Dnato nuevo que está desarrollando otro equipo: acá se deja preparado para migrarlo.

- Estado: **aprobado por el PM el 2026-12-02** (decisiones de §4). Fecha: 2026-12-02.
- Origen: la opinión del PM en F22 de la ronda 2 ([pruebas/ronda-2.md](pruebas/ronda-2.md)) y sus respuestas del mismo día.

## 1. Qué decía el diseño original y qué se hizo mal

| Tema | Diseño original (`doc/v3/AGENTES_TRAZALOG_ARQUITECTURA_*.md`) | Lo que se construyó o se preparó |
|---|---|---|
| Quién usa Faustino | «Expertos y curadores **de Trazalog**» | Un menú de Tools, asignado en la prueba al **administrador y a «expertos» del cliente** (error de la preparación y del guion) |
| Qué se vende | Conocimiento de la industria **curado**, igual para todos los clientes del mismo rubro | Igual: el conocimiento es por industria. El error fue solo quién lo carga |
| Vías de entrada | Documentos («subir y etiquetar»), entrevistas y lo que se repite en la operación de los clientes (cola de candidatos) | Documentos solo por terminal (PDF, Markdown, texto); entrevistas en Tools; la cola de candidatos existe, pero **sin pantalla** |
| Curaduría | Una persona aprueba todo lo compartido (ADR-A4) | Comando de terminal `python -m agente.curar`, armado para la prueba |
| Temas | «Una propuesta para que la corrijas» | 42 temas fijos cargados por base |

## 2. Lo que decidió el PM (2026-12-02)

1. **Dónde:** en **Dnato**, la consola de Trazalog, con roles **Experto Trazalog** y **Curador Trazalog**. Se hace ahora en el Dnato actual y después se migra al Dnato nuevo.
2. **Pantallas, todas:** subir documentos, curaduría (Faustino más Quirqui y Kuntur), temas editables y validación cruzada.
3. **Delegar Faustino a un usuario del cliente:** después. Queda previsto en el diseño.
4. **Orden de los temas:** el sistema propone el orden (equipos que más mantenimiento piden en los clientes y preguntas que los agentes no supieron responder) y **el experto lo puede cambiar**.

## 3. Cómo queda

```mermaid
flowchart LR
  subgraph Dnato["🏛️ Dnato · consola de Trazalog"]
    EX["🧑‍🔬 Experto Trazalog"] --> P1["🎩 Entrevistas"]
    EX --> P2["📄 Subir documentos"]
    EX --> P3["🗂️ Temas"]
    EX --> P4["👥 Validación cruzada"]
    CU["🧑‍⚖️ Curador Trazalog"] --> P5["✅ Curaduría"]
  end
  P1 & P2 & P4 --> COLA["📥 Bandeja de curaduría"]
  QK["🐾🦅 Lo que se repite en los clientes<br/>(planes que funcionaron, preguntas sin respuesta)"] --> COLA
  P5 --> COLA
  COLA -->|aprobado| KB["📚 Conocimiento por industria"]
  KB --> TOOLS["🧰 Tools: Quirqui y Kuntur<br/>en cada cliente"]
```

- **Toda la lógica va al motor de los agentes**, como recursos nuevos. Dnato solo muestra las pantallas y llama al motor (regla de `CLAUDE.md`). Así, **migrar al Dnato nuevo es rehacer solo las pantallas**.
- **Tools deja de tener «Capturar conocimiento».** El menú y la pantalla de Faustino salen de Tools.

### Las pantallas

| Pantalla | Rol | Qué hace |
|---|---|---|
| 🎩 Entrevistas | Experto | La de hoy (tema, charla, revisión), movida a Dnato. El experto es la persona que entró: no se elige de una lista |
| 📄 Documentos | Experto | Subir **PDF, Word o Excel**, con industria, módulo y tema. Queda en la bandeja hasta que un curador lo apruebe |
| 🗂️ Temas | Experto | Dar de alta, editar, archivar y **reordenar**. Se ve el orden propuesto y por qué («la chancadora generó el 40 % de las órdenes»); el orden a mano queda fijo hasta que el experto lo libere |
| 👥 Validación cruzada | Experto | Opinar sobre lo que contó **otro** experto: coincide, discrepa, matiza. El motor ya lo tiene |
| ✅ Curaduría | Curador | **Una sola bandeja**: lo que se capturó en entrevistas, los documentos y lo que aprendieron Quirqui y Kuntur. Aprobar, corregir o descartar. Al aprobar, pasa a la base de esa industria. Reemplaza el comando de terminal |

## 4. Decisiones de seguridad y permisos (PM, 2026-12-02)

| # | Tema | Decisión |
|---|---|---|
| A | Con qué empresa entran los de Trazalog | Con **la empresa de Trazalog** (en DEV, «INTERNA», la 9000), con los roles nuevos **Experto Trazalog** y **Curador Trazalog**. El permiso que emite Dnato lleva esa empresa y el rol |
| B | Quién escribe en la base general | **El motor**, con las credenciales de base del curador, **solo** en los recursos de curaduría y **solo** si el permiso dice «Curador Trazalog». Es un cambio a ADR-A4: se documenta en la arquitectura técnica |
| C | ¿Un curador puede aprobar lo suyo? | **Sí.** Queda registrado quién subió y quién aprobó. La validación cruzada entre expertos sigue igual: nadie opina sobre lo suyo |
| D | «Feedback del agente» | **Pasa a la consola de Trazalog** y sale de Tools. Resuelve H-1 y H-3 en lo que toca a ese menú |
| E | Dónde se trabaja Dnato | Una rama nueva en una copia aparte de `traz-comp-dnato`. La copia principal del PM tiene cambios suyos y no se toca |

## 5. Etapas

| Etapa | Qué | Se prueba con |
|---|---|---|
| 1 | Motor: recursos de documentos (Word y Excel incluidos), temas editables con orden a mano, bandeja de curaduría unificada y aprobación con permiso de curador | Pruebas automáticas |
| 2 | Dnato: roles, empresa de Trazalog, menú y las cinco pantallas | Ronda de prueba nueva, con un experto y un curador de Trazalog |
| 3 | Tools: sacar «Capturar conocimiento» (y «Feedback del agente», si se aprueba D). Rehacer los bloques D y E del guion | La misma ronda |
| 4 | Previsto, no se hace: delegar Faustino a un usuario del cliente | — |
