# REQ-014 · Tarea 9 — Permisos y rechazos (entidad desconocida, no administrador, envío falsificado)

> **Fecha:** 2026-12-12 · **Repositorio:** `traz-comp-adm` (submódulo), control del módulo ·
> **Rama:** `feature/req-014-cargas-masivas` · **Estado:** hecha, sin commit (lo decide Pablo).
> **No se desplegó.**
> **Qué es:** la Tarea 9 del plan REQ-014. Cierra el rechazo de una entidad que no está en el
> catálogo **en el módulo**, antes de preparar el archivo y de llamar a `POST /carga`, y deja
> cubiertos con DocTest el no administrador y el envío sin código de seguridad (ADM-UC-234 y el
> flujo alternativo de ADM-UC-230).

## Resumen para Pablo

- ✅ El módulo ahora valida la entidad contra el catálogo **antes** de tocar el archivo. Un nombre
  como `sta.cualquier_cosa` se rechaza con "Esa entidad no se puede cargar.", no se convierte ni se
  guarda nada y el intento queda en el log con el correo y la empresa.
- ✅ El "no administrador" y el "envío sin código" ya los corta el controlador base de REQ-002. La
  pantalla de Cargas masivas hereda ese control; no se duplicó el chequeo ni se agregaron vistas.
- ✅ Los mensajes son los de la tabla del requerimiento:
  - "Esa entidad no se puede cargar."
  - "No tenés permiso para entrar a esta pantalla."
  - "La página venció. Volvé a cargarla e intentá de nuevo."
- 🧪 **Prueba DocTest:** spec nuevo con 9 pruebas. Al correr solo los casos de esta tarea:
  **8 en verde y 1 salteada** (la salteada necesita el `ADMDataService` desplegado; se explica en
  "Cómo se verificó"). `typecheck` y `php -l` en verde.
- 🚫 No se hizo commit ni se desplegó. La prueba directa al recurso y la carga real siguen en T10.

## Qué se construyó

| Pieza | Dónde | Qué hace |
|---|---|---|
| Validación temprana | `controllers/Portal.php`, `carga_procesar()` | Busca la entidad en el catálogo antes de `Carga_masiva::preparar()`; si no está (y no es "Usuarios"), registra el intento y vuelve con el mensaje. |
| Log del rechazo | `controllers/Portal.php` | `#TRAZA | ADM | Portal | carga_procesar() >> entidad desconocida | <correo> | empr <id> | <entidad>`. Sin datos de las filas. |
| Mensajes y pantallas | `views/errores/sin_permiso.php`, `views/errores/envio_rechazado.php` | Ya existían de REQ-002 con el texto y el `data-testid`; esta tarea los deja cubiertos por la prueba de Cargas masivas. |
| Prueba DocTest | `tests/e2e/specs/adm/ADM-UC-230-234.permisos-rechazos.spec.ts` | 6 pruebas de contrato + 3 de pantalla real: no administrador, envío sin código y entidad inventada. |
| Page object | `tests/e2e/pages/adm/CargasPage.ts` | `abrir()` devuelve la respuesta HTTP; `token()` y `enviar()` nuevos para el POST. |

## Decisiones menores de la tarea (para revisar)

| Decisión | Por qué |
|---|---|
| **Validar la entidad antes de preparar el archivo** | El plan pide que el módulo rechace antes de llamar a `POST /carga`. Hacerlo antes de convertir la planilla cumple lo mismo y además evita mover un archivo para algo que ya se sabe inválido. Si el archivo falta y la entidad es inventada, el mensaje que ve la persona es el de la entidad. |
| **No duplicar los chequeos de permiso y código en `Portal`** | El controlador base ya los aplica a todos los métodos; repetirlos daría dos fuentes de verdad. La prueba verifica que el orden del base sea sesión → permiso → código → ejecutar. |
| **Un solo log de rechazo, en nivel DEBUG, con correo y empresa** | Es el nivel que usa el módulo para las decisiones y cumple "cada rechazo, sin datos de las filas". A la base no se le pasa nada del intento. |
| **La prueba real del no administrador usa la sesión de rol "almacen"** | Es el fixture de roles que ya usa la suite para una persona que no administra. El caso nombra a bruno@ como ejemplo; la regla es el rol, no un correo fijo. |
| **La prueba de entidad inventada se saltea si el catálogo no está desplegado** | En este checkout el `ADMDataService` no está arriba: sin catálogo, el módulo no puede distinguir "entidad desconocida" de "servicio caído" y mostraría el aviso de servicio. La prueba de contrato sí verifica el orden del código; la corrida real queda para T10. |
| **El rechazo se prueba con `sta.cualquier_cosa` sin archivo** | Con la validación temprana alcanza para probar el rechazo del módulo sin depender de generar una planilla. La prueba verifica que el historial no crezca. |

## Cómo se verificó

En `doctest/`, con el entorno local, solo los casos de esta tarea:

```text
node scripts/pw.mjs --grep "@ADM-UC-234.*Tarea 9|@ADM-UC-230.*Tarea 9"
```

Resultado real:

| Qué | Resultado |
|---|---|
| Pruebas de contrato (orden del rechazo, log, procedimiento, base, mensajes) | 6/6 en verde |
| No administrador en pantalla real (403) | 1/1 en verde |
| Envío sin código de seguridad (403) | 1/1 en verde |
| Entidad inventada en pantalla real | 1 salteada: el `ADMDataService` no está desplegado en local |
| **Total del comando** | **8 passed · 1 skipped (1.3 m)** |

También:

- `npm run typecheck`: sin errores.
- `php -l` sobre el controlador y las dos vistas de error: sin errores.
- **`phpcs` no está instalado en este checkout** (no hay comando global ni `vendor/bin/phpcs`). Se
  revisó a mano PSR-12/PHP 5.6: sin `??`, sin tipos de retorno, sin tipos escalares, sin `<=>` ni
  clases anónimas.
- No se corrió la suite completa (la corre Pablo una sola vez al final).

## Riesgos y test-gaps que hereda esta tarea

1. **La prueba real de entidad desconocida quedó salteada** porque falta desplegar el
   `ADMDataService` en local. La cubren la prueba de contrato de esta tarea y la corrida funcional de
   T10 con el servicio arriba.
2. **La prueba directa al recurso `POST /carga` con `sta.cualquier_cosa`** (la del "Cómo se revisa"
   del requerimiento) no se hizo contra el MI local por la misma razón; el rechazo dentro de la
   función ya tiene su prueba de contrato en T2/T4 y la corrida real en T10.
3. **La pantalla de error del no administrador y del envío vencido es de página completa**, no un
   cartel dentro de Cargas masivas. Es el comportamiento de REQ-002 y el que describe ADM-UC-001;
   no se cambió.
4. **El log del rechazo no guarda el nombre del archivo** (no hace falta para el caso y el
   requerimiento pide no registrar datos de las filas).
5. **Sigue pendiente la respuesta de Rodolfo a la puerta de la Tarea 1** por
   `sta.bulkload_solicitantes_transporte`; no la toca esta tarea.

## Archivos que toca esta tarea

| Archivo | Qué cambió |
|---|---|
| `application/modules/traz-comp-adm/controllers/Portal.php` | `carga_procesar()` valida la entidad antes de preparar el archivo; se movió la carga de la librería y se ajustó el comentario. |
| `doctest/tests/e2e/specs/adm/ADM-UC-230-234.permisos-rechazos.spec.ts` | Spec nuevo (9 pruebas). |
| `doctest/tests/e2e/pages/adm/CargasPage.ts` | `abrir()` devuelve la respuesta; `token()` y `enviar()` nuevos. |
| `doc/v3/STATE.md` | Línea de la Tarea 9 y fila de REQ-014. |

## Pendientes que hereda esta tarea

1. **Tarea 10:** corrida funcional con el `ADMDataService` desplegado, incluida la prueba directa de
   `sta.cualquier_cosa` y la carga real de las tres clases de entidad.
2. **Rodolfo:** la respuesta pendiente de la puerta de la Tarea 1.
3. **Pablo:** decidir si el rechazo de entidad se prueba también desde el recurso con `curl` en T10
   (hoy alcanza con DocTest + prueba de contrato).

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 escritura del controlador + 1 del spec; 1 ajuste de una aserción de la prueba de contrato y su rerun |
| Escalamientos | 0 |
| Test-gap abiertos | 2: prueba real de entidad desconocida sin servicio desplegado y prueba directa al recurso en local |
| Devoluciones de Rodolfo | Pendiente |
| Corridas de DocTest en rojo por esta tarea | 1 (la aserción del log; se corrigió y después 8/8 + 1 salteada) |
| Despliegues revertidos | 0 (no hubo despliegue) |
