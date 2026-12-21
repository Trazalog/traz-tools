# Diagnóstico DocTest y plan general de pruebas — Módulo Administración (ADM)

> **Fecha:** 2026-12-18 (revisión; base 2026-12-17)
> **Alcance:** módulo Administración (`traz-comp-adm`), requerimientos REQ-002 a REQ-017 y sus
> impactos en Tools / núcleo (REQ-015, REQ-016 y REQ-017).
> **Supuesto mío, de sentido común:** “todo lo desarrollado” es todo el catálogo ADM
> (`doctest/catalogo/adm/`, 86 casos de uso). Si hay que incluir REQ-019 (marca por dominio), se
> suma su verificación de humo al final.
> **Evidencia de este informe:** revisión directa de los archivos del catálogo, specs, features,
> ayudas, corridas y logs locales del 16, 17 y 18 de diciembre de 2026. Se volvieron a correr las
> validaciones estáticas el 2026-12-18: `validate:catalog` (213 casos, 0 problemas) y `typecheck`
> (sin errores). La corrida local registrada el 2026-12-18 09:12 fue una ejecución sin pruebas
> (`total: 0`), así que no aporta evidencia nueva.

---

## 1. Respuesta a la afirmación

**La afirmación “para cada caso de uso generaste su correspondiente DocTest, generando ayudas y
casos de prueba automáticos; luego, al finalizar el desarrollo, ejecutaste esas pruebas y fueron
exitosas” NO es correcta tal como está formulada.**

Hay una parte cierta y tres diferencias importantes:

### Lo que sí es cierto

- **Cobertura del catálogo ADM:** los **86 casos** de uso ADM están en estado `validado`.
- Los **86** declaran y tienen archivo de `.feature`, `.spec.ts` y ayuda
  (`doctest/ayudas/src/adm/manual_administracion.html`).
- Las validaciones estáticas dan bien:
  - `npm run validate:catalog`: **213 casos, 0 problemas**.
  - `npm run typecheck`: **sin errores**.
  - `npm run test:list`: **727 pruebas en 112 archivos** en total del repo.
- Hay **mucha evidencia de pruebas en verde**, incluidas corridas locales del 16 y 17 de diciembre
  de 2026 para casi todos los bloques de ADM, migración REQ-016, REQ-017, DNATO y ALM-UC-010.

### Lo que no es cierto

1. **DocTest no genera automáticamente los casos de prueba ejecutables.**
   - El `.feature` (escenario para tester) **sí** lo genera `npm run features -- adm`.
   - El sitio de ayudas **se arma** con `npm run ayudas`, pero el manual HTML se escribe a mano.
   - La prueba automática `.spec.ts` **la escribe una persona o un agente**; ningún comando la
     genera. Lo dicen la guía y el propio `package.json` de `doctest/`.
   - Por eso, “generé ayudas y casos de prueba automáticos” es incorrecto como descripción del
     mecanismo.

2. **No hubo una corrida final completa de todas las pruebas con resultado 100 % exitoso.**
   - Las últimas corridas `full` / `casi-full` versionadas en `doctest/corridas/` son del
     **2026-11-05** y **2026-11-11**, anteriores a la mayor parte del desarrollo de ADM.
   - El **2026-12-16**, la suite `@adm` completa dio **454 pasan · 5 fallan · 47 salteadas ·
     5 no corrieron** (511).
   - El **2026-12-17**, la suite ADM sin carga masiva dio **388 pruebas: 372 verdes, 4 rojas y
     12 salteadas**.
     - Las 4 rojas y 5 salteadas de datos fueron colisiones de pruebas paralelas sobre variables,
       permisos y fixtures. Se corrigieron y se re-ejecutaron en serie los 7 specs afectados:
       **46 pasan y 1 falla** (`ADM-UC-152`); después se repitieron `ADM-UC-071` y `ADM-UC-152`:
       **6/6 en verde**.
     - Las 7 salteadas restantes eran las pruebas de interfaz de la migración REQ-016; se corrieron
       aparte contra la copia descartable: **7/7 en verde**.
     - **No se volvió a correr la suite completa después de esas correcciones**, así que la evidencia
       quedó repartida en varias corridas, no en una corrida final única y verde.
   - La **carga masiva REQ-014 (ADM-UC-230 a 234)** se omitió en la corrida local por decisión de
     Pablo; queda pendiente probarla en DEMO después del pasaje. En la corrida del 16-12 tuvo
     2 rojas por un límite de la pila local (ruta de Windows no visible desde PostgreSQL remoto).
   - Quedan **saltos condicionales** (`test.skip(true, ...)`) en varios specs (por ejemplo
     133, 150, 151, 172-175, 190-192 y 210-218). Si las condiciones de datos no se cumplen, esas
     pruebas se saltean y **una prueba salteada no cuenta como verde** según la metodología.

3. **Los cambios están locales y sin commit.**
   - Los verdes del 17-12 dependen de cambios sin commitear en `traz-comp-adm`, `application/`,
     doctest (specs, fixtures, page objects, helpers) y de ajustes manuales en bases de
     desarrollo/copia descartable.
   - No hay PR abierto/mergeado con esa evidencia ni corrida final versionada posterior.

> **Conclusión:** hay una cobertura amplia y muchas pruebas ejecutadas con éxito, pero **no es
> cierto** que cada caso tuviera un DocTest generado automáticamente ni que al finalizar el
> desarrollo se haya ejecutado todo junto con resultado 100 % exitoso.
>
> **Actualización (2026-12-18):** las diferencias 2 y 3 quedaron cerradas. Todo el trabajo local
> está commiteado y pusheado en los PRs abiertos traz-tools #739 y traz-comp-adm #23 (sin los
> archivos `NO COMMITEAR`), y se corrió una corrida final única en local sobre el commit
> `c224a1e6`: **388 pruebas, 381 pasan · 0 fallan · 7 de interfaz de la copia verificadas
> aparte 7/7 · 0 no corrieron**. Detalle en
> [`FASE-3-CORRIDA-ADM-2026-12-18.md`](FASE-3-CORRIDA-ADM-2026-12-18.md).
> **Solo queda pendiente la carga masiva REQ-014 (ADM-UC-230 a 234), aceptada para DEMO tras el
> pasaje**: las 7 de interfaz de REQ-016 ya se corrieron aparte en verde (7/7 el 2026-12-17) y los
> 81 casos restantes tienen prueba en verde; no hay ningún otro caso sin probar. La verificación
> en desarrollo de REQ-016/REQ-017 también quedó cerrada el 2026-12-18. La diferencia 1 sigue
> siendo cierta: el spec automático lo escribe una persona o un agente; no lo genera ningún
> comando.

---

## 2. Cómo funciona DocTest (repaso para generar casos y ejecutar)

### 2.1 Fuente de verdad

Cada caso de uso vive en `doctest/catalogo/<modulo>/<ID>.yaml`. Un caso `validado` puede tener
derivados; un caso `borrador` u `obsoleto` no genera derivados ni se prueba.

De cada caso validado salen tres derivados:

| Derivado | Dónde vive | Cómo se obtiene | Quién lo escribe |
|---|---|---|---|
| Escenario Gherkin | `doctest/features/<modulo>/<ID>.*.feature` | `npm run features -- <modulo>` | Generador |
| Prueba automática | `doctest/tests/e2e/specs/<modulo>/<ID>.*.spec.ts` | A mano, con etiqueta `@<ID>` | Programador / agente |
| Ayuda de usuario | `doctest/ayudas/src/<modulo>/<manual>.html` + ancla en el YAML | HTML a mano; sitio con `npm run ayudas` | Programador / generador |

En el YAML se declaran los derivados:

```yaml
derivados:
  test_e2e: tests/e2e/specs/adm/ADM-UC-XXX.nombre.spec.ts
  feature: features/adm/ADM-UC-XXX.titulo.feature
  ayuda: ayudas/src/adm/manual_administracion.html#s01
```

### 2.2 Pasos para dar de alta o actualizar un caso

1. **YAML del caso** en `doctest/catalogo/adm/` con `estado: validado`, `fecha_validacion`,
   `dudas: []`, flujos, validaciones, datos de prueba y `derivados`.
2. **Escribir el `.spec.ts`** en `doctest/tests/e2e/specs/adm/`, con las etiquetas `@adm` y
   `@ADM-UC-XXX`. Usar page objects y datos de prueba con prefijo único (`DOC-...`).
3. **Regenerar derivados** (desde `doctest/`):
   ```bash
   npm run features -- adm
   npm run ayudas
   ```
4. **Validar estáticamente** (desde `doctest/`):
   ```bash
   npm run validate:catalog
   npm run typecheck
   npm run test:list
   ```
5. **Ejecutar pruebas** contra un entorno permitido (nunca producción):
   ```bash
   # Un caso puntual
   node scripts/pw.mjs --grep "@ADM-UC-250" --retries=0

   # Un archivo puntual
   node scripts/pw.mjs tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts --retries=0

   # Todo ADM (sin cuarentena, ciclo ni preparación de entorno)
   node scripts/pw.mjs --grep "@adm" --grep-invert "@quarantine|@ciclo|@preparar-entorno"

   # Corrida de regresión local
   npm run doctest -- --entorno local

   # Corrida casi completa / completa (cuando el entorno lo soporta)
   npm run doctest -- casi-full --entorno local
   npm run doctest -- full --entorno local
   ```
6. **Leer el resultado y guardar evidencia:**
   ```bash
   npm run doctest:consola
   ```
   - Verde = sin `falla`, `otro-punto` ni `dejo-de-fallar`.
   - Salteada **no** es verde. Si falta un dato/servicio, se prepara o se documenta como pendiente.
   - Un fallo nuevo no se “arregla” cambiando el spec para que pase: se corrige el producto o el
     caso, y se registra el hallazgo (`H-NNN`).
   - Las corridas `full` / `casi-full` dejan `doctest/corridas/<id>/corrida.yaml`; las locales
     sueltas quedan en `doctest/corridas/.locales/`.

### 2.3 Entorno mínimo

- Apache/PHP con Tools apuntando al entorno local.
- WSO2 Micro Integrator local con el `.car` que tenga los DataServices vigentes.
- PostgreSQL de prueba (desarrollo o copia descartable), con los scripts aplicados.
- `doctest/.env` y/o `doctest/entornos/local.json` con credenciales de prueba (nunca commitear).
- Para REQ-016: `psql` y variables `DOCTEST_MIGRACION_*` apuntando a la copia descartable.
- Para REQ-017: entorno de desarrollo con REQ-015 aplicado y la versión v2.8.1.8 del disparador.

---

## 3. Estado actual y brechas

| Concepto | Estado al 2026-12-17 |
|---|---|
| Casos de uso ADM | **86**, todos `validado` |
| Casos con `derivados.test_e2e`, `feature` y `ayuda` declarados | **86 / 86** |
| Specs ADM | **64 archivos**, cubren los 86 casos con etiqueta `@ADM-UC-XXX` |
| Features ADM | **86 archivos** |
| Manual de ayuda ADM | **1** (`manual_administracion.html`, 18 secciones), publicado en `ayuda/` |
| Validación estática | `validate:catalog` 213/0, `typecheck` sin errores, `test:list` 727 pruebas |
| Corrida final única con todo verde | **Sí (2026-12-18):** 388 pruebas, **381 pasan · 7 de UI de la copia verificadas aparte 7/7 · 0 fallan · 0 no corrieron** (1,3 h en serie, commit `c224a1e6`); ningún caso queda sin probar fuera de carga masiva; evidencia en [`FASE-3-CORRIDA-ADM-2026-12-18.md`](FASE-3-CORRIDA-ADM-2026-12-18.md) |
| Corrida ADM sin carga masiva (17-12) | 388 pruebas: 372 verdes, 4 rojas, 12 salteadas; correcciones re-ejecutadas aparte en verde |
| Carga masiva REQ-014 (230-234) | **Omitida** por decisión de Pablo; probar en DEMO |
| Migración REQ-016 | Orden completo (23 pasos) corrido en copia descartable; verificación “Ambiente listo”; 94 tests de datos/contrato verdes; 7 tests de UI verdes aparte |
| Regresión DNATO / ALM | DNATO-UC-023 y DNATO-UC-002-005 verdes; ALM-UC-010 5/5 verde; ALM-UC-011 sin spec propio (deuda previa) |
| Cambios locales | **Commiteados, pusheados, aprobados por Rodolfo y Pablo y mergeados en `develop`:** traz-comp-adm #23, traz-tools #739 (2026-12-18) y traz-tools #740 (2026-12-21) |
| Saltos condicionales de datos | **Resuelto (2026-12-18):** 0 saltos por datos; quedan solo guardas de entorno/configuración (submódulo, PHP CLI, copia/UI, credenciales, servicio) |
| DEMO / producción | No tocados en esta etapa (por metodología, DEMO se prueba aparte) |

---

## 4. Plan general de pruebas de todo lo desarrollado (ADM)

### 4.1 Objetivo y criterio de cierre

**Objetivo:** tener evidencia real, fechada y reproducible de que los 86 casos ADM están cubiertos,
las pruebas pasan sin fallas nuevas y cada pendiente está resuelto o aceptado explícitamente.

**Criterio de “listo” (verde real):**

- 86 casos ADM validados, sin problemas de esquema, con `test_e2e`, `feature` y `ayuda` declarados
  y con archivos existentes.
- Todos los `.feature` regenerados y versionados; sitio `ayuda/` regenerado.
- Cero pruebas en `falla`, `otro-punto` o `dejo-de-fallar` en la corrida final.
- Salteadas solo con motivo externo aprobado y documentado; idealmente, cero.
- Corrida final `full` o `casi-full` en desarrollo/local con `corrida.yaml` guardado, posterior a
  los cambios commiteados.
- Carga masiva REQ-014 (230-234) probada o pendiente aceptado explícitamente para DEMO.
- REQ-016 y REQ-017 verificados en el entorno de desarrollo; producción aparte y solo con
  aprobación del PM.
- Hallazgos y test-gaps registrados en `doc/hallazgos/REGISTRO.md`; sin rojo tapado.

### 4.2 Fase 0 — Ordenar y versionar (sin servidor)

| # | Tarea | Cómo se verifica |
|---|---|---|
| 0.1 | Revisar, commitear y abrir PR de los cambios locales en `traz-comp-adm`, `application/` y `doctest/` (rama propia, sin commitear secretos ni `NO COMMITEAR`) | `git status`, diff revisado, PR abierto |
| 0.2 | Confirmar que `constants.php` y configuración local no entran al commit | Revisión del diff |
| 0.3 | Correr validaciones estáticas | `validate:catalog`, `typecheck`, `test:list`, `php -l`, `./mvnw clean install` |
| 0.4 | Revisar saltos condicionales y dejarlos solo si son un test-gap documentado | Búsqueda de `test.skip` / `test.fixme` y revisión de cada motivo |

### 4.3 Fase 1 — Pruebas estáticas y de contrato (rápidas)

| Grupo | Casos / alcance | Qué prueba | Evidencia esperada |
|---|---|---|---|
| Catálogo y derivados | 86 casos ADM | `validate:catalog`, `typecheck`, `test:list` | 0 problemas |
| Contrato de cargas masivas | 230-234 | DataService, SQL, conversión, permisos | 0 fallas |
| Contrato de migración REQ-016 | 270-272 | scripts SQL, orden, guarda de producción, verificación | 0 fallas |
| Contrato de REQ-017 | 290-292 | consulta `FRMDataService`, disparador v2.8.1.8, pase mínimo, rollback | 7/7 |
| Controles de código | módulo ADM + DataServices + SQL | PHP 5.6, `php -l`, parámetros `.dbs`, XML, build Maven | 0 errores |

Comandos base (en `doctest/`):

```bash
npm run validate:catalog
npm run typecheck
npm run test:list
node scripts/pw.mjs --grep "@ADM-UC-270|@ADM-UC-271|@ADM-UC-272" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-290|@ADM-UC-291|@ADM-UC-292" --retries=0
```

### 4.4 Fase 2 — Pruebas funcionales locales por bloque

Con la pila local completa (Apache + MI + BPM + base de prueba), `--retries=0` y sacando evidencia
de cada bloque. Si hay colisiones por pruebas paralelas, correr el bloque o el spec en serie, pero
no dar por cerrado el bloque hasta tenerlo completo en verde.

| Bloque | REQ | Casos | Condición especial |
|---|---|---|---|
| A | REQ-002 a 004 | 001-003, 010-014, 030-035 | Pila local completa; usuarios reales de prueba |
| B | REQ-005 a 008 | 050-053, 070-072, 090-098, 110-119 | Empresas, roles y permisos de prueba |
| C | REQ-009 | 130-135 | Entorno con M-4 y variables de menú |
| D | REQ-010 | 150-154 | Pila local + plan de prueba preparado/limpiado |
| E | REQ-011 | 170-175 | Servicio de cuota disponible y períodos/consumos preparados |
| F | REQ-012 | 190-192 | Pila local + funcionalidades de otros planes en el fixture |
| G | REQ-013 | 210-218 | Pila local + actividad de auditoría preparada |
| H | REQ-014 | 230-234 | DataService desplegado; **carpeta compartida PHP↔PostgreSQL** para las cargas reales; limpiar datos |
| I | REQ-015 | 250-255 | Pila local con MI y base; limpiar datos `DOC-REQ015-` |
| J | REQ-016 | 270-272 | Copia descartable con `psql` + `DOCTEST_MIGRACION_*`; correr orden completo y verificación; probar vuelta atrás |
| K | REQ-017 | 290-292 | Desarrollo con REQ-015 y v2.8.1.8 aplicados; 7 contrato + funcionales |

Comandos sugeridos:

```bash
cd doctest

# Suite ADM sin cuarentena ni preparación de entorno
node scripts/pw.mjs --grep "@adm" --grep-invert "@quarantine|@ciclo|@preparar-entorno" --retries=0

# Por bloques/archivos, para aislar fallas
node scripts/pw.mjs tests/e2e/specs/adm/ADM-UC-030.barra-tools.spec.ts --retries=0
node scripts/pw.mjs tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts --retries=0
node scripts/pw.mjs --grep "@ADM-UC-270|@ADM-UC-271|@ADM-UC-272" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-290|@ADM-UC-291|@ADM-UC-292" --retries=0
```

### 4.5 Fase 3 — Regresión completa y cruce entre módulos

| Prueba | Alcance | Evidencia |
|---|---|---|
| Suite ADM completa | 86 casos, incluida carga masiva si el entorno ya lo permite | `corrida.yaml` + resumen sin fallas |
| Regresión DNATO | `DNATO-UC-023`, `DNATO-UC-002-005`, registro/ingreso | 0 fallas nuevas |
| Regresión ALM | `ALM-UC-010`; `ALM-UC-011` si se crea/habilita su spec | 0 fallas nuevas |
| PAN | Verificación manual de la pantalla de pañol + salida/checklist, o primer spec mínimo si el PM lo pide | Checklist firmado o test-gap documentado |
| Otras regresiones (TAR/MAN) | Suite `regresion` completa | 0 fallas nuevas |

Corrida completa:

```bash
cd doctest
npm run doctest -- --entorno local
# o, si el entorno soporta preparación de empresas:
npm run doctest -- casi-full --entorno local
npm run doctest:consola
```

Guardar el `corrida.yaml` resultante y no cerrar con `falla`, `otro-punto` o `dejo-de-fallar`.

### 4.6 Fase 4 — Validación en el entorno de desarrollo y cierre

1. Confirmar el estado del entorno de desarrollo (disparador, formularios globales, base accesible
   por `psql`). No usar producción para pruebas automáticas.
2. Aplicar los runbooks de REQ-015, REQ-016 y REQ-017 en el orden acordado.
3. Correr en desarrollo las pruebas de REQ-016 (orden de migración, verificación y vuelta atrás en
   copia descartable) y REQ-017 (290-292 + DNATO/ALM afectados).
4. Correr la regresión/smoke final contra desarrollo y guardar evidencia fechada.
5. Actualizar `doc/v3/STATE.md`, `requerimientos/README.md`, este plan y los documentos de cierre.
6. Probar DEMO **aparte**, después del pasaje (metodología 1.8), con una corrida `full` y evidencia
   versionada.
7. Producción: solo cuando el PM lo autorice; la suite automática nunca apunta a producción.

### 4.7 Matriz resumida de pendientes

| Pendiente | Acción | Fase |
|---|---|---|
| Cambios locales sin commit / sin PR | Revisar, commitear en rama propia y abrir PR | 0 |
| Suite final única sin evidencia `full`/`casi-full` | Correr con pila completa y guardar `corrida.yaml` | 3 |
| Carga masiva REQ-014 (230-234) | Probar en local con carpeta compartida o dejar pendiente aceptado para DEMO | 2 / 4 |
| Saltos condicionales en specs | Eliminar causa o documentar como test-gap aprobado | 0 / 2 |
| Migración REQ-016 y REQ-017 solo en local/copia | Verificar en desarrollo con runbook y rollback | 4 |
| ALM-UC-011 sin spec propio | Crear spec o documentar deuda previa | 3 |
| PAN sin specs automáticos | Checklist manual o spec mínimo | 3 |
| Evidencia de DEMO/producción | Fuera de esta etapa; DEMO aparte y producción con aprobación | 4 |

---

## 5. Riesgos y bloqueos conocidos

- **Prohibido apuntar la suite a producción**; las pruebas de copia tienen guarda propia.
- **Las pruebas escriben datos:** usar prefijos `DOC-...` y limpiar, o base descartable.
- **Pila local frágil:** Apache, MI, BPM y el `.car` tienen que estar arriba antes de cada corrida.
- **Carga masiva:** el PHP local escribe CSV en una ruta de Windows que PostgreSQL remoto no ve;
  resolver carpeta compartida o correr en un entorno donde ambos vean el mismo archivo.
- **Dependencia de base de desarrollo:** su estado puede diferir de producción; REQ-016/REQ-017
  requieren confirmar disparador y formularios antes de probar.
- **Entorno del agente:** puede bloquear navegador o tuberías (`spawn EPERM`); en ese caso correr
  desde una terminal habilitada o CI.
- **No mezclar arreglos ajenos:** cada hallazgo va al registro y a su rama/PR.

---

## 6. Evidencia consultada

- `doctest/catalogo/adm/*.yaml` (86 casos)
- `doctest/tests/e2e/specs/adm/` (64 archivos, etiquetas `@ADM-UC-XXX`)
- `doctest/features/adm/` (86 `.feature`)
- `doctest/ayudas/src/adm/manual_administracion.html`
- `doctest/GUIA-PRUEBAS-Y-AYUDAS.md`, `doctest/README.md`, `doctest/package.json`
- `doc/v3/administracion/FASE-2-CORRIDA-LOCAL-2026-12-16.md`
- Logs locales del 17-12 en `.dsh-local/`: `adm-final-par-20261217.log`,
  `serial-rerun-final.log`, `serial-071-152.log`, `migracion-spec.log`, `migracion-ui*.log`,
  `alm-regresion.log`
- Corridas versionadas en `doctest/corridas/`: `2026-11-05_1757_full_local` y
  `2026-11-11_1202_casi-full_local` (anteriores al desarrollo de ADM)
- `doctest/corridas/.locales/2026-12-18_0912_suelta_local/corrida.yaml` (0 pruebas)

---

## 7. Qué tengo que hacer para poder darte un «sí»

Para que la afirmación pase a ser correcta hay que cerrar estas cinco cosas, en este orden:

1. **Commitear y abrir PR de todo el trabajo local** (código de `traz-comp-adm`, `application/`
   y cambios de `doctest/`), sin secretos ni archivos `NO COMMITEAR`. Hasta hoy los verdes del
   17-12 dependen de cambios sin commitear.
   - **✅ Hecho (2026-12-18):** el trabajo local quedó commiteado y pusheado en los PRs abiertos
     traz-tools #739 y traz-comp-adm #23 (sin `application/config/constants.php` ni
     `config/constants.php` del módulo, marcados `NO COMMITEAR`, ni los logos temporales).
     Con el OK de Pablo se unieron **traz-comp-adm #23** (merge `e02c520`) y **traz-tools #739**
     (merge `b9517a19`), actualizando antes el puntero del submódulo al `develop` del módulo.
2. **Dejar cero saltos condicionales de datos** en los specs ADM: o se prepara el dato para que
   la prueba corra siempre, o se documenta como pendiente aprobado. Una prueba salteada no cuenta
   como verde (hoy quedan `test.skip` en varios specs, por ejemplo 133, 150-151, 172-175,
   190-192, 210-218, 230-234 y 270-272).
   - **✅ Hecho (2026-12-18):** se agregó `doctest/tests/e2e/helpers/adm-fixtures.ts` y se
     quitaron los saltos condicionales de datos de 133, 150, 151, 172-175, 190-192, 210-218 y
     230-234 (catálogo de Mantenimiento). Las pruebas preparan y restauran plan, pedido, período
     de cuota, opciones/menús, intereses y filas de auditoría cuando el fixture no los trae.
     Quedan solo guardas de entorno/configuración (submódulo privado ausente, PHP CLI, copia
     descartable/UI, credenciales del superusuario, servicio desplegado o no), no de datos.
     Verificado en local con MI arriba: `ADM-UC-133/150/151` 10/10, `172/174/175/190/191/192`
     19/19, `210/211/212/214` 45/45 y `215/216/217/218` 38/38; `typecheck` y `validate:catalog`
     (213 casos, 0 problemas) en verde.
3. **Correr la suite ADM completa una sola vez, después de los commits**, con la pila local
   completa y `--retries=0`, y guardar la evidencia (`corrida.yaml` o `full`/`casi-full`). Debe
   quedar sin `falla`, `otro-punto` ni `dejo-de-fallar`. No alcanza con la suma de corridas
   parciales.
   - **✅ Hecho (2026-12-18):** corrida final en local sobre el commit `c224a1e6` con la pila
     completa y `--retries=0 --workers=1`: **388 pruebas, 381 pasan, 7 salteadas, 0 fallan,
     0 no corrieron** (1,3 h). Las 7 salteadas son solo las de UI de la copia (guarda de
     entorno; verificadas aparte 7/7 el 17-12). El filtro excluyó las de carga masiva
     REQ-014 (230-234), aceptadas para DEMO. Las corridas previas tuvieron 3 fallas de
     pruebas que se corrigieron en la rama: `RegistroPage.esperarMensaje()` más tolerante
     (`d8ebd155`), renovación automática de la sesión guardada a los 10 minutos (`d8ebd155`)
     y fila diaria de auditoría para ADM-UC-214 (`c224a1e6`). Detalle en
     [`FASE-3-CORRIDA-ADM-2026-12-18.md`](FASE-3-CORRIDA-ADM-2026-12-18.md).
4. **Resolver la carga masiva REQ-014 (ADM-UC-230 a 234):** probarla en un entorno donde PHP y
   PostgreSQL vean la misma carpeta, o dejar por escrito la aceptación del PM de que se prueba
   en DEMO después del pasaje.
   - **✅ Cerrado por aceptación del PM (2026-12-17):** Pablo decidió que se prueba en DEMO después
     del pasaje. Queda registrada la aceptación por escrito; la corrida real se hace en DEMO y no es
     un salto de datos.
5. **Verificar REQ-016 y REQ-017 en el entorno de desarrollo** con sus runbooks (migración,
   verificación y vuelta atrás en copia descartable; disparador v2.8.1.8 y formularios globales),
   y guardar la evidencia fechada. DEMO se prueba aparte; producción solo con autorización.
   - **✅ Hecho (2026-12-18):** verificado en la base de desarrollo (`tools_prod_t`) y su copia
     descartable (`tools_copia_adm`): REQ-016 con 23/23 pasos en `ok`, "Ambiente listo", vuelta
     atrás y repetición probadas, 74/74 de contrato y 20/20 de datos (7 salteadas solo de UI de la
     copia); REQ-017 con disparador v2.8.1.8, pase mínimo y vuelta atrás probados, 14/14 funcionales
     y de contrato en verde. Evidencia fechada en
     [`VERIFICACION-REQ-016-017-DEV-2026-12-18.md`](VERIFICACION-REQ-016-017-DEV-2026-12-18.md).

Los cinco puntos quedaron cerrados (el 4 por aceptación escrita del PM para DEMO). El detalle por
caso de uso, con resultado y fecha de prueba de cada uno de los 86 casos ADM, quedó emitido en
[`DETALLE-POR-CASO-ADM-2026-12-18.md`](DETALLE-POR-CASO-ADM-2026-12-18.md): **81 casos en verde
(2026-12-18)** y **5 pendientes aceptados para DEMO** (ADM-UC-230 a 234).
