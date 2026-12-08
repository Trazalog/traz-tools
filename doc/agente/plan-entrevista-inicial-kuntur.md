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

- **Estado:** ✅ aprobado por el PM el 2026-12-08 e implementado (D-107, [ADR-018](../adr/ADR-018-entrevista-inicial-obligatoria-y-editable.md)).
- **Fecha:** 2026-12-08
- **Clase de riesgo:** 🟡. La propuesta inicial tocaba la entrada a Tools (núcleo); el diseño final no la toca (ver §4.3).

---

## 1. Lo que decidió el PM (chat del 2026-12-07 y 2026-12-08)

| # | Decisión |
|---|---|
| D1 | Sumar preguntas a la entrevista; la propuesta del agente (§3) queda como **las preguntas por defecto** |
| D2 | **Trazalog** edita las preguntas, para todas las empresas, desde la consola de Trazalog. El administrador de cada empresa solo contesta |
| D3 | **Obligatoria:** hasta que el administrador no haga la entrevista, **no puede usar Tools, en ningún ingreso** |
| D4 | Las respuestas van **solo como contexto** a la IA, sin reglas fijas en el código. La IA arma los planes con eso |
| D5 | La entrevista **no gasta de la cuota** de Kuntur |
| D6 | **Una entrevista por empresa**: si hay dos administradores, contesta el primero |
| D7 | **Obligatoria solo para las empresas nuevas**, creadas desde el despliegue en producción. A las que ya existían y no la hicieron, Kuntur **se la propone hasta que la hagan, sin obligar** |
| D8 | Si Trazalog suma una pregunta obligatoria, **no se vuelve a bloquear** a las empresas que ya contestaron |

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

### 4.3 Obligatoria para las empresas nuevas (D3, D7) — sin tocar el núcleo

La primera propuesta bloqueaba desde `Dash::index()`, que es la entrada a Tools. **El diseño final no toca la entrada**: el bloqueo lo hace el panel de los agentes, que ya se carga en todas las pantallas de Tools (`layout/Admin.php` incluye `traz-comp-agente/panel`).

```mermaid
flowchart LR
  A["🔐 el admin entra a Tools"] --> P["🧩 el panel pregunta<br/>GET /kuntur/configuracion"]
  P -->|"obligatoria: true"| B["🔒 panel a pantalla completa,<br/>sin cerrar, con la entrevista"]
  P -->|"empresa vieja sin entrevista"| K["🦅 Kuntur se abre una vez por sesión<br/>y la propone (como antes)"]
  P -->|"ya la hizo / motor caído"| L["✅ Tools libre"]
  B -->|Confirmar| R["🔄 se recarga → libre"]
```

- **Quién decide si es obligatoria: el motor** (la lógica en la API, no en la pantalla). `/kuntur/configuracion` devuelve `obligatoria: true` si:
  - el número de empresa es mayor o igual a `AGENTE_ENTREVISTA_OBLIGATORIA_DESDE`;
  - y la empresa todavía no confirmó la entrevista.
- **`AGENTE_ENTREVISTA_OBLIGATORIA_DESDE`** es una variable del motor:
  - `0` = no es obligatoria para nadie (valor por defecto);
  - al desplegar en producción va el próximo número de empresa (D7);
  - en la prueba local vale `200`, así Eléctrica del Sur (230) es «nueva» y Minera Los Andes (191) no.
- **Por qué el número de empresa:** `core.empresas` no guarda fecha de alta, y el número sale de una secuencia que siempre crece. Se evita tocar una tabla del núcleo.
- **Solo afecta a quien puede usar a Kuntur** (los administradores, según el permiso). Así no hay dos formas distintas de decidir «quién es admin».
- **Si el motor no responde, no se bloquea:** el panel no recibe nada y Tools queda libre.
- **Es un bloqueo de pantalla, no de seguridad:** alguien que manipule la página podría sacarlo. Para el objetivo (que el admin arranque contestando) alcanza.
- **Las empresas que ya existían (D7):** el panel se abre solo una vez por sesión en la pestaña Kuntur, como hasta ahora. Además, si en una charla con Kuntur la empresa no tiene la entrevista, la IA recibe la indicación de proponerla.

## 5. Análisis de impacto

### 5.1 Qué cambia

| Dónde | Cambio |
|---|---|
| Base de agentes | `039-entrevista-inicial.sql`, con su vuelta atrás: `agente.entrevista_pregunta` (12 preguntas por defecto) y `perfil_empresa.respuestas` |
| Motor (`agente/configuracion.py`, `api.py`, `orquestador.py`, `config.py`) | Las preguntas se leen de la base, con una foto al empezar. Todas las respuestas van como contexto y «algo más» se anota como aprendizaje. Rutas `/trazalog/entrevista-inicial` para el curador. `obligatoria` en `/kuntur/configuracion` |
| Panel de los agentes (`traz-comp-agente/views/panel.php`) | El bloqueo a pantalla completa; la tarjeta muestra «Y también tengo en cuenta» |
| Consola de Trazalog (Dnato) | Pantalla «Entrevista inicial», solo para Curador Trazalog |
| **No cambia** | `Dash.php`, `layout/Admin.php`, `constants.php`, `core.*`, el ingreso de Dnato |

### 5.2 Qué se puede romper y cómo se evita

| Riesgo | Cómo se evita |
|---|---|
| Al desplegar, los administradores actuales quedan bloqueados | Solo se bloquea desde `AGENTE_ENTREVISTA_OBLIGATORIA_DESDE`, que por defecto está apagada (`0`) |
| El motor caído deja a alguien sin entrar | Si el panel no recibe respuesta, no bloquea |
| Una entrevista a medias cuando Trazalog edita una pregunta | Cada entrevista guarda la foto de las preguntas con que empezó |
| Una empresa recién creada no puede guardar lo de «algo más» porque no tiene su partición de memoria | El perfil se guarda igual: «algo más» queda en las respuestas, que también van como contexto. El hueco de fondo está anotado como H-70 |

## 6. Lo que respondió el PM (2026-12-08)

1. **¿Por empresa o por administrador?** Por empresa (D6).
2. **¿Una pregunta obligatoria nueva vuelve a bloquear?** No (D8).
3. **¿El bloqueo arranca apagado en producción?** Solo para las empresas nuevas desde el despliegue; a las existentes se les propone (D7).

## 7. Nota para Pablo Marrelli (cuota de uso de Kuntur)

> Se puede copiar tal cual.

- **La entrevista inicial de Kuntur no usa la IA:** las preguntas y la tarjeta final las arma el motor con reglas fijas. No gasta tokens.
- Decisión del PM (2026-12-08): **no tiene que descontar de la cuota de Kuntur.**
- Pedidos de la entrevista, que **no tienen que contar**:
  - `GET /kuntur/configuracion`
  - `POST /kuntur/configuracion/iniciar`
  - `POST /kuntur/configuracion/responder`
  - `POST /kuntur/configuracion/confirmar`
- **Lo que sí usa la IA** y es lo que tiene sentido contar:
  - `POST /consulta`, con el agente `kuntur`;
  - `GET /kuntur/funciones`, porque cada tanto le pide a la IA el texto de las recomendaciones.
- Tampoco usan la IA, y es razonable no contarlos:
  - `/kuntur/planes`, `/kuntur/mediciones`, `/kuntur/avisos`;
  - `/kuntur/aprendizajes`, que lista lo aprendido y no piensa nada.

## 8. Tareas

| # | Tarea | Estado |
|---|---|---|
| 1 | Migración 039 y el motor leyendo las preguntas de la base, con pruebas automáticas | ✅ |
| 2 | Contexto con todas las respuestas; «algo más» como aprendizaje | ✅ |
| 3 | `obligatoria` en el motor y el bloqueo en el panel | ✅ |
| 4 | Pantalla «Entrevista inicial» en la consola de Trazalog (Dnato, PHP 5.6) | ✅ |
| 5 | Prueba contra el motor de punta a punta (empresa nueva bloqueada, la 191 no, curador edita y suma, la entrevista la usa, «algo más» anotado) | ✅ |
| 6 | Prueba en el navegador haciendo de PM | ⏳ necesita que el PM inicie sesión (ver el informe del chat) |
| 7 | Bloque C del guion y de la planilla reescritos (F70–F74) | ✅ |
| 8 | D-107, ADR-018 y resumen del proyecto (CONTEXT-PACK) | ✅ |
