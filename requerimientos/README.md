# Requerimientos

## Objetivo

Índice de los requerimientos que Rodolfo arma con Claude para que Pablo los construya con DeepSeek,
según [`doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md`](../doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md).
Se lee para saber qué requerimiento sigue y en qué estado está cada uno. **No** reemplaza a la
especificación de la que salen (está en `doc/v3/dnato/` para DNATO v3).

Cada requerimiento es un archivo `REQ-###-nombre-corto.md` en esta carpeta, más sus casos de uso en
`doctest/catalogo/<modulo>/`. Pablo deja su plan al lado, en `REQ-###-nombre-corto.plan.md`.

## Estados

| Estado | Qué significa |
|---|---|
| Borrador | Escrito por adelantado, o con dudas por contestar o casos por validar. Pablo no arranca: lo puede leer, no planificar ni programar |
| Listo para Pablo | Casos validados y unidos a `develop`. Pablo puede armar el plan |
| En construcción | Plan aprobado; Pablo programando |
| Hecho | Cada caso con su prueba escrita, ejecutada en la máquina de Pablo y en verde, y unido a `develop`. DEMO se prueba aparte |

## Lista

> **REQ-018 pasa a ser prioridad** (Rodolfo, 2026-12-22): es requisito previo del pasaje de Tools a PHP 8.5.
> La nota anterior (2026-12-16) lo dejaba afuera hasta unir el trabajo de los agentes, que ya se unió el 2026-12-21.
> El pedido D de Administración cubre REQ-001 a REQ-017.
>
> **Estado al 2026-12-28:** la batería de Administración y REQ-020 están cerrados. Los 88 casos validados de
> Administración tienen prueba declarada, `.feature` y ayuda. Lo que sigue: la Etapa D de REQ-018 y REQ-021, el
> primero de la migración a PHP 8.5.

| REQ | Qué | Origen | Estado |
|---|---|---|---|
| [REQ-001](REQ-001-administracion-analisis.md) | Módulo Administración — análisis inicial: qué se reutiliza de DNATO, impacto en el agente (MCP) y en Tools, cómo se arma el módulo. Sin código | Replanteo de Rodolfo sobre la especificación DNATO v3 0.5.2 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-002](REQ-002-administracion-esqueleto.md) | Módulo Administración — esqueleto con seguridad incluida: módulo montado en Tools, Portal y Consola vacíos, control de sesión y permisos solo dentro del módulo, protección de envíos. Casos ADM-UC-001 a 003 | Análisis de REQ-001 (#607) | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-003](REQ-003-administracion-identidad.md) | Módulo Administración — Registración e ingreso copiados tal cual, en paralelo con DNATO. Casos ADM-UC-010 a 014 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-004](REQ-004-administracion-base-y-atributos.md) | Módulo Administración — Lo que faltó de la base (superusuario, administrador único, botón "Mi empresa" en Tools) y atributos y entidades nuevas. Entrega E0 y E1 de la especificación. Casos ADM-UC-030 a 035 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-005](REQ-005-administracion-catalogo-y-planes.md) | Módulo Administración — Catálogo y planes en la Consola. Entrega E2 de la especificación. Casos ADM-UC-050 a 069 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-006](REQ-006-administracion-funcionalidades.md) | Módulo Administración — Funcionalidades activas de la empresa. Entrega E3 de la especificación. Casos ADM-UC-070 a 089 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-007](REQ-007-administracion-usuarios-roles-perfil.md) | Módulo Administración — Usuarios, roles y perfil en el Portal. Entrega E4 de la especificación. Casos ADM-UC-090 a 109 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-008](REQ-008-administracion-consola-empresas.md) | Módulo Administración — Empresas, registros y usuarios en la Consola. Entrega E5 de la especificación. Casos ADM-UC-110 a 129 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-009](REQ-009-administracion-menus.md) | Módulo Administración — Menús por rol o por persona. Entrega E6 de la especificación. Casos ADM-UC-130 a 149 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-010](REQ-010-administracion-plan-y-pedidos.md) | Módulo Administración — Plan y pedidos, y "Elegí tu plan" en el registro. Entrega E7 de la especificación. Casos ADM-UC-150 a 154 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-011](REQ-011-administracion-cuota-agente.md) | Módulo Administración — Cuota del agente de IA (el freno en WSO2 va aparte). Entrega E8 de la especificación. Casos ADM-UC-170 a 175 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-012](REQ-012-administracion-visibilidad.md) | Módulo Administración — Funcionalidades de otro plan: vista de presentación y "Me interesa". Entrega E9 de la especificación. Casos ADM-UC-190 a 192 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-013](REQ-013-administracion-actividad-y-auditoria.md) | Módulo Administración — Actividad, auditoría e inicio del Portal. Entrega E10 de la especificación. Casos ADM-UC-210 a 218 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-014](REQ-014-administracion-cargas-masivas.md) | Módulo Administración — Cargas masivas. Entrega E11 de la especificación. Casos ADM-UC-230 a 234 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-015](REQ-015-administracion-formularios.md) | Módulo Administración — Formularios de la empresa (los cambios a `traz-comp-formularios` van aparte). Entrega E11b de la especificación. Casos ADM-UC-250 a 255 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-016](REQ-016-administracion-migracion-completa.md) | Módulo Administración — Migración completa. Entrega E12 de la especificación. Casos ADM-UC-270 a 272 | Especificación DNATO v3 y análisis de REQ-001 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-017](REQ-017-administracion-formularios-globales.md) | Formularios globales en Tools: los combos de tareas muestran los globales, el alta de empresa apunta a los globales en vez de copiarlos, y se pasan a globales solo los formularios que usa el alta. Casos ADM-UC-290 a 309 | Decisión de Rodolfo del 2026-11-10 sobre REQ-015 | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-018](REQ-018-corte-dnato.md) | Corte de DNATO: el ingreso de Tools y la credencial de los agentes pasan a Administración; DNATO queda en desuso con la 3.5. Decisión del emisor en [ADR-020](../doc/adr/ADR-020-emisor-credencial-en-administracion.md) | Propuesta de REQ-016; pedido de Rodolfo del 2026-12-22 | **En construcción** — Etapas A y B (`traz-comp-adm` #24) y C (REQ-020) hechas. Falta la **Etapa D**. Para DEMO, Rodolfo decidió el 2026-12-28 hacerla en el despliegue de la 3.5 (D11 de `doc/despliegue/despliegue-v3.5-agentes-demo-prod.md`); redirigir y apagar DNATO, después. Producción, con fecha |
| [REQ-019](REQ-019-marca-por-dominio.md) | Marca por dominio: entrar por `app.pirkai.net` y ver logo, nombre y colores de Pirkai en Tools y en el ingreso; con el dominio de Trazalog nada cambia. Incluye las guías de infraestructura `doc/infra/pirkai-0*.md` | Pedido de Rodolfo del 2026-11-26 (backlog: "Acceso al sistema via Pirkai y logo") | **Hecho — aprobado y terminado** (mergeado en `develop`) |
| [REQ-020](REQ-020-conocimiento-en-consola.md) | Conocimiento (Faustino y la curaduría) pasa de la consola de DNATO a la Consola de Administración. Junto con REQ-018 deja DNATO en desuso | Plan de Rodolfo del 2026-12-18 (etapa 3) y su pedido del 2026-12-22 | **Hecho — aprobado y terminado** (mergeado en `develop`); quedan los seguimientos de «Después» del requerimiento |
| [REQ-021](REQ-021-banco-de-pruebas-php.md) | Banco de pruebas de PHP: comando que analiza el código en 5.6 y 8.5, control en cada propuesta de cambio y Tools prendido en las dos versiones | Plan de migración validado por Rodolfo el 2026-12-23 | **Listo para Pablo** |
| [REQ-022](REQ-022-nucleo-php85.md) | Núcleo listo para PHP 8.5: framework de la comunidad, cargador de módulos, `wso2()` y errores de base | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador |
| [REQ-023](REQ-023-doctest-mapa-recorredor-datos.md) | DocTest: mapa de cobertura, recorredor de pantallas y datos de prueba | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador |
| [REQ-024](REQ-024-llamadas-de-riesgo-y-reportes.md) | Llamadas de riesgo por módulo, reportes y librerías en PHP 8.5 | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador |
| [REQ-025](REQ-025-doctest-produccion.md) | DocTest de Producción: 32 casos escritos en borrador | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador — casos escritos, faltan validar |
| [REQ-026](REQ-026-doctest-almacenes-panol-y-referencia.md) | DocTest de Almacenes y Pañol: 30 pruebas que faltan y 16 casos nuevos en borrador; corrida de referencia en DEMO | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador — casos escritos, faltan validar |
| [REQ-027](REQ-027-paquete-micro-integrator.md) | Inventario del WSO2 EI 6.5 y paquete del Micro Integrator por ambiente | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador — se puede adelantar |
| [REQ-028](REQ-028-comparar-ei-y-mi.md) | Comparar el EI con el Micro Integrator y pasar Tools | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador |
| [REQ-029](REQ-029-prueba-bonita-postgresql16.md) | Prueba de Bonita 7.7 sobre PostgreSQL 16 | Plan de migración validado por Rodolfo el 2026-12-23 | **Listo para Pablo** — en las esperas de REQ-021 |
| [REQ-030](REQ-030-servidor-nuevo-contenedores.md) | Servidor nuevo en Google con contenedores | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador |
| [REQ-031](REQ-031-prueba-general-bases-demo.md) | Prueba general en el servidor nuevo con las bases de DEMO | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador |
| [REQ-032](REQ-032-demo-nuevo-en-contenedores.md) | DEMO nuevo, con todo en contenedores | Plan de migración validado por Rodolfo el 2026-12-23 | Borrador |
| [REQ-033](REQ-033-pasar-consultas-directas-a-servicios.md) | Pasar a servicios las consultas directas a la base. Se hace entre REQ-025 y la corrida de referencia | Pedido de Rodolfo del 2026-12-23 | Borrador |

> **REQ-021 a REQ-033 son la migración a PHP 8.5, Micro Integrator y DEMO en contenedores.** Pablo empieza por la
> [guía de la migración](GUIA-MIGRACION-PHP85-PABLO.md): orden, pedidos para DeepSeek, comprobaciones y avance.

## Módulo Administración (DNATO v3): de la especificación a los requerimientos

La especificación DNATO v3 (`doc/v3/dnato/`) proponía construir sobre el DNATO actual. Rodolfo la
replanteó (2026-11-03): se arma un **módulo nuevo dentro de Tools**, `traz-comp-adm`, que usa las mismas tablas (más lo
que haga falta agregar), copia la registración y el ingreso tal cual, tiene pantallas hechas de cero con datos por
DataServices, y deja a DNATO funcionando en paralelo y para lo que necesita el agente. Las cuatro reglas
completas están en [REQ-001](REQ-001-administracion-analisis.md).

De la especificación se usa el **qué** (requisitos, casos de prueba, maquetas, reglas de negocio); el
**cómo** sale del análisis de REQ-001. Los requerimientos se pueden escribir por adelantado, en
Borrador, pero a Pablo se le pasan de a uno y cada uno se revisa con lo aprendido en el anterior
(guía, sección 2.3). Orden propuesto (los números se confirman al escribirlos):

| REQ | Qué | Bloqueado por |
|---|---|---|
| REQ-001 | Análisis inicial | — |
| REQ-002 | Esqueleto del módulo `traz-comp-adm` (Rodolfo crea antes el repositorio): dentro de Tools, con sesión, permiso por pantalla, protección contra envíos falsificados y empresa tomada de la sesión desde el primer día | REQ-001 aprobado |
| REQ-003 | Registración e ingreso copiados tal cual, en paralelo con DNATO; las pruebas DNATO-UC-001 a 008 pasan contra la copia | REQ-002 |
| REQ-004 en adelante | Pantallas nuevas, siguiendo las entregas E1 a E12 de `doc/v3/dnato/PROMPT_CLI_DNATO_V3_BUILD.md` (planes, usuarios y roles, menús, cuota del agente, cargas masivas, formularios) | REQ-002 y el orden que proponga REQ-001 |

**Objetivo futuro**, sin fecha: cuando el módulo ande bien, redirigir las direcciones de DNATO al
módulo, migrar también la identidad del agente y **apagar DNATO**.

Fuera de esta lista, y no asignado a Pablo: lo de identidad que necesita reunión de arquitectura
(cambio de empresa en Tools C-1, dirección de retorno de OAuth C-3, definición única de administrador
C-5) y los secretos del repositorio de DNATO (C-7, infraestructura).

Los casos DNATO-UC-001 a 028 del catálogo describen **cómo funciona DNATO hoy** (se relevaron en
agosto de 2026 para las pruebas de regresión de producción). No son el diseño del módulo nuevo.
