# REQ-007 · Módulo Administración — Plan de trabajo

Plan de Pablo para las pantallas con las que el administrador maneja a la gente de su empresa (**Usuarios**:
invitar, alta directa, banear, dar de baja, cambiar rol; **Roles y accesos**) y **Mi perfil** de cualquier
persona, más el servicio **"Estado de membresía"**. Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y `doc/metodologia/REGLAS-PARA-AGENTES.md`.

> Los casos **ADM-UC-090 a 098** están en **borrador**; sus dudas ya quedaron resueltas (validado por Pablo).
> Queda que Rodolfo los valide y que apruebe el **análisis de impacto** (núcleo, Tarea 1).

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo) | Las **tres pantallas** (Usuarios, Roles y accesos, Mi perfil), la **página de aceptar la invitación**, el **modelo `Membresias`**, el ajuste al **ingreso copiado** (paso "cambiá tu contraseña") y el **permiso nuevo "miembro"** en el controlador base. |
| **`traz-tools`** | El **script de base** (columnas optativas + vuelta atrás), los **recursos nuevos** en `ADMDataService.dbs`, el **núcleo de la barra de Tools** (`application/views/layout/perfil.php`), `doctest/` y el **puntero**. |

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-007-usuarios-roles-perfil`**, desde `develop`.
- **traz-tools**: el plan abre un **PR en borrador** a `develop`; no se programa hasta el **`✅ Plan aprobado`**
  de Rodolfo. **traz-comp-adm**: PR a `develop` del módulo, se une primero.

## Puerta de aprobación (🔴, antes de tocar el núcleo)

| Puerta | Qué cubre | Cuándo |
|---|---|---|
| **Análisis de impacto del núcleo** | (1) `seg.memberships_menues` (menú de Tools en todas las pantallas de producción); (2) escribir `seg.users` / `seg.memberships_users` desde el módulo; (3) la barra de Tools sin "Usuarios" y con "Perfil" → al módulo | Rodolfo lo aprueba **antes** de las Tareas 6–9 |

## Decisiones que toma este plan

1. **Un solo modelo `Membresias`** para todo cambio de membresía (invitar, alta, banear, reactivar, baja,
   rol): lo usan Portal y, más adelante, Consola (REQ-008) y la carga masiva (REQ-014). Cada operación
   deshace los pasos anteriores si algo falla (G9).
2. **Nunca se reescribe la lógica de alta**: crear usuario es siempre `API_CORE/usuario`; asignar/quitar rol,
   `API_CORE/rol/asignar` y `/rol/desasignar`. Se manda **solo el cambio**.
3. **El estado vive en `seg.membresias_estado`**; banear no toca Bonita, la baja sí.
4. **Enlace de invitación**: fila en `seg.tokens` con `tipo='invitacion'`, código no predecible guardado
   **cifrado**, `vence = hoy + validez_invitacion_dias`, `usado` al aceptar. Página pública nueva
   `traz-comp-adm/invitacion/aceptar/<código>`.
5. **Contraseña actual en Mi perfil**: recurso nuevo `GET /usuario/{email}/password` (solo el correo de la
   sesión) + verificación con la librería `Password` de REQ-003.
6. **Idioma y zona horaria**: dos columnas nuevas optativas (`seg.users.idioma`, `zona_horaria`), mostradas
   con "Por ahora solo se guarda".
7. **Avatares**: 24 de DiceBear (CC0) generados una vez y guardados en el módulo. Foto JPG/PNG ≤ 2 MB,
   recortada 256×256, en `seg.users.image`/`image_name`.

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · Análisis de impacto (🔴)"] --> T2
  T2["T2 · Script de base (columnas)"] --> T3["T3 · DataService: recursos nuevos"]
  T3 --> T4["T4 · Modelo Membresias"]
  T4 --> T5["T5 · Usuarios: listado, invitar, alta (090/091/093)"]
  T4 --> T6["T6 · Aceptar invitación + ingreso (092)"]
  T4 --> T7["T7 · Banear, baja, rol (094/095/096)"]
  T3 --> T8["T8 · Roles y accesos (097)"]
  T3 --> T9["T9 · Mi perfil + barra (098)"]
  T5 --> T10["T10 · DocTest + regresión"]
  T6 --> T10
  T7 --> T10
  T8 --> T10
  T9 --> T10
  T10 --> T11["T11 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — Análisis de impacto del núcleo (🔴)

- **Repositorio:** `traz-tools`, en `doc/v3/administracion/IMPACTO_MENU_TOOLS_REQ007.md`.
- **Qué hace:** responde qué cambia, quién lo consume y qué se rompe para: (1) `seg.memberships_menues`
  (el menú de Tools sale de ahí, `getMenuByUserPermission` + `menu_helper.php:122-125`); (2) escribir
  `seg.users` (perfil, contraseña, activar) y `seg.memberships_users` desde el módulo; (3) la barra de
  Tools (`perfil.php`) sin "Usuarios" y "Perfil" → módulo, con y sin el módulo montado. Incluye la prueba
  de regresión (menú de un Supervisor antes/después de desmarcar una hija).
- **Cómo se verifica:** Rodolfo aprueba el análisis (comentario en el PR).

### Tarea 2 — Script de base (columnas optativas) + vuelta atrás

- **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-007-usuarios-roles-perfil.sql` + vuelta atrás.
- **Qué hace (aditivo):** `seg.tokens` + `tipo`, `vence`, `usado`, `empr_id` (nulos); `seg.users` + `idioma`,
  `zona_horaria` (nulos). Todo optativo; DNATO sigue leyendo igual.
- **Cómo se verifica:** corrido en DEV y vuelta atrás probada.

### Tarea 3 — DataService: recursos nuevos

- **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
- **Qué hace:** `GET /empresa/{empr_id}/personas` (paginado, búsqueda, filtros, lugares y tope);
  `GET /empresa/{empr_id}/persona/{email}`; `GET /empresa/{empr_id}/lugares`; `GET /membresia/estado/{email}/empresa/{empr_id}`;
  `PUT /membresia/estado` (con auditoría); `POST /invitacion`, `GET /invitacion/{hash}`, `PUT /invitacion/usada`;
  `PUT /usuario/activar`; `PUT /usuario/cambiar-password`; `GET /empresa/{empr_id}/rol/{rol}/accesos` + `PUT /rol/accesos`;
  `GET /usuario/{email}/perfil`, `PUT /usuario/perfil`; `GET /usuario/{email}/password`, `PUT /usuario/password`;
  `GET /usuario/{email}/empresas`.
- **Cómo se verifica:** `./mvnw clean install` en verde.

### Tarea 4 — Modelo `Membresias`

- **Repositorio:** `traz-comp-adm`, `models/Membresias.php`.
- **Qué hace:** cada operación (invitar, alta directa, banear, reactivar, baja, cambiar/agregar/quitar rol)
  verifica empresa de la sesión, reglas del servidor (tope, último administrador, uno mismo) y compensa si
  un paso falla. Escribe la auditoría después de cada API.
- **Cómo se verifica:** `phpcs` PHP 5.6; usado por las tareas 5–9.

### Tarea 5 — Usuarios: listado, invitar y alta directa (090/091/093)

- **Repositorio:** `traz-comp-adm`. Controlador del Portal + vista `portal_usuarios.php`.
- **Qué hace:** listado paginado con estado, lugares y tope (y aviso de tope); invitación (con los casos
  "ya es usuario", "de baja", "ya es miembro", "reenviar", "tope", "correo caído"); alta directa con
  contraseña inicial y la marca de "cambiá tu contraseña".
- **Cómo se verifica:** `phpcs`; ADM-UC-090, 091 y 093 en verde.

### Tarea 6 — Aceptar la invitación + paso del ingreso (092)

- **Repositorio:** `traz-comp-adm`. Página pública `invitacion/aceptar`, paso "Cambiá tu contraseña" en el
  ingreso copiado.
- **Cómo se verifica:** `phpcs`; ADM-UC-092 en verde; DNATO-UC-001 a 008 no cambian.

### Tarea 7 — Banear, reactivar, baja y cambio de rol (094/095/096)

- **Repositorio:** `traz-comp-adm`. Sobre la vista de Usuarios + el servicio de estado en el controlador base.
- **Qué hace:** banear (con motivo, conserva lugar y roles), reactivar, baja (quita roles, libera lugar),
  cambio/agregado/quita de rol en línea (solo el cambio, con compensación), y el chequeo de estado en cada
  pedido del módulo + el filtro por estado en el ingreso.
- **Cómo se verifica:** `phpcs`; ADM-UC-094, 095 y 096 en verde.

### Tarea 8 — Roles y accesos (097)

- **Repositorio:** `traz-comp-adm`. Vista `portal_roles.php`.
- **Qué hace:** lista de roles (Administrador no editable), una casilla por funcionalidad **activa**,
  guardar solo lo que cambió; al desmarcar una hija que venía solo por el padre, escribe explícitas las
  hermanas. Escribe `seg.memberships_menues` (núcleo, con la puerta de T1).
- **Cómo se verifica:** `phpcs`; ADM-UC-097 en verde; menú de Tools de un Supervisor antes/después.

### Tarea 9 — Mi perfil + barra de Tools (098)

- **Repositorio:** `traz-comp-adm` (pantalla `perfil`) y `traz-tools` (`application/views/layout/perfil.php`).
- **Qué hace:** datos (nombre, apellido, teléfono por país, idioma, zona horaria), foto (subir/cámara/avatar),
  contraseña con reglas en vivo; "Mis empresas"; el enlace "Perfil" de la barra abre el módulo y "Usuarios"
  se saca (núcleo, con la puerta de T1).
- **Cómo se verifica:** `phpcs`; ADM-UC-098 en verde; barra de Tools con y sin el módulo montado.

### Tarea 10 — Pruebas DocTest (derivados) + regresión

- **Repositorio:** `traz-tools` (`doctest/`). Escribir el `derivados.test_e2e` de ADM-UC-090 a 098 y sus specs.
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión + DNATO-UC-001 a 008).

### Tarea 11 — Cierre: revisar, mover el puntero y abrir los PR

- **Qué hace:** secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última corrida DocTest,
  mover el puntero y abrir los PR (módulo primero, después `traz-tools`), con enlace cruzado.

---

## Notas transversales

- 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility. Nada de `??`, `<=>`, tipos, etc.
- 🚫 **No se modifica** `toolsCOREAPI` ni recursos existentes de `COREDataService`; las APIs se **llaman** como están.
- 🔴 **Núcleo** (Tareas 6–9 tocan `seg.memberships_menues`, `seg.users` y la barra): con la puerta de T1 aprobada.
- 🗄️ **Base aditiva**: columnas optativas; ninguna fila existente cambia.
- 📦 **Commits por repo**; `tipo(scope): descripción [REQ-007]`. No se commitea si Pablo no lo pide.
- 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...`; nunca contraseñas, códigos ni enlaces de invitación.
