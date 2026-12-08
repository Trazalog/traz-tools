# ADR-018 — Entrevista inicial de Kuntur: obligatoria para empresas nuevas y editable por Trazalog

## Objetivo

- 📌 Formaliza **qué le pregunta Kuntur al administrador de una empresa la primera vez**, quién edita esas preguntas, cuándo es obligatorio contestarlas y cómo usan las respuestas los agentes.
- 👤 Está escrito para el PM y para quien toque la entrevista (`agente/configuracion.py`), el panel de los agentes o la consola de Trazalog.
- 🚫 **No cubre** la cuota de uso de Kuntur (la desarrolla Pablo Marrelli en el Dnato nuevo; la nota con lo que no tiene que contar está en el [plan](../agente/plan-entrevista-inicial-kuntur.md#7-nota-para-pablo-marrelli-cuota-de-uso-de-kuntur)) ni lo que se aprende en la charla ([ADR-017](ADR-017-aprendizajes-de-cada-empresa.md)).

- **Estado:** Aceptado (decisión del PM del 2026-12-08)
- **Fecha:** 2026-12-08
- **Contexto de decisión:** el PM pidió que Kuntur arranque sabiendo más de la empresa para proponer planes. El agente propuso preguntas y el PM decidió los puntos de abajo en el chat del 2026-12-07 y 2026-12-08. Plan y análisis de impacto: [`doc/agente/plan-entrevista-inicial-kuntur.md`](../agente/plan-entrevista-inicial-kuntur.md). En `doc/agente/decisiones.md` figura como D-107.
- **Relacionado:** D-98 (la entrevista no pasa por la IA), ADR-017 (lo aprendido de cada empresa), ADR-A13 (plan de acción).

---

## Contexto

- Hasta ahora la entrevista tenía 6 preguntas escritas en el código (industria, partes del sistema, operadora, exigencias y preocupaciones). Servían para elegir el rubro y las primeras metas, pero casi nada para armar planes.
- Era opcional: el administrador podía no hacerla nunca, y Kuntur armaba planes sin saber cómo trabaja la empresa.
- El PM preguntó si la «inteligencia» de los planes era código fijo. No: el plan lo arma la IA con lo que recibe como contexto. El código solo pone barandas (no inventar cifras, no asignar personas, no grabar sin confirmación).

## Decisión

1. **12 preguntas por defecto.** Son las 6 de antes más:
   - turnos;
   - paradas programadas;
   - quién hace el mantenimiento;
   - equipos críticos;
   - demora de los repuestos;
   - «¿algo más?».
2. **Las edita Trazalog, para todas las empresas,** desde la consola de Trazalog (pantalla «Entrevista inicial», solo el rol Curador Trazalog). Se guardan en `agente.entrevista_pregunta`.
   - Las 6 «del sistema» se pueden reescribir y mover, pero no apagar ni cambiar sus opciones: el código las usa.
   - Un cambio vale para las entrevistas que empiezan después. Cada entrevista guarda una foto de sus preguntas.
3. **Todas las respuestas van solo como contexto a la IA**, sin reglas fijas en el código. Se guardan en `perfil_empresa.respuestas` con el texto de la pregunta tal como se preguntó. «Algo más» además se anota como aprendizaje de la empresa (ADR-017).
4. **Una entrevista por empresa**, sin importar cuántos administradores tenga.
5. **Obligatoria solo para las empresas nuevas**: las que tienen un número igual o mayor a `AGENTE_ENTREVISTA_OBLIGATORIA_DESDE` (variable del motor; al desplegar, el próximo número de empresa; `0` = apagado).
   - Hasta confirmarla, el panel de los agentes tapa Tools y no se puede cerrar.
   - A las empresas que ya existían, Kuntur se la propone hasta que la hagan, sin obligar.
   - Una pregunta obligatoria nueva no vuelve a bloquear a quien ya contestó.
6. **El bloqueo lo decide el motor y lo muestra el panel.** No se toca la entrada a Tools (`Dash.php`). Si el motor no responde, no se bloquea.

## Consecuencias

- ✅ Kuntur y Quirqui arrancan con turnos, paradas, equipos críticos y tiempos de repuestos, y los planes los pueden respetar.
- ✅ Trazalog puede mejorar las preguntas sin tocar código ni desplegar.
- ⚠️ Es un bloqueo de pantalla, no de seguridad: quien manipule la página puede saltearlo.
- ⚠️ La IA decide cómo usar cada respuesta: puede pasar algo por alto. Por eso la tarjeta del plan dice qué tuvo en cuenta (ADR-017).
- ⚠️ Una empresa recién creada no tiene su partición de memoria hasta que alguien la crea (H-70). Hasta entonces, lo de «algo más» no se anota como aprendizaje, aunque sí queda en las respuestas, que también van como contexto.
