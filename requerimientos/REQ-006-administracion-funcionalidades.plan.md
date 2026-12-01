# REQ-006 · Módulo Administración — Plan de trabajo

Plan de Pablo para la pantalla **Funcionalidades** del Portal (lo que cada empresa usa dentro de su
plan y en qué orden) y las dos reglas que dicen qué ve cada empresa (**R1**) y cada persona (**R2**),
con el servicio **"Funcionalidad visible"**. Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> Los casos **ADM-UC-070 a 072** están en **borrador**; sus dudas ya quedaron resueltas (validado por
> Pablo). Queda que Rodolfo los valide. Este plan respeta esas resoluciones.

## Los repositorios (y dónde va cada cosa)

| Repo | Qué lleva este requerimiento |
|---|---|
| **`traz-comp-adm`** (submódulo en `application/modules/traz-comp-adm`) | El **modelo de visibilidad**, el **servicio** "Funcionalidad visible", la **pantalla Funcionalidades** (vista + controlador del Portal), el link del Portal y la cabecera con el plan. Nada de esto va en `traz-tools`. |
| **`traz-tools`** | Los **5 recursos nuevos** en `ADMDataService.dbs`, el **script M-4** (carga inicial) + vuelta atrás, `doctest/` (pruebas + derivados) y el **puntero** del submódulo al cerrar. |

> El código del submódulo se commitea en **su** repositorio (parado en
> `application/modules/traz-comp-adm/`); en `traz-tools` solo el puntero. Son **dos PR**: primero el del
> módulo, después el del puntero.

## Ramas y pull requests

- Una rama con el mismo nombre en los dos repos: **`feature/req-006-funcionalidades-empresa`**, desde `develop`.
- **traz-tools**: el plan va en esa rama y abre un **PR en borrador** a `develop`. No se programa hasta el
  comentario **`✅ Plan aprobado`** de Rodolfo. Al terminar, se completa y pasa a "Ready for review".
- **traz-comp-adm**: PR a `develop` del módulo, con el enlace al PR de `traz-tools`. Se une **primero**.
- Recién con el PR del módulo unido se **mueve el puntero** (Tarea 7).

## Decisiones que toma este plan

1. **R1 y R2 en el DataService**, una consulta cada una (recursos nuevos), para que las use el módulo, el
   menú resuelto (REQ-009), Tools (H-123) y el agente (REQ-011) sin copiar la regla.
2. **Servicio del navegador + modelo interno** (duda 14): los dos. El del navegador
   (`GET traz-comp-adm/servicios/funcionalidad-visible/{modulo}/{opcion}`) para la vista de presentación
   (REQ-012) y para probar CP-91 sin tocar Tools.
3. **M-4 adelantado** (duda 6): un script que, **para cada empresa**, activa toda opción que hoy tenga
   asignada a algún rol en `seg.memberships_menues`, en el orden del catálogo. Es solo insertar filas en
   `seg.empresas_funcionalidades` (tabla nueva de REQ-004): **cambio aditivo de datos**, lo decide el
   equipo. Sin esto, la pantalla saldría toda "sin activar" hasta REQ-009.
4. **Un solo orden por empresa** (duda 8); el menú predeterminado agrupa por módulo y dentro usa ese orden.
5. **Primera activación al final** (duda 9).
6. **Auditoría: activar y apagar** (duda 7), no cada cambio de orden.
7. **Acceso del rol a una opción hija** (duda 10): se mantiene la regla de hoy hasta que REQ-009 asigne
   las hijas (tiene acceso si tiene la hija, o el padre y ninguna hermana).
8. **El `sin_permiso`** responde "Tu rol no tiene acceso a esa funcionalidad." (duda 13, supuesto).

## Orden y dependencias

```mermaid
flowchart TD
  T1["T1 · ADMDataService: 5 recursos<br/>R1, R2, plan, activar, orden"] --> T2
  T1 --> T3
  T3["T3 · Pantalla Funcionalidades (070)"] --> T4["T4 · Activar/apagar/ordenar (071)"]
  T2["T2 · Modelo + servicio visible (072)"] --> T4
  T1 --> T5["T5 · Script M-4 (carga inicial)"]
  T4 --> T6["T6 · DocTest + regresión"]
  T5 --> T6
  T6 --> T7["T7 · Cierre: puntero, PRs, build"]
```

---

## Tareas

### Tarea 1 — DataService: 5 recursos nuevos + build

- **Repositorio:** `traz-tools`, en
  `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`
  (se **agregan** recursos; no se toca ninguno existente).
- **Qué hace (kebab-case / snake_case):**

  | Recurso | Qué hace |
  |---|---|
  | `GET /empresa/{empr_id}/plan` | Ícono, nombre y estado del plan de la empresa (para la cabecera) |
  | `GET /empresa/{empr_id}/funcionalidades` | **R1**: funcionalidades publicadas con su grupo (✅/💤/💎), y para las 💎 el plan de menor orden que la trae |
  | `PUT /empresa/funcionalidad` | Activar / desactivar (crea la fila si no existe; nunca borra) |
  | `PUT /empresa/funcionalidades/orden` | Guardar el orden de las activas |
  | `GET /funcionalidad-visible/{email}/empresa/{empr_id}/{modulo}/{opcion}` | **R2**: visible / motivo (sin_acceso, fuera_plan, sin_activar, sin_permiso) |

- **Regla:** la empresa y el correo salen del pedido que arma el módulo **desde la sesión** (el
  controlador los pasa; cualquier `empr_id`/correo del navegador se ignora). R1 y R2 son consultas de
  **solo lectura**; activar y ordenar escriben (y auditan en la misma operación).
- **Caso de uso:** soporta ADM-UC-070, 071 y 072.
- **Cómo se verifica:** `./mvnw clean install` del proyecto de APIs en verde.

### Tarea 2 — Modelo de visibilidad + servicio "Funcionalidad visible" (ADM-UC-072)

- **Repositorio:** `traz-comp-adm`. Modelo `models/Visibilidad.php`; servicio en el controlador del módulo.
- **Qué hace:**
  - Modelo que toma **correo y empresa de la sesión** y llama a `GET /empresa/{empr_id}/funcionalidades`
    y a `GET /funcionalidad-visible/...`.
  - Servicio `GET traz-comp-adm/servicios/funcionalidad-visible/{modulo}/{opcion}`, de solo lectura:
    200 `{"visible": true}`; 403 con `motivo` y `mensaje`; 404 si no existe o no está publicada; 401 sin
    sesión (lo resuelve el controlador base de REQ-002).
  - Textos: `fuera_plan`/`sin_activar` = "Esa funcionalidad no está activa para tu empresa.";
    `sin_permiso` = "Tu rol no tiene acceso a esa funcionalidad."; `sin_acceso` = el texto de suspensión
    de REQ-004 con `{empresa}` y `{contacto}`.
- **Caso de uso:** ADM-UC-072 (principal + sin activar, sin permiso, inexistente, membresía baneada,
  empresa suspendida, otra empresa/persona, sin sesión).
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-072 en verde.

### Tarea 3 — Pantalla Funcionalidades del Portal (ADM-UC-070)

- **Repositorio:** `traz-comp-adm`. Controlador del Portal + vista
  `portal/funcionalidades` (dirección `traz-comp-adm/portal/funcionalidades`), maqueta
  `doc/v3/dnato/mockups/empresa-funcionalidades.html`.
- **Qué hace:**
  - Link **"🧩 Funcionalidades"** en el menú del Portal (`adm-portal-menu-funcionalidades`).
  - Cabecera del Portal con "**<ícono> Plan <nombre>**" (`adm-portal-plan`).
  - Página **Funcionalidades**: título + subtítulo con el plan; grupos ✅ Activas (con "⋮⋮", ícono,
    nombre, módulo e interruptor), 💤 Sin activar (interruptor apagado), 💎 De otros planes (con el
    ícono y nombre del plan de menor orden, **sin** interruptor); las de IA bajo "🤖 IA"; el bloque
    "Cómo funciona".
  - Texto de "De otros planes" **sin** "Más en Trazalog" (duda 2).
  - Lista con la etiqueta del módulo en cada fila, no agrupada (duda 3).
  - Empresa sin plan: todo lo publicado como ✅/💤, nada en 💎 (duda 1).
  - Plan vencido: aviso "Tu período de prueba terminó." y todo 💎 con el plan no gratuito de menor orden.
  - Hasta REQ-012 la fila de 💎 no se puede tocar; "Ver qué trae cada plan" no se muestra hasta REQ-010
    (duda 4). Las opciones raíz sin dirección no aparecen (duda 5).
- **Caso de uso:** ADM-UC-070 (principal + sin publicar, plan más bajo, plan vencido, empresa sin plan,
  no administrador).
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-070 en verde.

### Tarea 4 — Activar, apagar y ordenar (ADM-UC-071)

- **Repositorio:** `traz-comp-adm`. Sobre la misma vista de la Tarea 3.
- **Qué hace:**
  - Interruptor por fila: enciende/apaga (`PUT /empresa/funcionalidad`), guarda solo y muestra
    "Guardado ✓"; si falla, avisa y vuelve el interruptor a como estaba.
  - Arrastrar dentro de ✅ activas ("⋮⋮") y guardar solo (`PUT /empresa/funcionalidades/orden`).
  - Primera activación: al final (duda 9). Un solo orden (duda 8).
  - Solo se puede activar lo 💤: el servidor rechaza activar una 💎 con "Esa funcionalidad no está en tu
    plan."; la empresa sale siempre de la sesión.
  - Auditar activar y apagar (duda 7).
- **Caso de uso:** ADM-UC-071 (principal + sale del plan y vuelve, lo nuevo del plan, activar de otro
  plan, otra empresa en el pedido, falla del servicio).
- **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-071 en verde.

### Tarea 5 — M-4: carga inicial de funcionalidades (duda 6)

- **Repositorio:** `traz-tools`. Script `doc/v3/administracion/sql/REQ-006-funcionalidades-m4.sql` +
  vuelta atrás.
- **Qué hace (aditivo, solo filas):**
  - Para **cada empresa**, inserta en `seg.empresas_funcionalidades` una fila activa por cada opción
    que hoy tenga asignada **algún rol de esa empresa** en `seg.memberships_menues`, en el orden del
    catálogo (`seg.menues.orden`). No toca `seg.memberships_menues` ni ningún permiso.
  - Es idempotente (no duplica si ya hay fila).
  - **Vuelta atrás:** borra solo las filas que insertó la migración (marca por `orden`/origen o por
    respaldo previo).
- **Caso de uso:** soporta ADM-UC-070/071 en las empresas existentes.
- **Cómo se verifica:** corrido en DEV; la pantalla de una empresa de prueba muestra lo que ya usaba;
  vuelta atrás deja la tabla como estaba.

### Tarea 6 — Pruebas DocTest (derivados) + regresión

- **Repositorio:** `traz-tools` (solo `doctest/`).
- **Qué hace:** escribir el `derivados.test_e2e` de ADM-UC-070 a 072 y sus specs
  (`doctest/tests/e2e/specs/adm/ADM-UC-07N.*.spec.ts`), regenerar y correr la regresión.
- **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (pruebas nuevas + regresión intacta).

### Tarea 7 — Cierre: revisar, mover el puntero y abrir los PR

- **Repositorios:** `traz-tools` (puntero + artefactos) y `traz-comp-adm` (su PR).
- **Qué hace:**
  - Búsqueda de **secretos** en el diff.
  - `phpcs` PHP 5.6 final; `./mvnw clean install` en verde; `npm run validate:catalog` en verde.
  - Última corrida `npm run doctest -- --entorno local`.
  - **Mover el puntero** cuando el PR del módulo esté unido.
  - Abrir los PR (módulo primero, después `traz-tools`), con enlace cruzado.
- **Cómo se verifica:** los dos PR abiertos con descripción completa y el resultado real de DocTest pegado.

---

## Notas transversales (se respetan en todas las tareas)

- 🐘 **PHP 5.6** en todo el módulo: `phpcs` con PHPCompatibility. Nada de `??`, tipos de retorno, tipos
  escalares, `<=>`, clases anónimas.
- 🧪 **DocTest:** antes de cada commit, `npm run doctest -- --entorno local`. Verde = sin `falla`,
  `otro-punto` ni `dejo-de-fallar`.
- 🚫 **No se toca** en este requerimiento: `COREDataService`, DNATO, `menu_helper.php`,
  `getMenuByUserPermission`, `seg.memberships_menues` (solo se lee), ni recursos existentes de
  `ADMDataService`.
- 🗄️ **Base aditiva:** este requerimiento **no cambia el esquema**; solo agrega **filas** en
  `seg.empresas_funcionalidades` (Tarea 5) y las que escriben las pantallas.
- 📦 **Commits por repo:** parado en `application/modules/traz-comp-adm/` para el módulo (revisar
  `git status`: no `HEAD detached`, no secretos), y en `traz-tools/` para el resto. Formato
  `tipo(scope): descripción [REQ-006]`. No se commitea si Pablo no lo pide.
- 🧾 **Log:** `log_message('DEBUG', '#TRAZA | ADM | <Clase> | <metodo>() ...')`. Se registran los rechazos,
  cada activación/desactivación (empresa, funcionalidad, quién) y las respuestas 403/404 del servicio.
