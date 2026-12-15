# Análisis de impacto — REQ-012 · Menú de Tools: la opción sombreada abre la vista de presentación

> Parte "núcleo" de [`requerimientos/REQ-012-administracion-visibilidad.md`](../../../requerimientos/REQ-012-administracion-visibilidad.md),
> sección "Análisis de impacto en Tools (núcleo)". Lo aprueba Rodolfo antes de construir.
>
> **Estado:** aprobado por Pablo el 2026-12-04. Confirma contra el código real la tabla que ya trae el
> requerimiento y agrega los detalles de implementación (líneas exactas, escape y respaldo ante
> `url_presentacion` vacío). No cambia la conclusión del requerimiento.

## Qué cambia

Un solo archivo del núcleo: **`application/helpers/menu_helper.php`**, y dentro de él una sola función:
**`menu_resuelto_otro_plan()`** (líneas 269–300), que REQ-009 agregó y que hoy dibuja la opción
sombreada **sin navegar**.

| Hoy (REQ-009) | Después (REQ-012) |
|---|---|
| `<a href="#" onclick="return false;" class="menu-otro-plan-link">` | `<a href="#" onclick="linkTo('<url_presentacion>')" class="menu-otro-plan-link">` |

- Se lee el campo `url_presentacion` del objeto de la opción (ya lo devuelve el servicio, ver abajo) y se
  pasa a `linkTo(...)`, con **el mismo escape** que `menu_resuelto()` ya usa para las opciones normales
  (líneas 229–233): `str_replace` de `\`, `'`, `\r` y `\n`, y después `html_escape`.
- **Respaldo ante vacío:** si `url_presentacion` viene vacío, se mantiene el comportamiento de hoy
  (`onclick="return false;"`). Defensivo: hoy el servicio siempre lo devuelve, pero si algún día no lo
  trae, la opción queda sin navegar en vez de romper.

**Nada más del menú cambia.** `menu()` (el menú de siempre), `menu_resuelto()` (el bucle principal),
`menu_resuelto_icono()`, `menu_resuelto_estilo()` y el resto del helper quedan como están.

## De dónde sale `url_presentacion`

Ya existe desde REQ-009, en la función de base `seg.menu_resuelto(...)`:

- `doc/v3/administracion/sql/REQ-009-menus.sql` líneas 678 y 711:
  `('traz-comp-adm/presentacion/' || <modulo> || '/' || <opcion>)::varchar`.
- El recurso del DataService lo expone como columna `url_presentacion`
  (`ADMDataService.dbs`, recurso `/menu-resuelto`, línea 981) y el modelo
  `application/modules/traz-comp-adm/models/MenuResuelto.php` lo copia a cada opción (línea 109).

O sea: REQ-012 **no agrega nada en la base ni en el DataService para el menú**. Solo consume un campo
que ya llega y que hoy `menu_resuelto_otro_plan()` ignora.

## Quién lo consume

- El **menú lateral de Tools**, y **solo cuando la variable `menu_resuelto_en_tools` está encendida**
  (`'si'`), según `Dash::menuResueltoActivo()` (`application/controllers/Dash.php` líneas 89–107).
- Con la variable apagada (o ausente, o el servicio falla), `Dash::index()` usa `menu()` —el menú de
  siempre— y **no hay opciones sombreadas**: el cambio no existe.
- Los submódulos **no** usan `menu_resuelto()`; no les llega nada de esto.

## Qué se rompe si falla

- Si la vista de presentación falla (o la funcionalidad no corresponde), la persona ve un mensaje dentro
  de `#content` al tocar la opción sombreada (la vista siempre responde un fragmento legible, incluso en
  error).
- El resto del menú y las demás pantallas **no se ven afectados**: el cambio es un `onclick` en una sola
  rama del bucle, sin tocar la estructura del menú ni el render de Tools.

## Cómo se protege

1. **Variable de REQ-009 apaga todo sin desplegar:** `menu_resuelto_en_tools != 'si'` → se usa `menu()`
   y nada cambia. Es el apagado de emergencia del menú nuevo.
2. **La vista responde siempre un fragmento legible**, también en error
   ("No pudimos cargar esta página. Probá de nuevo en un rato." **[SUPUESTO]**), así un fallo de la vista
   no deja un hueco roto en la pantalla.
3. **La respuesta no trae datos reales** de la empresa (CP-90, RNF-07): solo nombre, textos, íconos y
   planes. Un error en la vista no puede filtrar datos.
4. **Escape del mismo nivel que el resto del menú** (backslash, comilla simple y saltos), para que un
   valor raro de `url_presentacion` no rompa el HTML ni permita inyección.
5. **Respaldo ante `url_presentacion` vacío**: se queda en `return false` (comportamiento de hoy).

## Pruebas

- **ADM-UC-190**: desde el menú de Tools, con la variable encendida, tocar la opción sombreada abre la
  vista de presentación dentro de Tools.
- **ADM-UC-135** de REQ-009 se actualiza: la opción sombreada, que antes no navegaba, ahora abre la vista.
- **Regresión de REQ-009**: con la variable apagada, el menú queda exactamente como hoy
  (`npm run doctest -- regresion` en verde).

## Decisión

Aprobar el cambio tal cual lo describe el requerimiento: agregar `linkTo(url_presentacion)` a
`menu_resuelto_otro_plan()`, con escape y respaldo ante vacío, sin tocar `menu()` ni ningún otro archivo
del núcleo.
