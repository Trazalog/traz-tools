# CONTEXT-PACK — traz-tools

> Versión -> 1.16, "último ADR: ADR-021", "último ADR de agentes: ADR-A14", fecha 2026-12-23

## Objetivo

Qué es: el resumen operativo que toda sesión lee primero: jerarquía de fuentes, decisiones de arquitectura vigentes, reglas que no se negocian y qué leer según la tarea. Para quién: Claude Code y el PM. Cuándo leerlo: al empezar cualquier tarea. Qué NO cubre: el detalle de cada tema; el mapa completo de documentos está en [`doc/README.md`](../README.md).

> **Este archivo es un RESUMEN OPERATIVO, NO la fuente de verdad.** Leelo primero, pero ante cualquier ambigüedad, contradicción, o tema que no cubra, andá a la fuente canónica ANTES de decidir. Si ni la fuente canónica lo cubre, PARÁ — es una decisión de arquitectura o de negocio, no la tomes solo (ver reglas de escalamiento en CLAUDE.md).

## Jerarquía de fuentes (en este orden)

1. **Negocio y objetivos** → `doc/v3/investigacion-sector-minero-trazalog-v3-2.md` + la estrategia de pricing (`TRAZALOG_v3_PRICING_STRATEGY` — verificar path real en `doc/v3/` antes de citarla en un PR)
2. **Arquitectura** → `doc/v3/TRAZALOG_v3_MCP_ARCHITECTURE.md` + `doc/adr/ADR-*.md`
3. **Proceso** → `doc/v3/TRAZALOG_v3_CICD_STRATEGY.md` (sección 5-bis)
4. **Entorno y git** → `CLAUDE.md` (este mismo repo)

**Chequeo de staleness (hacer antes de cualquier tarea):** corré `ls doc/adr/` y compará contra el "último ADR" del encabezado de este archivo. Si hay un ADR más nuevo que el declarado, reportá la desincronización antes de continuar — no asumas que este resumen está al día. **Para tareas `AGENTE-*`:** los ADR de los agentes (serie A) viven dentro de `doc/v3/AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`, sección "Decisiones técnicas"; compará el último `ADR-A` de esa sección contra el del encabezado.

---

## 1. Qué es este proyecto y su objetivo de negocio

Trazalog es una plataforma SaaS de gestión de operaciones industriales (mantenimiento de activos, almacenes, BPM, producción, residuos) para PyMEs de Cuyo, Argentina. La v3 pivotea hacia el **sector de servicios mineros**, anticipando que Los Azules, Josemaría/Filo del Sol, Veladero y El Pachón entran en construcción ~2027 — ventana de oportunidad para que proveedores locales se profesionalicen antes de que firmas chilenas/peruanas capturen el mercado. Modelo: **freemium (≤5 usuarios) + tiers de capacidad MCP pagos siempre** (Starter/Professional/Enterprise). Toda funcionalidad debe ser coherente con este modelo — una tool que ignore tiers o límites de capacidad contradice el negocio.

**Agentes de IA (decisión del PM 2026-10-27; nacieron en `develop-v3.5` y desde el 2026-12-21 están en `develop`):** sobre la capa MCP se construyen tres agentes con un motor único —**Kuntur** (Coach del administrador), **Quirqui** (Asistente del equipo) y **Faustino** (Entrevistador de expertos)— para **industrias extractivas y de proceso** en general: hoy minería, oil & gas y electricidad. Son de solo lectura y toda cifra que dicen tiene fuente. Ver `doc/v3/AGENTES_TRAZALOG_ARQUITECTURA_FUNCIONAL.md`.

## 2. Decisiones de arquitectura vigentes

> ⚠️ **Estado actual de formalización:** en `doc/adr/` existen como archivos **ADR-003, ADR-009 y ADR-011 a ADR-021** (verificado el 2026-12-23). Las decisiones 001, 002, 005 y 008 viven consolidadas dentro de `TRAZALOG_v3_MCP_ARCHITECTURE.md` — su formalización como archivos retroactivos está aprobada pero pendiente de ejecución. Hasta entonces: el chequeo de staleness se hace contra los archivos que SÍ existen; para las decisiones sin archivo, la fuente es el doc de arquitectura.

| Decisión    | Archivo propio                                           | Resumen (1 línea)                                                                                                                                                                                                                                                                                                  |
| ----------- | -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| ADR-001     | ❌ (en arch doc)                                          | WSO2 APIM es el único punto de entrada del tráfico MCP/API                                                                                                                                                                                                                                                         |
| ADR-002     | ❌ (en arch doc)                                          | Maximizar Virtual MCP Servers autogenerados; minimizar Python/FastMCP                                                                                                                                                                                                                                              |
| ADR-003     | ✅ `doc/adr/ADR-003-php-to-wso2-mapping.md`               | Mapeo de orquestaciones PHP → WSO2; estrategia por operación                                                                                                                                                                                                                                                       |
| ADR-005     | ❌ (en arch doc)                                          | Costo $0 incremental hasta 2027 — open source siempre que sea posible                                                                                                                                                                                                                                              |
| ADR-008     | ❌ (en arch doc + Sección 6.8)                            | El APIM valida el JWT de Dnato como Key Manager federado (no el MI)                                                                                                                                                                                                                                                |
| **ADR-009** | ✅ `doc/adr/ADR-009-backend-jwt-assertion.md`             | **VIGENTE.** El `empr_id` viaja en el backend JWT `X-JWT-Assertion` (firmado por APIM, `apim.jwt.enable=true`); el MI lo deriva con la sequence `EmprIdFromHeader`. La `EmprIdInjectorPolicy` de ADR-008 quedó **DEPRECADA** — no la reimplementes ni la reactives                                                 |
| **ADR-011** | doc/adr/ADR-011-gcp-deployment.md | **VIGENTE.** VM en GCP con WSO2 nativo (APIM+MI), sin Docker, Dnato existente reutilizado. Registro interno del APIM (`apim_db`/`shared_db`) en **H2 embebida** (no PostgreSQL) — acotado 2026-07-28, ver nota en el ADR. PostgreSQL existente sigue reservado para la futura migración de DataServices de negocio |
| **ADR-012** | doc/adr/ADR-012-almacenes-aislamiento.md                 | Almacenes reusa patrón de Mantenimiento: empr_id del JWT (ADR-009), crear_pedido_materiales con BPM+rollback estilo create_ot. Solo pedidos, sin operaciones de stock                                                                                                                                              |
| **ADR-013** | ADR-013-unificacion-mcp.md                               | Unificación MCP: fachada delgada toolsMCPAPI resuelve empr_id y rutea a DataServices existentes. Un solo Virtual MCP Server, tools con prefijo de módulo (man_, alm_)                                                                                                                                              |
| **ADR-014** | doc/adr/ADR-014-man-acceso-datos-dataservices.md | **VIGENTE** (aceptado por el PM 2026-10-27). MAN (asset migrado a `traz-tools-man`) no accede a ninguna base: todo `assetv2` por `MANDataService`. Ids con `returnGeneratedKeys`, escrituras atómicas con `request_box`, operaciones encadenadas o multi-subsistema como recurso de `toolsMANAPI` con compensación estilo `create_ot`. APIs con componentes nativos de WSO2, JavaScript (`script`) solo si no queda otra. Fuente única de artefactos WSO2: tools |
| **ADR-015** | ADR-015-avisos-tools.md                                 | Mecanismo único de avisos (campanita y push): PostgreSQL de Tools como cola canónica (esquema `ntf`, `publicar()`/`tomar_envios()`/`depurar()`), MariaDB solo como entrada por un puente Siddhi sin objetos nuevos, un solo emisor de push. Reemplaza las tablas de avisos del esquema `agente` |
| **ADR-016** | ADR-016-permiso-consola-trazalog.md                     | **Aceptado (2026-12-03).** Permiso de la consola de Trazalog: Dnato emite (`JwtIssuer::issueConsola`) un JWT de 5 minutos con `usr_id` y `rol_trazalog` (experto/curador, del rol de la membresía en la empresa de Trazalog) para llamar al motor de los agentes desde el servidor; no cambia el permiso de usuario ni el de máquina |
| **ADR-017** | ADR-017-aprendizajes-de-cada-empresa.md               | **Aceptado (2026-12-07).** Lo que un usuario cuenta de cómo opera su empresa, Quirqui y Kuntur lo anotan siempre (`agente_anotar_aprendizaje`): vale al momento en la memoria de esa empresa (`agente.memoria`, origen `aprendizaje`) y va como candidato a la curaduría; si el curador lo rechaza, en la empresa sigue. Si el usuario lo contradice, lo viejo queda desechado como evidencia. El administrador lo ve y lo desecha (`/kuntur/aprendizajes`). El plan dice qué tuvo en cuenta (`tuvo_en_cuenta`). |
| **ADR-018** | ADR-018-entrevista-inicial-obligatoria-y-editable.md     | **Aceptado (2026-12-08).** La entrevista inicial de Kuntur tiene 12 preguntas por defecto, que Trazalog edita desde la consola (`agente.entrevista_pregunta`; las 6 del sistema no se apagan). Todas las respuestas van solo como contexto a la IA (`perfil_empresa.respuestas`) y «algo más» se anota como aprendizaje. Es obligatoria solo para las empresas nuevas (`AGENTE_ENTREVISTA_OBLIGATORIA_DESDE`): el panel tapa Tools hasta confirmarla, sin tocar `Dash.php`. A las que ya existían se les propone. |
| **ADR-019** | doc/adr/ADR-019-marca-por-dominio.md | **PROPUESTO** (2026-11-26, REQ-019). La marca (Trazalog / Pirkai) se decide por el dominio del pedido contra una lista cerrada en `application/config/marcas.php` de Tools y DNATO. Función global `marca('clave', '<valor de hoy>')`: con Trazalog todo queda igual. `DNATO`/`DE`/`DS` siguen al dominio solo con otra marca (`marca_url_host()`); el emisor de tokens del agente no depende del dominio |
| **ADR-020** | doc/adr/ADR-020-emisor-credencial-en-administracion.md | **Aceptado (2026-12-22, Rodolfo; REQ-018).** DNATO queda en desuso con la 3.5: el ingreso de Tools y el emisor de la credencial de los agentes (OAuth, `issueMaquina`, `issueConsola`) pasan a `traz-comp-adm` con las mismas claves, el mismo `iss` y los mismos datos. La constante `DNATO` de cada servidor apunta a Administración. Reemplaza en parte ADR-008, ADR-016 y ADR-A10 (quién emite). Requisito previo del pasaje a PHP 8.5 |
| **ADR-021** | doc/adr/ADR-021-php85-ci3-comunitario-y-contenedores.md | **Aceptado (2026-12-23, Rodolfo).** Tools pasa a PHP 8.5 con CodeIgniter 3 de la comunidad (3.4.9), el EI 6.5 pasa al Micro Integrator 4.5 y todo va en contenedores hasta un DEMO nuevo en Google; producción, en un segundo plan. Reemplaza IDR-002 e IDR-004. **Hasta migrar producción, el código tiene que andar en PHP 5.6 y en 8.5.** Trabajo: REQ-021 a REQ-032 |
| **ADR-A1…A6** | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)       | Agentes: LLM vía OpenRouter (A1); RAG directo, no vía MCP (A2); datos del cliente siempre vía MCP (A3); conocimiento compartido solo con revisión humana (A4); canal MVP embebido en Tools (A5); notificaciones con cola propia + Streaming Integrator + Firebase (A6)                                              |
| **ADR-A7**  | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | Un motor único de agentes con configuraciones (Kuntur, Quirqui, Faustino): quién lo usa, prompt, lista blanca de tools, disparadores, fuentes, identidad                                                                                                                                                           |
| **ADR-A8**  | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | Agentes de solo lectura (ninguna tool de escritura en sus listas); toda cifra sale de una tool de la corrida o de `web_buscar` con URL citada, si no se bloquea la respuesta (R4)                                                                                                                                  |
| **ADR-A9**  | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | El plan de acción del Coach es un pedido de trabajo del módulo de tareas en estado "propuesta"; los objetivos viven en el motor de KPIs (`kpi.*`)                                                                                                                                                                  |
| **ADR-A10** | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | Token de máquina para jobs: Dnato emite JWT por `client_credentials`, un cliente por empresa, con `empr_id`                                                                                                                                                                                                        |
| **ADR-A11** | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | Conocimiento multi-vertical: `vertical` (minería, oil & gas, electricidad, general) como metadato del conocimiento, la taxonomía y el perfil de la empresa                                                                                                                                                         |
| **ADR-A12** | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | Excepción a A8: Kuntur graba datos de configuración (clase `configuracion`) solo con confirmación del administrador, con su token, lista cerrada, registro y todo o nada. Dnato v3 contra servicios simulados hasta que exista |
| **ADR-A13** | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | Plan de acción de Kuntur: propuesta completa (pedido, hitos, tareas sin responsable) en la base del agente; al aceptar, con el token del administrador, se crea en Tareas solo con el Proceso Estándar. Aprobado por el PM el 2026-11-22 (PR #669) |
| **ADR-A14** | ❌ (en `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md`)        | El motor de agentes es un servicio aparte de Tools y de WSO2 (FastAPI en Python, base propia con pgvector); entra a WSO2 por el MCP con el permiso del usuario. Aprobado por el PM el 2026-11-25 |

## 3. Mecanismo de identidad vigente (el que importa en el día a día)

```
Claude.ai ──JWT Dnato──> APIM (:8243)
                          │ valida firma (Key Manager federado, ADR-008)
                          │ genera backend JWT propio → header X-JWT-Assertion
                          ▼
                          MI (:8290, misma VM, nunca expuesto)
                          │ sequence EmprIdFromHeader lee X-JWT-Assertion
                          │ extrae empr_id (NO del caller, NO de un header del cliente)
                          ▼
                          DataService (SQL con WHERE empr_id = :empr_id)
```

**Regla de oro:** el `empr_id` NUNCA es un parámetro que el agente (Claude) pueda pasar. Si una tarea te pide agregar `empr_id` como parámetro de un endpoint o tool, es una violación de arquitectura — parar y escalar.

## 4. Restricciones duras

- **WSO2 API Manager 4.6.0.** No asumas features de versiones distintas sin verificar contra la doc oficial de esa versión.
- **`initialize` y `tools/list` no pueden exigir auth** (limitación del producto, `McpInitHandler` hardcoded). El 401 real ocurre recién en el primer `tools/call` — es correcto y suficiente para el flujo OAuth, no es un bug a "arreglar".
- **Patrón de URL de Virtual MCP Server:** `https://<host>/<nombre-del-virtual-mcp-server>/1.0/mcp` — el contexto usa el **nombre del server** (ej. `trazalog-equipos`), NUNCA el nombre genérico de la API (`equipos`).
- **`protocolVersion` del handshake MCP:** `2025-06-18`. Si el cliente manda una versión distinta (ej. Claude manda `2025-11-25`), se necesita un shim de traducción — ver `scripts/dev/mcp-session-shim.py`.
- **Costo $0 hasta 2027** (ADR-005): no agregar dependencias con costo de licencia o de tokens sin aprobación explícita de Rodolfo (clase 🔴).

## 5. Regla de oro de repos

| Si el trabajo es…                                                                  | Va en el repo…             |
| ---------------------------------------------------------------------------------- | -------------------------- |
| WSO2 (APIM, MI), APIs, DataServices, sequences, specs OpenAPI, Virtual MCP Servers | **traz-tools** (este repo) |
| Emisión de tokens, JWT y OAuth: pasa a Administración con REQ-018 (ADR-020); mientras tanto, DNATO | **traz-comp-adm** (destino) / **traz-comp-dnato** (en desuso desde la 3.5) |
| Registración, ingreso, usuarios, roles, consola de Trazalog, portal (REQ-003, REQ-007 y siguientes) | **traz-comp-adm** (submódulo, de Pablo) |
| Mantenimiento (reemplazo de AssetPlanner)                                          | **traz-tools-man** (submódulo) |

## 6. Si tu tarea toca X → leé también Y

| Tu tarea toca…                            | Leé también…                                                                                                                  |
| ----------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| Identidad / OAuth / JWT / empr_id         | `MCP_ARCHITECTURE.md` §6 + ADR-008 + ADR-009                                                                                  |
| DataServices / filtrado multi-tenant      | ADR-003 + `doc/historial/identidad/dataservices-remediation-phase-a.md`                                                                  |
| Virtual MCP Server nuevo o modificado     | `doc/historial/mcp/virtual-mcp-equipos.md` / `virtual-mcp-ots.md` (como referencia de formato) + `doc/mcp/diseno.md` |
| Tiers, límites de uso, analytics de tools | `TRAZALOG_v3_PRICING_STRATEGY` en doc/v3/ (verificar path)                                                                    |
| Priorización de features, próximo cliente | `investigacion-sector-minero-trazalog-v3-2.md`                                                                                |
| Cualquier cosa en PHP dentro de Dnato     | `traz-comp-dnato/CLAUDE.md` (PHP 5.6 estricto)                                                                                |
| Agentes de IA (tareas `AGENTE-*`)         | `AGENTES_TRAZALOG_ARQUITECTURA_TECNICA.md` (parte 1 completa, y la parte de lo que se toca) + `doc/agente/instalar-y-operar.md` + `doc/agente/decisiones.md` |

## 7. Dónde está cada cosa (mapa de directorios clave)

```
doc/README.md            → índice de toda la documentación ("si querés saber X, leé Y") y tabla de rutas viejas
doc/v3/                 → documentos ancla (arquitectura, CICD, agentes, despliegue, negocio) + STATE.md
doc/adr/                → ADRs individuales (ADR-003, ADR-009, ...)
doc/agente/             → instalar y operar los agentes, decisiones, identidad visual, revisión legal
doc/identidad/          → identidad y seguridad (JWT, Dnato, discovery OAuth, empr_id)
doc/mcp/                → conector MCP: diseño, publicar y operar, pruebas y casos
doc/infra/              → ambientes (incluido el servidor compartido de DEV) y WSO2
doc/api/                → specs OpenAPI e inventario de artefactos WSO2
doc/historial/          → lo que ya cumplió su función (no leer para decidir)
_backend/api/ToolsAPIProject/    → artefactos WSO2 MI (DataServices, sequences, APIs)
_backend/api/ApimDiscoveryProject/ → discovery OAuth 2.1 (RFC 9728)
scripts/dev/             → scripts reutilizables (setup ngrok, generación de JWT de test, etc.)
tests/security/, tests/oauth/ → tests Hurl y de discovery
```

---

## Mantenimiento de este archivo

**Todo PR que cree o modifique un ADR debe actualizar este CONTEXT-PACK en el mismo PR** — agregar la línea del ADR a la tabla de la sección 2 y hacer bump de versión en el encabezado. No dejarlo para después.
