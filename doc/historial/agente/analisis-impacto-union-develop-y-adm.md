# Análisis de impacto — Unir los agentes en `develop` y mudar Conocimiento a Administración

## Objetivo

Qué es: qué se rompe, qué choca y qué hay que decidir para (1) unir `develop-v3.5` (los agentes de IA) en `develop` y (2) mudar las pantallas de Conocimiento de la consola de Dnato al módulo Administración (`traz-comp-adm`). Para quién: el PM y Pablo Marrelli, que lo aprueban antes de que se toque código. Cuándo leerlo: antes de empezar la unión y antes de escribir el REQ-020. Qué NO cubre: el pasaje a DEMO y PRODUCCIÓN ([despliegue-v3.5-agentes-demo-prod.md](../../despliegue/despliegue-v3.5-agentes-demo-prod.md)) ni el apagado de Dnato (REQ-018).

- **Estado:** 🟡 para aprobar. Relevado el 2026-12-18 y vuelto a revisar el 2026-12-21.
- **Comparado:** `origin/develop` en `17a6aa77` (#740, solo documentación sobre #739), `origin/develop-v3.5` en `d36d0453` más el arreglo de #738 (`f263be8c`), `traz-comp-adm` en su `develop`.
- **Cómo:** unión simulada con `git merge-tree` (no modifica nada), lectura de los dos lados y consultas de solo lectura a la base de desarrollo.

> **Resultado de la unión (2026-12-21, rama `chore/sync-develop-con-develop-v3.5`):** chocaron **25** archivos (los 18 de la sección 3 y 7 de pruebas de Tareas que sumó la #641; en esos queda la versión de los agentes, que ya refleja los errores corregidos). S-1, S-2 y S-3 resueltos como se propone acá: una sola copia en `ALMDataService.dbs`, marca por dominio como ADR-019 y nuestras metas en `v2.8.1.9`. Apareció un riesgo que este análisis no tenía: cuatro indicadores nuevos del Tablero que Kuntur no vigila (H-96 en `doc/agente/hallazgos.md`).

## 1. Decisiones ya tomadas por el PM (2026-12-18)

1. **Primero se une, después se muda.** La consola sigue en Dnato mientras tanto.
2. A Conocimiento entran **expertos, curadores y súper usuarios**. Expertos y curadores no ven el resto de la Consola.
3. La mudanza la hace el equipo de los agentes **con el método y el diseño de Pablo**; Pablo revisa.
4. La mudanza se hace **toda en una rama aparte**. Vuelve a `develop` solo si lo nuevo anda **y** los casos de prueba actuales de Administración salen todos en verde sobre esa rama.

```mermaid
flowchart LR
  V["develop-v3.5<br/>agentes"] -->|"Etapa 2: unir"| D["develop<br/>(con Administración)"]
  D -->|"Etapa 3: rama aparte"| R["feature/req-020<br/>Conocimiento en Administración"]
  R --> P{"¿Lo nuevo anda y<br/>ADM todo en verde?"}
  P -- sí --> D
  P -- no --> R
```

## 2. Qué hay en cada lado

- Se separaron el 2026-10-26 (`3e71e0f6`). `develop-v3.5` tiene unos 410 commits propios; `develop`, unos 560.
- **`develop` trae:** Administración completa (REQ-001 a REQ-017) y la marca por dominio (REQ-019). Última corrida de Pablo: 388 pruebas, **381 bien, 0 mal, 7 salteadas** (`doc/v3/administracion/FASE-3-CORRIDA-ADM-2026-12-18.md`). Las 7 salteadas son de interfaz (REQ-016) y se corrieron aparte sobre una copia de la base: 7 de 7 bien el 2026-12-17. De los 86 casos, **81 tienen prueba en verde** y 5 quedan pendientes: las cargas masivas (`ADM-UC-230` a `234`), que se prueban en DEMO ([detalle por caso](https://github.com/Trazalog/traz-tools/blob/develop/doc/v3/administracion/DETALLE-POR-CASO-ADM-2026-12-18.md)).
- **`develop-v3.5` trae:** motor `agente/`, su base `db/agente/` (001 a 042), el módulo `traz-comp-agente`, avisos (`ntf`), metas (`kpi`) y la fachada MCP ampliada.
- REQ-018 (apagar Dnato) está en pausa **hasta esta unión**.

## 3. Unir: lo que git avisa (18 archivos)

| Riesgo | Archivo | Qué pasa | Propuesta |
|---|---|---|---|
| 🔴 | `application/helpers/menu_helper.php` | Los dos corrigieron el mismo error (un padre con su primer hijo deshabilitado no mostraba los demás): nosotros en H-16, Pablo en #721. Además, Pablo agregó `menu_resuelto()` y sus ayudantes | Queda **el archivo de Pablo entero**. Su `menu()` lleva `data-testid="adm-tools-menu"` y `data-origen="respaldo"`, que usan sus pruebas; el nuestro no. Nuestra reescritura se descarta |
| 🟡 | `application/views/layout/Admin.php` | Los dos agregan un bloque en el mismo lugar: la marca por dominio y el panel de Quirqui | Quedan **los dos**, primero la marca |
| 🟡 | `application/views/layout/perfil.php` | Nosotros borramos un resto («BLOQUE PRUEBA») donde Pablo agregó «Mi empresa», la cuota y «Consola» | Queda lo de Pablo, sin el comentario sobrante |
| 🟢 | `doctest/catalogo/SCHEMA.md`, `catalogo.schema.json`, `generators/validate-catalog.ts` | Pablo agregó el módulo `ADM` y nosotros `AGE` | Van los dos |
| 🟢 | `doctest/scripts/doctest.mjs`, `flows/registrar-empresa.ts`, `pages/tar/TareasEstandarPage.ts`, 4 pruebas de Dnato (UC-008, 010, 014, 014-018) | Pablo las mejoró; nuestra versión es más vieja. En UC-010 y UC-014 él sacó la marca de «falla conocida» porque el error ya está corregido | Queda lo de Pablo |
| 🟢 | `doc/v3/STATE.md`, `CONTEXT-PACK.md`, `doc/hallazgos/REGISTRO.md`, `doc/infra/ambientes.md` | Texto agregado por los dos | Van los dos. En `ambientes.md` hay dos secciones 5: la de los agentes pasa a 6 y se corren las siguientes |
| 🟢 | `ayuda/index.html` | Generado | **No se edita a mano**: se regenera con DocTest |

## 4. Unir: lo que git NO avisa

Estos archivos se unen «sin choque», pero el resultado está mal o hay que mirarlo.

| # | Riesgo | Qué pasa | Propuesta |
|---|---|---|---|
| S-1 | 🔴 | **`ALMDataService.dbs` queda con piezas repetidas.** Los dos lados agregaron lo mismo en lugares distintos: las consultas `getTransportistasMovimientoInterno` y `setTransportistaMovimientoInterno`, y sus dos recursos (`GET /movimientoInterno/transportistas/moin/{moin_id}`, `POST /movimientoInterno/transportista`). Cada rama tiene una copia; la unión deja dos. El paquete de WSO2 se despliega todo o nada | Dejar una sola copia: las cuatro piezas son **idénticas** en los dos lados (comparadas). Control automático de repetidos en la etapa 2. **No verificado:** si WSO2 rechaza el servicio o se queda con una; los dos lados ya tienen otras repeticiones viejas (`extraerCantidadLote`, `POST /articulo`) y no se tocan |
| S-2 | 🟡 | **Dos decisiones con el número ADR-015:** `ADR-015-marca-por-dominio.md` (propuesta, 13 archivos la citan) y `ADR-015-avisos-tools.md` (37 archivos la citan) | Renumerar la de marca, que tiene menos citas y todavía está propuesta, al primer número libre (ADR-019). **Lo decide Pablo con el PM** |
| S-3 | 🟡 | **Versión de base `v2.8.1.8` usada por los dos** para cosas distintas: formularios globales (Pablo) y metas por pedido e hito (agentes). No se pisan, pero el orden de ejecución queda ambiguo | Mover la nuestra a `v2.8.1.9`, con su vuelta atrás y las citas. La de Pablo **ya está aplicada en la base de desarrollo**, así que conserva su número |
| S-4 | 🟡 | **`BPM.php`:** nuestro `getUser()` busca un solo usuario en Bonita en vez de traer los ~600. `setPasswordUsuario()` de Pablo lo usa en el alta de empresa | Compatible al leerlo: devuelve la misma forma. **Hay que probar un alta de empresa** en Administración |
| S-5 | 🟢 | **`constants.php`:** se suman `AGE`, `REST_AGENTE` y otras con `ADM` y la marca. `AGENTE_DNATO_OAUTH` toma solo la ruta de `DNATO`, así que la marca no la rompe | Sin cambios. Verificado: sin errores de sintaxis |
| S-6 | 🟢 | **`admin_dashboard.php`:** la tarjeta «Tu plan y uso» de Pablo y el bloque de objetivos nuestro quedan en la misma pantalla | Mirarla en computadora y celular |
| S-7 | 🟢 | **El panel de Quirqui depende de que su opción esté en el menú.** Con el menú nuevo (`menu_resuelto_en_tools`, hoy en «no») podría desaparecer | **Verificado en desarrollo:** el menú nuevo incluye «Agente Minero» para el administrador de la 191. Si una empresa tiene un plan sin esa opción, el panel no aparece: es lo esperable |
| S-8 | 🟡 | **La cuota de IA no descuenta.** Pablo muestra «🤖 usadas/total», pero los agentes no llaman a `/cuota/consumir` | No se resuelve en la unión. Queda como tarea aparte y hay que definir **qué cuenta como una consulta** |

Sin cruce entre los dos lados: `agente/`, `db/agente/`, `assets/agentes/`, `traz-comp-agente` y los punteros de submódulos (solo difiere `traz-comp-adm`, que existe únicamente en `develop`).

## 5. Mudar Conocimiento a Administración

### Qué se muda

Ocho pantallas: Entrevistas, Documentos, Temas, Validación cruzada, Curaduría, Conocimiento, Feedback y Entrevista inicial.

| Hoy en `traz-comp-dnato` | Líneas | Qué se hace |
|---|---|---|
| `views/consola/` (12 vistas), `consola.js`, `consola.css` | ~1.490 | **Se rehacen** con el diseño de Pablo |
| `Consola.php`, `Consola_model.php`, `Motor_agentes.php`, `consola_trazalog.php` | ~500 | Se adaptan |
| `JwtIssuer::issueConsola()` | ~25 | Ver punto C-3 |
| 7 imágenes de Faustino | — | Se copian |

**El motor no cambia:** sus 31 rutas `/trazalog/*` validan el contenido del permiso, no de qué pantalla viene (ADR-016).

### Puntos de choque

| # | Tema | Hoy en Administración | Propuesta |
|---|---|---|---|
| C-1 | **Quién entra** | `ADM_Controller::tiene_permiso()` conoce `superusuario`, `administrador` y `miembro` | Sumar `trazalog`: súper usuario, o rol «Experto Trazalog» o «Curador Trazalog» con membresía activa en la empresa interna (9000). Cada acción controla además si es solo de curador. **Es el archivo base de seguridad: lo aprueba Pablo** |
| C-2 | **Barra lateral** | `_consola_sidebar.php` es único; dice fijo «solo súper usuarios» | Grupo nuevo «Conocimiento». El grupo «Consola Trazalog» se muestra solo al súper usuario, y el texto del pie sale del rol |
| C-3 | 🔴 **Quién firma el permiso hacia el motor** | Administración no tiene firma propia; la clave privada vive en Dnato | **Decisión de arquitectura, va a taller:** (a) Administración firma con la misma clave, o (b) se la pide a Dnato. Está atada a REQ-018, que ya pedía esa reunión |
| C-4 | **Diseño** | Sin Bootstrap ni AdminLTE; rojo `#E63327`, DM Sans, barra de 248 px, `.card`, `.tbl`, `.btn`, `data-testid="adm-…"` | Se siguen sus maquetas (`doc/v3/dnato/mockups/`). Se conservan Faustino a la vista, A−/A+ y Anterior/Siguiente, que aprobó el PM en la prueba |
| C-5 | **Datos** | Todo sale de `ADMDataService` | Un controlador `Conocimiento` hace de puente al motor, con lista fija de acciones. No se toca `ADMDataService.dbs` |
| C-6 | **Protección de envíos** | `adm_token` en todo pedido que no sea de lectura | Reemplaza al código propio de nuestra consola |
| C-7 | **Pruebas y ayuda** | Cada caso con su prueba en verde | Casos `ADM-UC-300` en adelante (el último usado es 292) y su sección en el manual. Hoy nuestras pantallas **no tienen** pruebas automáticas |
| C-8 | **Roles y usuarios** | — | Los dos roles existen solo en desarrollo, sembrados por `preparar_prueba.py`. Falta el SQL con vuelta atrás para los demás ambientes |

### Condición para volver a `develop`

1. Ramas `feature/req-020-…` en `traz-comp-adm` y en `traz-tools`, creadas desde `develop` ya unido. El puntero del submódulo apunta a **su rama**, no a su `develop`.
2. Nada intermedio entra a `develop`. Si `develop` avanza, se trae hacia la rama y se repite la corrida.
3. Pruebas nuevas en verde y bloques D y E del [guion](../../agente/guion-prueba-agentes.md) completos.
4. **La corrida de Administración sobre la rama da lo mismo que en `develop`** (hoy 381 bien, 0 mal, 7 salteadas), **más las 7 de interfaz corridas aparte** sobre la copia de la base (`DOCTEST_MIGRACION_UI=1`). Un caso que pase a rojo frena la vuelta. La corrida tarda alrededor de 1,3 horas.
5. Recién ahí se proponen juntas las dos: submódulo, puntero y traz-tools.

## 6. Orden de ejecución y vuelta atrás

| Paso | Qué | Cómo se vuelve atrás |
|---|---|---|
| 1 | Unir lo pendiente: traz-tools #737, #738, #720 y #641 (las dos últimas son de noviembre y diciembre y siguen vigentes; #641 son pruebas de Tareas y suma choques de ese tipo con `develop`), traz-comp-bpm #11 y #14, ddpe-tools-pro #248, traz-comp-dnato #61 | Revertir esa propuesta |
| 2 | Actualizar los punteros de `traz-comp-bpm`, `traz-comp-tareasestandar` y `ddpe-tools-pro` en `develop-v3.5` | Volver al puntero anterior |
| 3 | Rama `chore/sync-develop-con-develop-v3.5` desde `develop`, con las secciones 3 y 4 resueltas | Descartar la rama: `develop` no se tocó |
| 4 | Pruebas del motor, catálogo, corrida ADM y guion sobre esa rama | — |
| 5 | Propuesta a `develop`, con visto bueno de Pablo y del PM | `git revert -m 1` de la unión |
| 6 | Llevar los 7 commits de #61 también a `develop` de Dnato | Revertir |
| 7 | REQ-020 en su rama aparte (sección 5) | Descartar la rama |

La unión en `develop` es solo de código: no ejecuta scripts en ninguna base ni despliega WSO2.

## 7. Qué tiene que aprobar cada uno

- [ ] **Pablo:** queda su `menu_helper.php` (sección 3).
- [ ] **Pablo y PM:** qué ADR-015 se renumera (S-2).
- [ ] **PM:** mover nuestro script a `v2.8.1.9` (S-3).
- [ ] **PM:** cuota de IA como tarea aparte (S-8).
- [ ] **Pablo:** permiso `trazalog` en su controlador base y grupo nuevo en su barra (C-1, C-2).
- [ ] **PM y Pablo:** la carga masiva real de Kuntur (H-93, hoy simulada) espera a que `ADM-UC-230` a `234` se prueben en DEMO. No frena la unión.
- [ ] **PM, en taller:** quién firma el permiso hacia el motor (C-3). **No frena la unión; sí frena el REQ-020.**
