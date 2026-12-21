# Fase 3 — Corrida completa ADM en local (2026-12-18)

> **Rama:** `fix/adm-cierre-pendientes-doctest` · **Commit:** `c224a1e6` · **PRs:** traz-tools #739 y traz-comp-adm #23
> **Comando base:** `node scripts/pw.mjs --grep "@adm" --grep-invert "@quarantine|@ciclo|@preparar-entorno|@ADM-UC-23[0-4]" --retries=0 --workers=1`

## Resultado final (tercera corrida, 2026-12-18)

| Concepto | Resultado |
|---|---|
| Total de pruebas | **388** en 57 archivos |
| Pasan | **381** |
| Fallan | **0** |
| Otro punto / no corrieron | **0** |
| Salteadas | **7** (solo pruebas de UI de la copia; guarda de entorno) |
| Duración | 1,3 h en serie (`--workers=1`) |
| `validate:catalog` | 213 casos, 0 problemas |
| `typecheck` | sin errores |
| `test:list` | 727 pruebas en 112 archivos |

La evidencia cruda de esta corrida quedó en el equipo local:
`.dsh-local/adm-final-20261218c.json` y `.dsh-local/adm-final-20261218c.log`
(no se versionan porque contienen datos del entorno). El resumen queda en este documento.

### Las 7 pruebas salteadas (mismo motivo, guarda de entorno)

Son las pruebas de interfaz de la migración REQ-016 que necesitan que Apache y el MI
apunten a la copia descartable (`DOCTEST_MIGRACION_UI=1`). En esta corrida la interfaz
apuntaba a la base de desarrollo, así que se saltearon con el motivo escrito. Se habían
verificado aparte 7/7 en verde el 2026-12-17 apuntando temporalmente la pila a la copia
(ver [`FASE-2-CORRIDA-LOCAL-2026-12-16.md`](FASE-2-CORRIDA-LOCAL-2026-12-16.md)):

- el Portal muestra "Plan Completo" en la cabecera;
- Inicio muestra lugares e IA sin tope;
- Funcionalidades: nada queda "de otros planes";
- Tools sigue mostrando el tablero con sus módulos;
- la Consola muestra la empresa en Completo y las nuevas en Free;
- la Auditoría de la empresa lista el cambio de plan con origen migración;
- el plan Completo no se ofrece en la comparativa de Plan.

No es un salto por datos: las 94 pruebas de datos/contrato de REQ-016 y las 7 de REQ-017
corrieron con la copia y dieron en verde.

### Entorno de la corrida

- Apache/PHP local con Tools apuntando al MI local (`HOST = http://localhost:8290`).
- WSO2 Micro Integrator local con el `.car` de la rama.
- Base de Tools de desarrollo (`tools_prod_t`) y copia descartable `tools_copia_adm`
  para las pruebas de migración, con `psql` y las variables `DOCTEST_MIGRACION_*`
  (sin escribir credenciales en el repositorio).
- `DOCTEST_MIGRACION_UI` vacía.
- Se excluyeron del filtro las pruebas de carga masiva REQ-014 (`ADM-UC-230` a `234`):
  por decisión de Pablo se prueban en DEMO después del pasaje (punto 4, aceptado).

## Historial de las tres corridas y correcciones

La primera corrida completa (1,2 h) dio **373 pasan · 2 fallan · 7 salteadas · 6 no
corrieron**. Las dos fallas no eran defectos del producto ni de los cambios del punto 2:

1. **ADM-UC-013** (enlace del correo de activación): `locator('body')` agotó 15 s
   esperando el cuerpo aunque el mensaje "Registro exitoso" ya estaba en pantalla.
   En aislamiento pasaba. Se endureció la lectura del mensaje en
   `RegistroPage.esperarMensaje()` para reintentar si la página está navegando.
2. **ADM-UC-290-292 preparación**: la sesión guardada de la empresa 2 se venció por
   inactividad (más de 24 minutos sin usarse en la corrida en serie) y entró a la
   pantalla de ingreso. Se agregó en el fixture de sesión (`auth.ts`) una renovación
   automática cuando la sesión guardada tiene más de 10 minutos.

La segunda corrida (commit `d8ebd155`) dio **380 pasan · 1 falla · 7 salteadas**:

3. **ADM-UC-214** ("lo que hizo un superusuario figura como Trazalog"): el armador del
   dato buscaba cualquier fila de auditoría del superusuario y ya existía una vieja que
   quedó fuera de la primera página del listado. Se cambió
   `asegurarActividadDeSuperusuario()` para asegurar una fila de auditoría *de hoy*
   (como ya hacen las otras acciones de la prueba).

La tercera corrida (commit `c224a1e6`) dio **381 pasan · 0 fallan · 7 salteadas · 0 no
corrieron**: es la evidencia final de arriba. Las tres correcciones quedaron commiteadas
en la rama de los PRs (`d8ebd155` y `c224a1e6`), junto con los cambios del punto 2
(`0750a605`).

## Qué queda pendiente (fuera de esta corrida)

- **Punto 4 — carga masiva REQ-014 (ADM-UC-230 a 234):** aceptado por el PM que se prueba
  en DEMO después del pasaje; falta resolver en un entorno donde PHP y PostgreSQL vean la
  misma carpeta.
- **Punto 5 — verificación en desarrollo de REQ-016 y REQ-017:** falta correr los
  runbooks en el entorno de desarrollo y guardar la evidencia fechada (la copia
  descartable ya se corrió en local).
- **Merge de los PRs:** traz-comp-adm #23 se une primero y después traz-tools #739; espera
  la aprobación explícita de Rodolfo (botón Approve). No se mergeó nada en esta etapa.
- **DEMO y producción:** no se tocaron (metodología 1.8: DEMO se prueba aparte).

## Actualización (2026-12-21)

- **Único pendiente: carga masiva REQ-014 (ADM-UC-230 a 234)**, aceptada por el PM para probar en
  DEMO después del pasaje.
- Las **7 pruebas de interfaz de REQ-016 no son un salto ni un caso sin probar**: se corrieron
  aparte apuntando la interfaz a la copia descartable y dieron **7/7 en verde el 2026-12-17**
  (5/5 + 2/2 de repetición; logs `migracion-ui.log` y `migracion-ui2.log`). Los otros **81 casos
  ADM tienen prueba en verde**; fuera de carga masiva no queda ningún caso sin probar.
- El punto 5 (verificación en desarrollo de REQ-016/REQ-017) y la unión de los PRs #23 y #739
  quedaron cerrados el 2026-12-18; ver
  [`VERIFICACION-REQ-016-017-DEV-2026-12-18.md`](VERIFICACION-REQ-016-017-DEV-2026-12-18.md) y
  [`PLAN-PRUEBAS-GENERAL-ADM.md`](PLAN-PRUEBAS-GENERAL-ADM.md).
- Los PRs #23, #739 y #740 quedaron aprobados por Rodolfo y Pablo y mergeados en `develop`
  (el #740 el 2026-12-21). No queda ningún pendiente de aprobación; solo la carga masiva REQ-014
  aceptada para DEMO.
