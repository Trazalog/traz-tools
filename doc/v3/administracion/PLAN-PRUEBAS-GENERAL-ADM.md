# Diagnóstico de DocTest y plan general de pruebas — Módulo Administración (ADM)

> **Fecha:** 2026-12-16
> **Alcance:** módulo Administración (`traz-comp-adm`), requerimientos REQ-002 a REQ-017 y sus
> impactos en Tools/ núcleo (REQ-015, REQ-016 y REQ-017). Es el desarrollo al que se refiere la
> afirmación sobre “cada caso de uso con su DocTest”.
> **Nota de entorno (2026-12-16):** por indicación de Pablo, todo lo que antes decía «copia de DEMO» en este plan se realiza en el **entorno de desarrollo** (base de desarrollo, o una copia de desarrollo, con acceso por `psql`). DEMO y producción quedan aparte del cierre de cada requerimiento (guía 1.8).
> **Supuesto mío, de sentido común:** “todo lo desarrollado” significa todo el catálogo ADM
> (`doctest/catalogo/adm/`, 86 casos de uso). Si también hay que incluir REQ-019 (marca por
> dominio), alcanza con agregar su verificación de humo al final del plan.

---

## 1. Respuesta corta

**La afirmación es incorrecta.** No es cierto que:

1. **para cada caso de uso** se haya generado su DocTest completo (con ayuda y prueba automática);
2. **al finalizar el desarrollo** se hayan ejecutado todas esas pruebas;
3. **todas hayan sido exitosas**.

Hay avances reales y muchas pruebas verdes parciales, pero el estado del repositorio no respalda la
afirmación en su totalidad. Abajo está la evidencia y después el plan para cerrar la brecha.

---

## 2. Evidencia de por qué la afirmación es incorrecta

### 2.1 El catálogo tiene 86 casos de uso, pero falta cobertura derivada

Estado del catálogo `doctest/catalogo/adm/` al 2026-12-16:

| Concepto | Cantidad | Detalle |
|---|---:|---|
| Casos de uso ADM | **86** | ADM-UC-001 a ADM-UC-292 (los números salteados son rangos reservados) |
| Casos `validado` | **84** | pueden generar derivados |
| Casos `borrador` | **2** | ADM-UC-134 y ADM-UC-135 (menús/M-4), todavía sin validar por el PM |
| Casos con `derivados.test_e2e` declarado | **72** | de los 84 validados |
| Casos validados **sin** `derivados.test_e2e` | **12** | ver tabla siguiente |
| Casos con `derivados.feature` declarado | **0** | el generador crea `.feature` por estado `validado`, pero no se regeneró para ADM |
| Archivos `.feature` de ADM existentes | **14** | solo REQ-002 a REQ-004 (ADM-UC-001 a 035); faltan los demás |
| Casos con `derivados.ayuda` declarado | **0** | ningún caso ADM deriva a una ayuda |
| Manuales de ayuda de ADM | **0** | `doctest/ayudas/src/` solo tiene `alm`, `dnato`, `man` y `pan`; `ayuda/` no tiene manual de ADM |

**Casos validados sin prueba declarada (12):**

| Requerimiento | Casos | Qué pasa hoy |
|---|---|---|
| REQ-009 (menús) | ADM-UC-130, 131, 132, 133 | existen los `.spec.ts` y tienen etiquetas `@adm`, pero los YAML **no declaran** `derivados.test_e2e` |
| REQ-010 (plan y pedidos) | ADM-UC-150, 151, 152, 153, 154 | existen los `.spec.ts`, pero los YAML **no declaran** `derivados.test_e2e` |
| REQ-011 (cuota del agente) | ADM-UC-170, 171, 173 | **no existe spec ni etiqueta** que los cubra; solo hay spec para 172, 174 y 175 |

**Otros problemas de trazabilidad:**

- El spec `ADM-UC-250-255.formularios.spec.ts` existe y prueba los seis casos, pero **no tiene la
  etiqueta `@ADM-UC-250` a `@ADM-UC-255`** (solo menciona los IDs en los títulos). Buscar por
  etiqueta de caso no encuentra esos casos.
- El spec `ADM-UC-290-292.formularios-globales.spec.ts` tiene etiqueta `@ADM-UC-290`, pero **no
  tiene `@ADM-UC-291` ni `@ADM-UC-292`**; 291 y 292 sí aparecen en algunos títulos, pero no como
  etiqueta formal.
- ADM-UC-134 y ADM-UC-135 están en `borrador` y sus specs son solo `test.fixme(...)` (marcados
  para no ejecutarse). Mientras sigan en borrador, el método de DocTest dice que **no pueden
  generar derivados**; por lo tanto, tampoco se puede afirmar que “cada caso de uso” esté cubierto.
- `doctest/scripts/test-module.mjs` no incluye `adm` en la lista de módulos permitidos. Correr
  `npm run test:module -- adm` hoy es rechazado; hay que usar `--grep @adm` o agregar `adm` al
  helper.
- Los specs de prueba automática **no se generan solos** a partir del YAML: se escriben a mano
  (con sus page objects y fixtures). Los generadores de `doctest/generators/` producen
  `.feature` (`catalog-to-feature.ts`) y el sitio de ayudas (`build-ayudas.ts`), no los specs.
  Por lo tanto, “generar automáticamente los casos de prueba” tampoco es correcto como
  descripción del proceso.

### 2.2 No hubo una ejecución final completa en verde

No existe en el repositorio una corrida `full` o `casi-full` posterior al desarrollo de ADM que
demuestre que todo quedó en verde. Las últimas corridas completas versionadas son del
**2026-11-05** (`full` local) y **2026-11-11** (`casi-full` local), anteriores a la mayor parte de
ADM. Las corridas de ADM fueron parciales o filtradas por caso/requerimiento.

Resumen de las ejecuciones documentadas:

| Fecha | Requerimiento / alcance | Resultado real | Qué quedó pendiente |
|---|---|---|---|
| 2026-12-09 | REQ-013, prueba completa `--entorno local` | **Roja antes de ejecutar**: no inició sesión en BPM (MI/BPM locales caídos); 0 pruebas ejecutadas | Toda la prueba funcional E2E de REQ-013 |
| 2026-12-09 | REQ-013, pruebas de contrato ADM-UC-210 a 218 | **60/60 en verde** | No cubre la UI/pantallas; la suite completa sigue sin correr |
| 2026-12-09 | REQ-013, corrida local filtrada (más tarde) | 93 pasan, 2 salteadas, 0 fallan (95) | Corrida parcial, no suite completa |
| 2026-12-10 | REQ-014, ADM-UC-230 a 234 en local | **127 pasan, 2 en rojo, 1 salteada**; las 2 rojas eran por la carpeta compartida entre máquinas, no por el producto | Las 2 cargas reales de Artículos; el entorno de prueba no estaba completo |
| 2026-12-12 | REQ-014, cierre T11 ADM-230 a 234 | **115 pasan, 15 salteadas, 0 fallan** | Las 15 salteadas necesitan `ADMDataService` desplegado y MI local arriba |
| 2026-12-12 | REQ-015, ADM-UC-250 a 255 | **4/4 en verde** (con `DOCTEST_SALTAR_SESIONES=1`) | No se corrió `npm run doctest` completo; DEMO/producción no se probaron; regresión PAN no existe automatizada |
| 2026-12-12 | REQ-015, regresión ALM-UC-010 | **5/5 en verde** | No se corrió ALM-UC-011 ni la regresión completa |
| 2026-12-12 | REQ-016, ADM-UC-270, 271 y 272 | **78 pasan, 23 salteadas, 0 fallan** | Las 23 salteadas necesitan `psql` y base de desarrollo; el orden de migración no se corrió dos veces; no se corrió suite completa/regresión; en copia local quedaron 3 pruebas rojas por datos sin migrar (M-4 y menús) |
| 2026-12-15 | REQ-017, pruebas de contrato estáticas | **7/7 en verde** | — |
| 2026-12-15 | REQ-017, funcional local (`preparación` + ADM-UC-290 combos) | **2/2 en verde** | ADM-UC-291 y 292 funcionales y DNATO de alta no se corrieron (dependen del disparador v2.8.1.8 y del pase mínimo, no aplicados en TEST/DEV); regresión ALM-UC-010/011 y PAN no se corrió; no se desplegó nada |
| 2026-12-15 12:41 y 12:42 | Últimas corridas locales registradas | **0 pruebas ejecutadas** en ambas | No hay evidencia nueva en verde posterior |

**Datos clave que impiden decir “todas exitosas”:**

- **38 pruebas salteadas** en los cierres documentados de REQ-014 (15) y REQ-016 (23) no cuentan
  como verificadas: una prueba salteada no probó nada.
- **2 pruebas en rojo** en la corrida local de REQ-014 (aunque la causa fuera de entorno, no hay
  un resultado verde registrado para esos dos flujos).
- **3 pruebas en rojo** en la copia local de REQ-016 por datos sin migrar.
- **15 pruebas** de REQ-014 quedaron salteadas por falta de `ADMDataService` desplegado, y
  **23 pruebas** de REQ-016 por falta de `psql` y base de desarrollo.
- **REQ-013** no tiene una corrida funcional completa documentada en verde.
- **REQ-015, REQ-016 y REQ-017** no se probaron en el entorno de desarrollo; para REQ-017 ni siquiera
  se aplicaron sus cambios en desarrollo.
- **Los dos casos en borrador** (ADM-UC-134 y 135) no tienen prueba ejecutable real.
- **No hay manuales de ayuda** de ADM ni `.feature` de la mayoría de los casos.

> **Nota de verificación de este informe:** se intentó reejecutar `npm run validate:catalog` y
> `npm run typecheck` en esta máquina, pero el entorno de ejecución bloqueó la herramienta
> (`spawn EPERM` de esbuild/tsx). Los números de catálogo y cobertura de este informe salen de
> leer directamente los archivos `.yaml`, `.spec.ts`, `.feature` y de las corridas/documentos
> fechados anteriores (última validación documentada: **213 casos, 0 problemas**, 2026-12-15).

---

## 3. Repaso de cómo funciona DocTest (para generar casos y ejecutar pruebas)

### 3.1 Idea central

El **caso de uso** es la única fuente de verdad. Vive en:

```
doctest/catalogo/<modulo>/<ID>.yaml
```

Un caso **validado** por el PM puede tener derivados. Un caso en **borrador** o **obsoleto** no
genera nada (ni test, ni `.feature`, ni ayuda). El validador verifica reglas duras: esquema,
prefijo/módulo, que un borrador no tenga derivados, que los derivados declarados existan, y que
los ids no se repitan, entre otras.

De cada caso validado salen tres cosas:

| Derivado | Dónde vive | Cómo se obtiene | Quién lo escribe |
|---|---|---|---|
| Prueba automática | `doctest/tests/e2e/specs/<modulo>/<ID>.<nombre>.spec.ts` | **a mano**, siguiendo el caso y con la etiqueta `@<ID>` | el programador |
| Escenario para tester | `doctest/features/<modulo>/<ID>.<titulo>.feature` | **generado**: `npm run features -- <modulo>` | el generador |
| Ayuda de usuario | `doctest/ayudas/src/<modulo>/<manual>.html` + ancla | el HTML se escribe a mano; el sitio se arma con `npm run ayudas`; el YAML declara `derivados.ayuda` | el programador / generador |

Para declarar los derivados en el YAML:

```yaml
derivados:
  test_e2e: tests/e2e/specs/adm/ADM-UC-XXX.nombre.spec.ts
  feature: features/adm/ADM-UC-XXX.titulo.feature
  ayuda: ayudas/src/adm/manual_administracion.html#s01
```

> Ojo: el generador de `.feature` crea el archivo para todo caso validado, pero el YAML igual
> debe declarar los derivados que se quieran verificar y enlazar. El validador exige que todo
> derivado declarado exista.

### 3.2 Pasos para dar de alta o actualizar un caso

1. **Escribir/actualizar el YAML** en `doctest/catalogo/adm/` con:

   - `id`, `modulo`, `titulo`, `perfil`, `estado`, `version`, `origen`;
   - `fecha_validacion` si está validado;
   - `referencias_codigo`, `pantallas`, `precondiciones`, `flujo_principal`, flujos
     alternativos, validaciones, datos de prueba;
   - `dudas: []` si está validado (si hay dudas queda en `borrador` y **no** se programa ni se
     prueba todavía);
   - `derivados` cuando corresponda.

2. **Escribir el spec** (prueba automática) en `doctest/tests/e2e/specs/adm/` con:

   - la etiqueta `@adm` y la etiqueta `@ADM-UC-XXX` en el `test`/`describe`;
   - page objects en `doctest/tests/e2e/pages/adm/` (sin selectores sueltos dentro del spec);
   - datos de prueba con prefijo único (por ejemplo `DOC-REQ015-` + sello de tiempo) para no
     pisar datos reales y poder limpiar.

3. **Regenerar derivados:**

   ```bash
   cd doctest
   npm run features -- adm
   npm run ayudas
   ```

   `npm run features` vuelve a generar todos los `.feature` de casos validados del módulo
   (borra los de casos que ya no estén validados). `npm run ayudas` arma el sitio `ayuda/` en la
   raíz del repo; si se crea un manual nuevo en `ayudas/src/adm/` hay que declarar su ancla en
   los casos.

4. **Validar estáticamente:**

   ```bash
   cd doctest
   npm run validate:catalog
   npm run validate:catalog -- --diff-base origin/develop   # incluye la regla de versión
   npm run typecheck
   npm run test:list                                        # verifica que el spec carga y sus etiquetas
   ```

5. **Correr las pruebas** contra un entorno permitido (nunca producción):

   - una prueba puntual por etiqueta de caso:

     ```bash
     node scripts/pw.mjs --grep "@ADM-UC-250" --retries=0
     ```

   - un archivo puntual:

     ```bash
     node scripts/pw.mjs tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts
     ```

   - todo ADM (el helper de módulos todavía no lista `adm`; usar el grep o agregarlo):

     ```bash
     node scripts/pw.mjs --grep "@adm" --grep-invert "@quarantine|@ciclo|@preparar-entorno"
     ```

   - la corrida de “lo nuevo + regresión”:

     ```bash
     npm run doctest -- --entorno local
     ```

   - la corrida completa / con empresas nuevas (necesita la configuración de correo y datos de
     prueba):

     ```bash
     npm run doctest -- casi-full --entorno local
     npm run doctest -- full --entorno local
     ```

   - para ver el resultado de una corrida:

     ```bash
     npm run doctest:consola
     ```

6. **Leer el resultado y triagear:**

   - Estados que **no** son verdes: `falla`, `otro-punto`, `dejo-de-fallar`.
   - Un `error-conocido` solo se acepta si está anotado en `doc/hallazgos/REGISTRO.md` con su
     `H-NNN` y `debeFallarCon(/.../)` + `test.fail(true, 'H-NNN: ...')`.
   - Una prueba **salteada** no cuenta como cubierta: hay que eliminar la causa (falta de
     entorno, servicio, datos o `psql`) o dejarla documentada como test-gap.
   - Un fallo nuevo no se parchea editando el spec para que pase: se revisa si es un bug del
     sistema o si el caso quedó viejo, se corrige el caso/YAML o el código, y se registra el
     hallazgo.

7. **Guardar evidencia:**

   - Las corridas `full` y `casi-full` dejan `doctest/corridas/<id>/corrida.yaml` y capturas
     (versionables, sin secretos).
   - Las corridas locales sueltas quedan en `doctest/corridas/.locales/<id>/`.
   - En el PR/cierre va la salida real, la fecha y el resultado.

### 3.3 Entorno mínimo para correr pruebas funcionales

- Apache/PHP con el frontend de Tools apuntando al entorno local.
- WSO2 Micro Integrator local con el `.car` que tenga los DataServices vigentes
  (`ADMDataService.dbs`, `FRMDataService.dbs`, etc.) y las piezas de BPM/DNATO que use cada caso
  (para ingreso y regresión).
- Base PostgreSQL de prueba (local o TEST/DEV) con los scripts de base correspondientes
  aplicados.
- `doctest/.env` y/o `doctest/entornos/local.json` con credenciales de empresa 1, empresa 2,
  superusuario y, para Mantenimiento, usuario de AssetPlanner. **Nunca** commitear `.env`,
  contraseñas ni `entornos/*.json` reales.
- Para REQ-016 (migración) además: `psql` y la base del entorno de desarrollo (o una copia de desarrollo), con variables
  `DOCTEST_MIGRACION_COPIA=1`, `DOCTEST_MIGRACION_HOST`, `_USER`, `_PASSWORD`, `_DATABASE`
  (opcional `_PORT`, `_PSQL`) y `DOCTEST_MIGRACION_UI=1` si la interfaz apunta a la copia.
- Para REQ-017: entorno de desarrollo con REQ-015 aplicado y la versión v2.8.1.8 del disparador y del
  pase mínimo, además del DataService `FRMDataService` nuevo.

---

## 4. Plan general de pruebas de todo lo desarrollado (ADM)

### 4.1 Objetivo y criterio de cierre

**Objetivo:** llegar a una evidencia real, fechada y reproducible de que los 86 casos de uso ADM
están cubiertos según DocTest, las pruebas corren sin fallas nuevas y los bloqueos de entorno
están resueltos o explicitados.

**Criterio de “listo” (verde real):**

- Catálogo ADM validado: 86 casos sin problemas de esquema; los 2 borradores resueltos
  (validados u obsoletos) y con derivados coherentes.
- Los 84 casos validados (o 86 si se validan los dos pendientes) tienen `derivados.test_e2e`
  declarado y spec con etiqueta `@ADM-UC-XXX`.
- Todos los `.feature` de ADM regenerados y versionados (`npm run features -- adm`).
- Ayuda de ADM definida: manual(es) en `doctest/ayudas/src/adm/`, declarados en el catálogo y
  sitio `ayuda/` regenerado; o decisión del PM documentada de que ADM no lleva ayuda (hoy no hay
  ninguna).
- `validate:catalog`, `typecheck`, `test:list`, builds y controles estáticos en verde.
- Corrida funcional local de cada bloque de requerimiento: 0 fallas, 0 `otro-punto`, 0
  `dejo-de-fallar`; salteadas solo las que tengan motivo externo aprobado y documentado.
- Corrida `full`/`casi-full` en el entorno de desarrollo (local/DEV) en verde, con `corrida.yaml` guardado.
- Pruebas de REQ-016 y REQ-017 ejecutadas en el entorno de desarrollo con `psql` y
  evidencia real (no simulada).
- Verificación en el entorno de desarrollo; DEMO y producción quedan aparte (metodología 1.8) y la suite nunca apunta a producción.
- Hallazgos/test-gaps registrados en `doc/hallazgos/REGISTRO.md` con `H-NNN`; nada de rojo
  “tapado” con `test.fail` sin hallazgo.

### 4.2 Fase 0 — Saneamiento del catálogo y de los derivados (sin servidor)

| # | Tarea | Casos / archivos | Cómo se verifica |
|---|---|---|---|
| 0.1 | Resolver los dos borradores: validar o pasar a obsoleto ADM-UC-134 y 135; si se validan, sacar `test.fixme` y escribir la prueba real | `catalogo/adm/ADM-UC-134.yaml`, `135.yaml`, specs 134/135 | `validate:catalog`; decisión del PM registrada |
| 0.2 | Declarar `derivados.test_e2e` faltante en los YAML de menús y planes | ADM-UC-130 a 133, 150 a 154 | `validate:catalog`; los archivos apuntados existen |
| 0.3 | Crear pruebas para los tres casos de cuota sin spec | ADM-UC-170, 171, 173 | specs nuevos con etiquetas; `test:list` los muestra; pasan en local |
| 0.4 | Agregar etiquetas `@ADM-UC-XXX` faltantes en los specs combinados | `ADM-UC-250-255...` (las 6), `ADM-UC-290-292...` (291 y 292) y revisar los demás specs combinados | `test:list`/grep por cada etiqueta |
| 0.5 | Regenerar todos los `.feature` de ADM y revisar los que faltan | `npm run features -- adm` | 84 `.feature` de ADM (o los que correspondan tras 0.1) |
| 0.6 | ✅ **Hecho (2026-12-16)** — manual `manual_administracion.html` con 18 secciones; los 84 casos validados declaran `derivados.ayuda`; sitio regenerado | `doctest/ayudas/src/adm/` + `derivados.ayuda` + `npm run ayudas` | `ayuda/` contiene el manual de ADM y los casos validados lo declaran |
| 0.7 | Arreglar el helper de módulos para incluir `adm` (o dejar documentado el grep `@adm`) | `doctest/scripts/test-module.mjs` | `npm run test:module -- adm` corre o el reemplazo está documentado |
| 0.8 | Correr validaciones estáticas y build de APIs si hay cambios | `validate:catalog`, `typecheck`, `php -l`, PHPCompatibility, control de parámetros de `.dbs`, `./mvnw clean install` | Todo en verde; salida guardada |

**Salida de la fase:** catálogo ADM coherente y trazable, features regenerados, ayuda definida,
herramientas de ejecución listas.

### 4.3 Fase 1 — Pruebas estáticas y de contrato (rápidas, sin navegador ni servidor)

| Grupo | Casos / alcance | Qué prueba | Evidencia esperada |
|---|---|---|---|
| Contrato de cargas masivas | ADM-UC-230 a 234 (`ADM-UC-230-231.dataservice-cargas.spec.ts`, `ADM-UC-231-234.funcion-carga.spec.ts`, `ADM-UC-231-234.carga-escritura.spec.ts`, `ADM-UC-232.carga-asset.spec.ts`, `ADM-UC-233.carga-usuarios.spec.ts`, `ADM-UC-231.conversion-planilla.spec.ts`, `ADM-UC-230-234.permisos-rechazos.spec.ts`) | DataService, SQL, conversión, validaciones de permisos | 0 fallas |
| Contrato de REQ-016 | ADM-UC-270, 271, 272 (`ADM-UC-270.plan-completo.spec.ts`, `ADM-UC-271.control-migracion.spec.ts`, `ADM-UC-272.verificacion.spec.ts`) | scripts SQL, orden, guarda de producción, verificación | 0 fallas; guardas de producción en verde |
| Contrato de REQ-017 | ADM-UC-290 a 292 (`ADM-UC-290-292.formularios-globales.spec.ts`, 7 pruebas de contrato) | consulta `FRMDataService`, disparador v2.8.1.8, pase mínimo y rollback | 7/7 en verde |
| Controles de código | módulo ADM + DataServices + SQL | PHP 5.6/PHPCompatibility, `php -l`, parámetros repetidos en `.dbs`, XML, build `./mvnw clean install` | 0 errores / BUILD SUCCESS |

**Comandos base (en `doctest/`):**

```bash
npm run validate:catalog
npm run typecheck
npm run test:list
node scripts/pw.mjs --grep "@ADM-UC-270|@ADM-UC-271|@ADM-UC-272" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-290|@ADM-UC-291|@ADM-UC-292" --retries=0
```

### 4.4 Fase 2 — Pruebas funcionales locales por requerimiento

Correr con la pila local completa (Apache + MI + base de prueba + `.env`/perfil) y con
`--retries=0` para ver fallas reales. Cada bloque debe terminar con 0 fallas y revisar las
salteadas una por una.

| Bloque | REQ | Casos | Specs / acción | Condición especial |
|---|---|---|---|---|
| A | REQ-002 a REQ-004 | 001-003, 010-014, 030-035 | specs existentes | pila local completa |
| B | REQ-005 a REQ-008 | 050-053, 070-072, 090-098, 110-119 | specs existentes | empresas/roles/permisos de prueba |
| C | REQ-009 | 130-135 | 130-133: agregar derivados y correr; 134-135: resolver borrador y correr en desarrollo con M-4 y la variable de menú | entorno de desarrollo con M-4 aplicado |
| D | REQ-010 | 150-154 | agregar derivados y correr | pila local + plan de prueba |
| E | REQ-011 | 170-175 | crear/probar 170, 171, 173; correr 172, 174, 175 | servicio de cuota disponible y base con períodos/consumos |
| F | REQ-012 | 190-192 | specs existentes | pila local |
| G | REQ-013 | 210-218 | specs existentes; cerrar el test-gap de ADM-UC-211 (recorrido real de acciones) | pila local; la corrida completa de esta tanda nunca se ejecutó |
| H | REQ-014 | 230-234 | correr todos los specs; desplegar `ADMDataService` local; resolver los 15 flujos salteados y las 2 cargas reales de Artículos | carpeta compartida accesible por la base / CSV del lado de la base; limpiar datos de prueba |
| I | REQ-015 | 250-255 | agregar etiquetas y correr los 4 tests; limpiar datos `DOC-REQ015-` | pila local con MI y base |
| J | REQ-016 | 270-272 | en el entorno de desarrollo: ejecutar el orden único (paso 0 + 22) **dos veces**, probar vuelta atrás; setear `DOCTEST_MIGRACION_*`; correr los 101 tests y las 23 salteadas | base de desarrollo con `psql`; aprobaciones 🔴 vigentes; nunca producción |
| K | REQ-017 | 290-292 | en el entorno de desarrollo con REQ-015 y v2.8.1.8 aplicados: correr el spec completo (14 tests: 7 contrato + 7 funcionales); correr DNATO-UC-002-005 y DNATO-UC-023 | entorno de desarrollo; requiere Tarea 0 confirmada en desarrollo/producción y pase mínimo aplicado |

**Orden sugerido de ejecución en el entorno de desarrollo:**

```bash
cd doctest
# 1. Lo que no necesita servicios caídos:
node scripts/pw.mjs --grep "@adm" --grep-invert "@quarantine|@ciclo|@preparar-entorno"

# 2. Por bloques, para aislar fallas:
node scripts/pw.mjs --grep "@ADM-UC-0" --retries=0          # REQ-002 a 008 (revisar patrón exacto)
node scripts/pw.mjs --grep "@ADM-UC-1[0-9]{2}" --retries=0  # REQ-009 a 011 (incluye rangos nuevos)
node scripts/pw.mjs --grep "@ADM-UC-2" --retries=0          # REQ-012 a 017
```

> Los `--grep` anteriores son orientativos: la forma segura es usar los IDs completos o los
> archivos de spec de cada bloque, sobre todo después de corregir las etiquetas.

### 4.5 Fase 3 — Regresión completa y cruce entre módulos

| Prueba | Casos / alcance | Cuándo | Evidencia |
|---|---|---|---|
| Regresión de ADM y módulos | suite completa local (`npm run doctest -- --entorno local`, o `casi-full`/`full` según datos) | después de Fase 2 y antes de cerrar | `corrida.yaml` versionado + resumen sin fallas |
| DNATO afectado por REQ-017 | alta de empresa `DNATO-UC-002-005`, alta desde administración `DNATO-UC-023`, registro/ingreso general | en desarrollo con v2.8.1.8 | 0 fallas nuevas |
| ALM afectado por formularios | `ALM-UC-010` (entrega contra pedido), `ALM-UC-011` (entrega directa) | en desarrollo con formularios globales | 0 fallas |
| PAN (sin specs automáticos hoy) | verificación manual de la pantalla de pañol + formulario de salida/checklist, o crear primer spec mínimo si el PM lo pide | junto con REQ-017 | checklist manual firmado / test-gap documentado |
| Tareas estándar/subtareas/etapas | ADM-UC-290 más combinaciones de tarea/subtarea/etapa | Fase 2/3 | 0 fallas |
| Otras regresiones (TAR/MAN) | suite `regresion` completa | antes de cerrar | 0 fallas nuevas |

Criterio de verde de la suite completa (según reglas del repo): no debe haber pruebas en
`falla`, `otro-punto` ni `dejo-de-fallar`; los `error-conocido` solo valen si están anotados con
`H-NNN`; cada `salteada` debe tener motivo y, si es por falta de entorno, queda como pendiente
del plan.

### 4.6 Fase 4 — Validación en el entorno de desarrollo y cierre

1. **Puerta previa (Tarea 0 de REQ-017):** confirmar en desarrollo (y en producción, en solo lectura, como referencia) que
   el disparador desplegado es la versión esperada (v2.8.1.7 con el bloque de clonado). TEST/DEV
   no sirve como referencia porque su disparador difiere y no tiene “Entrega Materiales” de la
   9000.
2. **Entorno de desarrollo:** aplicar REQ-015 y luego REQ-017 en el orden acordado:
   - scripts de base de REQ-015;
   - (vii) + (viii) juntos en una transacción (disparador v2.8.1.8 + pase mínimo);
   - (vi) DataService.
3. **Pruebas en desarrollo:** las de Fase 2 (REQ-016 101 tests y REQ-017 291/292 +
   DNATO de alta) y la regresión ALM/PAN pendiente.
4. **Vuelta atrás:** probar rollback de REQ-016 (M-3) y REQ-017 (pase mínimo) en una base de desarrollo
   descartable, con aprobación 🔴.
5. **Cierre en desarrollo:** aplicar en desarrollo los pasos del runbook de REQ-015 y el orden de REQ-017;
   correr smoke/regresión contra desarrollo (nunca contra producción) y guardar evidencia fechada.
6. **Producción:** solo cuando el PM lo autorice, con el mismo runbook y verificación de solo
   lectura; la suite automática no apunta a producción.

### 4.7 Fase 5 — Cierre documental y de ayudas

- Actualizar `doc/v3/STATE.md`, el `requerimientos/README.md` y los documentos de cierre con las
  fechas y resultados reales de las corridas.
- Guardar en el repo la evidencia de las corridas `full`/`casi-full` (sin secretos).
- Registrar hallazgos/test-gaps en `doc/hallazgos/REGISTRO.md`; no abrir issues por cuenta
  propia.
- Revisar que el manual de ayuda de ADM (si se define) esté publicado en `ayuda/` y que los
  casos lo declaren.
- Hacer una lista final de pendientes aceptados por el PM (por ejemplo, PAN sin specs, los dos
  casos de menú si se deciden obsoletos, etc.).

---

## 5. Matriz resumida de brechas y acción

| Brecha detectada | Casos / alcance | Acción en el plan | Fase |
|---|---|---|---|
| 12 casos validados sin `derivados.test_e2e` | 130-133, 150-154, 170-171, 173 | declarar derivados; crear specs faltantes (170, 171, 173) | 0 / 2 |
| 2 casos en borrador | ADM-UC-134, 135 | validar u obsoletar con el PM; sacar `test.fixme` si se validan | 0 / 2 |
| Etiquetas faltantes en specs | 250-255; 291-292 | agregar `@ADM-UC-XXX` a los tests | 0 |
| `.feature` incompletos | 70 casos validados sin feature | `npm run features -- adm` y versionar | 0 |
| Sin ayudas de ADM | 86 casos | ✅ Hecho (2026-12-16): manual de 18 secciones en `ayuda/`, declarado por los 84 casos validados | 0 |
| Helper de módulos sin `adm` | `test-module.mjs` | agregar `adm` o usar grep `@adm` documentado | 0 |
| 15 pruebas salteadas REQ-014 | 230-234 | desplegar DataService local y resolver carpeta compartida | 2 |
| 2 pruebas rojas REQ-014 | 230-234 (cargas reales) | correr con entorno/base que lea el CSV; verificar carga real | 2 |
| 23 pruebas salteadas REQ-016 | 270-272 | base de desarrollo con `psql` + variables `DOCTEST_MIGRACION_*` | 2 / 4 |
| Orden de migración no corrido dos veces | REQ-016 (23 pasos) | ejecutar en desarrollo con rollback y registrar | 4 |
| 3 pruebas rojas en copia local REQ-016 | 270/272 | migrar datos M-4/menús en base de desarrollo limpia o corregir caso si corresponde | 4 |
| Pruebas funcionales REQ-017 sin correr | 291, 292, DNATO alta | en desarrollo con REQ-015 + v2.8.1.8; correr spec completo | 4 |
| Regresión ALM/PAN pendiente | ALM-UC-010/011, PAN | correr ALM en desarrollo; PAN manual o primer spec mínimo | 3 / 4 |
| Suite completa final sin evidencia | todo | `npm run doctest` / `full` en desarrollo; guardar `corrida.yaml` | 3 / 4 |
| Verificación de REQ-015/016/017 en desarrollo | todo lo desarrollado | runbook aplicado en desarrollo; producción aparte con aprobación | 4 |

---

## 6. Riesgos y bloqueos conocidos

- **Prohibido apuntar la suite a producción:** `config/apps.ts` lo rechaza; las pruebas de copia
  además tienen guarda propia. Respetarlo en todas las fases.
- **Las pruebas escriben datos:** las funcionales crean usuarios, formularios, empresas y cargas
  con prefijos `DOC-...`; limpiar o usar copia descartable. No correr `@alta-empresa` contra desarrollo
  sin necesidad.
- **El entorno de desarrollo puede no ser alcanzable desde la máquina del agente** (`10.142.0.11` no respondía en
  pasadas anteriores). Planear las pruebas que usan `psql` con una máquina que tenga acceso a la base de desarrollo.
- **La base de desarrollo tiene que tener el mismo estado que producción** para REQ-016/REQ-017: su disparador puede diferir y no tiene el formulario de la 9000. Verificarlo y actualizarlo en desarrollo antes de correr esas pruebas.
- **La pila local (Apache + MI + BPM) puede caerse** y hacer que la suite falle antes de
  ejecutar; verificar salud de la pila y del CAR desplegado antes de cada corrida.
- **Bloqueo del entorno de ejecución del agente:** en esta máquina `validate:catalog`/`typecheck`
  fallaron con `spawn EPERM` de esbuild; hay que correrlos en una terminal habilitada o en CI.
- **No mezclar arreglos ajenos:** cada hallazgo va al registro; los arreglos van en su PR/rama.

---

## 7. Anexo — Cómo se ejecuta una corrida completa paso a paso

```bash
# 0. Parado en la raíz del repo, verificar rama y estado
git checkout develop
git pull origin develop
git status

# 1. Validaciones estáticas (en doctest/)
cd doctest
npm run validate:catalog
npm run typecheck
npm run test:list

# 2. Pruebas de contrato rápidas (sin navegador/servidor)
node scripts/pw.mjs --grep "@ADM-UC-271|@ADM-UC-272" --retries=0
node scripts/pw.mjs --grep "@ADM-UC-290|@ADM-UC-291|@ADM-UC-292" --retries=0

# 3. Pruebas funcionales locales por caso/archivo (con pila local arriba)
node scripts/pw.mjs --grep "@ADM-UC-250" --retries=0
node scripts/pw.mjs tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts --retries=0

# 4. Suite de regresión local (lo nuevo + set de regresión)
npm run doctest -- --entorno local

# 5. Corrida completa con empresas nuevas (si el entorno lo soporta)
npm run doctest -- casi-full --entorno local
# o full, cuando haga falta cargar datos de mantenimiento/almacén

# 6. Revisar el informe y guardar evidencia
npm run doctest:consola
# El informe queda en doctest/corridas/<id>/corrida.yaml (versionar full/casi-full)

# 7. Pruebas de REQ-016 / REQ-017 en el entorno de desarrollo
# En .env (no commitear): DOCTEST_MIGRACION_COPIA=1, HOST, USER, PASSWORD, DATABASE, etc.
node scripts/pw.mjs --grep "@ADM-UC-270|@ADM-UC-271|@ADM-UC-272" --retries=0
```

**Recordatorio:** una corrida verde no es “todo probado”; es “todo lo que corrió y no se salteó
pasó”. Este plan apunta a que, al cerrar, no queden pruebas salteadas sin motivo, casos validados
sin derivados ni requerimientos marcados como hechos sin evidencia fechada de la corrida final.
