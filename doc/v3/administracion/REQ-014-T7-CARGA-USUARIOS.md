# REQ-014 · Tarea 7 — Módulo: carga de usuarios (todo o nada + tope)

> **Fecha:** 2026-12-11 · **Repositorio:** `traz-comp-adm` (submódulo) · **Rama:**
> `feature/req-014-cargas-masivas` · **Estado:** hecha, sin commit (lo decide Pablo). **No se desplegó.**
> **Qué es:** la carga de la entidad "Usuarios" desde una planilla (Correo, Nombre, Apellido, Rol), con
> validación de todas las filas antes de crear nada, tope del plan, todo o nada, compensación si una
> invitación falla a mitad de camino y correos recién al final.

## Resumen para Pablo

- ✅ La clase nueva `Carga_usuarios` lee el CSV, valida **todas** las filas y, si no hay errores, invita en
  orden con `Membresias::invitar` (la misma operación de Usuarios de REQ-007).
- ✅ Respeta el **tope del plan**: si no entran todas, no se invita a ninguna y las que sobran quedan con
  "Tope del plan: no hay lugar para \<correo\>.".
- ✅ **Todo o nada**: si una fila es inválida, no se invita a nadie. Si una invitación falla a mitad de
  camino, se deshacen las anteriores y el resultado dice que no se cargó ninguna.
- ✅ Los **correos salen al final**, después de que todas las invitaciones quedaron hechas; si uno falla,
  la fila queda ok con el aviso de reenviar.
- ✅ El resultado se guarda en `seg.cargas_resultados` con entidad "Usuarios" por
  `POST /carga/resultado`; PHP no consulta la base directo.
- 🧪 Prueba nueva de **14 casos** en un spec propio; al correr `@ADM-UC-233` entran también 8 pruebas de
  contrato de la Tarea 4 con la misma etiqueta: **22/22 en verde**.
- 🚫 No se hizo commit ni se desplegó. La pantalla y el controlador son la Tarea 8.

## Qué se construyó

| Pieza | Dónde | Qué hace |
|---|---|---|
| Lectura de la planilla | `libraries/Carga_usuarios.php` | Lee el CSV que deja `Carga_masiva`, busca las columnas Correo, Nombre, Apellido y Rol (sin importar mayúsculas ni el orden) y numera cada fila como en la planilla. |
| Validación | `libraries/Carga_usuarios.php` | Máximo 100 filas; correo con formato; sin repetidos; rol de la empresa (base o completo); no ser ya miembro (salvo que esté de baja); y que todas entren en los lugares libres. |
| Tope | `libraries/Carga_usuarios.php` | Lee `GET /empresa/{empr_id}/lugares` (tope y usados). Si `tope = 0`, no hay límite. Las filas que no entran quedan con error de tope. |
| Invitación | `libraries/Carga_usuarios.php` | Llama `Membresias::invitar($empr_id, $correo, $nombre, $apellido, $rol_full, $rol_base, $quien)` por cada fila, en orden. |
| Compensación | `libraries/Carga_usuarios.php` + `models/Membresias.php` | Si falla una invitación, recorre las hechas al revés y llama al método nuevo `compensar_invitacion`: quita el rol, quema el enlace y deja la membresía en "baja" (o en el estado anterior si estaba de baja). |
| Correos | `libraries/Carga_usuarios.php` | Manda un correo HTML por invitado recién al final, con el enlace `traz-comp-adm/invitacion/aceptar/<código>`. El envío se puede inyectar en las pruebas. |
| Historial | `libraries/Carga_usuarios.php` | `POST /carga/resultado` con `empr_id`, correo de la sesión, entidad "Usuarios", `filas_bien`, `filas_error` y el detalle JSON `[{fila, nivel, mensaje}]`. |

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **La planilla acepta el rol por su nombre base o por el completo** | La plantilla la escribe una persona ("Mantenedor"), pero Bonita guarda "Mantenedor MinTest_SJ". Se busca en el listado de roles de la empresa y se le pasa a `Membresias::invitar` el completo y el base, igual que el formulario de Usuarios. |
| **Solo se aceptan roles que terminan con el nombre de la empresa** | `Roles::getBpmRoles()` trae los roles de todas las empresas. Si no se filtrara, "Mantenedor" podría resolver al rol de otra empresa. Se filtra con el mismo criterio que la pantalla Usuarios. |
| **El detalle de una validación fallida lista solo las filas con error** | Es lo que pide el requerimiento ("el resultado lista todas las filas con error"). En el caso del tope, el historial queda 0 ok y 2 con error, como dice ADM-UC-233, y no 0 ok y 4. |
| **Una invitación fallida a mitad de camino marca todas las filas con el error general** | El problema no es de una fila puntual: es del servicio. Así el resultado queda 0 ok y N con error, y la pantalla puede mostrar el mensaje único "No pudimos procesar la carga...". |
| **La compensación de una persona nueva la deja en estado "baja"** | No hay operación para borrar la membresía/estado, y la API de usuarios no se toca. Quitar el rol y marcarla "baja" alcanza para que no ocupe lugar, no aparezca en Usuarios y pierda el enlace. Si la persona ya estaba de baja, se restaura "baja". |
| **El correo de invitación lo manda `Carga_usuarios`, no `Membresias`** | `Membresias::invitar` devuelve el código y no manda correo; la carga necesita mandarlo recién cuando terminaron todas las invitaciones. Se dejó aislado y con un doble para las pruebas. |
| **El resultado no frena la carga si no se puede guardar el historial** | Si `POST /carga/resultado` falla, se registra en el log pero las invitaciones ya están hechas. Deshacerlas por un problema de historial sería peor. Queda como riesgo para T10. |
| **Más de 100 filas se rechaza antes de guardar historial** | El plan dice "se rechaza el archivo"; no es una carga que quedó a medias, así que no se inventa una fila de historial. |
| **Si no se pueden leer los lugares, no se invita a nadie** | Sin el tope no se puede garantizar la regla todo o nada; se devuelve el mensaje general de falla del servicio. |
| **El enlace del correo se arma con el código que devuelve `invitar`** | El código es el que se guarda hasheado en `seg.tokens`; la URL pública es `invitacion/aceptar/<código>`. En la web se usa `site_url`; en la prueba, la base configurada. |
| **La clase se usa desde la Tarea 8 con dependencias inyectadas o cargadas por CodeIgniter** | El constructor acepta `membresias`, `roles`, `mailer` y `rest`. En la web se cargan solos; en la prueba se pasan dobles para no depender de la pila. |

## Cómo se verificó

En `doctest/`:

```text
node scripts/pw.mjs --grep "@ADM-UC-233"
```

Resultado real:

| Qué | Resultado |
|---|---|
| Pruebas nuevas de la Tarea 7 | 14/14 en verde |
| Pruebas de la Tarea 4 que llevan `@ADM-UC-233` | 8/8 en verde |
| **Total del comando** | **22 passed (45.7 s)** |

La prueba ejecuta de verdad la clase con dobles de `Membresias`, `Roles`, correo y DataService, y comprueba:
planilla con encabezado incompleto, 101 filas, fila inválida, correo repetido, rol inexistente, ya miembro,
3 de 5 lugares con 4 filas, tope 5 de 5, empresa sin tope, falla de la segunda invitación con compensación,
correo caído, rol base, persona de baja y lectura de un CSV real con BOM.

También:

- `npm run typecheck`: sin errores.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- `php -l` sobre `Carga_usuarios.php`, `Membresias.php` y el apoyo de prueba: sin errores.
- **`phpcs` no está instalado en este checkout** (no hay comando global ni `vendor/bin/phpcs`). Se revisó a
  mano PSR-12/PHP 5.6: sin `??`, sin tipos de retorno, sin tipos escalares, sin `<=>`, sin clases anónimas.
- No se corrió la suite completa (la corre Pablo una sola vez al final).
- No se probó contra el MI/BPM reales ni se mandó un correo real: la prueba usa dobles. Queda para T10.

## Riesgos y test-gaps que hereda esta tarea

1. **La compensación no se probó contra las APIs reales.** La prueba verifica que se llama con el rol, el
   enlace y el estado anterior correctos; que `/rol/desasignar` y `/invitacion/usada` respondan bien se
   valida con la pila en T10.
2. **Si la compensación falla, no hay reintento.** Se registra en el log y se sigue con la anterior. Es el
   mismo criterio de REQ-007; si Pablo quiere un reintento o una alerta, es una tarea aparte.
3. **El correo de la carga es nuevo y no se probó con el sendmail real.** El Portal de Usuarios de REQ-007
   no tiene el envío implementado en este checkout (muestra el enlace de respaldo); esta tarea no lo toca.
4. **La API de usuarios de otra empresa.** `Membresias::invitar` crea el usuario con `POST API_CORE/usuario`
   y, si el correo ya existe en otra empresa, la API puede rechazar el duplicado. Es un comportamiento
   heredado de REQ-007; ADM-UC-233 no lo pide y no se cambió.
5. **El historial puede quedar sin fila si `POST /carga/resultado` falla.** Las invitaciones ya están
   hechas; se prioriza no deshacerlas. Hay que verlo en T10.
6. **La plantilla "Usuarios" y el aviso del tope son de la Tarea 8.** Acá quedan las columnas
   (`Carga_usuarios::COLUMNAS`) y el mensaje de tope listos para que la pantalla los use.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `application/modules/traz-comp-adm/libraries/Carga_usuarios.php` | Clase nueva con lectura, validación, tope, invitación, compensación, correos e historial. |
| `application/modules/traz-comp-adm/models/Membresias.php` | Método nuevo `compensar_invitacion` (quita rol, quema enlace, restaura estado). Solo se agregó. |
| `doctest/tests/e2e/specs/adm/ADM-UC-233.carga-usuarios.spec.ts` | Spec nuevo de contrato y ejecución real (14 pruebas). |
| `doctest/scripts/adm-uc-233-carga-usuarios.php` | Apoyo de la prueba con los dobles y los escenarios. |
| `doctest/catalogo/adm/ADM-UC-233.yaml` | `derivados.test_e2e` apunta al spec nuevo. |
| `doc/v3/STATE.md` | Línea de la Tarea 7 y fila de REQ-014. |

## Pendientes que hereda esta tarea

1. **Tarea 8:** el controlador de Cargas masivas crea `Carga_usuarios` con `Membresias` y `Roles`, y usa
   `cargar($empr_id, $email_sesion, $ruta_csv)`; después muestra el resultado y el aviso del tope. La
   plantilla `.xlsx` de Usuarios se arma con `Carga_usuarios::COLUMNAS`.
2. **Tarea 9:** la entidad "Usuarios" no pasa por el catálogo `sta.entidades_negocio`; el rechazo de
   entidad desconocida y los permisos se resuelven ahí.
3. **Tarea 10:** probar la carga real contra el MI/BPM, la compensación con las APIs, el correo real y la
   fila del historial.
4. **Rodolfo:** sigue pendiente la respuesta a la puerta de la Tarea 1 por
   `sta.bulkload_solicitantes_transporte`.

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura de la clase + 1 del método de compensación + 1 del spec + 1 ajuste del spec (mensaje con la constante); sin rehacer la lógica |
| Escalamientos | 0; la decisión de Solicitantes sigue pendiente de la Tarea 1 |
| Test-gap abiertos | 3: compensación contra APIs reales, correo real y guardado del historial con el MI |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 1 (la primera corrida falló solo en una aserción del texto del mensaje; se corrigió y dio 22/22) |
| Despliegues revertidos | 0 (no hubo despliegue) |
