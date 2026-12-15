# REQ-016 · Tarea 5 — Orden único de ejecución

> **Estado:** implementada el 2026-12-12, **sin commit** (lo decide Pablo). Corresponde a la Tarea 5
> del plan (`requerimientos/REQ-016-administracion-migracion-completa.plan.md`) y cubre **ADM-UC-271**.
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo y Rodolfo
> las revisen. No reemplaza al plan: lo complementa.

## Qué se agregó

| Archivo | Qué es |
|---|---|
| `doc/v3/administracion/REQ-016-orden-ejecucion.md` | El orden único de ejecución por ambiente: qué se corre, en qué orden, con qué aprobación, dónde y cómo se vuelve atrás. |
| `doctest/tests/e2e/specs/adm/ADM-UC-271.control-migracion.spec.ts` | 14 pruebas de contrato nuevas de la Tarea 5, etiqueta `@ADM-UC-271`. Las 9 de la Tarea 1 siguen igual. |

No se tocó ningún script de REQ-004 a REQ-015, ni el submódulo `traz-comp-adm`, ni el DataService.
Tampoco se creó un script "ejecutor" nuevo: el control vive en el documento y en quien ejecuta.

## Qué tiene el documento

- **Lista completa:** el **paso 0** (control) más los **22 pasos numerados** del requerimiento, en tres
  bloques: estructura y funciones (M-1), datos (M-4 y M-3) y verificación (solo lectura).
- **Una fila por paso** con: script, requerimiento que lo definió, qué deja, aprobación o impacto,
  dónde se corre y su vuelta atrás.
- **Reglas del orden:** cada paso se registra en `seg.migracion_scripts`; si está `ok`, se saltea; se
  para en el primer error; si falta un script, también se para y lo dice; todos son repetibles; primero
  en una copia y después en el ambiente; el orden es el mismo en todos lados.
- **Ambientes:** copia de DEMO → DEMO → copia de producción → producción. En producción corre Rodolfo o
  el especialista de infraestructura, nunca Pablo directo.
- **Aprobaciones:** la puerta 🔴 de M-3 (Rodolfo aprueba antes de correr), las cargas M-2/M-6 de REQ-004
  aprobadas el 2026-11-24, los valores de M-7 que corrige Rodolfo y las decisiones de Pablo sobre las
  3 filas del catálogo y la función de Solicitantes.
- **Correo y variables:** el correo del superusuario (M-6) y los valores de M-7 van en una **copia
  temporal** que se borra al terminar; no quedan en el repositorio.
- **Vuelta atrás:** en orden inverso, con el archivo de cada paso; el control y las dos verificaciones
  no llevan; si una vuelta atrás falla, se restaura el respaldo.
- **Informe:** los pasos 21 y 22 son de solo lectura; el informe se guarda con fecha y ambiente **fuera
  del repositorio** y termina en "Ambiente listo" o "Ambiente no listo".

## Decisiones menores tomadas (para revisar)

1. **23 ejecuciones, no 22.** El requerimiento numera los scripts del 1 al 22 y llama "paso 0" al
   control. El plan dice "22 pasos". Se documentan **el paso 0 más los 22 numerados** para no perder el
   control y no desalinear la numeración del requerimiento. *Decisión mía, de sentido común; si Pablo
   prefiere contar 22 en total, hay que decidir cuál no se cuenta.*
2. **Una tabla por bloque** (paso 0, Bloque 1, Bloque 2, Bloque 3), con las mismas columnas. Se lee
   mejor que una tabla de 23 filas y respeta los bloques del requerimiento.
3. **El error se registra en una transacción aparte.** Si se registrara dentro de la transacción del
   script que falló, el `rollback` se llevaría la fila de error y se perdería el motivo. *Decisión mía.*
4. **Si falta un archivo, no se inventa una fila de control.** Se corta, se avisa y no se registra `ok`.
   El paso queda pendiente hasta que el archivo exista. *Decisión mía: una fila de un script que nunca
   corrió confundiría al revisor.*
5. **El script de verificación (paso 22) todavía no existe.** Lo entrega la Tarea 6. Hasta entonces el
   orden se para en ese paso y lo dice; no se considera terminado.
6. **El informe de verificación se guarda fuera del repositorio.** Puede tener correos y nombres de
   empresas; el repositorio solo lleva el documento y los scripts.
7. **Los datos de conexión de producción y DEMO son una referencia.** Se copian de
   `doc/infra/kpi-cron-refresh.md` (PostgreSQL 11, puerto 5434, `/usr/pgsql-11/bin/psql`). En una copia
   se usa el cliente y el puerto de esa copia, que pueden ser otros.
8. **No se creó un script "ejecutor" nuevo.** El requerimiento dice que el control vive en el ejecutor,
   no dentro de cada script; esta tarea es el documento. Los comandos, la consulta de control y el
   registro quedan escritos para que el ejecutor (manual o automatizado) los use.
9. **La vuelta atrás va en orden inverso y, si falla, se restaura el respaldo.** El requerimiento no
   fija el orden de la vuelta atrás; invertir el orden evita dejar objetos dependientes colgados.

## Cómo se verificó (solo esta tarea)

- `node scripts/pw.mjs --grep "@ADM-UC-271"` en `doctest/`: **23 pasan, 0 fallan** (1,1 min).
  Son las **14 pruebas nuevas** de la Tarea 5 más las **9 de la Tarea 1**, que llevan la misma etiqueta;
  incluye el ingreso previo de las empresas de prueba del entorno local.
- `npm run typecheck`: **sin errores**.
- No se corrió la suite completa (se corre una sola vez al final, Tarea 7) ni pruebas de otros casos.

## Pendiente (no ejecutado en esta máquina)

La Tarea 5 del plan pide la **lectura de Rodolfo**. La corrida real del orden completo, dos veces
seguidas en una copia, corresponde a la **Tarea 7**; en esta máquina no hay `psql` ni acceso a la copia.
Además:

> **Actualización (2026-12-12):** REQ-015 ya está terminado y unido a `develop`, y su script
> `REQ-015-formularios.sql` (con su vuelta atrás) está en el paso 17; el orden ya no tiene scripts
> pendientes. El script de M-3 (paso 20) tiene la aprobación de Rodolfo confirmada por Pablo el
> 2026-12-12. Lo único que queda es la corrida real en una copia con `psql`.

> ⚠️ La prueba DocTest es de contrato (lee el documento y los nombres de los scripts), igual que las de
> las Tareas 1 a 4. La corrida real contra la base se completa con la copia del ambiente, la Tarea 6 y
> la aprobación de Rodolfo.
