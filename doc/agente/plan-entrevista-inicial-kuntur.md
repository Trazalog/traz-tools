# Plan — Entrevista inicial de Kuntur: editable, más completa y obligatoria

## Objetivo

- 📌 **Qué es:** el plan y el **análisis de impacto** para que:
  1. la entrevista inicial de Kuntur pregunte más cosas útiles para armar planes;
  2. Trazalog pueda editar qué se pregunta;
  3. el administrador de cada empresa **no pueda usar Tools hasta contestarla**.
- 👤 **Para quién:** el PM, que lo tiene que aprobar antes de que se toque código. Hay que leerlo antes de implementar.
- 🚫 **No cubre:**
  - la cuota de uso de los agentes, que desarrolla Pablo Marrelli en el Dnato nuevo. Acá solo va la nota de qué no tiene que contar (§7);
  - lo que los agentes aprenden en la charla, que ya está resuelto en [ADR-017](../adr/ADR-017-aprendizajes-de-cada-empresa.md).

- **Estado:** 🟡 propuesta, espera la aprobación del PM.
- **Fecha:** 2026-12-08
- **Clase de riesgo:** 🔴. Toca la entrada a Tools, que es núcleo y está en producción (CLAUDE.md, «Sistema PRODUCTIVO»).

---

## 1. Lo que decidió el PM (chat del 2026-12-07 y 2026-12-08)

| # | Decisión |
|---|---|
| D1 | Sumar preguntas a la entrevista; la propuesta del agente (§3) queda como **las preguntas por defecto** |
| D2 | **Trazalog** edita las preguntas, para todas las empresas, desde la consola de Trazalog. El administrador de cada empresa solo contesta |
| D3 | **Obligatoria:** hasta que el administrador no haga la entrevista, **no puede usar Tools, en ningún ingreso** |
| D4 | Las respuestas van **solo como contexto** a la IA, sin reglas fijas en el código. La IA arma los planes con eso |
| D5 | La entrevista **no gasta de la cuota** de Kuntur |

## 2. Cómo está hoy

- **Las preguntas** están escritas en el código (`agente/configuracion.py`, `GUION`). Son 6, con opciones para tocar:
  - industria;
  - partes del sistema que usa;
  - operadora, cuál es y qué exige;
  - qué le preocupa.
- **No pasan por la IA** (D-98): las arma el sistema, así que no gastan tokens y la IA no puede inventar respuestas.
- **Las respuestas** se guardan en `agente.perfil_empresa`, una fila por empresa, **recién cuando el administrador confirma** la tarjeta «Así voy a trabajar con tu empresa».
- **Kuntur y Quirqui** reciben ese perfil como contexto en cada consulta (Quirqui, desde D-106).
- **No es obligatoria:** se ofrece al abrir la pestaña Kuntur, y se puede no hacer nunca.
- **Entrada a Tools:** `application/controllers/Dash.php`, `index()`.
  - Arma la página entera (`layout/Admin`).
  - Si es administrador (`Dashs::esAdminEmpresa()`, que consulta Postgres por el integrador), aterriza en el Tablero.
  - El resto de las pantallas se cargan adentro de esa página.

## 3. Las preguntas por defecto

Las 6 de hoy siguen igual. Se suman 6 nuevas. Las ideas son del agente, pensando en proveedores de servicios mineros, y el PM las aprobó:

| # | Pregunta | Tipo | Opciones |
|---|---|---|---|
| 7 | 🕐 ¿Cómo son los turnos de trabajo? | una | Un turno de día · Dos turnos · Las 24 horas · Por roster (7x7, 14x14…) + texto opcional |
| 8 | 🛑 ¿Tienen paradas programadas de planta o de equipos? | una | Todas las semanas · Todos los meses · Cuando lo pide la operadora · No tienen. Más un texto opcional: «¿Qué día o cada cuánto?» |
| 9 | 👷 ¿Quién hace el mantenimiento? | una | Personal propio · Contratistas · Una mezcla |
| 10 | ⚙️ ¿Cuáles son los 2 o 3 equipos que, si paran, para todo? | texto | — (opcional) |
| 11 | 📦 ¿Cuánto tarda en llegar un repuesto que no tienen? | una | Menos de una semana · De una a cuatro semanas · Más de un mes o es importado |
| 12 | ✍️ ¿Hay algo más que tenga que saber de cómo trabajan? | texto | — (opcional) |

- **Las preguntas 1 a 6 son «del sistema»:** el código las usa para elegir el conocimiento del rubro (industria) y las primeras metas (exigencias y preocupaciones). Trazalog puede cambiar el texto, pero **no borrarlas ni cambiar sus opciones**. La pantalla lo dice.
- **Las preguntas 7 a 12, y cualquiera que sume Trazalog,** solo van como contexto a la IA (D4).
- **La pregunta 12** además se guarda como «Lo que aprendimos de tu empresa» (ADR-017): el administrador la ve y la puede desechar, y pasa por la curaduría.

## 4. Diseño

```mermaid
flowchart LR
  C["🎩 consola de Trazalog<br/>Entrevista inicial (curador)"] -->|edita| P[("agente.entrevista_pregunta")]
  P --> E["📋 entrevista del admin<br/>(obligatoria al entrar a Tools)"]
  E -->|confirma| R[("agente.perfil_empresa<br/>+ respuestas")]
  E -->|«algo más»| M[("🏢 lo aprendido<br/>de la empresa")]
  R --> IA["🤖 Kuntur y Quirqui<br/>(contexto)"]
  M --> IA
```

### 4.1 Preguntas editables (base de agentes y consola de Trazalog)

- Tabla nueva `agente.entrevista_pregunta`, con:
  - texto, para qué sirve, tipo (una, varias, texto) y opciones;
  - si es obligatoria y en qué orden va;
  - si está activa o apagada;
  - «del sistema» sí o no;
  - quién la editó y cuándo.

  La migración siembra las 12 de §3.
- `agente/configuracion.py` lee las preguntas de esa tabla en lugar del código. La condición de hoy («operadora» y «exigencias» solo si trabaja para una operadora) queda fija para esas dos.
- **Pantalla nueva en la consola de Trazalog (Dnato), «Entrevista inicial»**, solo para el rol **Curador Trazalog**:
  - lista;
  - editar texto y opciones;
  - prender y apagar;
  - sumar una pregunta;
  - subir y bajar;
  - vista previa de cómo la ve el administrador.
- **Un cambio vale para las entrevistas que empiezan después.** Cada respuesta guarda el texto de la pregunta tal como se preguntó. Así, si mañana cambia el texto, se sigue sabiendo qué contestó.

### 4.2 Respuestas como contexto (D4)

- `agente.perfil_empresa` suma una columna `respuestas` (jsonb) con todas las respuestas: pregunta, lo elegido y el texto.
- `configuracion.contexto()` le pasa a la IA **todas** las respuestas como «Lo que contó el administrador en la entrevista inicial».
- No hay reglas fijas: la IA decide cómo usarlas al armar planes.
- **Se saca** la idea anterior del agente de controlar en el código «no poner tareas el día de la parada» (D4).

### 4.3 Obligatoria al entrar a Tools (D3) — toca el núcleo

- **En `Dash::index()`**, si quien entra es administrador (`esAdminEmpresa()`, como hoy) y su empresa **no tiene la entrevista confirmada**, la página carga igual, pero con una **ventana que no se puede cerrar**, «Antes de empezar», con la entrevista adentro. Al confirmar, la página se recarga y queda libre.
- **Cómo sabe si falta:** le pregunta al motor de los agentes con un pedido nuevo, `GET /kuntur/configuracion/estado`. Ese pedido no usa la IA y tarda milisegundos. La respuesta se guarda en la sesión: una vez confirmada, no se vuelve a preguntar en ese ingreso.
- **Si el motor no responde (3 segundos), se deja entrar** y se anota en el registro. **Una falla del motor nunca puede dejar a nadie sin entrar a Tools.**
- Los usuarios que **no son administradores no se bloquean nunca.**
- **Es un bloqueo de pantalla, no de seguridad:** quien conozca la dirección de una pantalla interna podría abrirla igual. Para el objetivo (que el admin arranque contestando) alcanza.
- **Se puede apagar:** una variable de configuración de Tools, `entrevista_obligatoria`, prende o apaga el bloqueo sin tocar el código (§6).

## 5. Análisis de impacto (núcleo)

### 5.1 Comparado contra `master` (producción)

- `Dash.php` en `master` es **idéntico** a esta rama (verificado con `git diff origin/master` el 2026-12-08): ya tiene el aterrizaje del administrador al Tablero (#538). **No hay diferencias previas** que puedan confundir el análisis.
- `Dashs::esAdminEmpresa()` existe en `master` y se usa tal cual.

### 5.2 Qué cambia

| Dónde | Cambio |
|---|---|
| `application/controllers/Dash.php` · `index()` | Si es administrador y el bloqueo está prendido: consultar el estado de la entrevista (con tope de 3 segundos) y pasárselo a la vista |
| `application/views/layout/Admin.php` (o una vista parcial nueva que se incluye) | La ventana «Antes de empezar», solo si falta la entrevista. Reusa el código de la entrevista que ya tiene el panel de Kuntur |
| `application/config/` | Variable `entrevista_obligatoria` (prendida o apagada) |
| Motor de los agentes | Pedido nuevo `/kuntur/configuracion/estado`; las preguntas pasan a leerse de la base |
| Base de agentes | Migración nueva: `entrevista_pregunta` y `perfil_empresa.respuestas`, con su vuelta atrás |
| Consola de Trazalog (Dnato) | Pantalla «Entrevista inicial» para el curador |

### 5.3 Qué lo consume

- **Cada ingreso a Tools pasa por `Dash::index()`:** todos los usuarios de todas las empresas.
- **Solo cambia algo para los administradores** de empresas sin la entrevista confirmada.
- Quirqui, las demás pantallas, Bonita y el integrador **no se tocan**.

### 5.4 Qué se puede romper y cómo se evita

| Riesgo | Cómo se evita |
|---|---|
| ⚠️ **Al pasar v3.5 a producción, todos los administradores actuales quedan bloqueados en su próximo ingreso** hasta contestar (unos 3 minutos) | El bloqueo arranca **apagado** en producción y lo prende el PM cuando decida y haya avisado a los clientes |
| El motor de los agentes caído o lento deja a nadie entrar | Si no responde en 3 segundos, **se deja entrar** |
| Un ingreso más lento | Un pedido de milisegundos, solo para administradores, y una sola vez por sesión |
| Las dos formas de saber «quién es admin» no coinciden: Tools usa `esAdminEmpresa()` (Postgres) y Kuntur usa el rol del permiso (`rol = 1`). Alguien bloqueado podría no poder contestar | Si el motor dice que ese usuario no puede usar Kuntur, **no se bloquea** y se anota en el registro para revisarlo |
| Una empresa sin agentes habilitados | Si Kuntur no está disponible para esa empresa, no se bloquea |
| Hay que volver atrás | Se apaga la variable: Tools queda como hoy |

### 5.5 Por qué hoy está como está

- La entrevista se hizo opcional para no frenar al administrador (AGENTE-CO-02).
- El PM ahora prefiere que Kuntur arranque sabiendo algo de la empresa (D3).
- Nada del ingreso de hoy depende de los agentes. Esta es la **primera vez** que la entrada a Tools consulta al motor, y por eso la regla de «si no responde, se deja entrar» es obligatoria.

## 6. Preguntas para el PM antes de implementar

1. **¿La entrevista es por empresa o por administrador?** Recomendado: **por empresa**. Si una empresa tiene dos administradores, el primero contesta y el segundo ya entra libre.
2. **Si Trazalog suma una pregunta obligatoria nueva, ¿se vuelve a bloquear a las empresas que ya contestaron?** Recomendado: **no**. Kuntur se la pregunta en su pestaña, sin bloquear.
3. **¿El bloqueo arranca apagado en producción** y lo prendés vos cuando avisaste a los clientes? Recomendado: **sí**. En desarrollo y en la prueba arranca prendido.

## 7. Nota para Pablo Marrelli (cuota de uso de Kuntur)

> Se puede copiar tal cual.

- **La entrevista inicial de Kuntur no usa la IA:** las preguntas y la tarjeta final las arma el motor con reglas fijas. No gasta tokens.
- Decisión del PM (2026-12-08): **no tiene que descontar de la cuota de Kuntur.**
- Pedidos de la entrevista, que **no tienen que contar**:
  - `GET /kuntur/configuracion`
  - `GET /kuntur/configuracion/estado` (nuevo)
  - `POST /kuntur/configuracion/iniciar`
  - `POST /kuntur/configuracion/responder`
  - `POST /kuntur/configuracion/confirmar`
- **Lo que sí usa la IA** y es lo que tiene sentido contar:
  - `POST /consulta`, con el agente `kuntur`;
  - `GET /kuntur/funciones`, porque cada tanto le pide a la IA el texto de las recomendaciones.
- Tampoco usan la IA, y es razonable no contarlos:
  - `/kuntur/planes`, `/kuntur/mediciones`, `/kuntur/avisos`;
  - `/kuntur/aprendizajes`, que lista lo aprendido y no piensa nada.

## 8. Tareas, una vez aprobado

1. Migración de la base de agentes (preguntas y respuestas) y el motor leyendo las preguntas de la base, con pruebas automáticas.
2. Contexto con todas las respuestas, y la pregunta «algo más» guardada como aprendizaje.
3. Pedido `/kuntur/configuracion/estado` y la ventana obligatoria en Tools (`Dash`), con la variable y la regla de dejar entrar si el motor no responde.
4. Pantalla «Entrevista inicial» en la consola de Trazalog (Dnato, PHP 5.6).
5. Prueba en el navegador haciendo de PM:
   - empresa nueva bloqueada;
   - contesta y entra;
   - motor apagado: entra igual;
   - el curador edita una pregunta y se ve en una entrevista nueva.
6. Un bloque nuevo en el guion (L) y en la planilla.
7. Decisión registrada (D-107) y ADR nuevo, porque cambia la entrada a Tools, con el resumen del proyecto (CONTEXT-PACK) actualizado en el mismo pedido.
