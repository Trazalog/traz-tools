# REQ-020 · Conocimiento en la Consola de Administración — Faustino y la curaduría salen de DNATO

## Objetivo

Requerimiento de la mudanza de las pantallas de Conocimiento (Faustino, documentos, temas, validación
cruzada, curaduría, conocimiento, opiniones y entrevista inicial) de la consola de Trazalog de DNATO al
módulo Administración (`traz-comp-adm`). Junto con [REQ-018](REQ-018-corte-dnato.md) permite dejar DNATO
en desuso y pasar a DEMO sin él. Lo leen Rodolfo, para aprobar, y Pablo, que revisa su módulo. **No**
cubre el motor de los agentes (no cambia) ni la configuración de cada servidor (REQ-018, Etapa D).

| Campo | Valor |
|---|---|
| Estado | **En construcción** — programado y probado en una rama aparte (`feature/req-020-conocimiento-en-consola` en `traz-comp-adm` y en `traz-tools`), propuestas en borrador. Falta la corrida de pruebas de Administración de Pablo |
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
| Diseño | **Marco** de la Consola de Pablo (barra lateral de 248 px, rojo `#E63327`, DM Sans, `data-testid="adm-…"`). El **contenido** de cada pantalla se mantiene como en DNATO (Bootstrap 3 y jQuery, tomados de `lib/bower_components` de Tools, solo en estas pantallas). Ver «Decisión de diseño» |

### Decisión de diseño (tomada para llegar a DEMO, a revisar)

El plan del 2026-12-18 decía rehacer las vistas sin Bootstrap. Para no frenar DEMO se hizo esto:
- **Marco nuevo**, igual al de la Consola: barra lateral, barra superior, colores y letra.
- **Contenido copiado** de DNATO: ~1.250 líneas de HTML y JavaScript ya probadas en la ronda de prueba
  manual (bloques D y E del guion).

Rehacer el contenido sin Bootstrap queda como mejora aparte si Rodolfo o Pablo lo piden.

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
| Capturas con Playwright (inicio, Entrevistas, Temas, Curaduría, Conocimiento, Entrevista inicial) | ✅ marco de la Consola y datos reales, sin errores de JavaScript |
| Sintaxis | ✅ `php -l` sin errores en PHP 5.6 y 8.5 |

**No probado:**
- El botón **🎓 Conocimiento** en la barra de Tools: el tablero de Tools da 500 en DEV por el 401 de
  WSO2 en las membresías de Bonita (REQ-018, hallazgo 1), con o sin este cambio.
- Entrevistas, cierre y aprobación con Faustino: llaman a la IA.

## Casos de prueba (para el catálogo, `ADM-UC-350` a `ADM-UC-359`, número a confirmar con Pablo)

| Caso | Qué se verifica |
|---|---|
| ADM-UC-350 | El experto ve las 4 pantallas del experto y no las del curador |
| ADM-UC-351 | El curador ve las 8 |
| ADM-UC-352 | El súper usuario entra como curador y ve también el enlace a la Consola |
| ADM-UC-353 | Un usuario de un cliente ve «No tenés acceso» y el motor responde 403 |
| ADM-UC-354 | Un envío al motor sin el código de seguridad se rechaza |
| ADM-UC-355 | Un tema se da de alta y se archiva desde Temas |
| ADM-UC-356 | El botón 🎓 Conocimiento aparece en Tools solo para quien tiene acceso |

## Condición para volver a `develop` (regla de Rodolfo del 2026-12-18)

1. Lo nuevo anda en la rama: la tabla de arriba más los bloques D y E del guion en el navegador.
2. **La batería actual de Administración sale igual que en `develop`** corrida sobre la rama (referencia de
   Pablo: 381 bien / 7 salteadas / 0 mal al 2026-12-18). La corre Pablo.

Recién entonces se une `traz-comp-adm` a su `develop`, se actualiza el puntero y se une `traz-tools`.

## Después

- Apagar la consola de DNATO: queda dentro de REQ-018, Etapa D.
- Pruebas automáticas `@ADM-UC-35x` en `doctest/`.
