# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

---

## Qué es Trazalog Tools

**Trazalog Tools** es una suite de gestión industrial para PyMEs argentinas (mantenimiento, almacenes, workflows BPM, residuos). En v3 incorpora una **capa MCP (Model Context Protocol)** que expone operaciones del sistema a agentes de IA de forma estandarizada. El foco estratégico actual es el sector de **proveedores de servicios mineros en San Juan**, Argentina, que enfrenta demanda urgente de profesionalización ante el arranque de grandes proyectos mineros (~2027).

**v2** corre en producción en `cloudtrazalog.com`. **v3** (incluidos los agentes de IA y el módulo Administración) está en desarrollo activo en la rama `develop`, que es la que se despliega en DEMO.

---

## Stack técnico

### v2 (producción actual)
- **Frontend**: **PHP 5.6** (5.6.40 en DEMO y producción) / CodeIgniter 3 HMVC. **Nada de sintaxis de PHP 7** (`??`, tipos de retorno o escalares, `<=>`, clases anónimas). El PHP 7.3 del XAMPP local no es el destino
- **API layer**: WSO2 — puerto 8280 (en DEV y DEMO es Enterprise Integrator 6.5, no MI 4.5: ver `doc/infra/ambientes.md` §7)
- **BPM**: Bonita BPM — port 8080/bonita
- **Base de datos**: PostgreSQL para Tools (`application/config/database.php`, grupo `default`); MariaDB solo para AssetPlanner (grupo `asset_db`)
- **JDK**: 11 (WSO2 MI)

### v3 (en desarrollo)
- **Frontend**: PHP 5.6 / CodeIgniter 3, el mismo de v2 (la migración de versión de PHP es la decisión IDR-004, en revisión)
- **API layer / MCP server**: WSO2 API Manager 4.6.0 — admin port 9443, gateway port 8243
- **BPM**: Bonita BPM (sin cambios)
- **Base de datos**: PostgreSQL (Tools y la base de los agentes); MariaDB solo para AssetPlanner
- **JDK**: 21 Temurin (requerido por WSO2 API Manager 4.6.0)

---

## Estructura del repo

```
/                           — Frontend PHP / CodeIgniter 3
├── application/
│   ├── modules/            — Módulos HMVC (traz-comp-*, traz-tools-*, traz-prod-*)
│   ├── libraries/          — REST.php (cURL wrapper), BPM.php (Bonita)
│   ├── helpers/            — wso2_helper.php (función wso2()), otros helpers globales
│   └── config/             — config.php, database.php, autoload.php
├── _backend/
│   ├── api/
│   │   └── ToolsAPIProject/ — Maven project WSO2 MI/APIM (usa ./mvnw)
│   ├── bpm/                — Procesos Bonita (.bos, .bar)
│   ├── siddhi/             — Apps WSO2 Streaming Integrator (.siddhi)
│   └── flutter/traza_app/  — App móvil companion
├── doc/                — Documentación; el índice es doc/README.md
│   └── v3/                 — Documentos de arquitectura y estrategia v3
└── scripts/                — Scripts de utilidad (deploy, setup, etc.)
```

---

## Convenciones de código

### 🧱 La lógica de negocio va en las APIs, no en los controllers

**Siempre que se pueda, la lógica de negocio se abstrae en APIs y se saca de los controllers.** Así
se unifica el comportamiento, aumenta la cohesión de las operaciones del sistema, y queda habilitado
el acceso desde nuevos canales y tecnologías —**MCP** entre ellas— sin reimplementar nada.

**Corolario**: si una operación tiene que impactar en varios subsistemas (PostgreSQL vía
DataServices, Bonita, AssetPlanner), eso es **parte de la operación**, no del orquestador. Quien
llama aporta datos; el API decide qué significan.

Al diseñar un cambio que toca varios subsistemas, la pregunta no es "¿en qué controller lo pongo?"
sino **"¿de qué operación forma parte?"**, y llevarlo al recurso del API que la representa. Si hace
falta un dato que el API no recibe, se agrega al payload como campo **opcional** — pasar un dato no
es lo mismo que delegar la decisión.

El objetivo concreto: que desde todos los lados donde se cree un usuario se invoque siempre el mismo
código.

- **PHP**: PSR-12. **Código nuevo:** sin consultas directas a la base desde PHP — los datos van por WSO2. Existen excepciones heredadas o aprobadas (unos 865 usos de `$this->db->`, relevados el 2026-12-21: Almacenes ~537, `traz-comp-adm` ~178 por excepción **provisoria** para registración e ingreso, que se cierra en REQ-033, Formularios, Pañol y otros): no se copian como modelo.
- **APIs**: URLs en kebab-case, JSON keys en snake_case.
- **BD**: nombres de tablas y columnas en snake_case.
- **Logging PHP**: `log_message('DEBUG', '#TRAZA | <MODULO> | <Clase> | <metodo>() ...')`.
- **WSO2 calls**: siempre usar `wso2($url, $method, $data)` de `wso2_helper.php`. Desempaqueta `request_box` automáticamente para endpoints non-BPM.
- **Módulos**: estructura `controllers/`, `models/`, `views/`. Constants de prefijo para cross-module loading (`PRD`, `FRM`, `ALM`, etc.).

---

## Comandos que se le pasan al PM para ejecutar

- **Multilínea siempre con `\` al final de cada línea** (salvo la última). Los comandos se copian y
  pegan directo a la terminal: sin la barra, la segunda línea se ejecuta como un comando aparte y
  falla en silencio. Aplica a cualquier CLI — `gcloud`, `curl`, `apictl`, `mvn`, `git`. Si el
  comando es corto, dejarlo en una sola línea.
- **Sin heredocs** (`<<EOF`) en los comandos que ejecuta el PM. Indicar qué archivo y qué línea
  tocar; él edita a mano y valida después.

## Convenciones de branching

| Rama | Propósito |
|---|---|
| `master` | Producción — solo recibe merges desde `develop` (con versión etiquetada) |
| `develop` | Integración — **rama base para todo trabajo nuevo**; es la que se despliega en DEMO |
| `develop-v3`, `develop-v3.5` | **Congeladas** — su contenido está entero dentro de `develop` (verificado el 2026-12-21). No se les abren PRs |
| `feature/<id>`, `fix/<id>`, `docs/<id>`, `chore/<id>` | Trabajo individual — PR a `develop` |

**Cambio del 2026-12-21:** `develop-v3.5` (agentes) se unió a `develop` (#742), y `develop-v3` ya estaba contenida en `develop`. La sincronización semanal `develop` → `develop-v3` (E7-CICD-06) dejó de hacer falta. Las reglas para otros agentes (`doc/metodologia/REGLAS-PARA-AGENTES.md`) ya usaban `develop` como base.

---

## 🛑 Sistema PRODUCTIVO — análisis de impacto obligatorio antes de tocar el core

**v2 corre en producción HOY.** Todo lo que está desplegado se asume **funcionando en
producción** hasta que se demuestre lo contrario. Antes de modificar cualquier cosa del
núcleo, la primera hipótesis NO es "esto es un bug": es **"esto funciona en producción y
algún cambio (posiblemente mío) lo dejó de hacer funcionar"**.

### Qué cuenta como "core" (dispara esta regla)
- Objetos del schema `core.` y de `dnato` (tablas, columnas, triggers, procedures).
- `application/config/constants.php` (de Tools o de cualquier submódulo, sobre todo dnato).
- DataServices (`.dbs`) y sus queries.
- APIs y sequences de WSO2 (`_backend/api/**`).
- Procesos y artefactos de **Bonita**.
- El módulo de **formularios** (`traz-comp-formularios`) y el flujo de registración/login.

### El procedimiento — OBLIGATORIO, sin excepción
1. **Comparar contra `master` (producción) primero.** ¿Cómo está el objeto en producción?
   Esa es la referencia de "cómo debe estar". Si lo desplegado difiere de `master`, el
   sospechoso número uno del problema es esa diferencia, NO el código de producción.
2. **Escribir un análisis de impacto** que responda: qué cambia, qué lo consume (todos los
   llamadores/canales), qué se rompe si se toca, y por qué lo que hay hoy quedó así.
   Asumir que cada objeto tiene una razón de ser hasta probar lo contrario.
3. **El análisis lo aprueba el PM. Sin aprobación, NO se modifica.** No alcanza con que
   la tarea "parezca" un arreglo obvio: en un sistema productivo un arreglo obvio mal
   entendido saca producción de servicio.
4. Recién con el OK, implementar, **probar en un entorno (dev/local con VPN) antes de
   desplegar**, y desplegar una sola vez — no iterar parches en el ambiente compartido.

### Por qué esta regla existe
Se generó churn real: múltiples despliegues seguidos "arreglando" síntomas de un cambio
que en realidad había roto algo que en producción funcionaba, tratándolo como bug nuevo
en vez de comparar contra `master`. Cada despliegue de más cuesta tiempo del PM y arriesga
el ambiente. Comparar contra producción primero habría evitado casi todo eso.

## 🔒 Metodología de Git — OBLIGATORIA

### Nunca commitear directo a ramas de integración
PROHIBIDO hacer commit o push directo a: develop, develop-v3, develop-v3.5, master, main.
Estas ramas están protegidas y todo cambio DEBE entrar por Pull Request.

### Flujo obligatorio para cualquier cambio
1. Sincronizar: `git checkout develop && git pull origin develop`
2. Crear rama de trabajo con nombre descriptivo:
   `git checkout -b <tipo>/<issue-id>-<desc-corta>`
   (tipos: feat, fix, docs, chore, refactor)
   ejemplo: feature/E9-IDENT-12-refresh-tokens
3. Hacer TODOS los commits en esa rama (nunca en la de integración)
4. Formato de commit: `tipo(scope): descripción [ID-ISSUE]`
5. Push de la rama de trabajo: `git push origin <nombre-rama>`
6. Abrir PR: `gh pr create --base develop --head <nombre-rama>`
7. NO mergear el PR sin confirmación explícita del PM
8. NUNCA `git push` directo a develop, develop-v3, develop-v3.5, master ni main

### Antes de crear un PR
- Verificar que el build pasa (si aplica: `./mvnw clean install`)
- Verificar que no quedan marcadores de conflicto:
  `grep -rn "^<<<<<<<\|^=======\|^>>>>>>>" .`
- Verificar que no se commitean secretos (claves privadas, tokens, .env)

### Las mismas reglas para otros agentes
`doc/metodologia/REGLAS-PARA-AGENTES.md` repite estas reglas de Git y pull requests para agentes que no
leen este archivo (DeepSeek u otros). **Si cambiás una regla acá, cambiala también ahí, en el mismo PR.**

### Si un push a rama de integración es rechazado (protected branch)
NO intentar forzar ni desactivar la protección. Es el comportamiento correcto.
Mover los commits a una rama feature y abrir PR.

---

## Documentos de referencia (doc/v3/)

- [`doc/README.md`](doc/README.md) — **Índice de toda la documentación**: qué leer para cada tema y tabla de rutas viejas → nuevas.
- [`doc/v3/TRAZALOG_v3_CICD_STRATEGY.md`](doc/v3/TRAZALOG_v3_CICD_STRATEGY.md) — Estrategia de CI/CD. Su sección 2 (modelo de ramas con `develop-v3` aparte) quedó superada el 2026-12-21: manda la tabla de ramas de este archivo.
- [`doc/v3/TRAZALOG_v3_MCP_ARCHITECTURE.md`](doc/v3/TRAZALOG_v3_MCP_ARCHITECTURE.md) — Arquitectura de la capa MCP sobre WSO2 APIM 4.6.0.
- [`doc/v3/TRAZALOG_v3_PRICING_STRATEGY.docx`](doc/v3/TRAZALOG_v3_PRICING_STRATEGY.docx) — Estrategia de pricing v3 (modelo freemium + MCP usage-based).
- [`doc/v3/investigacion-sector-minero-trazalog-v3-2.md`](doc/v3/investigacion-sector-minero-trazalog-v3-2.md) — Investigación de mercado sector minero San Juan.

---

## Comandos comunes

### Levantar entorno local (PHP frontend)

```bash
composer install
# Configurar application/config/database.php con credenciales locales
# Servir con Apache/Nginx + PHP — no hay build step
```

Guía completa, con los agentes de IA, el integrador de prueba y las variables: `doc/infra/levantar-tools-y-agentes-en-local.md`.

### WSO2 API Manager 4.6.0 (v3)

```bash
# Admin console: https://localhost:9443/carbon
# API Publisher: https://localhost:9443/publisher
# Developer Portal: https://localhost:9443/devportal
# Gateway (invocación APIs): https://localhost:8243/

# Iniciar WSO2 APIM
$APIM_HOME/bin/api-manager.sh start   # Linux/Mac
# Requiere JDK 21 Temurin en $JAVA_HOME
```

[TODO: completar con PM — proceso de deploy del CAR en APIM 4.6.0, pasos de configuración de MCP server]

### Build del API project (Maven)

```bash
cd _backend/api/ToolsAPIProject/ToolsAPIProject
./mvnw clean install
# El archivo .car deployable queda en target/
# Deploy: copiar .car a $APIM_HOME/repository/deployment/server/carbonapps/
```

### Tests

[TODO: completar con PM — suite de tests v3 en construcción. Por ahora testing manual.]

### Deploy a staging-v3

[TODO: completar con PM — entorno staging-v3 no configurado aún. Ver E7-CICD-04.]

---

## Data flow

```
Browser → CodeIgniter (PHP) → wso2_helper → REST.php → WSO2 APIM 4.6.0 (port 8243)
                                                            ├── Data Services (.dbs) → PostgreSQL (Tools) / MariaDB (AssetPlanner)
                                                            ├── MCP Server (Model Context Protocol) → AI Agents
                                                            ├── API sequences → Bonita BPM (port 8080)
                                                            └── Connectors (Tango, Bascula, Firebase, WhatsApp)
```

---

## 🧭 Metodología v2 — Contexto y estado antes de cualquier tarea

> Ver detalle completo en `TRAZALOG_v3_CICD_STRATEGY.md` sección 5-bis. Este bloque resume las obligaciones operativas para vos (Claude Code) en este repo.

### Antes de empezar CUALQUIER tarea

1. Leé `doc/v3/CONTEXT-PACK.md` completo.
2. Leé `doc/v3/STATE.md` para saber en qué sprint/estado está el proyecto.
3. **Chequeo de staleness obligatorio:** corré `ls doc/adr/` y comparalo contra el "último ADR" declarado en el encabezado del CONTEXT-PACK. Si hay un ADR más nuevo que el que el CONTEXT-PACK dice conocer, PARÁ y reportá la desincronización antes de continuar — no asumas que el resumen está actualizado.

### Jerarquía de fuentes — el CONTEXT-PACK es un resumen, no la verdad

El CONTEXT-PACK.md es un resumen operativo. La fuente canónica de arquitectura es `doc/v3/TRAZALOG_v3_MCP_ARCHITECTURE.md` + los ADR individuales en `doc/adr/`. Ante cualquier ambigüedad, contradicción, o tema que el CONTEXT-PACK no cubra:

1. Primero, leé la sección correspondiente del documento canónico.
2. Si el documento canónico tampoco lo cubre, **PARÁ**. No improvises ni tomes la decisión de arquitectura solo. Reportalo como "requiere decisión de arquitectura" (ver reglas de escalamiento abajo).

**Vos NO tomás decisiones de arquitectura.** Las toman Rodolfo y Claude Web en un workshop previo (clase 🔴 de tarea). Tu trabajo es implementar decisiones ya tomadas, y detectar cuándo una tarea te está pidiendo algo que ninguna decisión previa cubre.

### Al terminar CUALQUIER tarea (parte del Definition of Done)

1. Actualizá `doc/v3/STATE.md`: mové la tarea de "activa" a su estado final, actualizá "próxima acción", agregá la decisión relevante si hubo alguna.
2. **Si tu tarea creó o modificó un ADR:** actualizá `doc/v3/CONTEXT-PACK.md` en el MISMO PR — agregá la línea del ADR a la tabla de decisiones vigentes y hacé bump de versión en el encabezado del CONTEXT-PACK. No lo dejes para un PR aparte.
3. Abrí el PR con este formato obligatorio de descripción:

```markdown
## Qué cambia
[1-2 líneas, en términos funcionales]

## Por qué
[referencia a la tarea/issue/decisión que lo origina]

## Cómo lo verifiqué
[build / tests / curls ejecutados, con resultado]

Closes #NNN
```

### Reglas de escalamiento — cuándo parar y preguntar

| Tipo de duda | Qué hacés |
|---|---|
| Técnica menor (dos formas válidas de implementar lo mismo) | Decidís vos, documentás la elección en la descripción del PR |
| Funcional o de negocio (variantes con impacto distinto para el usuario o el modelo comercial — ej. algo que afecte tiers, límites, pricing) | PARÁS y preguntás a Rodolfo con las opciones + tu recomendación. No avanzás sin respuesta |
| Arquitectura (contradice o no está cubierto por el CONTEXT-PACK ni por el documento canónico) | PARÁS, marcás la tarea como "requiere decisión de arquitectura" en tu reporte |

**Regla de oro: ante la duda de si algo es menor o funcional, preguntá.** Preferimos una pregunta de más que un desvío de arquitectura — un desvío mal encaminado cuesta semanas de retrabajo, una pregunta cuesta un minuto.

### Clasificación de riesgo de tu tarea

Si la tarea que te llega no indica su clase, asumí por default:
- Si toca solo docs/scripts/tests/configs sin efecto en runtime ni datos → 🟢, podés ejecutar sin más validación que tu propio criterio técnico.
- Si toca código de producción (endpoints, DataServices, sequences, tools MCP) → 🟡, seguí el ciclo estándar de 4 pasos.
- Si toca identidad, seguridad, migraciones de BD, o algo que huela a cambio de arquitectura o de modelo de negocio → 🔴, no implementes nada — reportá que necesita workshop previo con Rodolfo.
