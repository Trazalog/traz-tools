# Despliegue de la versión 3.5 «Agentes» — DEMO y después PRODUCCIÓN

## Objetivo

Qué es: el procedimiento, en orden, para pasar la versión 3.5 (los agentes de IA Quirqui, Kuntur y Faustino y todo lo que necesitan) **primero a DEMO, como ensayo general, y recién después a PRODUCCIÓN, en olas**. Para quién: el PM o quien ejecute el despliegue. Cuándo leerlo: antes de planificar la ventana de DEMO y otra vez antes de cada ola de producción. Qué NO cubre: cómo está construido el motor ([`AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`](../v3/AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md)), la operación diaria y el diagnóstico ([`doc/agente/instalar-y-operar.md`](../agente/instalar-y-operar.md)), ni la instalación desde cero de WSO2 en la nube ([`doc/v3/deployment-gcp.md`](../v3/deployment-gcp.md)). Este documento **ordena y une** esos procedimientos; cuando un paso ya está escrito en otro lado, lo enlaza en vez de copiarlo.

- **Estado:** borrador, 2026-12-17; actualizado el 2026-12-21. **Nada de esto se ejecutó todavía en DEMO ni en PRODUCCIÓN.**
- 🆕 **2026-12-21 — la unión ya está hecha:** `develop-v3.5` se unió a `develop` (#742), el tablero de indicadores igual a AssetPlanner (KPI-DISP-01) entró con la #745 y Dnato con su #62. La versión se arma **solo desde `develop`** (punto 4.1) y el tablero suma tres piezas (pasos 3, 3 bis y 4).
- **Base:** la rama `prueba/agentes` (igual a `develop-v3.5` más 9 commits de prueba), comparada contra `origin/master` (versión 2.5.1.17, del 2026-10-23) y `origin/develop`.
- **Supuestos:** lo marcado con 🔎 **es un supuesto o una recomendación propia**, no un dato verificado. Hay que confirmarlo antes de ejecutar.

---

## 1. Qué hay hoy y qué se suma

```mermaid
flowchart LR
  subgraph HOY["Lo que ya existe en cada ambiente"]
    PHP["Tools (PHP)"]
    DN["Dnato (login)"]
    EI["WSO2 de Tools<br/>(servicios de datos)"]
    PG["Base de Tools<br/>(PostgreSQL 11)"]
    BO["Bonita"]
  end
  subgraph NUEVO["Lo nuevo de la 3.5"]
    MOT["Motor de agentes<br/>(Python, puerto 8099)"]
    PGV["Base del motor<br/>(PostgreSQL 16 + pgvector)"]
    GW["Puerta de entrada de agentes<br/>(APIM + MI, mcp.cloudtrazalog.com)"]
    SI["Avisos al celular<br/>(Streaming Integrator)"]
    CRON["Tareas programadas<br/>(monitoreo, metas, mediciones)"]
  end
  PHP -->|"chat del panel"| MOT
  MOT --> PGV
  MOT -->|"pide datos con el permiso del usuario"| GW
  GW --> PG
  DN -->|"permiso de máquina por empresa"| MOT
  CRON --> MOT
  PG --> SI
```

| Pieza | ¿Nueva o cambia? | Riesgo para lo que ya anda |
|---|---|---|
| Motor de agentes + su base | **Nueva**, aparte de todo | 🟢 Bajo: si se cae, Tools sigue andando (ADR-A14) |
| Scripts de la base del motor (`db/agente/001` a `042`) | **Nuevos**, en una base aparte | 🟢 Bajo: no tocan la base de Tools |
| Esquemas `ntf` (avisos) y tablas nuevas de `kpi` en la base de Tools | **Nuevos**, pero `kpi_objetivos.sql` **reemplaza `kpi.publicar()`** | 🟡 Medio: toca el motor de indicadores del Tablero |
| Servicios de datos y APIs de WSO2 (`ToolsAPIProject`) | **Cambian** 7 servicios y la fachada MCP; 1 API nueva | 🟠 Alto: es núcleo, y el paquete se despliega todo o nada |
| Conector de Firebase | **Cambia** su respuesta ante error (antes 200, ahora 410/502) | 🟠 Alto: lo consume el envío de avisos de AssetPlanner |
| PHP de Tools: `constants.php`, `menu_helper.php`, `BPM.php`, `Admin.php` | **Cambian** | 🟠 Alto: es núcleo, y choca con lo que trae `develop` |
| Dnato: token de máquina, consola de Trazalog | **Cambian** | 🟡 Medio: el login tiene que seguir andando |
| Streaming Integrator para avisos al celular | **Nueva** instalación | 🟡 Medio: reemplaza al proceso viejo de AssetPlanner |
| Opción de menú del agente por rol | **Datos nuevos** | 🟢 Bajo: es el interruptor por empresa |

---

## 2. La estrategia de bajo riesgo

Cinco reglas, en este orden de importancia:

1. **Una sola versión, armada antes.** No se despliega la rama de prueba. Se arma una **rama de versión** (`release/v3.5.0`) que une `develop` (lo que corre en DEMO) con `develop-v3.5` (los agentes), se prueba completa en la máquina local y **esa misma versión, sin tocar**, va a DEMO y después a PRODUCCIÓN.
2. **Instalar apagado, prender después.** Todo se instala con los agentes **apagados** (sin la opción de menú asignada a nadie, sin tareas programadas). Primero se verifica que **lo de siempre sigue andando**; recién después se prende, primero para la empresa interna de Trazalog y después para una empresa piloto.
3. **Lo que se suma, antes que lo que se cambia.** Primero lo nuevo y aislado (motor, su base, esquemas nuevos). Después lo que cambia núcleo (WSO2, PHP), en una ventana corta y con foto previa del servidor.
4. **DEMO es el ensayo general.** Se ejecuta en DEMO **exactamente** este documento, se anotan tiempos y sorpresas, se corrige el documento, y recién con DEMO estable una semana 🔎 se agenda PRODUCCIÓN.
5. **Cada paso tiene su vuelta atrás escrita antes de ejecutarlo** (sección 8), y una **foto del disco** de cada servidor que se toca.

```mermaid
flowchart TD
  F0["Fase 0 — Preparación<br/>sin tocar ningún ambiente"] --> D["Decisiones del PM<br/>(sección 3)"]
  D --> F1["Fase 1 — DEMO<br/>ensayo general completo"]
  F1 --> G1{"¿DEMO estable<br/>1 semana?"}
  G1 -- no --> F0
  G1 -- sí --> O1["Ola 1 PROD — piezas nuevas y aisladas<br/>(motor, su base) — apagado"]
  O1 --> O2["Ola 2 PROD — núcleo<br/>(base de Tools, WSO2, PHP, Dnato) — apagado"]
  O2 --> G2{"¿Lo de siempre<br/>sigue andando?"}
  G2 -- no --> RB["Vuelta atrás<br/>(sección 8)"]
  G2 -- sí --> O3["Ola 3 PROD — prender<br/>empresa Trazalog → empresa piloto"]
  O3 --> O4["Ola 4 PROD — avisos al celular<br/>y tareas programadas"]
```

---

## 3. Decisiones que tiene que tomar el PM antes de DEMO

Sin estas respuestas no se puede escribir el paso exacto. Las que marcan 🔴 son de **arquitectura**: según `CLAUDE.md`, las define el PM en un taller, no se improvisan en el despliegue.

| # | Pregunta | Por qué importa | Recomendación 🔎 |
|---|---|---|---|
| **D1** 🔴 | **¿Dónde viven el motor y su base en DEMO y en PRODUCCIÓN?** | La base del motor necesita PostgreSQL 13+ con pgvector. El PostgreSQL de Tools es 11.18 y no lo tiene (`db/agente/README.md`). Los servidores de DEMO y PRODUCCIÓN son CentOS 7.9 (`doc/infra/kpi-cron-refresh.md`), donde instalar Python 3.12 no es simple | **Un servidor nuevo y chico por ambiente** (Rocky 9 o Debian 12), con el motor y su base adentro, en la red interna, sin dirección pública. Aísla el riesgo: no se toca ningún servidor que ya atiende clientes |
| **D2** 🔴 | **¿Qué puerta de entrada (APIM) usa cada ambiente?** | En DEMO y PRODUCCIÓN el motor va en modo `apim`, siempre. Hoy hay **un solo** APIM (`mcp-trazalog`, `mcp.cloudtrazalog.com`), y el paquete de WSO2 lleva adentro la dirección de **una** base (`deployment-gcp.md` §6.1-bis). No puede atender DEMO y PRODUCCIÓN a la vez | `mcp-trazalog` queda para **DEMO**. Para PRODUCCIÓN, **un clon** con la misma receta (ya previsto en ADR-011, `ambientes.md` §3.4) |
| **D3** 🔴 | **¿Cómo entra la consola de Faustino (Dnato) al motor?** | ADR-016 exige que pase por una ruta del APIM que valide el permiso, **nunca directo al motor**. Esa ruta **no existe** en el repo | Primera versión de PRODUCCIÓN **sin consola de Faustino** (queda en DEMO). Se habilita cuando exista la ruta |
| **D4** | **¿Avisos al celular en la primera ola?** | Necesitan el Streaming Integrator, que **no está instalado en DEMO ni en PRODUCCIÓN**, y el conector de Firebase **con la clave privada todavía en el repo** (Bloqueos de `STATE.md`) | **Dejar el celular para la Ola 4.** La campanita de Tools anda sin eso |
| **D5** | **¿Modelo pago y saldo en OpenRouter?** | Con los modelos gratuitos la respuesta tarda de 10 a 150 s (H-5) y no hay búsqueda en el conocimiento sin saldo (los modelos de vectorización son pagos) | Saldo cargado y modelo pago antes de prender la empresa piloto |
| **D6** | **¿Se mandó la revisión legal?** | `revision-legal.md`: «antes de ofrecer los agentes al primer cliente real» (aviso de medición, datos personales hacia OpenRouter, deslinde de responsabilidad) | **No bloquea instalar.** Sí bloquea la Ola 3 para un cliente real |
| **D7** | **¿Cómo se resolvió la numeración repetida `v2.8.1.8`?** | ✅ Resuelto al unir con `develop` (2026-12-21) | La de Administración (formularios globales) conserva `v2.8.1.8`; `kpi_metas_pedido_hito.sql` pasó a `v2.8.1.9` |
| **D8** | **Migración de `core.empresas.empr_id_mysql`** | La columna se usa en toda la cadena de identidad y **no tiene migración en ningún repo**; en TEST se agregó a mano. Está marcado como **bloqueante para PRODUCCIÓN** en `STATE.md` | Escribir la migración (idempotente: «agregar si no existe») en la Fase 0 |

---

## 4. Fase 0 — Preparación (no toca ningún ambiente)

**Dónde:** terminal local y GitHub. Nada de esta fase toca un servidor.

### 4.1 Armar la rama de versión

La rama de los agentes está **550 commits atrás de `develop`** (lo que corre en DEMO) y **43 atrás de `master`** (PRODUCCIÓN). Desplegarla tal cual **borraría** de DEMO: el submódulo `traz-comp-adm`, la consola de empresas y la cuota del agente (REQ-008 a REQ-019), la marca por dominio, y cambios de `ADMDataService`, `FRMDataService`, `toolsCOREAPI`, `toolsMANAPI` y `MANDataService`.

1. ✅ **Hecho el 2026-12-21:** la unión de `develop-v3.5` en `develop` (#742) resolvió los choques de abajo. Ahora solo se crea `release/v3.5.0` desde `origin/develop`, en la terminal local, en una copia aparte del repo `traz-tools`:

   ```
   git fetch origin && git checkout -b release/v3.5.0 origin/develop
   ```

   La tabla del punto 2 queda como registro de lo que se resolvió en la #742 (análisis en `doc/historial/agente/analisis-impacto-union-develop-y-adm.md`).

2. **Choques seguros en núcleo** (cada uno pide análisis de impacto aprobado por el PM, regla de `CLAUDE.md`):

   | Archivo | Qué choca |
   |---|---|
   | `application/config/constants.php` | `develop` envuelve `DNATO` con la marca por dominio y suma `ADM`; los agentes suman `AGE`, `REST_AGENTE`, `AGENTE_OAUTH_CLIENT_ID`, `AGENTE_DNATO_OAUTH` y `REST_MAN`. Hay que quedarse con **las dos cosas** |
   | `application/helpers/menu_helper.php` | `develop` trae su propio arreglo (#721) del mismo problema que H-16 de los agentes. Elegir uno, no mezclarlos |
   | `application/libraries/BPM.php`, `application/views/layout/Admin.php` | Cambios de los dos lados |
   | `ALMDataService.dbs`, `MANDataService.dbs`, `toolsMANAPI.xml` | Cambios de los dos lados |

3. **Submódulos (H-91):** unir traz-comp-bpm#11 y ddpe-tools-pro#248, y llevar `traz-comp-bpm` y `traz-comp-tareasestandar` a lo último. Sin eso, Planificación de Tareas no muestra los hitos del plan de Kuntur. Sumar `traz-comp-adm` a `.gitmodules` si no quedó.
4. **Dnato:** armar `release/v3.5.0` de `traz-comp-dnato` desde su `develop`, que desde el 2026-12-21 (#62) ya tiene la consola de Faustino y el ingreso por Bonita. 🔎 Confirmar antes que el #59 y el #60 (que estaban solo en `develop-v3`) también estén ahí.
5. Aplicar las decisiones D7 y D8 (renumerar el script de metas y escribir la migración de `empr_id_mysql`).
6. Etiquetar la versión **solo cuando pase el punto 4.4**: `v3.5.0-rc1`, después `rc2`, y así. A DEMO va siempre una etiqueta, nunca una rama que se mueve.

### 4.2 Piezas que faltan escribir en el repo

Detectadas al armar este documento. Sin ellas no se puede instalar el motor en un servidor:

| Falta | Dónde iría | Por qué |
|---|---|---|
| Unidad de servicio del motor (que arranque solo y se reinicie si se cae) | `deploy/agente/agente.service` | Hoy solo existe `./agente/dev.sh`, que es para desarrollo (`deployment-gcp.md` §8) |
| Script de instalación del motor (Python, entorno virtual, dependencias) | `deploy/agente/instalar-motor.sh` | Mismo motivo |
| Script que aplique `db/agente/` en orden y pare en el primer error | `deploy/agente/aplicar-esquema.sh` | Hoy es un bucle pegado a mano (`instalar-y-operar.md`, Parte 2) |
| `.env.example` completo | `.env.example` | No trae `AGENTE_AVISOS_URL`, `AGENTE_DNATO_TOKEN_URL`, `AGENTE_CLAVE_CREDENCIALES`, `AGENTE_FUENTES_DIR` ni `AGENTE_SINCRONIZAR_MINUTOS`, y trae `AGENTE_MCP_MODO=mi` (en DEMO y PRODUCCIÓN va `apim`) |
| SQL versionado de la opción de menú del agente | `_backend/database/scripts/versiones/<versión>/menu_agente.sql` | Hoy solo lo crea un script de prueba (`scripts/dev/agentes-prueba/preparar_prueba.py`). Debe crear la opción **sin asignarla a ningún rol** |
| Comando para crear el usuario curador de la base del motor | `db/agente/README.md` | Lo necesitan la curaduría, la sincronización y la agenda; no está escrito |
| Tabla del `db/agente/README.md` con 038 a 042 | ese README | Está desactualizada |
| El job `agente.agenda` en el instructivo | `instalar-y-operar.md` | Solo aparece en H-19 |

### 4.3 Armar los paquetes de WSO2 por ambiente

El paquete (`.car`) **lleva adentro** la dirección de la base y de Bonita del ambiente (`deployment-gcp.md` §6.1-bis). Se arma **uno por ambiente** desde la misma etiqueta, con el `deploy/gcp/.env.car` de ese ambiente, y se guarda con nombre que diga el ambiente (`ToolsAPIProject-v3.5.0-demo.car`, `...-prod.car`).

**Dónde:** terminal local, en `_backend/api/ToolsAPIProject/ToolsAPIProject`:

```
./mvnw clean install
```

### 4.4 Ensayo completo en la máquina local

Con la etiqueta candidata, en la máquina local: correr las pruebas automáticas (`./agente/dev.sh test`, `db/agente/tests/test-estructura.sql` y `test-aislamiento.sql`), la suite de punta a punta, y la [guía de prueba manual](../agente/guion-prueba-agentes.md). Lo que falle vuelve al punto 4.1.

### 4.5 Fotos de los servidores y respaldos (antes de cada ventana)

🔎 Recomendación: antes de tocar cada servidor, sacar una **foto del disco** desde la consola de Google Cloud o con Cloud Shell. Es la vuelta atrás más rápida si algo del núcleo sale mal. **Dónde:** Cloud Shell (consola web de Google Cloud):

```
gcloud compute disks snapshot <disco-del-servidor> \
  --zone=us-east1-b \
  --snapshot-names=<servidor>-antes-v350-<fecha>
```

Y además, **dónde:** SSH al servidor de la base de Tools del ambiente, un respaldo lógico de la base:

```
pg_dump -h <host-base> -U <usuario-dueño> -Fc -f /var/backups/tools-antes-v350-<fecha>.dump <base-tools>
```

---

## 5. Fase 1 — DEMO, el ensayo general

**Ambiente:** `demo.cloudtrazalog.com`. Según la documentación: Tools, Dnato, Bonita DEMO y base de prueba en `vm-demo-trazalog` (`10.142.0.11`); la puerta de entrada de agentes en `mcp-trazalog` (`10.142.0.18`). 🔎 Confirmar en qué servidor está la base de Tools de DEMO antes de empezar.

Orden general: **lo nuevo y aislado → núcleo → verificar que lo de siempre anda → prender**. Cada paso se verifica antes de pasar al siguiente. Anotar en cada paso la hora de inicio y de fin: sirve para estimar la ventana de PRODUCCIÓN.

### Paso 1 — Fotos y respaldos

Sección 4.5, para `vm-demo-trazalog`, `mcp-trazalog` y el servidor de la base de Tools de DEMO.

### Paso 2 — Servidor del motor y su base (según D1)

**Dónde:** SSH al servidor nuevo del motor de DEMO.

1. Instalar PostgreSQL 16 con pgvector y verificar que la extensión está disponible:

   ```
   psql -U postgres -c "SELECT name, default_version FROM pg_available_extensions WHERE name = 'vector';"
   ```

   Tiene que devolver una fila.
2. Crear la base y aplicar `db/agente/001` a `042` **en orden**, con el script del punto 4.2 (o el bucle de `instalar-y-operar.md` Parte 2, cambiando el rango a `001`-`042`). Paran en el primer error.
3. Crear el usuario del motor (`agente_orq`, con el rol `agente_app`, **nunca superusuario**: saltea el aislamiento entre empresas) y el usuario curador (rol `agente_curador`). Comando en `db/agente/README.md`.
4. Correr las dos pruebas de la base, como `agente_orq`:

   ```
   psql -h 127.0.0.1 -U agente_orq -d <base-agente> -v ON_ERROR_STOP=1 -f db/agente/tests/test-estructura.sql
   ```
   ```
   psql -h 127.0.0.1 -U agente_orq -d <base-agente> -v ON_ERROR_STOP=1 -f db/agente/tests/test-aislamiento.sql
   ```

5. Instalar el motor (Python 3.12, entorno virtual, la etiqueta del repo **completa**, porque lee `ayuda/` y `doctest/catalogo/`) y crear su `.env` **fuera del repo, con permisos 600**. En DEMO: `AGENTE_MCP_MODO=apim`, `AGENTE_MCP_URL` del APIM de DEMO, `AGENTE_ENTREVISTA_OBLIGATORIA_DESDE=0`, y **vacías** `AGENTE_AVISOS_URL` y `AGENTE_DNATO_TOKEN_URL` (apagan avisos y tareas programadas hasta el paso 9).
6. Arrancarlo como servicio y verificar, en el mismo servidor:

   ```
   curl -s http://127.0.0.1:8099/salud | python3 -m json.tool
   ```

   `problemas_config` y `prompt_bloques_sin_definir` tienen que estar **vacíos**.
7. **Red:** el puerto 8099 solo tiene que ser alcanzable desde el servidor de Tools de DEMO. Regla de cortafuegos de Google Cloud con origen el servidor de Tools; **sin dirección pública**. El motor lee el permiso sin validar la firma: expuesto, cualquiera podría leer datos de cualquier empresa (`instalar-y-operar.md`, «Este servicio no va expuesto a internet»).

**Si falla:** se apaga el servicio y listo. Nada más depende de él todavía.

### Paso 3 — Base de Tools de DEMO

**Dónde:** terminal con `psql` a la base de Tools de DEMO, parado en la raíz de la etiqueta de `traz-tools`. En este orden, cada uno con `-v ON_ERROR_STOP=1`:

| Orden | Script | Qué hace | Ojo |
|---|---|---|---|
| 1 | migración de `empr_id_mysql` (D8) | Agrega la columna si falta | Idempotente |
| 2 | `versiones/v2.8.1.5/ntf_avisos.sql` | Esquema `ntf` de avisos y rol `ntf_transporte` | Nuevo |
| 3 | `versiones/v2.8.1.6/kpi_objetivos.sql` | Historia y metas de indicadores | **Reemplaza `kpi.publicar()`** |
| 4 | `versiones/v2.8.1.7/hitos_numero_por_pedido.sql` | Número de hito por pedido | — |
| 5 | `versiones/v2.8.1.9/kpi_metas_pedido_hito.sql` (renumerado, D7) | Metas atadas a pedido e hito | Requiere el 3 |
| 6 | SQL de la opción de menú del agente (punto 4.2) | Crea la opción **sin asignarla** | — |
| 7 | `versiones/v2.8.1.10/kpi_tablero_indicadores.sql` (KPI-DISP-01) | Galería del Tablero, elección por empresa y `periodo_dias` en las metas | Vuelta atrás: el `.rollback.sql` de la misma carpeta |

`configuracion_inicial_empresa_trg_func.sql` y `pedidos_sin_formulario.sql` de `v2.8.1.7` ya vienen con `develop`: no se repiten.

**Verificar** que el Tablero del Administrador sigue mostrando sus indicadores, y a los 5 minutos que la historia se llena (`instalar-y-operar.md` Parte 4, paso 1).

### Paso 3 bis — Base de AssetPlanner de DEMO (KPI-DISP-01)

**Dónde:** terminal con `mysql` a la base de AssetPlanner de DEMO. Correr `_backend/database/scripts/assetplanner/kpi-tablero-assetplanner.sql`: crea las funciones y el procedimiento con la misma cuenta que el escritorio de AssetPlanner y las filas de la caché de indicadores. Vuelta atrás: `kpi-tablero-assetplanner.rollback.sql`. **Antes que el paso 4**: los servicios nuevos llaman a estas funciones.

**Verificar** con un usuario de una empresa con datos: el Tablero de Tools muestra los mismos números que el escritorio de AssetPlanner con los mismos filtros (`doc/historial/agente/kpi-disp-01-implementacion.md`, secciones 3 y 4).

### Paso 4 — WSO2 de Tools y puerta de entrada de agentes

Dos destinos distintos, con dos scripts distintos:

| Destino | Script | Dónde se ejecuta |
|---|---|---|
| WSO2 de Tools de DEMO (Enterprise Integrator 6.5) | `scripts/deploy/deploytools.sh v3.5.0-rcN traz-tools` | SSH a `vm-demo-trazalog`, parado en el htdocs (🔎 `/var/www/html`, confirmar) |
| MI de la puerta de entrada (`mcp-trazalog`) | `scripts/deploy/deploymcp.sh v3.5.0-rcN` | SSH a `mcp-trazalog` |

Reglas:

- **Orden obligatorio:** primero las pantallas (#8, #247), después los servicios de datos de Tareas, recién después la fachada MCP. Si no, la lectura de tareas ve datos de otras empresas (`doc/agente/decisiones.md`).
- **El paquete es todo o nada:** si un servicio de datos no conecta con su base, se revierte entero. Verificar las conexiones antes.
- **Diferencias del Enterprise Integrator 6.5** que ya rompieron artefactos que andaban en el MI 4.5 (`doc/infra/ambientes.md` §7). Por eso DEMO es el ensayo: lo que falle acá, falla en PRODUCCIÓN.
- **Conector de Firebase:** **no** se despliega en este paso (D4). Va con la Ola 4.

**Después, en el Publisher del APIM** (túnel SSH, `deployment-gcp.md` §3.2): sumar las operaciones nuevas de la fachada (pasan de 25 a 36, según `doc/api/trazalog-operaciones.yaml`), publicar `toolsNTFAPI`, regenerar el servidor MCP. `deploymcp.sh` avisa cuando cambió la cantidad de operaciones.

**Verificar:** las pruebas de humo de `deployment-gcp.md` §6 y la prueba de aislamiento entre dos empresas (§6.5).

### Paso 5 — Dnato

**Dónde:** SSH a `vm-demo-trazalog`, en el htdocs.

1. Código: `sh traz-tools/scripts/deploy/deploytools.sh v3.5.0-rcN traz-comp-dnato` (despliega solo el PHP, Dnato no tiene WSO2 propio).
2. Tabla de clientes de máquina y verificación del permiso: `instalar-y-operar.md` Parte 4, pasos 2.1 a 2.4.
3. **Verificar que el login de siempre sigue andando**, con un usuario cualquiera, y la entrada desde Claude.ai.

### Paso 6 — PHP de Tools

**Dónde:** SSH a `vm-demo-trazalog`. Si el paso 4 ya corrió `deploytools.sh` con la misma etiqueta, el código ya está; si no, correrlo.

- Variable `AGENTE_URL` (VirtualHost de Apache o `constants.php`) apuntando al motor de DEMO por la red interna.
- Los avisos web necesitan **HTTPS** (`firebase-messaging-sw.js`).

### Paso 7 — Verificar que lo de siempre sigue andando (con los agentes apagados)

**Dónde:** navegador, `demo.cloudtrazalog.com`, con la suite de punta a punta del repo y a mano:

- Login, registración de empresa nueva, Tablero del Administrador.
- Almacenes: pedido de materiales completo, con su caso de Bonita.
- Tareas: crear pedido, planificar, ver hitos.
- Mantenimiento (AssetPlanner): entrar y ver equipos.
- Avisos de AssetPlanner al celular: **siguen como antes** (no se tocó el conector).

Si algo de esto falla, **se para** y se compara contra lo que había antes (regla de `CLAUDE.md`): el sospechoso es el cambio, no producción.

### Paso 8 — Prender, de a poco

1. **Empresa interna de Trazalog** (9000): asignar la opción de menú del agente al rol Administrador. Probar Quirqui y Kuntur.
2. **Empresa de prueba** (191): igual, más `scripts/dev/habilitar-plan-accion-empresa.sql -v empr_id=191` (crea el Proceso Estándar; **toca núcleo**, va con OK del PM). Correr la [guía de prueba manual](../agente/guion-prueba-agentes.md) completa.
3. Ingestar las ayudas y los casos de uso al conocimiento: `instalar-y-operar.md` Parte 1, «Ingestar documentos».

### Paso 9 — Tareas programadas y avisos

1. Permiso de máquina por empresa: `instalar-y-operar.md` Parte 4, pasos 2.3 y 5. Recién ahí completar `AGENTE_DNATO_TOKEN_URL` y `AGENTE_CLAVE_CREDENCIALES` (**guardar la clave en un lugar seguro: si se pierde, hay que volver a cargar todas las credenciales**).
2. Tareas programadas en el servidor del motor: monitoreo (`0 7-19 * * 1-6`), mediciones (`0 6 * * *`), seguimiento de metas (`0 8 * * *`) y agenda (diaria). Detalle en `instalar-y-operar.md`.
3. Avisos al celular (si D4 dice que sí): Streaming Integrator y conector de Firebase, [`doc/notificaciones/instalacion-avisos.md`](../notificaciones/instalacion-avisos.md). **Antes, rotar la clave de Firebase** que está en el repo.

### Paso 10 — Cerrar el ensayo

- Corregir este documento con lo que salió distinto.
- Dejar DEMO andando **una semana** 🔎 con uso real: latencia, costo por agente (consulta en `instalar-y-operar.md`, «Dónde mirar cuando algo salió mal»), errores.
- Si hubo que corregir código: nueva etiqueta candidata, y **se repite DEMO** con ella.

---

## 6. Fase 2 — PRODUCCIÓN, en olas

**Ambiente:** `cloudtrazalog.com`. Según la documentación: Tools y Bonita PRODUCCIÓN en `vm-production-assetplanner-inst1` (`10.142.0.2`). 🔎 Confirmar dónde está la base de Tools productiva: `db/agente/README.md` la ubica en `10.142.0.13`, el mismo servidor que `ambientes.md` describe como el compartido de desarrollo.

Mismos pasos que DEMO, con la etiqueta **final** que pasó DEMO (`v3.5.0`), separados en olas con días entre medio. 🔎 Ventanas fuera del horario de uso (los clientes de minería trabajan de lunes a sábado).

| Ola | Qué incluye (pasos de DEMO) | Riesgo para los clientes | Vuelta atrás |
|---|---|---|---|
| **Ola 1** | Paso 2: motor y su base, en servidor nuevo, **apagados** para los usuarios | Ninguno: nadie lo ve | Apagar el servicio |
| **Ola 1-bis** | Puerta de entrada de PRODUCCIÓN (D2): clon de `mcp-trazalog` con la receta de `deployment-gcp.md`, más identidad (§7) | Ninguno: nuevo y aparte | Apagar la máquina |
| **Ola 2** (ventana) | Pasos 1, 3, 4, 5, 6 y 7: fotos, base de Tools, WSO2, Dnato, PHP, y verificar lo de siempre | **El único momento con riesgo real** | Sección 8 |
| **Ola 3** | Paso 8, sin la empresa 191: primero Trazalog (9000), días después **una empresa piloto** con su acuerdo | Solo la empresa piloto ve algo nuevo | Sacar la opción de menú |
| **Ola 4** | Paso 9: permisos de máquina, tareas programadas, avisos al celular | Avisos nuevos a la empresa piloto | Sacar la línea de la tarea programada; dar de baja la credencial |

Diferencias de PRODUCCIÓN:

- **No** sembrar datos de prueba ni tocar `empr_id_mysql` de empresas existentes.
- **No** prender a ningún cliente real hasta resolver D5 (modelo pago) y D6 (revisión legal).
- **No** habilitar la consola de Faustino hasta resolver D3.
- Avisar a los clientes antes de la ventana de la Ola 2.

### Criterios para pasar de una ola a la siguiente

- [ ] Lo de siempre anda: los controles del paso 7, en PRODUCCIÓN.
- [ ] `/salud` del motor sin problemas de configuración.
- [ ] Ningún error nuevo en el log de WSO2 ni de Apache en 24 h.
- [ ] Prueba de aislamiento entre dos empresas en verde.
- [ ] Costo y latencia del día anterior dentro de lo esperado (Olas 3 y 4).

---

## 7. Formas de prender y apagar sin desplegar

Sirven para el «instalar apagado» y para reaccionar rápido si algo sale mal.

| Interruptor | Alcance | Cómo |
|---|---|---|
| Opción de menú `traz-comp-agente/agente` asignada a un rol | **Por empresa y rol** | Sin ella, el panel del agente no se carga (`application/views/layout/Admin.php`) |
| Credencial de máquina | **Por empresa** | `python -m agente.credenciales baja`: sin credencial, las tareas programadas no procesan esa empresa |
| Proceso Estándar (`habilitar-plan-accion-empresa.sql`) | Por empresa | Sin él, Kuntur no crea el pedido del plan |
| `agente.agente.activo` | **Global**, por agente | Apaga Kuntur, Quirqui o Faustino para todos. Ojo: volver a aplicar `011` lo prende |
| `AGENTE_URL` sin motor alcanzable | Global | El panel dice «no disponible» y Tools sigue andando |
| `AGENTE_AVISOS_URL`, `AGENTE_DNATO_TOKEN_URL`, `AGENTE_WEB_URL` vacías | Global | Apagan avisos, tareas programadas y búsqueda en internet |
| `AGENTE_ENTREVISTA_OBLIGATORIA_DESDE=0` | Global | La entrevista inicial no es obligatoria |

**No existe** un interruptor «este agente solo para esta empresa». Si hace falta para el piloto, se pide como tarea aparte.

---

## 8. Vuelta atrás, pieza por pieza

| Pieza | Cómo se vuelve atrás | Qué se pierde |
|---|---|---|
| Motor | Apagar el servicio; sacar `AGENTE_URL` | Nada de Tools |
| Base del motor | `.rollback.sql` en orden inverso, o borrar la base | Conocimiento, conversaciones y memoria (los de `002`, `003` y `006` borran conocimiento) |
| Opción de menú | Quitar la asignación al rol | Nada |
| `ntf_avisos.sql` | Su `.rollback.sql` | Todos los avisos de la campanita |
| `kpi_objetivos.sql` | Su `.rollback.sql` (devuelve `kpi.publicar()` a la versión anterior) | Historia y metas cargadas |
| Paquete de WSO2 de Tools | Volver a correr `deploytools.sh` con la etiqueta anterior. **Ojo:** el script copia y pisa, **no borra** lo que la versión anterior no tenía (`NTFDataService`, `toolsNTFAPI` quedan; son nuevos y no molestan) | Nada |
| MI de la puerta de entrada | `deploymcp.sh` guarda respaldo antes de reemplazar; volver a desplegar el anterior | Nada |
| PHP de Tools y Dnato | `deploytools.sh` con la etiqueta anterior (hace `git reset --hard` y actualiza submódulos) | Nada |
| Todo el servidor | Restaurar la foto del disco del punto 4.5 | **Todo lo que pasó desde la foto**. Último recurso |

---

## 9. Pendientes conocidos que no bloquean DEMO pero sí PRODUCCIÓN

| Pendiente | Fuente | Bloquea |
|---|---|---|
| Clave privada de Firebase en el repo (y en `.backup/`, `tmp/`) | `STATE.md`, Bloqueos | Ola 4 |
| `empr_id_mysql` sin migración | `STATE.md`, Bloqueos | Ola 2 |
| Credenciales de base en texto dentro del paquete de WSO2 | `STATE.md`, Bloqueos | No bloquea; es deuda |
| `toolsFault` deja colgado al cliente en algunos errores | `STATE.md`, Bloqueos | No bloquea; los agentes esperan hasta su tiempo límite |
| Revisión legal sin mandar | `doc/agente/revision-legal.md` | Ola 3 con cliente real |
| Latencia de los modelos gratuitos | `doc/agente/hallazgos.md`, H-5 | Ola 3 con cliente real |
| Ruta del APIM para la consola de Faustino | ADR-016 | Consola de Faustino en PRODUCCIÓN |
| Herramientas de Kuntur contra servicios **simulados** (ABM de Mantenimiento, Dnato v3, carga masiva) | `STATE.md`, «Deuda técnica» | No bloquea; Kuntur lo dice en la tarjeta. Avisar a la empresa piloto |

---

## De dónde salió este documento

Armado el 2026-12-17 leyendo: `doc/infra/ambientes.md`, `doc/agente/instalar-y-operar.md`, `doc/v3/deployment-gcp.md` (§6 a §8), `doc/v3/STATE.md`, `db/agente/README.md`, `doc/despliegue/dashboard-administrador-despliegue.md` (el procedimiento anterior para DEMO y PRODUCCIÓN, del que se tomó la forma), `scripts/deploy/deploytools.sh` y `deploymcp.sh`, ADR-011, ADR-016 y ADR-A14, y comparando con git la rama `prueba/agentes` contra `origin/master`, `origin/develop` y `origin/develop-v3.5`.
