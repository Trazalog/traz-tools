# REQ-031 · Prueba general en el servidor nuevo, con las bases de DEMO

## Objetivo

Requerimiento para comprobar que Tools completo, en PHP 8.5 y con el Micro Integrator, funciona **igual** que el DEMO
actual, y corregir lo que no. Lo lee Pablo para armar el plan con DeepSeek y Rodolfo para la revisión a mano y el visto
bueno. **No** muda las bases ([REQ-032](REQ-032-demo-nuevo-en-contenedores.md)). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-026 y REQ-030 |
| Origen | Tareas 5.1 a 5.4 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools`, `traz-comp-notificaciones` y los que haya que corregir |
| Riesgo | 🟡 Escribe en las bases de DEMO, que se comparten con el DEMO actual |
| Casos de uso | Todos |

---

## Qué tiene que hacer

### Paso 1 — Avisos al celular

- **Qué:** el módulo de notificaciones usa una copia vieja del cliente de Google. Actualizarla a una versión que ande en
  **5.6 y en 8.5**; si no existe una que cubra las dos, avisar a Rodolfo con las opciones **antes** de elegir.
- **Comprobación:** un aviso llega a un teléfono de prueba, mandado desde 5.6 y desde 8.5.

### Paso 2 — DocTest apunta al servidor nuevo

- **Qué:** sumar el ambiente `demo-nuevo` a `doctest/tests/e2e/config/apps.ts`, a `doctest.mjs` y a `.env.example`,
  con sus variables. El bloqueo de los dominios de producción **sigue igual**.
- **Comprobación:** en `doctest/`, `npm run doctest -- --entorno demo-nuevo --plan` muestra qué correría. Poner a
  propósito la dirección de producción en el `.env`: **se niega**.

### Paso 3 — La batería completa

- **Antes** 🔴: respaldo de las bases de DEMO, con aviso de día y hora. Mientras corre, nadie prueba en el DEMO actual.
- **Dónde:** terminal local, en `doctest/`.

| Orden | Comando | Verde es |
|---|---|---|
| 1 | `npm run recorredor -- --entorno demo-nuevo` | Ninguna pantalla con error que no esté en la referencia |
| 2 | `npm run doctest -- full --entorno demo-nuevo` | Termina |
| 3 | `npm run referencia:comparar -- <corrida>` contra `demo-php56-ei65.json` | **`0 diferencias`** |

- **Durante la corrida** se guarda el registro de errores de Tools y del integrador. **Un error en el registro con la prueba
  en verde también cuenta:** se explica o se corrige.
- **Velocidad:** comparar el tiempo de las 20 pantallas más usadas. Ninguna puede tardar más del doble que en DEMO 🔶.

### Paso 3b — Las pantallas después de la migración de Administración (REQ-016)

Hay 7 pruebas de `ADM-UC-270` que hasta ahora se saltearon siempre: miran en pantalla lo que deja la migración
de REQ-016 (plan «Completo» en el Portal, Inicio sin topes, Consola, auditoría y comparativa de planes). Necesitan
que Tools apunte a una base **ya migrada**, y eso recién pasa acá. Decisión de Rodolfo del 2026-12-28: se
ejecutan en este paso y tienen que dar verde. Las pruebas de base de REQ-016 ya pasaron sobre una copia.

- **Antes:** las bases de DEMO que usa `demo-nuevo` tienen corrido el orden de migración de REQ-016
  (`doc/v3/administracion/REQ-016-orden-ejecucion.md`, caso `ADM-UC-271`). Si no, se corre primero, con la
  aprobación 🔴 de Rodolfo que pide ese documento.
- **Dónde:** archivo `doctest/.env` de la máquina que corre la prueba (no se sube al repositorio). Se completan
  `DOCTEST_MIGRACION_COPIA=1`, `DOCTEST_MIGRACION_HOST`, `DOCTEST_MIGRACION_USER`,
  `DOCTEST_MIGRACION_PASSWORD`, `DOCTEST_MIGRACION_DATABASE` con la base de `demo-nuevo`,
  `DOCTEST_MIGRACION_UI=1` y `DOCTEST_EMPRESA1_NOMBRE`.
- **Ojo:** la prueba solo se conecta si el nombre de la base dice `copia`, `demo`, `test`, `local` o `staging`.
  Es la protección contra producción: si la base de `demo-nuevo` se llama de otra forma, se avisa a Rodolfo y no
  se toca la protección.
- **Comando** (terminal local, en `doctest/`):
  `node scripts/pw.mjs tests/e2e/specs/adm/ADM-UC-270-272.migracion-completa.spec.ts --project demo-nuevo`
- **Verde es:** 0 salteadas y 0 en falla en ese archivo.

### Paso 4 — Lo que DocTest no puede mirar

- **Quién:** Pablo prepara la planilla y hace la primera pasada; **Rodolfo hace la segunda**. En `doc/infra/revision-manual-demo-nuevo.md`,
  con una fila por punto: qué abrir, con qué usuario, qué tiene que verse, captura del DEMO actual, captura del nuevo.

| Qué mirar | Cuántos |
|---|---|
| Impresiones: remito, vale, comprobante de ajuste, movimiento interno, orden de trabajo, informe de servicio | Todas |
| Reportes con gráfico | Los que se usan de los 18 |
| Exportaciones a Excel y PDF: abrir el archivo | Todas |
| Códigos QR: leerlos **con un celular** | Uno por tipo |
| Subir y volver a abrir un archivo, una foto y un documento grande | En cada módulo que sube |
| Correos: registro, recuperar clave | Que lleguen y que el enlace ande |
| Avisos al celular | Uno |
| Aplicación móvil: ingreso y una operación, apuntada al servidor nuevo 🔶 | Lo que se use |
| Agentes (Quirqui, Kuntur): una consulta de cada uno | Responden con datos de la empresa correcta |
| Acentos y eñes en pantalla, impresión y Excel | |
| Fechas y horas | Hora de Argentina, igual que en DEMO |
| Marca Pirkai por su dominio | |

### Paso 5 — Corregir y repetir

- Cada diferencia es una tarea: causa, corrección, comprobación en 5.6 y en 8.5, nueva versión de la imagen, despliegue.
- **Después de cada tanda de correcciones se corre la batería completa**, no solo la prueba que fallaba.
- Si las correcciones se acumulan o una obliga a rehacer parte del plan, se para y se revisa el plan con Rodolfo.

### Paso 6 — Aislamiento entre empresas

- **Qué:** las pruebas que comprueban que una empresa no ve datos de otra, en todos los módulos, y además dos usuarios de
  empresas distintas trabajando **a la vez** en el servidor nuevo.
- **Comprobación:** ningún dato cruzado. **Si aparece uno solo, se frena todo** y se avisa a Rodolfo.

---

## Qué NO hace

- No prende las tareas programadas: las sigue corriendo el DEMO actual.
- No cambia el dominio del DEMO actual ni invita a usuarios.
- No acepta diferencias por cuenta propia.

## Puertas de aprobación 🔴

1. Día y hora de cada batería completa.
2. Cada diferencia que se acepte: Rodolfo, una por una.
3. **El visto bueno final de Rodolfo.** Sin eso no empieza REQ-032.

## Vuelta atrás

Apagar los contenedores. Si la corrida dejó mal los datos de DEMO, se restaura el respaldo del paso 3.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Quién usa hoy la aplicación móvil y qué versión? | Rodolfo | Si nadie la usa, se saca de la lista |

## Terminado cuando

- [ ] `0 diferencias` con la referencia, en **dos corridas completas seguidas**.
- [ ] Las 7 pruebas de pantalla de `ADM-UC-270` en verde, sin salteadas (paso 3b).
- [ ] La planilla de revisión manual está completa y firmada por Rodolfo.
- [ ] No hay errores sin explicar en los registros.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
