# REQ-016 · Tarea 8 — Cierre: revisar, correr el orden dos veces y abrir el PR

> **Fecha:** 2026-12-12 · **Repositorio:** `traz-tools` · **Rama:**
> `feature/req-016-administracion-migracion-completa` · **Estado:** **cerrado**, aprobado por Rodolfo y
> mergeado en `develop` ([traz-comp-adm#19](https://github.com/Trazalog/traz-comp-adm/pull/19) y
> [traz-tools#722](https://github.com/Trazalog/traz-tools/pull/722)) el 2026-12-14.
> **No se desplegó nada.**
>
> **Qué es:** la Tarea 8 del plan
> ([`REQ-016-administracion-migracion-completa.plan.md`](../../../requerimientos/REQ-016-administracion-migracion-completa.plan.md)).
> No es una tarea de código: revisa lo que dejaron las Tareas 1 a 7, corre la última verificación que se
> puede correr en esta máquina y deja anotado qué falta para cerrar el requerimiento.
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo las revise.

## Resumen para Pablo

- ✅ **Secretos:** no hay correos reales, contraseñas, tokens ni cadenas de conexión en los archivos nuevos
  ni en el diff. El script de REQ-004 conserva el texto `<CORREO_TOOLS_ADMIN>`.
- ✅ **Catálogo y tipos:** `npm run validate:catalog` → **213 casos, 0 problemas**;
  `npm run typecheck` → **sin errores**.
- ✅ **Última corrida DocTest:** ADM-UC-270, 271 y 272 → **78 pasan, 23 salteadas, 0 fallan**. Las 23
  salteadas son las que necesitan la copia de DEMO con `psql` (el mismo límite que las Tareas 1 a 7).
- ⛔ **No se pudo correr el orden completo dos veces:** esta máquina no tiene `psql` ni acceso a una copia
  de DEMO. No se simuló ni se inventó el resultado: queda pendiente para quien tenga la copia.
- ⛔ **No se corrió la suite completa ni la regresión:** Pablo pidió verificar solo los casos de esta
  tarea. Esa corrida única queda para el cierre definitivo, después de la copia.
- ✅ **Commit y PR:** commit `cf99a481` en la rama, [PR #722](https://github.com/Trazalog/traz-tools/pull/722) abierto y **mergeado en `develop`** el 2026-12-14, junto con [módulo#19](https://github.com/Trazalog/traz-comp-adm/pull/19) (`b5c3351`). El puntero del submódulo quedó en el `develop` del módulo.
- ✅ **Aprobación de Rodolfo:** el requerimiento y sus PRs quedaron aprobados por Rodolfo y mergeados. El script de M-3 se corre primero en una copia.
- ✅ **REQ-015 terminado:** su rama está unida a `develop` y `REQ-015-formularios.sql` (con su vuelta atrás) ocupa el paso 17 del orden; ya no hay scripts pendientes.
- ✅ **Decisión funcional resuelta:** Pablo aprobó la opción 1 para la visibilidad del plan "Completo"
  (columna `ofrecido` y filtrado de los listados comerciales en un requerimiento aparte). Por ahora el
  plan queda activo y visible; no se toca en REQ-016.

## Qué pedía la Tarea 8 y qué se hizo

| Lo que pide el plan | Estado | Evidencia |
|---|---|---|
| Revisar secretos (el correo del superusuario no queda en el repo) | ✅ Hecho | Búsqueda de correos en los archivos de REQ-016 y en el diff: **0 resultados**. `REQ-004-base-y-atributos.sql` conserva `<CORREO_TOOLS_ADMIN>`. `doctest/.env` está ignorado; `doctest/entornos/ejemplo.json` es el ejemplo. |
| `validate:catalog` | ✅ Hecho | **213 casos, 0 problemas** (159 validados, 52 borradores, 2 obsoletos). |
| El orden completo corrido **dos veces seguidas** en la copia (la segunda no cambia nada) | ⛔ No ejecutado | No hay `psql` en esta máquina ni acceso a la copia de DEMO. Se verificó el documento y los scripts por contrato (pruebas de ADM-UC-271); la corrida real sigue pendiente. |
| Última corrida DocTest | ✅ Hecho (alcance acotado) | ADM-UC-270: 31 pasan / 15 salteadas; 271: 27/4; 272: 20/4; **0 fallas**. No se corrió la suite completa ni `regresion`. |
| Abrir el PR a `develop` | ✅ Hecho y mergeado | [PR #722](https://github.com/Trazalog/traz-tools/pull/722) mergeado en `develop` el 2026-12-14, con [módulo#19](https://github.com/Trazalog/traz-comp-adm/pull/19) (`b5c3351`) unido primero. Aprobado por Rodolfo. |

## Cómo se verificó (solo esta tarea)

En `doctest/`, con el entorno local (`DOCTEST_ENV=local`) y `--retries=0`:

```text
node scripts/pw.mjs --grep "@ADM-UC-270" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-271" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-272" --retries=0
```

Resultado real:

| Caso | Pruebas | Pasan | Salteadas | Fallan |
|---|---|---|---|---|
| ADM-UC-270 | 46 | 31 | 15 | **0** |
| ADM-UC-271 | 31 | 27 | 4 | **0** |
| ADM-UC-272 | 24 | 20 | 4 | **0** |
| **Total** | **101** | **78** | **23** | **0** |

Las 23 salteadas son las que leen o miran la copia de DEMO (plan, empresas, auditoría, registro de la
corrida e informe): necesitan `psql`, `DOCTEST_MIGRACION_COPIA=1` y, para las de pantalla,
`DOCTEST_MIGRACION_UI=1`. El motivo queda escrito en el informe de Playwright.

Además:

- `npm run validate:catalog`: **213 casos, 0 problemas**.
- `npm run typecheck`: **sin errores**.
- Revisión del orden (`REQ-016-orden-ejecucion.md`): 23 ejecuciones (paso 0 + 22). Todos los scripts
  listados existen, incluidos `REQ-011-cuota-agente.sql` (paso 16) y `REQ-015-formularios.sql` (paso 17);
  no quedan pendientes. La regla del orden sigue diciendo parar y avisar si falta alguno.
- La puerta 🔴 del script de M-3 tiene la aprobación de Rodolfo confirmada por Pablo el **2026-12-12**;
  el documento de orden lo registra en la sección de aprobaciones.

## Por qué no hay una prueba DocTest nueva

La Tarea 8 **no asigna casos de uso** ni pide código nuevo: es una tarea de cierre (revisar, correr el
orden y abrir el PR). Su "prueba" es la **última corrida** de las pruebas que ya existen para los tres
casos del requerimiento, que es lo que se ejecutó. Crear un spec nuevo para una lista de control de
cierre sería una prueba de un documento, no del sistema, y no aportaría cobertura.

Tampoco se agregó ningún `data-testid` ni pantalla: REQ-016 no tiene pantallas nuevas.

## Decisiones menores tomadas (para revisar)

| Decisión | Por qué |
|---|---|
| **La "prueba" de la Tarea 8 es la última corrida de ADM-UC-270 a 272** | Es lo único que la Tarea 8 puede verificar sin código nuevo; los tres casos son los del requerimiento. |
| **No se corrió la suite completa ni `regresion`** | Instrucción explícita de Pablo ("verificá solo las pruebas de esta tarea; la suite completa se corre una sola vez al final"). Queda anotado como pendiente. |
| **No se simuló la corrida del orden** | Sin `psql` ni copia, cualquier resultado sería inventado. Se verificó por contrato y se dejó el pendiente con nombre y apellido. |
| **Commit y PR** | En el cierre no se hizo commit por instrucción de Pablo; después se abrió el PR #722 y, con la aprobación de Rodolfo, se mergeó en `develop` el 2026-12-14. |
| **Se completaron las métricas del plan y el estado del proyecto** | La Tarea 8 es el cierre; el plan pide llenar la tabla de métricas "al cerrar". |
| **Pablo aprobó la opción 1 para la visibilidad de "Completo"** | Agregar la columna `ofrecido` y filtrar los listados comerciales en un requerimiento aparte. Mientras tanto queda activo y visible. |

## Pendientes, en orden

1. ✅ **Aprobación del script de M-3** (`REQ-016-plan-completo.sql`): cumplida (Rodolfo, confirmada por
   Pablo el 2026-12-12).
2. **Copia de DEMO con `psql` y corrida del orden completo dos veces** (decisión de Pablo: se deja para
   cuando se despliegue en DEMO, no hace falta correrla en esta máquina). La segunda corrida no tiene que
   cambiar nada. Guardar la salida de cada paso y el informe de verificación fuera del repositorio.
   (REQ-015 ya está terminado y su script está en el paso 17.)
3. **Suite completa y `regresion`** cuando esté disponible la copia/DEMO del despliegue. Es la corrida que
   Pablo reservó para el final.
4. **Visibilidad de "Completo":** decisión resuelta (Pablo aprobó la opción 1); se implementa en un
   requerimiento aparte con la columna `ofrecido`.
5. ✅ **Mergeado:** el módulo ([PR #19](https://github.com/Trazalog/traz-comp-adm/pull/19), commit `b5c3351`) y Tools ([PR #722](https://github.com/Trazalog/traz-tools/pull/722)) están unidos a `develop`, con el puntero del submódulo actualizado. Aprobado por Rodolfo el 2026-12-14.
6. **Despliegue:** son **scripts SQL de base**, no pantallas, DataServices ni APIs. Se corren en cada
   ambiente con el documento de orden, su vuelta atrás y, para M-3, la aprobación de Rodolfo. Producción
   la corre Rodolfo o el especialista de infraestructura, nunca Pablo directo.

## Riesgos y test-gaps que hereda el cierre

1. **Las 23 pruebas contra la copia no se ejecutaron** (sin `psql` ni copia en esta máquina). Se
   completan con las variables `DOCTEST_MIGRACION_*`.
2. **"Correrlo de nuevo" y "Vuelta atrás" no se automatizan**: son operaciones que escriben la copia; se
   verifican manualmente en una copia descartable y con la aprobación 🔴.
3. **"Un script falla y se corta" y "sin el correo del superusuario"** no se pueden provocar contra la
   copia sin romperla: quedan como verificación manual del documento de orden.
4. **"No se mandan correos"** no se comprueba desde la base: se revisa en el ambiente con la casilla de
   los administradores.
5. **La comparativa de Plan no debe mostrar "Completo"**: hoy está activo y visible; el ocultamiento
   quedó aprobado para un requerimiento aparte. Si aparece, la prueba de la copia lo marca.
6. **La auditoría por empresa asume nombres de empresa únicos** en el `<select>`.
7. **La lista de 22 scripts en `ok`** asume que el ejecutor registra también el paso 0, el 21 y el 22.

## Métricas de la tarea (guía §2.15)

| Qué | Resultado |
|---|---|
| Intentos necesarios | 1 (sin corridas en rojo) |
| Escalamientos | 0 |
| Test-gap abiertos | 7 heredados de la Tarea 7 + la corrida real del orden y la suite completa pendientes |
| Devoluciones de Rodolfo | Sin observaciones: aprobado y mergeado el 2026-12-14 |
| Corridas de DocTest en rojo por esta tarea | 0 |
| Despliegues revertidos | 0 (no hubo despliegue) |

## Descripción usada en el PR #722 (mergeado)

```markdown
## Qué cambia
Cierra la migración completa de DNATO v3: plan "Completo" y plan base, empresas existentes al plan
"Completo" con auditoría y vuelta atrás, orden único de ejecución por ambiente, verificación final
"Ambiente listo" y pruebas DocTest.

## Por qué
REQ-016, casos ADM-UC-270, ADM-UC-271 y ADM-UC-272. Cierra lo que dejaron REQ-004 a REQ-015.

## Cómo lo verifiqué
[pegar la salida real de la corrida final: ADM-UC-270/271/272, suite completa y regresion]
```

Closes #NNN
