# REQ-013 · Tarea 7 — Consola: Auditoría y uso

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la
> Tarea 7 del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente al programar la
> pantalla, para que Pablo y Rodolfo las revisen. No reemplaza al plan ni al requerimiento.

## Qué se agregó

Todo en el submódulo **`traz-comp-adm`** (no se tocó `traz-tools` en esta tarea; los recursos
del DataService ya estaban en las Tareas 3 y 5).

| Archivo | Qué |
|---|---|
| `controllers/Consola.php` | Métodos nuevos `auditoria()`, `auditoria_export()` y sus ayudantes privados (filtros, fechas, zona horaria, resumen de cada fila y textos de Uso). |
| `models/ConsolaModel.php` | `auditoria_consola()` y `uso_consola()`, que llaman a `GET /consola/auditoria` y `GET /consola/uso/{anio_mes}`. Distinguen falla del servicio de "no hay filas". |
| `views/consola_auditoria.php` | La pantalla nueva, con las dos pestañas y todos los `data-testid` del requerimiento. |
| `views/consola.php`, `consola_empresas.php`, `consola_empresa_ficha.php`, `consola_registros.php`, `consola_usuarios.php` | Ítem **"📜 Auditoría y uso"** en el menú lateral (`adm-consola-menu-auditoria`). |
| `views/consola_usuarios.php` | "📜 Ver actividad" pasa de texto a enlace; abre Auditoría con la persona filtrada (`adm-persona-ver-actividad`). |
| `views/consola_empresa_ficha.php` | La pestaña "Actividad" abre Auditoría con la empresa filtrada (`adm-ficha-actividad`); el "Historial" de la ficha sigue como estaba. |

## La pantalla

- **Pestañas** "Auditoría" y "Uso" (`adm-auditoria-tab-auditoria`, `adm-auditoria-tab-uso`). Cada
  pestaña pide solo lo suyo al servicio (no se hacen las dos lecturas en cada visita).
- **Auditoría:** filtros de empresa (por `empr_id`), acción (grupo), persona y Desde/Hasta; tabla
  Fecha, Quién, Empresa, Acción, Entidad, Detalle; pie con el total y paginado de 50; "⬇ CSV" con
  la pestaña abierta y los filtros puestos.
- **Uso:** una fila por empresa vigente del mes elegido (selector de mes), con Plan, Usuarios
  activos, Accesos, IA usadas / cuota y Más usado; pie con el total; CSV del mes.
- **Llegar filtrado:** "Ver actividad" (Usuarios) agrega `persona` + `origen=persona`; la ficha de
  la empresa agrega `empresa` + `origen=empresa`. Con `origen` aparece
  "Llegaste desde <persona / empresa> · Quitar filtro".
- **Solo superusuario:** lo sigue controlando el controlador base (`$permiso = 'superusuario'`);
  para un administrador la ruta responde 403 con la pantalla de siempre.
- **Solo lectura:** no hay botones ni recursos para cambiar o borrar filas.

## Decisiones menores tomadas (para revisar)

1. **50 filas por página.** La maqueta no fija el tamaño; se usan 50 (el mismo valor por defecto del
   DataService). El CSV pide `limite = 0`, así baja todo el filtro en una sola llamada.
2. **El filtro de empresa manda `empr_id`, no el nombre.** El selector muestra nombres y el servicio
   filtra por número; así no dependemos de nombres repetidos o cambiados.
3. **El filtro de acción usa las agrupaciones del requerimiento** (`plan.*`, `catalogo.*`,
   `empresa.*`, `registro.*`, `pedido.*`, `miembro.*`, `rol.*`, `menu.*`, `funcionalidad.*`,
   `cuota.*`, `superusuario.*`, `usuario.*`, `perfil.*`) más `variable_sistema`, que es el código que
   usa REQ-004 para los cambios de variables.
4. **Fechas al revés:** se muestra el mensaje pedido y **no se aplica el rango de fechas** (el resto
   de los filtros sí). En una pantalla sin estado no hay “tabla anterior” que conservar; queda
   documentado como interpretación del caso "la tabla no cambia". *Supuesto mío, de sentido común.*
5. **Una fecha con formato inválido se ignora** (se toma como vacía). El campo es `type="date"`, así
   que por pantalla no puede llegar otra cosa; por URL sí, y no se quiere romper la consulta.
6. **Las fechas de la base (UTC) se muestran en `zona_horaria_cuotas`** con el formato `dd/mm HH:MM:SS`.
   La variable se lee de `Variables`; si no está, se usa `America/Argentina/San_Juan` (el valor
   inicial de REQ-004). El filtro Desde/Hasta se aplica sobre el valor UTC, igual que en la Tarea 3.
7. **Detalle de la auditoría:** el JSON de `seg.auditoria.detalle` cambia según la acción. El módulo
   lo resume en una línea (antes → ahora, plan anterior → pedido, motivo entre comillas, rol,
   módulo.opción, etc.) y, si no conoce las claves, muestra las que haya como `clave: valor`. Nunca
   queda vacío. Para `plan.funcionalidad.quitar` el detalle arranca con la funcionalidad y agrega
   "N empresa(s) afectada(s)" (el número que calcula la Tarea 3).
8. **Entidad:** se muestra el tipo y el identificador ("pedido 41", "miembro dario@"). En las
   acciones de un plan la entidad es el **nombre del plan** (como la maqueta: "Free"), resolviendo
   el `plan_id`/código contra la lista de planes que ya se carga para la pantalla.
9. **"Llegaste desde" se decide por el parámetro `origen`**, no por adivinar si el filtro vino del
   navegador. "Quitar filtro" saca solo el filtro de llegada (persona o empresa) y conserva el resto.
10. **Pestaña Uso:** el mes por defecto es el actual del servidor (`date('Y-m')`) y el selector es un
    `input type="month"`. La etiqueta ("octubre 2026") se arma en PHP, sin depender del idioma del
    sistema.
11. **IA en Uso:** si el plan es ilimitado se muestra solo lo usado; si el mes es el actual y no hay
    período de cuota (REQ-011 todavía no desplegado) se muestra **"—"**, como pidieron las Tareas 5
    y 6. En un mes pasado, sin cuota histórica, se muestra solo lo consumido. El resto se muestra
    como "usadas / cuota + bonificación", con "(semana)" si el plan es semanal.
12. **"Más usado"** se muestra "—" cuando el servicio lo manda vacío, que es lo que pasa hasta que
    exista el registro por opción (supuesto de ADM-UC-212).
13. **CSV de Uso:** columnas planas (Empresa, Plan, Usuarios activos, Accesos, IA usadas, Cuota de
    IA, Más usado) para que el archivo se pueda abrir sin fórmulas; "Cuota de IA" dice "sin tope"
    para planes ilimitados y queda vacía cuando no hay período.
14. **El enlace "Ver actividad" aparece ya en Usuarios de la plataforma** (REQ-008 lo había dejado
    oculto esperando esta tarea). El "Historial de planes" de la ficha no se tocó.

## Pruebas DocTest

En `doctest/tests/e2e/specs/adm/`:

- `ADM-UC-210-211-214.auditoria-actividad.spec.ts`: se agregó el bloque **Consola → Auditoría y
  uso** (9 pruebas: pantalla, filtro de acción en el servidor, "Ver actividad" / llegar filtrado,
  ficha de empresa, fechas al revés, sin resultados, CSV, acción sin empresa y 403 para un
  administrador). Las 10 pruebas de contrato de la Tarea 3 siguen arriba, sin cambios.
- `ADM-UC-212.uso-mensual.spec.ts`: se agregó el bloque **Consola → Uso de la plataforma** (5
  pruebas: pestaña y columnas, mes elegido, filas numéricas, "(prueba)" y CSV). Las 10 pruebas de
  contrato de la Tarea 5 siguen arriba.
- Page object nuevo: `doctest/tests/e2e/pages/adm/AuditoriaConsolaPage.ts`.
- Los `derivados.test_e2e` del catálogo no cambiaron: siguen apuntando a esos mismos archivos.

## Cómo se verificó

- `php -l` de todos los archivos PHP tocados: **sin errores**.
- Render de la vista con datos de ejemplo (arnés PHP fuera del repo, con `site_url`/`html_escape`
  simulados), en las dos pestañas: **sin errores**, con los `data-testid` en el HTML.
- `npm run typecheck`: **sin errores**.
- `npm run validate:catalog`: **213 casos, 0 problemas** (151 validados, 60 borradores, 2 obsoletos).
- Pruebas de contrato de REQ-013 con la pila caída: **32/32 en verde** (`--grep DataService`,
  `DOCTEST_SALTAR_SESIONES=1`).
- **`npm run doctest -- --entorno local`: ROJO en el ingreso, antes de ejecutar las pruebas**:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila
  local (BPM + MI) caída, el riesgo ya anotado en el plan. Las pruebas nuevas de pantalla quedan
  escritas y listas para correr cuando la pila esté arriba.

## Pendiente / límites

- **No se pudieron correr las pruebas E2E de la pantalla** ni hacer los `curl` por HTTP: Bonita
  (10.142.0.13:8080) y el MI local (localhost:8290) no están levantados. El ingreso falla antes de
  cualquier pantalla.
- **`phpcs` no está instalado en esta máquina** (`vendor/bin/phpcs` no existe). La revisión de
  PHP 5.6 fue manual: sin `??`, sin tipos de retorno/parámetros, sin clases anónimas, sin `<=>`.
  Queda correr `phpcs` con PHPCompatibility en la Tarea 12.
- La columna **IA** de Uso muestra "—" hasta que REQ-011 esté desplegado; el verde funcional de esa
  pieza queda como test-gap de la Tarea 11.
- El **ancho real de las columnas** y los detalles finos de la maqueta no se pudieron comparar en
  navegador (sin sesión/MI); la comparación visual queda para cuando se levante la pila.
