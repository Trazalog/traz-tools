# plan aprobado. 

dependencias: ya estan los reqREQ-005	Borrador	Hecho — PRs #4 y #691, DocTest en verde

REQ-006	Borrador	Hecho — PRs #5 y #692, DocTest en verde

REQ-007	Borrador	Hecho — PRs #6 y #693, 10/10 DocTest

REQ-008	En construcción	Hecho — PRs #7 a #10 y #694 a #697, alta verificada

## Dudas abiertas: coincido con tus devoluciones

# REQ-009 · Módulo Administración — Plan de trabajo

Plan de Pablo para los **menús por rol o por persona**: la pantalla **Menús** del Portal (constructor y
asignaciones), el **aviso en Funcionalidades** al apagar algo que está en menús, el servicio **"Menú
resuelto"** (regla R3), la carga inicial **M-4** de las funcionalidades activas de las empresas que ya
existen, y **el menú lateral de Tools dibujado con ese servicio** (punto T-2), encendido por una variable
de sistema por ambiente. Revisa Rodolfo. Forma de trabajo:
`doc/metodologia/GUIA\_REQUERIMIENTOS\_CLAUDE\_DEEPSEEK.md` §2.4–§2.12 y
`doc/metodologia/REGLAS-PARA-AGENTES.md`.

> ⚠️ \*\*REQ-009 está en `Borrador` en `requerimientos/README.md`, y los casos ADM-UC-130 a 135 están en
> `borrador` con dudas sin contestar.\*\* Este plan es un \*\*borrador anticipado\*\*, escrito por pedido
> explícito, no un plan listo para arrancar. Para programar la primera tarea faltan, en este orden:
> (1) que Rodolfo conteste las dudas de los casos y los valide, (2) que apruebe el \*\*análisis de impacto
> en Tools\*\* (núcleo), y (3) que estén hechas las partes de \*\*REQ-005, REQ-006 y REQ-007\*\* de las que este
> requerimiento se apoya. No se programa hasta el comentario \*\*`✅ Plan aprobado`\*\*.

## Los repositorios (y dónde va cada cosa)

|Repo|Qué lleva este requerimiento|
|-|-|
|**`traz-comp-adm`** (submódulo)|La pantalla **Menús** (Constructor + Asignaciones + "Ver como…"), el **aviso en Funcionalidades**, el **modelo `MenuResuelto`** y el **servicio** `GET /servicios/menu-resuelto`.|
|**`traz-tools`**|Los **recursos nuevos** en `ADMDataService.dbs` (menús, asignaciones, menú resuelto, aviso), el **script de base** (tablas `seg.menus\_\*` si REQ-004 no las creó + la variable `menu\_resuelto\_en\_tools`), el **script M-4**, la **comparación M-8**, el **núcleo de Tools** (`Dash.php`, `Dashs.php`, `menu\_helper.php`), `doctest/` y el **puntero**.|

## Ramas y pull requests

* Una rama con el mismo nombre en los dos repos: **`feature/req-009-administracion-menus`**, desde `develop`.
* **traz-tools**: el plan abre un **PR en borrador** a `develop`; no se programa hasta el **`✅ Plan aprobado`**.
* **traz-comp-adm**: PR a `develop` del módulo, se une primero; después se mueve el puntero en `traz-tools`.

## Dependencias con otros requerimientos (⚠️ bloqueantes)

REQ-009 se apoya en requerimientos que **hoy no están terminados**. Esto condiciona el arranque:

|Requerimiento|Estado hoy (`README.md`)|Qué necesita REQ-009 de él|
|-|-|-|
|REQ-004 · base y atributos|**Hecho**|Tablas `seg.menus\_custom`, `seg.menus\_custom\_items`, `seg.menus\_asignaciones` (⚠️ ver Tarea 2), estado de membresía, auditoría, variables de sistema y `Tablas->obtenerTabla(...)`|
|REQ-005 · catálogo y planes|Borrador|Catálogo publicado (orden de grupos del predeterminado, íconos, planes con orden) — lo usa R3 y M-4|
|REQ-006 · funcionalidades (R1, R2)|Borrador|Panel "Funcionalidades activas", reglas R1/R2, tabla `seg.empresas\_funcionalidades` — lo usa R3, M-4 y el aviso|
|REQ-007 · usuarios/roles|Borrador|"Roles y accesos" (herencia de R2), fuente de la lista de roles — lo usa la asignación|

> \*\*Supuesto del plan (a confirmar con Rodolfo):\*\* REQ-009 no puede arrancar la parte de pantallas hasta
> que REQ-005, REQ-006 y REQ-007 estén hechos (o al menos las partes de las que se apoya). El script M-4
> además se puede adelantar a REQ-006 (ver la duda de ADM-UC-134).

## Puertas de aprobación (🔴, antes de construir)

|Puerta|Qué cubre|Cuándo|
|-|-|-|
|**Plan aprobado**|Las tareas de este plan|Comentario **`✅ Plan aprobado`** de Rodolfo en el PR en borrador, antes de programar nada|
|**Casos validados**|ADM-UC-130 a 135 pasan de `borrador` a `validado` con las dudas contestadas|Rodolfo, antes de escribir cada prueba (una prueba no cuelga de un caso en `borrador`)|
|**Análisis de impacto en Tools (núcleo)**|Que el menú lateral de **todas** las pantallas pase a salir del servicio nuevo al encender la variable; qué se rompe y cómo se protege|Rodolfo lo aprueba **antes** de las Tareas 12–13 (el núcleo)|
|**Decisión de base aditiva**|Tablas `seg.menus\_\*` nuevas y la fila nueva `menu\_resuelto\_en\_tools` en `core.tablas` (sin tocar filas/columnas existentes)|Lo decide el equipo (regla de Rodolfo del 2026-11-10), antes de Tarea 2|
|**Script M-4**|Qué carga, que no escribe `seg.memberships\_menues`, el listado de `"group"` sin empresa y la vuelta atrás|Rodolfo aprueba el script; se corre en una **copia de DEMO**, nunca producción|
|**Comparación M-8**|Cero diferencias sin explicar entre el menú de hoy y el menú resuelto predeterminado|Corrida en copia de DEMO; Rodolfo autoriza encender la variable en ese ambiente|

## Decisiones que toma este plan

1. **Tres tareas de datos primero, después las pantallas**: base → DataService (menús, asignaciones,
menú resuelto, aviso) → pantallas del módulo → núcleo de Tools → pruebas (el orden "datos → reglas →
pantallas" de la guía §2.4).
2. **El recurso "menú resuelto" (R3) es una tarea propia** (Tarea 5): es la pieza central que comparten el
módulo ("Ver como…"), el servicio y Tools, y es la más delicada (jerarquía, `visible`/`otro\_plan`,
grupos vacíos, herencia de R2).
3. **M-4 y M-8 son tareas operativas, no de pantalla**: se escriben en `traz-tools` y se corren/verifican
en una copia de DEMO. M-4 corre antes de encender la variable; M-8 es la condición para encenderla.
4. **El núcleo de Tools (Tarea 13) va al final**, después de M-4 y M-8, y con la puerta del análisis de
impacto aprobada: es la parte que toca producción y la única con vuelta atrás "encender/apagar variable".
5. **Las tablas `seg.menus\_\*`**: si REQ-004 ya las creó con estos nombres, el script de base solo agrega la
variable; si no, las crea acá (con su vuelta atrás). Es un **\[SUPUESTO]** a verificar al arrancar.

## Orden y dependencias

```mermaid
flowchart TD
  T1\["T1 · Análisis de impacto (🔴 puerta)"] -.-> T13
  T2\["T2 · Script de base + vuelta atrás"] --> T3
  T2 --> T4
  T2 --> T5
  T2 --> T6
  T3\["T3 · DataService: menús (CRUD)"] --> T7
  T4\["T4 · DataService: roles/personas/asignaciones"] --> T8
  T5\["T5 · DataService: menú resuelto (R3)"] --> T9
  T5 --> T12
  T5 --> T13
  T6\["T6 · DataService: aviso menús/con"] --> T10
  T7\["T7 · Pantalla Menús — Constructor (130)"] --> T14
  T8\["T8 · Menús — Asignaciones (131)"] --> T14
  T9\["T9 · Ver como + servicio (132)"] --> T14
  T10\["T10 · Aviso en Funcionalidades (133)"] --> T14
  T11\["T11 · Script M-4 + vuelta atrás (134)"] --> T12
  T12\["T12 · Comparación M-8 (condición de encendido)"] --> T13
  T13\["T13 · Tools: menú lateral con menú resuelto (núcleo) (135)"] --> T14
  T14\["T14 · Pruebas DocTest + regresión"] --> T15
  T15\["T15 · Cierre: puntero, PRs, build"]
```

\---

## Tareas

### Tarea 1 — Análisis de impacto en Tools (🔴 núcleo)

* **Repositorio:** `traz-tools`, en `doc/v3/administracion/IMPACTO\_MENU\_RESUELTO\_REQ009.md`.
* **Qué hace:** confirmar contra el código real de cada ambiente el análisis que ya trae el requerimiento
(sección "Análisis de impacto en Tools"): `Dash::index`, `Dashs::obtenerMenu`, `menu()` y la regla "si
ningún hijo está habilitado se muestran todos" (`menu\_helper.php:122-125`); qué submódulos arman su
propio menú (`ddpe-tools-pro`, copias viejas del helper) y cuáles no cambian; qué pasa con DocTest y la
suite `regresion`; el respaldo y el tiempo máximo de espera.
* **Cómo se verifica:** Rodolfo aprueba el análisis (comentario en el PR). **Sin esta aprobación no se
toca Tarea 13.**

### Tarea 2 — Script de base (aditivo) + vuelta atrás

* **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-009-menus.sql` + vuelta atrás.
* **Qué hace:** verificar si REQ-004 ya creó `seg.menus\_custom`, `seg.menus\_custom\_items` y
`seg.menus\_asignaciones` (con las columnas propuestas en el requerimiento, **\[SUPUESTO]**); si no, las
crea acá. Agrega la fila nueva `menu\_resuelto\_en\_tools = 'no'` en `core.tablas` (sin empresa, con su
historial). **No toca ninguna fila ni columna existente.**
* **Cómo se verifica:** corrido en DEV (transacción) y vuelta atrás probada, dejando la constancia en
`doc/v3/administracion/sql/REQ-009-corrida-DEV-<fecha>.md`.

### Tarea 3 — DataService: recursos de menús (CRUD)

* **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
* **Qué hace:** `GET /empresa/{empr\_id}/menus`, `GET /menu/{menu\_id}` (verifica la empresa),
`POST /menu`, `PUT /menu` (nombre, descripción, árbol), `POST /menu/copia`, `PUT /menu/baja`; auditoría
`menu.crear/editar/duplicar/baja` en la misma operación; validaciones (nombre único por empresa, al
menos una opción, solo funcionalidades activas del plan de tipo pantalla/acción, nunca herramientas IA;
un `menu\_id` de otra empresa responde "no existe"). Cubre **ADM-UC-130**.
* **Cómo se verifica:** `./mvnw clean install` en verde; rechazos de pedidos directos probados por curl.

### Tarea 4 — DataService: roles, personas y asignaciones

* **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
* **Qué hace:** `GET /empresa/{empr\_id}/roles`, `GET /empresa/{empr\_id}/personas`,
`GET /empresa/{empr\_id}/menus/asignaciones` (las dos direcciones), `PUT /menu/asignacion`,
`PUT /menu/asignacion/quitar`; auditoría `menu.asignar` / `menu.quitar\_asignacion`; reemplazo de una
asignación existente; verificación de que rol/persona sean de la empresa de la sesión. Cubre **ADM-UC-131**.
* **Cómo se verifica:** `./mvnw clean install` en verde; asignación a un correo de otra empresa rechazada.

### Tarea 5 — DataService: recurso "menú resuelto" (R3)

* **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
* **Qué hace:** `GET /menu-resuelto/{email}/empresa/{empr\_id}` y
`GET /menu-resuelto/rol/{rol}/empresa/{empr\_id}`. Regla R3: resolución persona → rol → predeterminado;
por opción `visible` (cumple R2) o `otro\_plan` (en su lugar, con el plan de menor orden y la dirección
de presentación **\[SUPUESTO]** hasta REQ-012); lo sin activar/sin acceso/sin publicar/de IA no va; los
grupos vacíos no van; el predeterminado respeta la jerarquía y el orden del catálogo; la herencia
padre → hijas de R2 es permanente. Cubre **ADM-UC-132** (y alimenta ADM-UC-135).
* **Cómo se verifica:** `./mvnw clean install` en verde; respuesta comparada con los casos de "Ver como…".

### Tarea 6 — DataService: aviso "menús que usan una funcionalidad"

* **Repositorio:** `traz-tools`, en `ADMDataService.dbs` (solo se agrega).
* **Qué hace:** `GET /empresa/{empr\_id}/menus/con/{modulo}/{opcion}`: lista los menús custom que contienen
una funcionalidad, para el aviso de Funcionalidades. Cubre **ADM-UC-133**.
* **Cómo se verifica:** `./mvnw clean install` en verde.

### Tarea 7 — Pantalla Menús — Constructor (130)

* **Repositorio:** `traz-comp-adm`. Vistas del Portal (`portal/menus`, pestaña Constructor), modelo `Menus`.
* **Qué hace:** lista "Mis menús" (Predeterminado automático no editable + menús custom), botones "⧉
Duplicar" y "＋ Nuevo menú", campo nombre/descripción, árbol de dos niveles con arrastre desde el panel
"Funcionalidades activas", editar etiqueta de opción, "＋ Nuevo grupo", borrar menú (baja lógica con
aviso), opción oculta con su marca, y **todos los `data-testid`** de la tabla del requerimiento.
Comparar campo por campo contra la maqueta `doc/v3/dnato/mockups/empresa-menus.html`. Cubre **ADM-UC-130**.
* **Cómo se verifica:** `phpcs` PHP 5.6; ADM-UC-130 en verde; comparación maqueta vs pantalla.

### Tarea 8 — Menús — Asignaciones (131)

* **Repositorio:** `traz-comp-adm`. Sobre la pantalla de Menús (pestañas "Por rol / persona" y "Por menú").
* **Qué hace:** tabla por rol/persona con selector de menú, columna "Resuelto", "Quitar", "＋ Asignar a una
persona" y leyenda; tabla "Por menú" (roles, personas directas, total); chips "Lo ven" en el Constructor
y "＋ Asignar" con reemplazo con aviso; `data-testid`. Cubre **ADM-UC-131**.
* **Cómo se verifica:** `phpcs`; ADM-UC-131 en verde.

### Tarea 9 — "Ver como…" + servicio del módulo (132)

* **Repositorio:** `traz-comp-adm`. Modelo `MenuResuelto`, servicio `GET /servicios/menu-resuelto`
(persona de la sesión), selector "Ver como…" en el Constructor.
* **Qué hace:** el administrador elige rol o persona de su empresa y ve el menú resuelto dibujado como la
barra lateral de Tools (origen "por persona/por rol/predeterminado"; lo de otro plan sombreado y en
cursiva con el ícono del plan); el servidor verifica que sea de la empresa de la sesión. El modelo llama
al mismo recurso del DataService (CP-65). Cubre **ADM-UC-132**.
* **Cómo se verifica:** `phpcs`; ADM-UC-132 en verde; comparación contra `vista-esfumada.html`.

### Tarea 10 — Aviso en Funcionalidades (133)

* **Repositorio:** `traz-comp-adm`. Sobre la pantalla Funcionalidades (REQ-006).
* **Qué hace:** al apagar una funcionalidad que está en uno o más menús custom, aviso con cantidad y
nombres antes de guardar; "Cancelar" deja el interruptor encendido; la opción se oculta en esos menús
sin borrarse y reaparece al encender. Cubre **ADM-UC-133**.
* **Cómo se verifica:** `phpcs`; ADM-UC-133 en verde.

### Tarea 11 — Script M-4 + vuelta atrás (134)

* **Repositorio:** `traz-tools`. `doc/v3/administracion/sql/REQ-009-M4-\*.sql` + vuelta atrás.
* **Qué hace:** carga, una vez por ambiente, las filas `activa` en `seg.empresas\_funcionalidades` según lo
que hoy tienen asignado los roles en `seg.memberships\_menues` (con las hijas de las opciones raíz), en el
orden del catálogo; lista los `"group"` sin empresa; no escribe `seg.memberships\_menues`; se puede correr
dos veces sin duplicar; vuelta atrás que borra solo lo cargado. Se corre en **copia de DEMO**. Cubre
**ADM-UC-134**.
* **Cómo se verifica:** script aprobado por Rodolfo, corrido con vuelta atrás probada; DocTest `regresion`
en verde antes y después (el menú de Tools no cambia con la variable apagada).

### Tarea 12 — Comparación M-8 (condición de encendido)

* **Repositorio:** `traz-tools`. Script de consulta de solo lectura.
* **Qué hace:** para cada usuario con membresía activa, compara las opciones que hoy ve (lo que devuelve
`getMenuByUserPermission` + las hijas por la regla "todos los hijos") contra las `visible` del menú
resuelto **predeterminado**, y lista "falta en el nuevo" / "sobra en el nuevo". Se corre en copia de
DEMO; con cero diferencias sin explicar, Rodolfo autoriza encender la variable. Cubre **ADM-UC-135**
(parte de comparación; la final es REQ-016).
* **Cómo se verifica:** corrida con su listado de diferencias (o "cero") en la descripción del PR.

### Tarea 13 — Tools: menú lateral con el menú resuelto (núcleo) (135)

* **Repositorio:** `traz-tools`. `application/controllers/Dash.php`, `application/models/Dashs.php`,
`application/helpers/menu\_helper.php` (solo se **agrega**; `menu()` y `obtenerMenu()` no cambian).
* **Qué hace:** `Dash::index` lee la variable `menu\_resuelto\_en\_tools` (con `Tablas->obtenerTabla(...)`,
**\[SUPUESTO]**); si no es `si`, todo como hoy. Si es `si`, `Dashs::obtenerMenuResuelto()` llama por
`wso2()` al recurso del DataService con correo y empresa de la sesión y tiempo máximo corto
**\[SUPUESTO: 3 s]**, y `menu\_resuelto($json)` dibuja la misma estructura HTML (`ul.sidebar-menu`,
`li.treeview`, `treeview-menu`, `linkTo(...)`) sin la regla "todos los hijos"; lo de otro plan sombreado,
en cursiva, con el ícono del plan y título "Incluido en el plan <plan>" **\[SUPUESTO]**, sin navegar; las
etiquetas e íconos se escapan (`html\_escape`); estilos en un `<style>` propio (sin tocar `layout/Admin.php`
**\[decisión técnica menor]**). **Respaldo:** si el servicio no responde, falla, no se puede leer o no trae
opciones, se dibuja el menú de hoy y se registra el motivo y el tiempo en el log. Cubre **ADM-UC-135**.
* **Cómo se verifica:** ADM-UC-135 en verde (variable apagada, encendida, respaldo con servicio caído);
suite `regresion` en verde con la variable encendida; medición del tiempo de `Dash::index` antes/después.

### Tarea 14 — Pruebas DocTest (derivados) + regresión

* **Repositorio:** `traz-tools` (`doctest/`). Escribir el `derivados.test\_e2e` de ADM-UC-130 a 135 y sus
specs (`doctest/tests/e2e/specs/adm/`), los page objects que falten y los `data-testid` que aún no estén
en las vistas.
* **Cómo se verifica:** `npm run doctest -- --entorno local` en verde (nuevas + regresión); `typecheck` y
`validate:catalog` en verde.

### Tarea 15 — Cierre: revisar, mover el puntero y abrir los PR

* **Qué hace:** secretos, `phpcs` PHP 5.6, `./mvnw clean install`, `validate:catalog`, última corrida
DocTest, mover el puntero del submódulo y abrir los PR (módulo primero, después `traz-tools`) con enlace
cruzado; completar la descripción con los resultados reales.

\---

## Riesgos

|Riesgo|Gravedad|Cómo se cubre|
|-|-|-|
|🔴 **Núcleo de Tools**: el menú lateral de **todas** las pantallas pasa a salir del servicio nuevo al encender la variable|Alta|Análisis de impacto aprobado (Tarea 1); variable `no` por defecto; respaldo al menú de hoy (regla 16); comparación M-8 antes de encender|
|R3 calcula mal (hijas por el padre, comodín `TODOS` de `seg.menues\_users\_vw`, empresas sin M-4) → personas pierden opciones|Alta|M-8 con cero diferencias sin explicar antes de encender; la variable se apaga sin desplegar|
|Encender la variable en un ambiente sin M-4 → menú vacío|Media|Regla 18 (M-4 primero) + respaldo por menú vacío (regla 16)|
|**Dependencias no resueltas**: REQ-005/006/007 están en Borrador y REQ-009 se apoya en ellos|Alta|No arrancar hasta que estén hechos (o las partes que se usan); confirmar con Rodolfo|
|Una etiqueta con código corre en todas las pantallas|Media|Se escapan etiquetas e íconos (regla 17)|
|El tablero carga más lento|Media|Se mide el tiempo de `Dash::index` antes/después en la copia de DEMO|
|Submódulo `ddpe-tools-pro` (y copias viejas del helper) arman su propio menú|Baja|Quedan como hoy en este requerimiento; no se llaman a `menu\_resuelto()`|
|Vuelta atrás|Media|Variable en `no` desde Consola (sin despliegue); funciones nuevas al lado de las viejas|

## Dudas abiertas

Las dudas completas están en el campo `dudas` de cada caso (`doctest/catalogo/adm/ADM-UC-130..135.yaml`);
las contesta Rodolfo antes de validar los casos. Las que más afectan a este plan:

* **M-4 se puede adelantar a REQ-006** (duda de ADM-UC-134): si Rodolfo acepta, el script M-4 y su caso se
mueven a REQ-006, y esta Tarea 11 queda fuera de REQ-009.
* **Contradicción con REQ-006 a corregir** (duda de ADM-UC-134 / ADM-UC-072): la herencia de R2 (padre
asignado y ninguna hermana → todas las hijas) es **permanente**, no "hasta M-4". Hay que corregir la
redacción de esa duda en REQ-006.
* **Comodín `TODOS` en `seg.menues\_users\_vw`** (duda de ADM-UC-135): la vista de hoy no está en el repo; si
agrega permisos por correo o `TODOS`, R2 tendría que leer la vista en vez de `seg.memberships\_menues`.
Rodolfo corre `pg\_get\_viewdef(...)` en DEMO antes de construir R3.
* **Tiempo de espera del respaldo** (duda de ADM-UC-135): **\[SUPUESTO]** 3 segundos, como variable de
configuración; se ajusta con la medición del tiempo de carga.
* **Menú sin ninguna opción** (duda de ADM-UC-135): **\[SUPUESTO]** se toma como error y se dibuja el menú
de hoy.
* **Fuente de la lista de roles** (duda de ADM-UC-131): ¿Bonita, `seg.memberships\_users` o
`seg.memberships\_menues`? Propuesta: la misma fuente que "Roles y accesos" de REQ-007.
* **Borrar un menú asignado** (duda de ADM-UC-130): aviso "Lo ven N personas…", se quitan sus asignaciones
y la baja es lógica.
* **Orden del predeterminado** (duda de ADM-UC-132): grupos = opciones raíz en el orden del catálogo;
dentro, las activas en el orden de Funcionalidades y las de otro plan a continuación.
* **¿REQ-004 ya creó las tablas `seg.menus\_\*`?** \[SUPUESTO] con los nombres propuestos: a verificar al
arrancar para decidir si las crea la Tarea 2 o ya existen.

## Notas transversales

* 🐘 **PHP 5.6** en todo el módulo; `phpcs` con PHPCompatibility.
* 🚫 **No se modifica** `COREDataService` (la fuente del menú de hoy sigue para la variable apagada, el
respaldo y los submódulos) ni `menu()` de `menu\_helper.php` (queda como respaldo).
* 🔴 **Núcleo** (`Dash.php`, `Dashs.php`, `menu\_helper.php`): solo con la puerta de Tarea 1 aprobada.
* 🗄️ **Base aditiva**: tablas nuevas en `seg` + una fila nueva en `core.tablas`; nada existente cambia.
* 📦 **Commits por repo**; `tipo(scope): descripción \[REQ-009]`. No se commitea si Pablo no lo pide.
* 🧾 **Log**: `#TRAZA | ADM | <Clase> | <metodo>() ...` en el módulo; `#TRAZA | CORE | Dash | index()` en
Tools (menú resuelto o respaldo + motivo + tiempo). Nunca contraseñas ni enlaces de invitación.
* 📋 **Maquetas**: `doc/v3/dnato/mockups/empresa-menus.html` (pantalla Menús) y `vista-esfumada.html`
(barra lateral de Tools); comparar campo por campo al terminar cada pantalla (regla de Pablo).

