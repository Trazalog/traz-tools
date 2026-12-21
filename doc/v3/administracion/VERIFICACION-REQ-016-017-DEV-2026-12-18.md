# Verificación de REQ-016 y REQ-017 en el entorno de desarrollo (2026-12-18)

> **Alcance:** cierre del **punto 5** del [`PLAN-PRUEBAS-GENERAL-ADM.md`](PLAN-PRUEBAS-GENERAL-ADM.md).
> **Entorno:** base de desarrollo **`tools_prod_t`** en `10.142.0.13:5432` (PostgreSQL 11.18), con
> copia descartable **`tools_copia_adm`** en el mismo servidor, y Apache + WSO2 MI locales
> (`HOST = http://localhost:8290`) apuntando a la base de desarrollo.
> **No se tocó DEMO ni producción.** Tampoco se corrió la migración completa sobre `tools_prod_t`:
> las pruebas de migración se hicieron en la copia descartable, como pide el runbook.
> **Fecha de evidencia:** 2026-12-18.
>
> Los archivos crudos quedaron fuera del repositorio, en `.dsh-local/` (ignorado por git).

## 1. REQ-016 — migración completa (ADM-UC-270, 271 y 272)

### Estado de la copia descartable

- Se corrió el **orden único completo (paso 0 + 22 pasos)** en `tools_copia_adm`: **23 filas en
  `seg.migracion_scripts`, las 23 en `resultado = 'ok'`**.
- La copia tiene **158 empresas, 0 con `plan_id` nulo**; el plan **Completo** (`código = 'completo'`)
  existe y el plan base **Free** quedó con sus valores esperados.
- `REQ-016-verificacion.sql` (solo lectura) terminó en:
  **`RESULTADO | Ambiente listo | Ambiente listo`** (salida completa de 446 líneas en
  `.dsh-local/REQ-016-verificacion-dev-2026-12-18.txt`; puede tener correos y nombres de empresas,
  por eso no se versiona).

### Vuelta atrás y repetición (en copia descartable aparte)

Se clonó `tools_copia_adm` en una copia temporal `tools_copia_adm_rb_20261218` (creada con
`CREATE DATABASE ... TEMPLATE` y borrada al terminar) para probar la vuelta atrás sin tocar la copia
usada para la verificación:

| Comprobación | Resultado real |
|---|---|
| Empresas antes | 158 totales · 0 sin plan · 157 en Completo · 106 con auditoría de origen `migracion` |
| Correr `REQ-016-plan-completo-vuelta-atras.sql` | **106 empresas** vuelven a quedarse sin plan; 51 en Completo sin auditoría de migración **no se tocan**; el plan Completo sigue existiendo; las 106 filas de auditoría siguen |
| Repetir la vuelta atrás | Sale sin error y no cambia nada (idempotente: siguen las 106 empresas sin plan) |
| Volver a correr `REQ-016-plan-completo.sql` | Restaura **157 empresas en Completo y 0 sin plan** |

### Pruebas DocTest de REQ-016

Se corrieron contra `tools_copia_adm` (`DOCTEST_MIGRACION_COPIA=1`, sin `DOCTEST_MIGRACION_UI`):

- **Spec de datos** `ADM-UC-270-272.migracion-completa.spec.ts`: **20 pasaron · 7 salteadas ·
  0 fallaron** (2,6 min). Las 7 salteadas son las de interfaz de la copia (guarda de entorno que
  requiere `DOCTEST_MIGRACION_UI=1`; ya se habían verificado 7/7 el 17-12, ver
  [`FASE-2-CORRIDA-LOCAL-2026-12-16.md`](FASE-2-CORRIDA-LOCAL-2026-12-16.md)).
- **Specs de contrato** `ADM-UC-270.plan-completo`, `ADM-UC-271.control-migracion` y
  `ADM-UC-272.verificacion`: **74 pasaron · 0 fallaron** (1,3 min).
- Logs crudos: `.dsh-local/verif-req016-doctest-2026-12-18.log` y
  `.dsh-local/verif-req016-contrato-2026-12-18.log`.

## 2. REQ-017 — disparador v2.8.1.8 y formularios globales (ADM-UC-290, 291 y 292)

### Estado en la base de desarrollo (`tools_prod_t`)

- La función desplegada `core.configuracion_inicial_empresa_trg` es la de **v2.8.1.8**: su
  definición (`pg_get_functiondef`, 8.541 caracteres) contiene `form_id_alta`, `Global al alta` y
  `formularios_puntos_uso` (la misma definición está en `tools_copia_adm`).
- El punto de uso `formulario_entrega_materiales` tiene **`form_id_alta = 191`**.
- El formulario **191 "Entrega Materiales"** es **global** (`empr_id` nulo) y está **`publicado`**.

### Pase mínimo y vuelta atrás (en copia descartable aparte)

Probado sobre la copia temporal `tools_copia_adm_rb_20261218`:

| Paso | Resultado real |
|---|---|
| Estado inicial | `form_id_alta = 191`; formulario 191 global y publicado |
| Correr `formularios_globales_pase_minimo.sql` estando ya aplicado | No hace nada e informa "pase mínimo ya aplicado"; queda igual |
| Correr `formularios_globales_pase_minimo.rollback.sql` | `form_id_alta` queda vacío y el formulario 191 vuelve a la empresa **9000** |
| Volver a correr `formularios_globales_pase_minimo.sql` | El formulario 191 pasa a **global publicado** y `form_id_alta` vuelve a **191** |
| Correr el pase una vez más | No hace nada (idempotente) |

### Pruebas DocTest de REQ-017

- Spec `ADM-UC-290-292.formularios-globales.spec.ts` contra la pila local + base de desarrollo:
  **14 pasaron · 0 fallaron** (13,8 min): 7 de contrato (consulta `getFormularios`, disparador y pase
  mínimo/vuelta atrás) y 7 funcionales (preparación, combos de tarea/subtarea/etapa, empresa sin
  propios, "Entrega Materiales" global y Global al alta, global no publicado, punto de pañol).
- Log crudo: `.dsh-local/verif-req017-adm-2026-12-18.log`.

## 3. Notas para el pasaje

- `tools_prod_t` **no** tiene corriendo el orden REQ-016 (no existe `seg.migracion_scripts` allí y
  conserva 109 empresas sin plan de 178). Eso es esperado: la migración se verifica primero en una
  copia y el pasaje a DEMO/producción lo define Rodolfo con su runbook.
- Los datos de prueba con prefijo `DOC-`/`DocTest` que dejan las pruebas funcionales quedan en la
  base de desarrollo, con el mismo criterio que el resto de DocTest.
- Punto 4 (carga masiva REQ-014, ADM-UC-230 a 234): sigue **aceptado por el PM** para probarse en
  DEMO después del pasaje; no se corrió en esta verificación.
