# ADR-017 — Lo que Quirqui y Kuntur aprenden de cada empresa

## Objetivo

- 📌 Formaliza **cómo se nutre y se usa la memoria de cada empresa**: lo que los usuarios cuentan de cómo opera su empresa se anota siempre, vale para esa empresa desde el primer momento y, además, se propone a la curaduría de Trazalog.
- 👤 Está escrito para el PM y para quien toque el motor de los agentes. Hay que leerlo antes de cambiar la memoria (`agente.memoria`), la cola de curaduría (`agente.candidato`) o las instrucciones de Quirqui y Kuntur.
- 🚫 **No cubre** el conocimiento que entra por Faustino (entrevistas y documentos de los expertos de Trazalog: [ADR-016](ADR-016-permiso-consola-trazalog.md) y el plan de la consola), que no cambia.

- **Estado:** Aceptado (decisión del PM del 2026-12-07)
- **Fecha:** 2026-12-07
- **Contexto de decisión:** el PM pidió validar el ciclo del conocimiento y el agente encontró que la memoria de cada empresa existía, pero nada la llenaba. Con la recomendación del agente, el PM decidió en el chat del 2026-12-07 los puntos de abajo. En `doc/agente/decisiones.md` figura como D-106.
- **Relacionado:**
  - ADR-A3: los datos del cliente siempre vía MCP.
  - ADR-A4: nada pasa al conocimiento compartido sin un curador.
  - ADR-A11: conocimiento por industria.
  - ADR-A13: plan de acción.

---

## Contexto

```mermaid
flowchart LR
  F["🎩 Faustino"] --> C["🧑‍🔧 Curaduría"] --> G["📚 Conocimiento general"]
  QK["🐾 Quirqui / 🦅 Kuntur"] -.->|"antes: no se guardaba"| M["🏢 Memoria de la empresa"]
  M --> R["Respuestas y planes"]
  G --> R
```

- La memoria privada de cada empresa (`agente.memoria`, separada por empresa con RLS, ADR-A3/A4) existía desde el principio, pero solo la llenaba la carga de documentos a mano por la terminal.
- Lo que un usuario le contaba a un agente («acá la parada es los martes») se perdía al terminar la charla.
- Kuntur armaba planes sin saber cómo opera la empresa, y Quirqui no veía el perfil de la empresa.

## Decisión

1. **Se anota siempre.**
   - Cuando un usuario cuenta cómo opera su empresa (una costumbre, una restricción, una corrección o una aclaración), Quirqui o Kuntur lo anotan con la herramienta del motor `agente_anotar_aprendizaje`, sin preguntar.
   - No se anotan preguntas, datos personales ni claves.
   - Solo se ofrece en una charla con una persona, nunca en las corridas programadas.
2. **Vale desde ya para esa empresa.**
   - Entra a `agente.memoria` con origen `aprendizaje`, estado `vigente`, quién lo contó y qué agente lo anotó.
   - Quirqui y Kuntur reciben **todo lo vigente** (hasta 30 anotaciones, las más nuevas) en cada consulta, no solo lo parecido a la pregunta. Así un plan no choca con una restricción que no se parece a lo preguntado.
3. **Al usarlo, se cita:** «me contaron el 03/12 que…».
4. **Si el usuario dice lo contrario,** el agente no lo anota todavía.
   - Cita lo anterior («antes me contaron que…, ¿qué hago?») y pregunta cuál vale.
   - Si se confirma lo nuevo, se anota con `reemplaza`. Lo viejo queda `desechado`, con `reemplazada_por`, quién y cuándo.
   - **No se borra: queda como evidencia.**
5. **También va a la curaduría.**
   - Cada anotación genera un candidato en `agente.candidato`, con origen `aprendizaje` y en la evidencia la empresa y el número de la anotación.
   - Si el curador lo aprueba, pasa al conocimiento general, sin datos de la empresa (ADR-A4 no cambia).
   - **Si lo rechaza, en la empresa sigue valiendo.**
   - Si la empresa lo corrige o lo desecha, su candidato pendiente se retira: no se hace general algo que la empresa dice que no vale.
6. **El administrador lo ve y lo desecha.**
   - En el panel, la sección «Lo que aprendimos de tu empresa» muestra:
     - lo vigente, con quién lo contó, cuándo y en qué quedó la curaduría;
     - lo desechado, tachado y con el motivo.
   - Por la interfaz del motor: `GET /kuntur/aprendizajes` y `POST /kuntur/aprendizajes/{id}/desechar`. Solo el administrador; para cualquier otro usuario, «No existe ese agente».
7. **Kuntur dice qué tuvo en cuenta.** El plan suma `tuvo_en_cuenta`, con los números de lo anotado que respetó. La tarjeta muestra esos textos, siempre que sigan vigentes y sean de esa empresa.
8. **Quirqui también recibe el perfil de la empresa**, el de la entrevista de configuración de Kuntur.

## Consecuencias

- ✅ Lo que se aprende de cada cliente queda y se usa, con trazabilidad completa: quién lo contó, cuándo, qué lo reemplazó y quién lo desechó.
- ✅ La separación entre empresas no cambia: la memoria sigue con RLS y el candidato no se ve fuera de la curaduría de Trazalog.
- ⚠️ **Los curadores de Trazalog leen lo que contó un cliente**, con el número de empresa en la evidencia. Es lo que pide el PM («luego son curados por expertos»). La pantalla de curaduría ya pide sacar los datos del cliente antes de aprobar.
- ⚠️ **El modelo decide qué es un aprendizaje.** Puede anotar de más; el administrador lo desecha. También puede anotar de menos: está en las instrucciones, pero no hay ningún control que lo obligue.
- ⚠️ El motor tiene permiso para actualizar 4 columnas de la cola de curaduría (`estado`, `curador`, `comentario`, `fec_revision`), solo para retirar candidatos. No aprueba nada.
- Migración `db/agente/038-aprendizajes-empresa.sql`, con su vuelta atrás. La vuelta atrás borra lo anotado.
