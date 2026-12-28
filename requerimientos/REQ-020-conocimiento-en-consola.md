# REQ-020 · Conocimiento en la Consola de Administración — Faustino y la curaduría salen de DNATO

## Objetivo

Requerimiento de la mudanza de las pantallas de Conocimiento (Faustino, documentos, temas, validación
cruzada, curaduría, conocimiento, opiniones y entrevista inicial) de la consola de Trazalog de DNATO al
módulo Administración (`traz-comp-adm`). Junto con [REQ-018](REQ-018-corte-dnato.md) permite dejar DNATO
en desuso y pasar a DEMO sin él. Lo leen Rodolfo, para aprobar, y Pablo, que revisa su módulo. **No**
cubre el motor de los agentes (no cambia) ni la configuración de cada servidor (REQ-018, Etapa D).

| Campo | Valor |
|---|---|
| Estado | **Hecho — aprobado y terminado** (mergeado en `develop`; quedan los seguimientos de «Después») |
| Origen | Plan aprobado por Rodolfo el 2026-12-18 (etapa 3, `doc/historial/agente/analisis-impacto-union-develop-y-adm.md`) y su pedido del 2026-12-22: sin esto no se puede pasar a DEMO |
| Decisiones | ADR-016 (permiso de la consola, sigue igual de contrato) y ADR-020 (el emisor pasa a Administración) |
| Repos | `traz-comp-adm` (submódulo) y `traz-tools` (barra de Tools, puntero, documentos) |
| Riesgo | 🟡 pantallas nuevas dentro de la Consola; el ingreso y los permisos de las demás pantallas no cambian. Toca dos archivos de Pablo: `models/Contexto.php` (dato nuevo) y `views/_consola_sidebar.php` (grupo nuevo) |

---

## Qué se pidió y qué se decidió

| Tema | Decisión |
|---|---|
| Quién entra | Expertos y curadores de Trazalog (rol de la membresía en la empresa de Trazalog, la 9000 en DEV) y súper usuarios, que entran como curador (Rodolfo, 2026-12-18) |
| Dónde | Dentro de la Consola de Administración: `traz-comp-adm/conocimiento` |
| Seguridad | `ADM_Controller`: sesión → permiso → código de seguridad `adm_token` en cada envío. El permiso lo resuelve el controlador nuevo, **sin tocar** `ADM_Controller` |
| Permiso hacia el motor | El mismo de DNATO: `JwtIssuer::issueConsola`, que desde REQ-018 vive en Administración. El navegador nunca lo ve |
| Datos | Las pantallas hablan con el motor a través de `conocimiento/motor/<acción>`, con la lista fija de acciones de DNATO (35). No se toca `ADMDataService.dbs` |
| Diseño | El de las pantallas de Pablo: la hoja compartida del módulo (`_adm_form_estilos.php`: tarjetas, tablas, pestañas, campos, avisos), su barra lateral y su barra de arriba. **Sin Bootstrap.** La escena de Faustino mantiene sus colores (pedido de Rodolfo del 2026-12-14). jQuery queda solo para la programación que vino de DNATO |

### Decisión de diseño

- Primera versión (2026-12-22, mañana): marco de la Consola y contenido de DNATO con Bootstrap 3.
- **Pedido de Rodolfo del mismo día: que respete las pantallas de Pablo y quede definitivo.** Se sacó
  Bootstrap del todo y cada pantalla se pasó a las piezas del módulo:

| Antes (Bootstrap) | Ahora (Administración) |
|---|---|
| `panel` | `card` con `card-h` y `card-b` |
| `form-horizontal` con columnas | `form-grid` con `field` |
| `table table-hover` | `card` + `tbl` |
| `btn btn-primary/success/danger/default` | `btn primary` / `ok` / `danger` / `btn` |
| `nav-tabs` (JavaScript de Bootstrap) | `tabs` + `tab-panel` del módulo |
| íconos de Font Awesome | los mismos emojis del menú |
| `alert alert-*` | `alert`, `alert ok`, `alert warn` |

## Qué se hizo

| Dónde | Cambio |
|---|---|
| `traz-comp-adm` `controllers/Conocimiento.php` (nuevo) | 9 pantallas (inicio y 8) y el pasamanos `motor/<acción>[/<id>]`. Copia de `Consola.php` de DNATO adaptada a `ADM_Controller` |
| `models/Conocimiento_model.php` (nuevo) | `rolDe()`: el rol en la empresa de Trazalog. Copia de `Consola_model.php` de DNATO (consulta directa heredada, igual que el ingreso) |
| `libraries/Motor_agentes.php`, `config/consola_trazalog.php` (nuevos) | Copias de DNATO. Arreglo: un cuerpo vacío viaja como `{}` y no como `[]` |
| `views/conocimiento/` (nuevo) | `_cabecera.php` y `_pie.php` (marco y ayudas de JavaScript, con el código `X-ADM-Token`), `inicio.php`, las 8 pantallas y `sin_acceso.php`. Las imágenes de Faustino salen de `assets/agentes/faustino/` de Tools |
| `models/Contexto.php` | Datos nuevos `conocimiento` y `url_conocimiento`. Solo consulta la base si el usuario entró con la empresa de Trazalog |
| `views/_consola_sidebar.php` | Grupo **Conocimiento → Faustino y curaduría** para el súper usuario |
| `traz-tools` `application/views/layout/perfil.php` | Botón **🎓 Conocimiento** en la barra de Tools para quien tiene acceso |
| `traz-tools` documentos | Guion de prueba con las direcciones nuevas, ADR-016 actualizado, este requerimiento |

## Cómo se verificó (2026-12-22)

Tools servido con PHP 7.3 en un puerto aparte (`php -S` con un enrutador que entrega los archivos sueltos
como Apache), contra la base de DEV y el motor de los agentes en el 8099 con la base de prueba. Sin
llamadas a la IA.

| Prueba | Resultado |
|---|---|
| Ingreso por `traz-comp-adm/main/login` con `experto.trazalog`, `curadora.trazalog` y `experto.minero` (cliente) | ✅ |
| Experto: inicio, Entrevistas, Documentos, Temas, Validación | ✅ 200. Curaduría, Conocimiento, Opiniones y Entrevista inicial: 403 con el mensaje |
| Curadora: las 9 pantallas | ✅ 200 |
| Usuario de un cliente | ✅ 403 en todas, y el motor también 403 |
| Motor como experto: `yo`, `temas`, `documentos`, `agenda`, `abiertas`, `validacion` | ✅ 200. Las del curador: 403 |
| Motor como curadora: las 10 lecturas | ✅ 200 |
| Envío sin el código de seguridad | ✅ 403 |
| Escritura: alta de un tema y archivarlo (tema 81, base de prueba) | ✅ |
| Capturas con Playwright de las 9 pantallas | ✅ dibujo del módulo, sin Bootstrap cargado, datos reales y sin errores de JavaScript |
| Pruebas automáticas nuevas `ADM-UC-350` y `ADM-UC-351` (`doctest/tests/e2e/specs/adm/ADM-UC-350-351.conocimiento.spec.ts`), con PHP 8.3 | ✅ 7 de 7 |
| Sintaxis | ✅ `php -l` sin errores en PHP 5.6 y 8.5 |

**No probado:**
- El botón **🎓 Conocimiento** en la barra de Tools: el tablero de Tools da 500 en DEV por el 401 de
  WSO2 en las membresías de Bonita (REQ-018, hallazgo 1), con o sin este cambio.
- Entrevistas, cierre y aprobación con Faustino: llaman a la IA.

## Casos de prueba

**ADM-UC-350** (entrar según el rol) y **ADM-UC-351** (trabajar en las pantallas) quedaron **validados el 2026-12-28**. La prueba de navegador ya corre, los `.feature` se generaron desde el catálogo y su ayuda está en el manual de Administración, sección «Consola: Conocimiento (Faustino y curaduría)». Las dudas se resolvieron así: el súper usuario entra como curador también en producción; se mantiene el perfil «Usuario» con el rol en las precondiciones y no se agrega un perfil nuevo; ADM-UC-351 cubre Temas y Curaduría, y Documentos (subir un archivo) queda para otro caso.

| Punto | Dónde queda |
|---|---|
| Pantallas del experto y del curador; usuario de un cliente; sin sesión | ADM-UC-350 |
| Súper usuario como curador (también en producción) | ADM-UC-350 |
| Envío al motor sin el código de seguridad | ADM-UC-350 |
| Alta y archivo de un tema; pestañas de Curaduría; tamaño de letra | ADM-UC-351 |
| Botón 🎓 Conocimiento en Tools | Pendiente de prueba automática específica |

## Condición para volver a `develop` (regla de Rodolfo del 2026-12-18)

1. Lo nuevo anda en la rama: la tabla de arriba más los bloques D y E del guion en el navegador.
2. **La batería actual de Administración sale igual que en `develop`** corrida sobre la rama (referencia de
   Pablo: 381 bien / 7 salteadas / 0 mal al 2026-12-18). La corre Pablo.

Recién entonces se une `traz-comp-adm` a su `develop`, se actualiza el puntero y se une `traz-tools`.

## Cierre (2026-12-23)

- Batería de Administración sobre la rama, en local: **395 pruebas, 382 bien, 13 salteadas, 0 mal** (1,5 h, en serie). Las 13 salteadas son 7 de interfaz de la copia (REQ-016) y 6 de las nuevas de Conocimiento por faltar los usuarios en el `.env`; la séptima nueva («sin sesión lleva al ingreso») pasa.
- La referencia del 18/12 (381/7/0) era anterior a REQ-018 y a las 7 pruebas nuevas; la referencia actualizada es 382/13/0.
- Correcciones que hicieron falta: `traz-comp-adm` #25 (`Contexto` carga la configuración de Conocimiento también desde Tools) y #26 (modal de Planes con scroll, ADM-UC-051); `traz-tools` #752 (ADM-UC-010 usa `main/adduser`) y #753 (ADM-UC-013 lee el correo por IMAP; mail.tm quedó sin dominios).
- Uniones: #25 y #26 al `develop` de `traz-comp-adm`; #752 y #753 al `develop` de `traz-tools`; puntero del submódulo en el `develop` del módulo. `traz-tools` #751 une REQ-020.

## Después

- Apagar la consola de DNATO: queda dentro de REQ-018, Etapa D.
- Cargar en `doctest/.env` de cada ambiente los usuarios `DOCTEST_<ENTORNO>_CONOCIMIENTO_{EXPERTO,CURADOR,CLIENTE}_{USER,PASS}`.
