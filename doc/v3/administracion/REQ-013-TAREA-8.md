# REQ-013 · Tarea 8 — Portal: Actividad de la empresa

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la
> Tarea 8 del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente al programar la
> pantalla, para que Pablo y Rodolfo las revisen. No reemplaza al plan ni al requerimiento.

## Qué se agregó

Todo en el submódulo **`traz-comp-adm`** (no se tocó `traz-tools` en esta tarea; el recurso
`GET /empresa/{empr_id}/actividad` ya estaba en la Tarea 3).

| Archivo | Qué |
|---|---|
| `controllers/Portal.php` | Métodos nuevos `actividad()` y `actividad_export()`; ayudantes de filtros, zona horaria, mes del pie y mapa plan/funcionalidad. |
| `models/Actividad.php` | Modelo nuevo: lee el recurso de Actividad y arma los textos en lenguaje de usuario de cada acción. Se puede reutilizar en los "Últimos movimientos" del tablero (Tarea 10). |
| `views/portal_actividad.php` | La pantalla nueva con todos los `data-testid`, filtros, tabla, pie, paginado y CSV. |
| `views/portal.php`, `portal_usuarios.php`, `portal_roles.php`, `portal_menus.php`, `portal_funcionalidades.php`, `portal_plan.php` | Ítem **"📜 Actividad"** bajo el grupo **"Datos"** del menú lateral (`adm-portal-menu-actividad`). |

## La pantalla

- **Solo la empresa de la sesión.** El controlador toma `empr_id` de la sesión; un `empr_id` que
  llegue por la dirección se ignora. El recurso de la Tarea 3 además suma las restricciones del
  plan que la empresa tiene hoy.
- **Columnas**: Fecha (`dd/mm HH:MM`), Quién y Qué hizo, como la maqueta.
- **Quién**: el nombre de la persona que resolvió el servicio (`quien_nombre`). Si es
  superusuario, o si la acción la hizo el sistema (`proceso`, `sistema`, etc., sin correo),
  muestra **"Trazalog"** sin exponer el correo.
- **Filtros en el servidor**: "Todas las acciones", "Usuarios", "Menús", "Plan" y
  "Funcionalidades"; más Desde/Hasta de la maqueta.
- **Pie**: "Solo lectura · N registros en <mes>" y paginado de 50.
- **CSV**: "Fecha,Quién,Qué hizo" con los mismos filtros y los mismos textos.
- **Solo lectura**: no hay botones ni recursos para cambiar o borrar auditoría.
- **Solo administrador**: lo sigue controlando el controlador base (`$permiso = 'administrador'`);
  a un usuario común le responde 403 con la pantalla de siempre.

## Decisiones menores tomadas (para revisar)

1. **Textos centralizados en `models/Actividad.php`**, no en la vista. Así el tablero de Tools
   (Tarea 10) puede mostrar los mismos "Últimos movimientos" sin duplicar frases. Una acción sin
   frase conocida se muestra con su **código**, nunca vacía (regla de ADM-UC-214).
2. **El plan de "Me interesa" se resuelve con la matriz de planes.** El detalle de
   `funcionalidad.interes` no guarda el plan; se busca la funcionalidad en la matriz y se muestra
   el plan de **menor orden** que la incluye. Si no está en ningún plan, se omite el paréntesis.
   *Supuesto mío, de sentido común.*
3. **`plan.editar` se muestra como "Editó el plan X", sin afirmar que fue restrictivo.** La
   auditoría de REQ-005 no guarda los topes anteriores y nuevos: es el hallazgo F2 del análisis de
   impacto, que sigue esperando la decisión funcional de Rodolfo. Mejor no inventar un "ahora
   permite menos" que no se puede probar.
4. **Nombres de las personas:** se leen una sola vez con `GET /empresa/{empr_id}/personas` y se
   usan para "Invitó a Darío Gómez", "Baneó a Elena Soto", etc. Si el correo no está en esa lista,
   se muestra el correo. Evita una llamada por fila.
5. **Nombres de funcionalidades y planes:** salen de `Planes::funcionalidades()` y
   `Planes::listar()`. Si el catálogo no tiene el texto, se muestra la opción humanizada
   (`ordenes_de_trabajo` → "ordenes de trabajo"), nunca el identificador crudo si se puede evitar.
6. **Filtros:** se implementaron como un `<select>` (como la maqueta) con un `data-testid` por
   opción (`adm-actividad-filtro-todas`, `-usuarios`, `-menus`, `-plan`, `-funcionalidades`) y el
   `data-testid` del selector (`adm-actividad-filtro-acciones`). Las fechas Desde/Hasta de la
   maqueta llevan `adm-actividad-filtro-desde` y `adm-actividad-filtro-hasta`; no estaban en la
   tabla de `data-testid` del requerimiento, pero la maqueta las muestra.
7. **Mes del pie:** si hay fechas, se usa el mes de "Desde" (o el de "Hasta" si solo vino ese);
   sin fechas, el mes actual del servidor. La maqueta muestra "en octubre" con el rango de octubre.
8. **Zona horaria:** las fechas de la base (UTC) se pasan a `zona_horaria_cuotas` y se muestran
   `dd/mm HH:MM` (sin segundos, como la maqueta). Si la variable no está, se usa
   `America/Argentina/San_Juan`.
9. **Paginado de 50** y `limite = 0` para el CSV (todo el filtro en una sola llamada), igual que la
   Tarea 7.
10. **Menú "Datos":** se agregó en las seis vistas del Portal. No se agregó "Cargas masivas" porque
    es REQ-014 y todavía no existe; el lugar queda libre para cuando llegue.
11. **Exportación:** se registra quién exportó, los filtros y la cantidad de filas
    (`#TRAZA | ADM | Portal | actividad_export()`). Las fallas del servicio se registran como
    `ERROR` y la pantalla muestra el mensaje de falla, no "no hay actividad".

## Pruebas DocTest

En `doctest/tests/e2e/specs/adm/ADM-UC-210-211-214.auditoria-actividad.spec.ts` se agregó el bloque
**Portal → Actividad** con 8 pruebas:

- `@smoke` el administrador ve la pantalla, la empresa de su sesión, el menú, la tabla y el pie;
- la empresa que llega por la dirección se ignora;
- el filtro "Usuarios" se aplica en el servidor y las filas son `miembro.*` o `rol.*`;
- las acciones de ejemplo se leen en lenguaje de usuario (quitar funcionalidad, "Me interesa",
  menú asignado, invitación y baneo), salteando las que el fixture no tenga;
- lo hecho por un superusuario figura como "Trazalog";
- un rango sin actividad muestra el mensaje vacío;
- el CSV baja "Fecha,Quién,Qué hizo";
- un usuario que no es administrador recibe "sin permiso".

Page object nuevo: `doctest/tests/e2e/pages/adm/ActividadPortalPage.ts`.

## Cómo se verificó

- `php -l` de los archivos PHP tocados: **sin errores**.
- Render de `portal_actividad.php` con datos de ejemplo (arnés PHP fuera del repo): **sin
  errores**, con los `data-testid` y los textos esperados en el HTML.
- Prueba de los textos contra los ejemplos del catálogo (mismos datos de la maqueta):
  **6/6 en verde**, incluidos "Quitó Órdenes de trabajo del plan Free", "Marcó "Me interesa" en
  Procesos (plan Business)", "Asignó el menú Operación al rol Mantenedor", "Invitó a Darío Gómez
  como Mantenedor", "Baneó a Elena Soto · "licencia"" y "Trazalog".
- `npm run typecheck`: **sin errores**.
- `npm run validate:catalog`: **213 casos, 0 problemas** (151 validados, 60 borradores, 2 obsoletos).
- **`npm run doctest -- --entorno local`: ROJO en el ingreso, antes de ejecutar las pruebas.**
  Apache está arriba, pero el MI local (`localhost:8290`) y Bonita no: el ingreso falla con
  "Error de inicio de sesión en BPM". Es el riesgo ya anotado en el plan. Las pruebas de pantalla
  quedan escritas y listas para correr cuando la pila esté arriba.

## Pendiente / límites

- **No se pudieron correr las pruebas E2E de la pantalla** ni hacer los `curl` por HTTP: el MI
  local y BPM no están levantados.
- **`phpcs` no está instalado en esta máquina.** La revisión de PHP 5.6 fue manual y con `php -l`:
  sin `??`, sin tipos de retorno/parámetros, sin `<=>` y sin clases anónimas.
- La comparación visual fina contra `empresa-auditoria.html` (anchos, tipografías) queda para
  cuando se levante la pila; el HTML y los textos se validaron con el render.
- `plan.editar` sigue sin distinguir si el cambio fue restrictivo (F2); si Rodolfo decide que el
  texto diga "ahora permite menos", hay que guardar los valores anteriores/nuevos en la auditoría.
