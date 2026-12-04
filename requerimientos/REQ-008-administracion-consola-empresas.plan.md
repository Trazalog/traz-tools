# REQ-008 · Módulo Administración — Plan de trabajo

Plan de Pablo para las pantallas de la Consola con las que el superusuario maneja **todas** las empresas
y **todas** las personas: **Empresas** (listado, alta, ficha, cambio de plan, suspender, baja lógica),
el **proceso diario de vencimiento**, **Registros** y **Usuarios de la plataforma**. Revisa Rodolfo.
Forma de trabajo: `doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> Los casos **ADM-UC-110 a 119** están en **borrador**; sus dudas quedaron resueltas (validado por Pablo).
> Queda que Rodolfo los valide, apruebe el **análisis de impacto** (núcleo) y se acuerde el **contrato
> "Notificar a infra"** con el especialista de infraestructura.

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | Las **cuatro pantallas** (Empresas, Ficha, Registros, Usuarios), la **librería `AltaEmpresa`**, el **proceso diario** (`procesos/vencer_planes`), el **modelo `Consola`** y el **logo en el Portal**. |
| **`traz-tools`** | El **script de base** (columnas optativas + tabla `seg.eventos_registro` + variables), los **recursos nuevos** en `ADMDataService.dbs`, `doctest/` y el **puntero**. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-008-consola-empresas`**, desde `develop`.
- **traz-tools**: el plan abre un **PR en borrador** a `develop`; no se programa hasta el **`✅ Plan aprobado`**.
- **traz-comp-adm**: PR a `develop` del módulo, se une primero.

## Puertas de aprobación (🔴, antes de construir el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Análisis de impacto** | (1) escribir `core.empresas` desde recursos nuevos (qué más lee esas columnas: Tools, DNATO, AssetPlanner, el disparador); (2) la librería `AltaEmpresa` (DNATO-UC-002 a 005 en verde antes y después); (3) la **tarea programada** (quién la instala y cómo se ve si falló) | Rodolfo lo aprueba **antes** de las Tareas 4–11 |
| **Contrato "Notificar a infra"** | dirección, autenticación, formato, respuesta, quién reintenta | con el especialista de infraestructura (Tarea 10) |

## Decisiones que toma este plan

1. **Un solo código de alta**: la orquestación del autorregistro sale del controlador copiado a la
   librería `AltaEmpresa` **sin cambiar lo que hace**; la usan el registro y la Consola.
2. **Los superusuarios no ocupan lugar** en R4 (duda de ADM-UC-110).
3. **La baja es lógica** (`COREDataService DELETE /empresa`), reversible con un recurso nuevo; solo sin
   personas activas (RF-28). La falta de pago se resuelve con **Suspender**.
4. **Plan vencido** (no "queda en Free"): al vencer, `estado_plan = vencido`, sin cambiar el plan.
5. **"Notificar a infra" no frena nada**: sin contrato, guarda el evento con "sin canal configurado".
6. **El nombre de la empresa no se edita** (las membresías se atan por nombre).
7. **"Al menos un superusuario" se controla en la base** (una función atómica).

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Análisis de impacto (🔴)"] --> T2
  T2["T2 · Script de base + vuelta atrás"] --> T3["T3 · DataService: recursos nuevos"]
  T3 --> T4["T4 · Librería AltaEmpresa"]
  T4 --> T6["T6 · Alta de empresa (111)"]
  T3 --> T5["T5 · Empresas: listado y ficha (110/112)"]
  T3 --> T7["T7 · Cambio de plan y vencimiento (113)"]
  T3 --> T8["T8 · Suspender y baja (114/115)"]
  T3 --> T9["T9 · Proceso diario de vencimiento (116)"]
  T3 --> T10["T10 · Registros y Notificar a infra (117)"]
  T3 --> T11["T11 · Usuarios de la plataforma (118)"]
  T3 --> T12["T12 · Superusuarios y ban global (119)"]
  T5 --> T13["T13 · DocTest + regresión"]
  T6 --> T13
  T7 --> T13
  T8 --> T13
  T9 --> T13
  T10 --> T13
  T11 --> T13
  T12 --> T13
  T13 --> T14["T14 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Análisis de impacto del núcleo (🔴)

- **Repositorio:** `traz-tools`, en `doc/v3/administracion/IMPACTO_CORE_EMPRESAS_REQ008.md`.
- **Qué hace:** qué cambia, quién lo consume y qué se rompe para: (1) escribir `core.empresas` (estado,
  plan, datos, logo, `eliminado`) y `seg.users` (`superusuario`, `banned_users`) desde recursos nuevos;
  (2) la librería `AltaEmpresa` (DNATO-UC-002 a 005 como prueba de que no cambió); (3) la tarea
  programada del proceso diario (instalación y observabilidad).
- **Cómo se verifica:** Rodolfo aprueba el análisis (comentario en el PR).

### Tarea 2 — Script de base (aditivo) + vuelta atrás

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-008-consola-empresas.sql` + vuelta atrás.
- **Qué hace:** `core.empresas` + `moneda`, `idioma` (nulos); tabla `seg.eventos_registro` (columnas de
  REQ-004); variables `aviso_vencimiento_dias = 7` y `notificacion_infra_url = ''` (filas nuevas en
  `core.tablas`); función `seg.superusuario_cambiar` (garantiza "al menos uno" en la base).
- **Cómo se verifica:** corrido en DEV y vuelta atrás probada.

### Tarea 3 — DataService: recursos nuevos

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** `GET /consola/empresas` (paginado, filtros), `GET /consola/empresa/{empr_id}`,
  `PUT /consola/empresa` (datos + logo), `PUT /consola/empresa/plan`, `PUT /consola/empresa/vencimiento`,
  `PUT /consola/empresa/estado`, `PUT /consola/empresa/recuperar`, `GET /consola/empresa/{empr_id}/auditoria`,
  `GET /consola/planes-por-vencer/{fecha}`, `PUT /consola/empresa/vencer`, `GET /consola/registros`,
  `POST /registro`, `PUT /registro/notificacion`, `PUT /registro/resolucion`, `GET /consola/personas`,
  `PUT /usuario/superusuario`, `PUT /usuario/ban-global`, `POST /empresa/funcionalidades/desde-plan`.
- **Cómo se verifica:** `./mvnw clean install` en verde.

### Tarea 4 — Librería `AltaEmpresa`

- **Repositorio:** `traz-comp-adm`, `libraries/AltaEmpresa.php`.
- **Qué hace:** saca los pasos 1–3 del alta del controlador copiado (`Register::guardarEmpresa` +
  `postProcesarEmpresa`) a una librería **sin cambiar lo que hacen**; el registro y la Consola la llaman.
- **Cómo se verifica:** `phpcs`; DNATO-UC-002 a 005 contra el registro copiado, en verde.

### Tarea 5 — Empresas: listado y ficha (110/112)

- **Repositorio:** `traz-comp-adm`. Vistas `consola_empresas.php` y `consola_empresa_ficha.php`.
- **Qué hace:** listado con logo/inicial, filtros, exportar y acciones en línea; ficha con datos, logo,
  tarjetas (plan, lugares, pedido) e historial; editar (descripción, contacto, moneda, idioma, logo); el
  logo en el marco del Portal.
- **Cómo se verifica:** `phpcs`; ADM-UC-110 y 112 en verde.

### Tarea 6 — Alta de empresa (111)

- **Repositorio:** `traz-comp-adm`. Sobre la vista de Empresas.
- **Qué hace:** formulario (nombre, descripción, país, CUIT, plan, moneda, idioma, fin del plan, correo,
  logo); orquestación por `AltaEmpresa`; invita al primer administrador (modelo `Membresias`); activa las
  funcionalidades del plan; evento + auditoría; con falla, revierte, lista y ofrece "Reintentar".
- **Cómo se verifica:** `phpcs`; ADM-UC-111 en verde.

### Tarea 7 — Cambio de plan y vencimiento (113)

- **Repositorio:** `traz-comp-adm`. Sobre Empresas y la ficha.
- **Qué hace:** cambio directo con aviso de lugares si sobran, plan de prueba una sola vez, motivo
  opcional, correo a administradores, auditoría; extender/acortar vencimiento; lo que suma el plan nuevo
  queda sin activar.
- **Cómo se verifica:** `phpcs`; ADM-UC-113 en verde.

### Tarea 8 — Suspender / reactivar y baja / recuperar (114/115)

- **Repositorio:** `traz-comp-adm`. Sobre Empresas y la ficha.
- **Qué hace:** suspender (motivo opcional, `estado = suspendida`, evento + correo) y reactivar; baja
  lógica (solo sin personas activas) y recuperar.
- **Cómo se verifica:** `phpcs`; ADM-UC-114 y 115 en verde.

### Tarea 9 — Proceso diario de vencimiento (116)

- **Repositorio:** `traz-comp-adm`, `controllers/Procesos.php` (`vencer_planes`).
- **Qué hace:** avisa 7 días antes, vence el día indicado (plan vencido, sin cambiar el plan), no repite
  avisos, recupera días atrasados, evento + correo + Notificar a infra.
- **Cómo se verifica:** `phpcs`; ADM-UC-116 en verde (corriendo el proceso por línea de comandos).

### Tarea 10 — Registros y "Notificar a infra" (117)

- **Repositorio:** `traz-comp-adm`. Vista `consola_registros.php` + un servicio de notificación.
- **Qué hace:** listado con tarjetas, pestañas y filtro por fecha; aprobar (cambio de plan origen
  "registro") y rechazar (queda en su plan); "Notificar a infra" con reintentos (hasta 3) y sin bloquear;
  sin contrato, guarda "sin canal configurado".
- **Cómo se verifica:** `phpcs`; ADM-UC-117 en verde.

### Tarea 11 — Usuarios de la plataforma (118)

- **Repositorio:** `traz-comp-adm`. Vista `consola_usuarios.php`.
- **Qué hace:** listado por persona con todas sus membresías, filtros en el servidor, llegada filtrada
  desde Empresas, exportar CSV; banear/reactivar/reenviar por membresía (modelo `Membresias`).
- **Cómo se verifica:** `phpcs`; ADM-UC-118 en verde.

### Tarea 12 — Superusuarios y ban global (119)

- **Repositorio:** `traz-comp-adm`. Sobre Usuarios de la plataforma.
- **Qué hace:** marcar/desmarcar superusuario (la base garantiza "al menos uno"); ban global (solo el
  superusuario, no a un superusuario ni a uno mismo, motivo opcional).
- **Cómo se verifica:** `phpcs`; ADM-UC-119 en verde.

### Tarea 13 — Pruebas DocTest (derivados) + regresión

- **Repositorio:** `traz-tools` (`doctest/`). Escribir el `derivados.test_e2e` de ADM-UC-110 a 119 y sus specs.
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión + DNATO-UC-002 a 005).

### Tarea 14 — Cierre: revisar, mover el puntero y abrir los PR

- **Qué hace:** secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última corrida
  DocTest, mover el puntero y abrir los PR (módulo primero, después `traz-tools`), con enlace cruzado.

---

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
- 🚫 **No se modifica** `toolsCOREAPI`, `COREDataService` ni el disparador de alta.
- 🔴 **Núcleo** (escribir `core.empresas`, `seg.users`, la librería y la tarea programada): con la puerta de T1.
- 🗄️ **Base aditiva**: columnas optativas, tabla nueva, filas nuevas en `core.tablas`; nada existente cambia.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-008]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...`; nunca contraseñas ni enlaces de invitación.
