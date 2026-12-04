# REQ-008 · Estado real del requerimiento

Auditoría de solo lectura del requerimiento **REQ-008 — Consola de empresas** y de su plan de 14 tareas.
No se modificó código de `application/` ni de `_backend/`, no se tocó la base, no se hicieron commits,
push ni pull requests.

**Rama auditada:** `feature/req-008-consola-empresas` en `traz-tools` (HEAD `7bd2ae8`) y en el
submódulo `traz-comp-adm` (HEAD `6a54333`). La rama **no está unida** a `develop`; los commits citados
son locales de esa rama.

**Criterio de las marcas**

- **HECHA:** el entregable de la tarea existe y cubre lo que el plan pide.
- **FALTA:** existe una parte, pero falta un entregable o un criterio central de la tarea.
- **BLOQUEADA:** el entregable existe, pero no se puede cerrar sin una aprobación o decisión externa.
- Cuando no hay evidencia de la verificación exigida (corrida, build, aprobación), se indica
  **SIN VERIFICAR** en la justificación.

---

## Tareas

| # | Tarea del plan | Marca | Evidencia y justificación |
|---|---|---|---|
| 1 | Análisis de impacto del núcleo (🔴) | **BLOQUEADA** | El documento existe: `doc/v3/administracion/IMPACTO_CORE_EMPRESAS_REQ008.md` (commit local `3bf172a`). Cubre los tres puntos pedidos (escritura de `core.empresas`, librería `AltaEmpresa`, tarea programada). Pero **no hay registro de aprobación de Rodolfo** en el documento, en `STATE.md` ni en el repo; el propio documento dice que lo aprueba antes de las Tareas 4–11. **SIN VERIFICAR** la aprobación. |
| 2 | Script de base aditivo + vuelta atrás | **HECHA** | `doc/v3/administracion/sql/REQ-008-consola-empresas.sql` y `...-vuelta-atras.sql` (commit `f930e81`). Agrega `core.empresas.moneda`, `idioma`, las variables `aviso_vencimiento_dias` y `notificacion_infra_url`, y la función `seg.superusuario_cambiar`. La tabla `seg.eventos_registro` ya venía de REQ-004 (`REQ-004-base-y-atributos.sql:196`). **SIN VERIFICAR:** no hay registro de que se haya corrido en DEV ni de la vuelta atrás. Además, a `seg.eventos_registro` le faltan columnas que REQ-008 enumera: `plan_pedido_id`, `motivo_resolucion`, `resuelto_por`, `resuelto_en` y `detalle_envio`. |
| 3 | DataService: recursos nuevos | **HECHA** | `ADMDataService.dbs` tiene los 17 recursos listados en el plan, entre las líneas 744 y 800 (commits `890e855`, `1879294`): empresas, ficha, editar, plan, vencimiento, estado, recuperar, baja, auditoría, planes por vencer, vencer, registros, alta de registro, notificación, resolución, personas, superusuario, ban global y funcionalidades desde plan. **SIN VERIFICAR:** no hay log de `./mvnw clean install`; existe un `target/ToolsAPIProject_1.0.0.car` pero no se puede comprobar que incluya estos cambios. Los recursos `/consola/empresas` y `/consola/personas` **no reciben filtros ni paginación** (no tienen `query-param`), y no hay recurso de exportación. |
| 4 | Librería `AltaEmpresa` | **FALTA** | La librería existe (`libraries/AltaEmpresa.php`, commit `c1b120f`), pero **el registro copiado no la usa**. `Register.php` conserva su propia orquestación: `postProcesarEmpresa()` sigue en la línea 942 y no hay ninguna referencia a `AltaEmpresa` en ese controlador. Por lo tanto no se cumplió la decisión central de “un solo código”: la Consola ejecuta una secuencia parecida, pero el registro sigue con la suya. Tampoco se ve la prueba DNATO-UC-002 a 005 antes/después que pide el plan. |
| 5 | Empresas: listado y ficha (110/112) | **FALTA** | Hay controlador y vistas (`Consola.php:797`, `consola_empresas.php`, `consola_empresa_ficha.php`; commits `c787ee8`, `f224ed1`). Pero el listado **filtra y exporta en el navegador** (JavaScript, `consola_empresas.php:239-270`), no en el servidor; no hay paginación; no existe el filtro “Dadas de baja”; el filtro “Admin sin aceptar” reutiliza el de plan pendiente (`data-pendiente`); no hay acción “Reenviar invitación”; la ficha no tiene pestañas ni la tarjeta “N / M” de lugares; no hay botón “Recuperar”; y el **Portal sigue mostrando solo la inicial**, no el logo (`views/portal.php:56`). |
| 6 | Alta de empresa (111) | **FALTA** | El alta existe (`Consola::empresa_alta`, `libraries/AltaEmpresa.php`; commits `eee72d2`, `49ab23e`): crea la empresa, invita al administrador, crea establecimiento y depósito, activa funcionalidades y deja evento. Pero **no muestra la lista de “lo que falló / lo que quedó” ni el botón “Reintentar”** que exige ADM-UC-111/CP-20: ante una falla solo devuelve un mensaje y redirige. El formulario pide el plan como texto libre (`name="plan_id"`), no como selector de planes activos. En el alta **no se calcula `plan_vence`** si el plan es gratuito y la fecha se deja vacía: el controlador pasa la fecha vacía y el DataService guarda `null`. |
| 7 | Cambio de plan y vencimiento (113) | **FALTA** | El cambio directo y el ajuste de vencimiento existen (`Consola::empresa_plan`, `empresa_vencimiento`; commit `b452421`). Pero **no se calcula el aviso de CP-23** (“usa N lugares y el plan permite M: sobran K”): el modal solo tiene un texto genérico (`consola_empresa_ficha.php:192`). Los planes gratuitos ya usados no aparecen deshabilitados en el selector: el controlador rechaza después de enviar el formulario. Tampoco se ocupan de qué pasa con las funcionalidades que ya estaban activas y no pertenecen al plan nuevo. |
| 8 | Suspender / reactivar y baja / recuperar (114/115) | **FALTA** | Suspender, reactivar y dar de baja existen en controlador y vistas (commits `a613930`, `de624f5`). Pero **no hay botón ni formulario de recuperar** en la ficha (solo baja); el formulario de suspender **no pide motivo**; no se ve el correo a los administradores al suspender; y la baja se controla con el conteo de `lugares`, que incluye invitados sin aceptar, no estrictamente “miembros activos”. |
| 9 | Proceso diario de vencimiento (116) | **FALTA** | El proceso existe (`controllers/Procesos.php`, commit `de624f5`), corre solo por CLI y usa `plan_vence <= fecha`, por lo que recupera días atrasados. Pero **no llama a “Notificar a infra”** (solo registra el evento), no usa la variable de zona horaria y no deja una fila de “última corrida / resultado” que permita ver si el cron falló, como pide el análisis de impacto. ADM-UC-116 valida expresamente “llama a Notificar a infra” y “reintenta hasta 3 veces”; el código no lo hace. |
| 10 | Registros y “Notificar a infra” (117) | **FALTA** | La pantalla y la librería existen (`consola_registros.php`, `libraries/Notificacion.php`, commit `f0a545d`), y hay reintento manual. Pero: la pantalla **no tiene pestañas, filtro por fecha ni exportar**; aprobar/rechazar **no manda correo** al administrador ni guarda `motivo`, `resuelto_por` ni `resuelto_en`; la notificación **no se llama automáticamente** al alta, suspensión o vencimiento (el único llamado es el botón “Reintentar”, `Consola.php:1333`); no hay tope de 3 reintentos; y el registro copiado **no agrega la fila de evento** (`Register.php` no llama a `registrar_evento`). |
| 11 | Usuarios de la plataforma (118) | **FALTA** | La pantalla existe (`consola_usuarios.php`, commit `d13f891`). Pero **filtra y exporta en el navegador** (`consola_usuarios.php:190-223`), no en el servidor; no tiene filtros por rol, estado de membresía ni último acceso; no pagina; `getConsolaPersonas` devuelve todas las personas sin parámetros. Además la vista usa `$total_super`, variable que el controlador no define (`consola_usuarios.php:159`). |
| 12 | Superusuarios y ban global (119) | **HECHA** | Marcar/desmarcar y ban global existen (commit `d13f891`). La función `seg.superusuario_cambiar` impide desmarcar al último súper en la base (`REQ-008-consola-empresas.sql:21-52`). **Faltante:** el ban global **no bloquea a un superusuario**; el controlador solo impide aplicarlo a uno mismo (`Consola.php:1443`) y la vista muestra el botón también para superusuarios. Tampoco pide motivo. La auditoría se hace después de la API, no en la misma operación. |
| 13 | Pruebas DocTest (derivados) + regresión | **FALTA** | Los casos 110 a 119 están en `doctest/catalogo/adm/` con estado `validado` (commit `f176164`) y hay tres specs: `ADM-UC-110-112`, `ADM-UC-113-116` y `ADM-UC-117-119`. Pero **no hay ninguna corrida registrada** de ADM-UC-110 a 119 en `doctest/corridas/` (búsqueda sin resultados), y los specs son mucho más chicos que los casos: no cubren los flujos de alta, aprobación, exportación ni proceso diario. El spec `ADM-UC-113-116:56-60` espera un botón “Dadas de baja” que la vista no tiene, así que esa prueba no puede estar en verde. **SIN VERIFICAR** la regresión y DNATO-UC-002 a 005. |
| 14 | Cierre: revisar, mover el puntero y abrir los PR | **FALTA** | No hay evidencia de merge ni de PR: la rama sigue local y `develop` no la contiene. El **puntero del submódulo está atrasado**: el último commit de `traz-tools` es `7bd2ae8` (2026-12-02 12:12) y el submódulo tiene un commit posterior, `6a54333` (12:31, “renombrar el modelo Consola”), que no quedó apuntado desde `traz-tools`. No se actualizó `doc/v3/STATE.md` (no menciona REQ-008), ni `requerimientos/README.md` (sigue “Borrador”). **SIN VERIFICAR** `phpcs`, build, secretos y `validate:catalog`. |

### Evidencia transversal

- La rama de trabajo existe en los dos repos (`feature/req-008-consola-empresas`), pero **no está unida**:
  el último commit de `traz-tools` es `7bd2ae8` y el del submódulo `6a54333`.
- Los commits de REQ-008 se sucedieron entre `dffb4b1` (plan) y `7bd2ae8` / `6a54333`; ninguno es un
  merge a `develop`.
- Las pruebas de ADM-UC-110 a 119 **no aparecen ejecutadas** en `doctest/corridas/`.
- `requerimientos/README.md:33` mantiene REQ-008 en **Borrador**.
- `doc/v3/STATE.md` no registra REQ-008 ni su avance.

---

## Aprobaciones pendientes

1. **Aprobación del plan (`✅ Plan aprobado`).** El plan dice que no se programa hasta que Rodolfo deje
   ese comentario, y `requerimientos/README.md:33` sigue en “Borrador”. No hay evidencia en el repo de
   esa aprobación. **Es la puerta más grande:** hay código construido antes de cerrarla.
2. **Aprobación del análisis de impacto del núcleo (Tarea 1).** El documento
   `IMPACTO_CORE_EMPRESAS_REQ008.md` está escrito, pero no tiene constancia de aprobación de Rodolfo.
   El plan la exige **antes de las Tareas 4 a 11**; esas tareas ya tienen código.
3. **Contrato de “Notificar a infra”** con el especialista de infraestructura: dirección, autenticación,
   formato del cuerpo, respuesta esperada, códigos de error y quién reintenta. Mientras no exista, la
   variable `notificacion_infra_url` queda vacía y el servicio guarda “sin canal configurado”
   (`Notificacion.php:5-8`). Sin este contrato no se puede cerrar ADM-UC-117 ni la parte de
   notificación de ADM-UC-116.
4. **Decisiones del plan que Rodolfo todavía tiene que validar** (el plan las toma, pero el plan mismo
   está pendiente de aprobación):
   - plan vencido, no “queda en Free” (CP-24 / D-21 / RF-26);
   - el nombre de la empresa no se edita;
   - los superusuarios no ocupan lugar en R4;
   - la baja es lógica y solo sin personas activas;
   - “Notificar a infra” no frena el alta;
   - “al menos un superusuario” se controla en la base.
5. **Regla de baja versus suspensión.** El análisis de impacto propone “la baja siempre después de
   suspender” (`IMPACTO_CORE_EMPRESAS_REQ008.md:35-40`), mientras que la especificación dice “solo si no
   tiene miembros activos”. Falta que Rodolfo defina cuál manda y qué pasa con los invitados sin aceptar.
6. **Instalación y observabilidad de la tarea programada.** Falta definir quién instala el cron en cada
   ambiente (DEV, DEMO, producción), con qué usuario y cómo se detecta que no corrió. El plan lo pide
   como punto (c) del análisis de impacto y el documento no lo cierra.
7. **Ejecución del script de base en cada ambiente.** El cambio es aditivo y “lo decide el equipo” por la
   regla de Rodolfo del 2026-11-10, pero falta la constancia de corrida en DEV, la prueba de vuelta atrás
   y el plan de despliegue a TEST/PROD.
8. **Aprobación del PR y del merge.** No hay PR abierto/mergeado verificable desde el repo local. Rodolfo
   tiene que aprobar el PR del módulo primero y después el de `traz-tools`, según la metodología.
9. **Dependencia con REQ-010.** Hasta que exista el paso “Elegí tu plan”, los planes pendientes se cargan
   a mano en la base de prueba. Falta acordar el modelo (`plan_pedido_id`, estados) y quién carga esos
   datos; CP-27 (cancelar el pendiente al cambiar de plan) queda para REQ-010.

---

## Dudas abiertas

1. **CP-24: ¿“queda en Free” o “plan vencido”?** El plan decidió `estado_plan = vencido` sin cambiar el
   plan, y el código lo implementa así (`Procesos.php:84`). Pero CP-24 y D-21 hablan de “queda en Free”.
   Falta la validación de Rodolfo y saber si la UI debe decir “Free” o “plan vencido”.
2. **¿Los superusuarios ocupan lugar en R4?** El plan dice que no, pero la consulta
   `getConsolaEmpresas` cuenta todas las membresías no dadas de baja, sin excluir superusuarios
   (`ADMDataService.dbs:627`). Hay que decidir la regla y corregir el conteo.
3. **¿Cómo se detecta “administrador sin aceptar”?** El caso 110 lo pide como filtro y como botón
   “Reenviar invitación”; la consulta no expone ese dato y la vista lo confunde con “plan pendiente”
   (`consola_empresas.php:139`). Falta definir si sale de `seg.membresias_estado`, de la invitación o de
   otra marca, y si esa persona cuenta en “N / M”.
4. **¿Qué es un “miembro activo” para la baja?** El código usa `lugares`, que incluye invitados sin
   aceptar. ¿Un invitado impide dar de baja? ¿La baja debe exigir suspender primero, como propone el
   análisis de impacto, o alcanza con que no haya activos?
5. **Ban global a un superusuario.** La especificación lo marca como `[SUPUESTO]`: “no se puede banear
   globalmente a un superusuario ni a uno mismo”. El código solo bloquea “a uno mismo”; la vista muestra
   el botón para superusuarios. ¿Se implementa el bloqueo o se acepta el riesgo?
6. **¿El nombre de la empresa se edita o no?** El plan decidió que no porque las membresías se atan por
   nombre; la especificación dejó la duda abierta. El código no lo permite. Falta confirmarlo y decidir
   qué pasa si en el futuro se quiere renombrar.
7. **Plan gratuito una sola vez en el alta.** `uso_plan_gratuito` se actualiza al cambiar de plan
   (`setConsolaEmpresaPlan`), pero el alta no calcula ni marca nada si el plan elegido ya es gratuito y
   la fecha viene vacía. ¿El alta debe consumir el “plan de prueba” y calcular `plan_vence`, o se deja
   para el primer cambio de plan?
8. **Modelo de “plan pendiente” hasta REQ-010.** No existen `plan_pedido_id` ni los campos de resolución
   (`motivo_resolucion`, `resuelto_por`, `resuelto_en`). ¿Se agregan ahora, se cargan a mano y se
   resuelven solo con `evento_id`, o se espera a REQ-010? Sin eso, aprobar/rechazar no puede guardar el
   motivo ni saber qué pedido se resolvió.
9. **Contrato y semántica de “Notificar a infra”.** Además de la dirección y autenticación: ¿qué se
   considera éxito (2xx)?, ¿el cuerpo lleva el enlace a la Consola?, ¿el reintento lo hace el proceso
   diario, el botón o los dos?, ¿el máximo de 3 reintentos es duro?, ¿el resultado se guarda como
   `sin_canal` (enumeración de la especificación) o como el texto “sin canal configurado” que usa hoy el
   código (`Notificacion.php:34`)?
10. **Nombres de los eventos.** La especificación propone `alta_registro`, `alta_consola`, `pedido_plan`,
    `suspension` y `vencimiento`; el código escribe `alta`, `aviso_vencimiento`, `reactivacion`, `baja` y
    `cambio_plan` (`AltaEmpresa.php:100`, `Consola.php:1013`, `Procesos.php:67`). Hay que fijar el
    vocabulario antes de que los reportes y los filtros dependan de él.
11. **Zona horaria del proceso diario.** La especificación sugiere `zona_horaria_cuotas` como
    `[SUPUESTO]`; el proceso usa `date('Y-m-d')` del servidor (`Procesos.php:38`). ¿Se usa la variable,
    la zona de San Juan fija o la del servidor? Impacta en el aviso de 7 días y en el día del vencimiento.
12. **Logo: ¿base o archivo?** El alta y la edición guardan el nombre del archivo en `imagepath` y suben
    el archivo a `assets/logos/`, pero la especificación habla de `core.empresas.image` / `imagepath`.
    Además el Portal no lo muestra. Falta decidir la fuente única, el tamaño, el borrado del logo
    anterior y si el logo debe verse en el marco del Portal.
13. **Alta que falla: ¿qué se muestra y qué se reintenta?** El plan pide listar “lo que falló y lo que
    quedó” y un “Reintentar” que reenvía el mismo formulario. El código revierte la empresa y devuelve un
    mensaje, sin lista ni reintento. ¿Se implementa el detalle por paso o alcanza con el mensaje? Si se
    reintenta, ¿cómo se evita duplicar la empresa o la invitación?
14. **Filtros, paginación y exportación en el servidor.** La especificación y los casos 110/118 exigen
    filtros y paginación en el servidor y exportación del filtro; la implementación actual es JavaScript
    en el navegador y trae todas las filas. ¿Se corrige en REQ-008 o se acepta como deuda? Con 10.000
    personas, el requisito de menos de 2 segundos no se puede garantizar así.
15. **Cambio de plan y funcionalidades existentes.** La especificación dice que lo que el plan nuevo trae
    y la empresa no tenía queda “sin activar”. ¿Qué pasa con las funcionalidades que la empresa tenía
    activas y el plan nuevo no incluye? El código no las toca; falta definir si se desactivan, se dejan
    o se avisa.
16. **Auditoría “en la misma operación”.** En superusuarios y ban global, el cambio va por el
    DataService y la auditoría se hace después con otro POST (`Consola.php:1421`, `1452`). Si la
    auditoría falla, el cambio queda sin rastro. ¿Se acepta esa ventana o se mueve la auditoría a la
    función/consulta de base, como en `seg.superusuario_cambiar`?
17. **“Dadas de baja” y recuperación.** La especificación lo marca `[SUPUESTO]`: las empresas dadas de
    baja no aparecen salvo con ese filtro. La vista no tiene el filtro, “Todas” las oculta y la ficha no
    ofrece “Recuperar”. ¿Se completa en REQ-008 o queda para una tarea posterior?
