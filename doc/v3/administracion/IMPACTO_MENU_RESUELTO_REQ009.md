# REQ-009 · Tarea 1 — Análisis de impacto del menú lateral de Tools (núcleo)

Estado: **aprobado por Pablo (desarrollador) el 2026-12-03**, incluido el tratamiento
del comodín `TODOS`. Con esa aprobación se implementó la Tarea 13 en `Dash.php`,
`Dashs.php` y `menu_helper.php`, con la variable `menu_resuelto_en_tools` en `no` por
defecto.

## 1. Qué cambia (cuando se apruebe y se encienda la variable)

| Archivo | Hoy (verificado en `develop`) | Cambio propuesto |
|---|---|---|
| `application/controllers/Dash.php` (`index()`, líneas 25-27) | `$aux = $this->Dashs->obtenerMenu(); $data['menu'] = menu($aux);` | Lee `menu_resuelto_en_tools`; si vale `si`, pide `Dashs::obtenerMenuResuelto()` y dibuja con `menu_resuelto($json)`. Si no, todo como hoy. |
| `application/models/Dashs.php` (`obtenerMenu()`, líneas 22-29) | `REST_CORE/menuitems/porEmail/.../porGrupo/...` | Se **agrega** `obtenerMenuResuelto()`; `obtenerMenu()` queda igual. |
| `application/helpers/menu_helper.php` (`menu()`, líneas 8-145) | Regla "si ningún hijo está habilitado se muestran todos" (líneas 121-126) | Se **agrega** `menu_resuelto($json)`; `menu()` queda igual. |
| `application/views/layout/Admin.php:173` | `echo $menu` | Sin cambios. |
| `COREDataService.dbs` | Fuente del menú de hoy | Sin cambios: sigue para la variable apagada, el respaldo y los submódulos. |
| `ADMDataService.dbs` | — | Recurso nuevo `GET /menu-resuelto/{email}/empresa/{empr_id}` (ya construido en REQ-009). |
| `core.tablas` | — | Fila nueva `menu_resuelto_en_tools = 'no'` (ya construida; sin empresa). |

## 2. Quién lo consume

- **Todas las pantallas de Tools y todas las personas**: el menú lateral se arma una
  sola vez en `Dash::index` y las pantallas se cargan dentro de `#content` con
  `linkTo(...)`. Si `Dash::index` falla, falla para todos.
- **Submódulos con menú propio** (verificado con grep en `application/modules/`):
  - `ddpe-tools-pro/controllers/Dash.php:24-25` y `models/Dashs.php:22-26` arman su
    propio menú con `menu()` y `COREDataService`: **no cambian**.
  - `traz-comp-pan` tiene una copia vieja de `menu_helper.php`; su `Dash` tiene la
    llamada comentada (`controllers/Dash.php:24-25`), igual que `traz-comp-codigos`.
  - `traz-comp-formularios` y `traz-prod-trazasoft` dejan el menú vacío;
    `traz-comp-tareasestandar` lo lee de un `menu.json`; `traz-comp-almacenes` carga
    el helper sin usarlo. **Ninguno cambia** y **ninguno debe llamar** a
    `menu_resuelto()`.
- **DNATO** (aplicación aparte) tiene su propia barra: no cambia.
- **AssetPlanner y el agente** no usan este menú.
- **DocTest**: ningún spec lee hoy el menú lateral; navegan con `linkTo`. La suite
  `regresion` tiene que seguir en verde con la variable encendida.

## 3. Qué se rompe si falla, y cómo se protege

| Escenario | Efecto | Protección |
|---|---|---|
| El servicio no responde, tarda o falla | Sin menú lateral: nadie navega | Tiempo máximo corto (3 s, supuesto) y **respaldo al menú de hoy** |
| R3 calcula mal (hijas, comodín `TODOS`, empresa sin M-4) | Personas que pierden opciones | **M-8** antes de encender, con las diferencias explicadas; la variable se apaga sin desplegar |
| Se enciende en un ambiente sin M-4 | Menú vacío | M-4 primero; menú vacío se trata como error y se usa el respaldo |
| Una etiqueta con código | Código en todas las pantallas | `html_escape` de etiquetas e íconos |
| El tablero carga más lento | Peor experiencia | Medición antes/después en la copia de DEMO |
| Hay que volver atrás | — | `menu_resuelto_en_tools = 'no'` desde Consola, sin desplegar |

## 4. Estado real de la base y de la regla R3 (DEV, 2026-12-03)

- `seg.menues_users_vw` **sí** tiene el comodín `TODOS` y filas globales con
  `"group"` vacío y `role = 'Admin'`/`'Administrador'` (verificado con
  `pg_get_viewdef` en DEV). R2 lee `seg.memberships_menues`, no la vista, pero en la
  corrida de DEV las 43 diferencias de M-8 quedaron explicadas por otras causas (15
  apagadas a mano y 28 de otro plan), sin diferencias atribuibles al comodín. **Es una
  decisión funcional pendiente:** si R2 pasa a leer la vista, cambia el alcance de
  accesos de todas las empresas. No se tomó.
- M-4 estaba incompleto en REQ-006 (no activaba las hijas de las raíces). El
  complemento `REQ-009-M4-hijas.sql` cargó **3.015** filas y dejó M-8 en **43**
  diferencias, todas explicadas (15 apagadas a mano en la empresa, 28 de otro plan
  que el menú nuevo muestra sombreadas).

## 5. Pruebas que se actualizan en este mismo requerimiento

- Spec nueva del menú lateral (`ADM-UC-135`), deshabilitada hasta que se apruebe esta
  tarea y se implemente.
- `regresion` en verde con la variable encendida, en la copia de DEMO.
- Medición del tiempo de `Dash::index` antes/después.

## 6. Aprobación y cierre (2026-12-03)

Pablo aprobó el análisis y el tratamiento del comodín `TODOS`. La Tarea 13 quedó
implementada así:

- `Dash::index` lee `menu_resuelto_en_tools`; si no vale `si`, todo sigue como hoy.
- `Dashs::obtenerMenuResuelto()` pide el recurso con **3 segundos** de tiempo máximo
  y no usa `REST::callAPI` porque esa librería aborta la página ante un fallo de
  conexión; acá hace falta caer al menú de hoy.
- `menu_resuelto()` dibuja la misma estructura (`ul.sidebar-menu`, `li.treeview`,
  `treeview-menu`, `linkTo`) sin la regla "si ningún hijo está habilitado se muestran
  todos". Las opciones de otro plan van sombreadas, en cursiva, con el ícono y el
  nombre del plan, y no navegan.
- `menu()` quedó igual: solo se le agregaron `data-testid="adm-tools-menu"` y
  `data-origen="respaldo"` para la prueba. `menu_resuelto()` marca
  `data-origen="resuelto"`.
- El estilo va en un `<style>` propio; `layout/Admin.php` no cambió.

**Comodín:** en esta entrega R3 sigue leyendo `seg.memberships_menues`; no se cambió
a la vista. La comparación M-8 en DEV no encontró diferencias atribuibles al comodín.
Si se decide que R3 lea `seg.menues_users_vw`, es un cambio de función de base aparte,
con su propia corrida y vuelta atrás.

## 7. Conclusión

El cambio es **aditivo y apagado por defecto**; la vuelta atrás es la variable en
`no`. Falta la prueba funcional en un ambiente con Apache y el servicio de datos
desplegado (ver `doc/v3/REQ-009-PRUEBAS.md`).
