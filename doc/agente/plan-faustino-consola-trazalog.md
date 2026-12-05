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
| 1 ✅ | Motor: recursos de documentos (Word y Excel incluidos), temas editables con orden a mano, bandeja de curaduría unificada y aprobación con permiso de curador | Pruebas automáticas |
| 2 ✅ (aprobado el 2026-12-03, §6) | Dnato: roles, empresa de Trazalog, menú y las cinco pantallas | Ronda de prueba nueva, con un experto y un curador de Trazalog |
| 3 ✅ (2026-12-03; guion de la ronda 4 rehecho y probado en navegador) | Tools: sacar «Capturar conocimiento» y «Feedback del agente». Hecho: los dos menús quedan eliminados en DEV; «Agente Minero» queda sin hijos y al tocarlo abre el panel agrandado sin vaciar la pantalla; se borraron las pantallas y el pasamanos de Tools, y del motor las rutas viejas `/entrevista/*` y `/admin/feedback` (las podía usar cualquier token de cliente). Bloques D y E del guion rehechos (ronda 4) | La misma ronda |
| 4 | Previsto, no se hace: delegar Faustino a un usuario del cliente | — |

## 6. Etapa 2 hecha (2026-12-03): qué se aprobó y cómo se prueba

- **Rama de Dnato:** `feat/AGENTE-PRUEBAS-01-consola-trazalog` (base `develop-v3`), en la copia aparte `/mnt/win/dev/git/traz-v35/traz-comp-dnato-faustino`. Sin pedido de cambio todavía.
- **Pantallas:** `consola/` → Inicio, Entrevistas, Documentos, Temas, Validación cruzada (experto y curador), Curaduría y Feedback de los agentes (solo curador). El menú de arriba muestra solo lo que le toca a cada rol, y el servidor lo vuelve a controlar en cada pedido.
- **Rol:** la membresía en la empresa de Trazalog con rol «Experto Trazalog» o «Curador Trazalog» (decisión 54).

### Lo que se aprobó (PM, 2026-12-03)

1. **ADR-016** ([../adr/ADR-016-permiso-consola-trazalog.md](../adr/ADR-016-permiso-consola-trazalog.md)): el permiso nuevo que Dnato emite para la consola. Es un cambio de identidad: **aceptado por el PM el 2026-12-03**.
2. **El cambio chico en el login de Dnato** (`Main::_finalizarLogin`, decisión 57), **aprobado por el PM el 2026-12-03**. Análisis de impacto:
   - **Qué cambia:** si en la sesión hay `volver_a` y es una dirección de la consola de ese mismo Dnato, se va ahí en vez de a Tools. Sin `volver_a`, todo sigue igual.
   - **Quién lo usa:** el login web con una sola empresa y el paso de elegir empresa. El login de Claude (OAuth) no pasa por acá.
   - **Quién pone `volver_a`:** solo `Consola.php`.
   - **Riesgo:** que alguien arme una redirección hacia afuera. No puede, porque solo se aceptan direcciones que empiezan con la de la consola.

### Retomar una entrevista (pedido del PM, 2026-12-03)

- En **Entrevistas**, arriba de los temas, aparece **«Entrevistas sin terminar»**: solo las tuyas, con el tema, cuándo la empezaste, cuántas respuestas diste y dónde quedó (charla por la mitad, falta ordenar o falta revisar).
- **«Retomar»** te lleva a ese punto: la charla con todo lo que se dijo y la última pregunta, o la revisión con lo que ya revisaste marcado.
- **«Seguir más tarde»**, en la charla y en la revisión, vuelve a la lista sin perder nada.
- Lo que empezó otro experto no aparece y no se puede abrir. Una entrevista cerrada tampoco.

### Cómo probarlo en tu máquina

En la terminal local, con la VPN levantada:

1. **Motor con los cambios:** cortá el motor con Ctrl + C y volvé a levantarlo con `scripts/dev/agentes-prueba/levantar.sh`, desde la copia de prueba de Tools.
2. **Usuarios de Trazalog**, si no están. El script es repetible y no toca nada más:
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
   set -a && . ~/.agente-minero.env && . ~/.agentes-prueba.env && set +a && \
   .venv-agente/bin/python scripts/dev/agentes-prueba/preparar_prueba.py --solo-trazalog
   ```
3. **En el navegador**, abrí `http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/consola`.
   - Entrá con `experto.trazalog@trazalog.local`, o con `curadora.trazalog@trazalog.local` para ver también Curaduría y Feedback.
   - La clave es la de `PRUEBA_CLAVE` en `~/.agentes-prueba.env`.
   - Después de entrar volvés solo a la consola.
   - Si ya tenías la sesión abierta con otro usuario, tocá «Salir» primero.

- ⚠️ La copia de Dnato usa **tus claves de firma y tus librerías locales**: se copió la carpeta `application/config/keys/` y se enlazó `vendor/` desde tu copia principal de Dnato. Nada de eso se guarda en git.
- Las pantallas se probaron con pedidos al servidor (más abajo). **Todavía no se miraron en un navegador de verdad**: esa es tu ronda.

### Qué se probó (2026-12-03, contra un motor aparte en el 8098 y la base de prueba)

- Entrar sin sesión manda al login, y el login vuelve a la consola.
- El experto ve 4 pantallas y la curadora 6. El experto que pide Curaduría o Feedback recibe «solo para el rol Curador Trazalog».
- Un usuario de un cliente (el operario de la 191) recibe «la consola es solo con la empresa de Trazalog».
- Pedidos sin la marca de la pantalla, pedidos con GET, acciones que no están en la lista o números falsos: todos rechazados.
- Por el pasamanos, de punta a punta y con la IA real:
  1. alta, edición, orden a mano, archivar, volver a la agenda y liberar un tema;
  2. subir un Word;
  3. una entrevista completa: empezar, responder, ordenar, revisar y cerrar;
  4. la opinión de la curadora sobre el hecho del experto;
  5. la bandeja de curaduría, que mostró el hecho y el documento;
  6. aprobar el hecho (pasó al conocimiento) y descartar el documento;
  7. ver el feedback de todas las empresas.
- Lo que se cargó para la prueba («PRUEBA CONSOLA») se borró después de la base de prueba.
