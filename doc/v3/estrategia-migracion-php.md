# Estrategia de migración de PHP y de CodeIgniter — Trazalog Tools

## Objetivo

Propuesta de arquitectura para sacar a Trazalog Tools de PHP 5.6 y llevarlo a la última versión de PHP
**sin cambiar de framework**: Tools se queda en CodeIgniter 3, con la versión que mantiene la comunidad
copiada dentro del repo y tratada como código propio. Explica por qué se descartan CodeIgniter 4 y
Laravel, y suma el camino de infraestructura: contenedores, bases de datos y Bonita. **Termina en un DEMO nuevo
con todo en contenedores, en Google**; producción va en un segundo plan (8.6). Está
escrito para el PM y para quien necesite el porqué de cada paso. **Validada por Rodolfo el 2026-12-23**
([ADR-021](../adr/ADR-021-php85-ci3-comunitario-y-contenedores.md)). El trabajo, paso a paso, está en la
[guía de Pablo](../../requerimientos/GUIA-MIGRACION-PHP85-PABLO.md) y en REQ-021 a REQ-033. **No cubre** el detalle archivo por archivo de lo que se
rompe: el inventario se regenera con los pasos del anexo 13.1.

- **Fecha:** 2026-12-23 (undécima versión: validada, con las cantidades recontadas al escribir los requerimientos; la décima: el plan llega hasta un DEMO nuevo con todo en contenedores; producción
  pasa a un segundo plan y el cambio de proveedor queda afuera)
- **Reemplaza:** las decisiones IDR-004 ("PHP 8.2 LTS en v4, 4 a 8 semanas") e IDR-002
  ("no usar contenedores todavía") de `TRAZALOG_v3_MCP_ARCHITECTURE.md` (sección 10). ADR-011 (WSO2 sin
  Docker) no se toca.
- **Cómo se hizo:** lectura de CONTEXT-PACK 1.13, los ADR 003 a 019, los requerimientos de
  Administración, los documentos de `doc/infra/` y el análisis de octubre; mediciones sobre
  `origin/develop` del 2026-12-21 y sobre cada submódulo en la versión que `develop` tiene fijada;
  versiones y precios verificados en la web el 21 y 22 de diciembre (fuentes en el anexo 13.4); pruebas
  reales en PHP 5.6 y 8.5 (sección 7). **No se entró a ningún servidor:** lo que se dice de ellos sale
  de la documentación del repo.
- **Convención:** lo marcado con 🔶 es un **supuesto propio**, sin fuente que lo respalde.

---

## 1. Resumen ejecutivo

**La situación**

- 🔴 Producción y DEMO corren **PHP 5.6.40**, sin parches de seguridad desde 2019, sobre **CentOS 7**,
  sin soporte desde junio de 2024.
- 🔴 El framework es **CodeIgniter 3.1.10**. La rama oficial 3.x quedó en "solo mantenimiento" y no
  recibió los ajustes para PHP 8.2 en adelante.
- 🟡 El destino que figura en el documento canónico, **PHP 8.2, se queda sin soporte el 31/12/2026**.
  "LTS" en PHP tampoco existe: todas las versiones duran 4 años.
- 🟢 La última versión es **PHP 8.6** (19/11/2026). La anterior, **8.5**, tiene parches hasta fin de 2029.
- 🟢 **Probado en PHP 8.5:** de 3.849 archivos solo 3 no compilan, la herencia de clases no tiene
  choques, y Tools **arranca** con el CodeIgniter 3 comunitario tanto en 5.6 como en 8.5 (sección 7).
- 🟢 **Dnato no se migra: ya lo reemplaza Administración** (`traz-comp-adm`). AssetPlanner está en retirada
  (lo reemplaza `traz-tools-man`). La migración se piensa para **Tools solo**.

**La recomendación**

> Migrar PHP a la 8.5 y **quedarse en CodeIgniter 3**: se reemplaza el núcleo por la versión de la
> comunidad (3.4.9), que queda copiada en el repo y se mantiene como código propio.
> **Laravel y CodeIgniter 4 quedan descartados.** Laravel se reabre solo si pasa algo de la sección 5.5.
> Antes de armar los contenedores se pasa todo de **WSO2 EI 6.5 a Micro Integrator** (8.3) y se completa
> **DocTest** en los módulos comunes y Producción (8.4). Después se arma un servidor nuevo en Google con
> contenedores, se prueba con las bases de DEMO y por último entran también las bases y Bonita: queda un
> **DEMO nuevo con todo en contenedores** (8.5). **Ahí termina este plan.** Producción se migra con un
> segundo plan, también en Google (8.6).

**Por qué**

| Pregunta | Respuesta corta |
|---|---|
| ¿El salto al CodeIgniter comunitario es grande? | **No.** Tools ya está en la versión 3 (3.1.10) y el comunitario es la 3.4.9: mismos nombres, carpetas y forma de escribir. Cambia por dentro (sección 5.2). |
| ¿Hasta cuándo aguanta CodeIgniter 3? | Mientras lo mantengamos. Hoy lo adapta la comunidad a cada PHP nuevo; si deja de hacerlo, el núcleo son 171 archivos que ya viven en el repo. |
| ¿Por qué no Laravel? | Cuesta 5 veces más, tiene riesgo alto, y lo que la migración busca (seguridad) lo dan PHP 8.5, el servidor nuevo y la configuración. Detalle en 5.3 y 5.4. |
| ¿Y CodeIgniter 4? | Es una reescritura casi tan cara como Laravel, para quedar en algo parecido a lo de hoy. |
| ¿Se mantienen pantallas y estructuras de datos? | **Sí, sin cambios.** Tablas, APIs de WSO2, pantallas y sesión quedan como están. |
| ¿Conviene usar contenedores? | Sí, para todo: Tools, Micro Integrator, Bonita y bases, cada uno en el suyo (secciones 9.2 y 9.3). |
| ¿Se puede sacar el PostgreSQL 9.4 de Bonita? | Sí, pero con una prueba previa: Bonita 7.7 no está certificado para motores nuevos (sección 9.4). |
| ¿Y cambiar de proveedor? | Fuera de este plan. Se busca recién cuando producción ande bien en contenedores en Google, y se muda **todo junto, bases incluidas** (sección 9.5). |

**Los tres caminos de framework**

| | 🅰️ CodeIgniter 3 propio | 🅱️ CodeIgniter 4 | 🅲 Laravel 13 |
|---|---|---|---|
| Qué es | Cambiar la carpeta `system/` y corregir 5 focos | Reescribir controladores, modelos y carga de módulos | Lo mismo, más ajustes en las pantallas |
| Esfuerzo 🔶 (días de trabajo de una persona) | **51 a 82** | **≈ 250 a 300** | **≈ 300 a 360** |
| ¿Convive con PHP 5.6? | ✅ Sí | ❌ Pide 8.2 o más | ❌ Pide 8.3 o más |
| ¿Se puede hacer por partes? | ✅ Cambio por cambio | ⚠️ Con dos aplicaciones en paralelo | ⚠️ Con dos aplicaciones en paralelo |
| Riesgo para producción | Bajo | Alto | Alto |
| Futuro del framework | Comunidad hoy; propio si hace falta | Vigente, comunidad chica | Vigente, el más usado de PHP |
| Veredicto | ✅ **Destino** | ❌ Descartado | ❌ Descartado (se reabre según 5.5) |

El esfuerzo de esta tabla es solo el de PHP, hasta producción inclusive. **Este plan, hasta el DEMO nuevo,
suma 127 a 214 días** 🔶, con Micro Integrator, DocTest, bases y Bonita.

**El plan de trabajo con su esfuerzo** está en la sección 8. **El camino de infraestructura**, en la
sección 9. **Lo que el PM tiene que decidir**, en la sección 12.

---

## 2. Cómo funciona Tools hoy

### 2.1 El recorrido de un pedido

```mermaid
flowchart LR
    N["Navegador<br/>(jQuery + AJAX)"] --> I["index.php<br/>CodeIgniter 3"]
    I --> R["Rutas por módulo<br/>(HMVC)"]
    R --> C["Controlador"]
    C --> S["Sesión PHP<br/>email, empresa, usuario"]
    C --> M["Modelo"]
    M -->|"wso2() / REST"| W["WSO2<br/>DataServices y APIs"]
    M -->|"BPM.php"| B["Bonita"]
    M -.->|"acceso directo<br/>(a eliminar)"| P[("PostgreSQL")]
    C --> V["Vista PHP<br/>o respuesta JSON"]
    W --> P
```

- **Una sola puerta:** todo entra por `index.php`. La única ruta fija es el tablero (`dash`); el resto
  se resuelve por nombre de módulo y controlador.
- **Módulos:** cada uno vive en `application/modules/<nombre>/` con sus controladores, modelos y
  vistas. Quince son repositorios aparte (submódulos); `traz-comp-agente` está dentro de este repo.
- **HMVC (el agregado "MX"):** se usa **solo** para encontrar el módulo y cargar sus archivos. No hay
  llamadas de un módulo a otro por ese mecanismo. Los módulos se referencian con constantes (`ALM`,
  `PRD`, `ADM`, `MAN`…), y cada módulo puede traer su propio archivo de constantes.
- **Se carga todo en cada pedido:** sesión, base de datos, `REST`, `BPM` y 18 ayudantes globales.
- **Las pantallas** son PHP común con HTML adentro; los formularios se envían por AJAX y el controlador
  contesta JSON (559 respuestas de ese tipo).

### 2.2 Identidad y sesión

- **El ingreso lo hace Administración** (`traz-comp-adm`), dentro de Tools: entrar, salir, elegir empresa,
  cambiar de usuario y emitir la credencial de los agentes. El cambio (REQ-018) se unió a `develop` el
  22/12/2026 (#750 y `traz-comp-adm` #24). **Dnato queda reemplazado y no se migra.**
- **La sesión es la columna vertebral:** de ahí salen el correo, la empresa (`empr_id`) y el usuario de
  Bonita. Solo `empresa()` se usa en unos 360 lugares.
- **No hay un control central de acceso:** los "ganchos" del framework están apagados y cada
  controlador valida la sesión por su cuenta. La excepción es Administración, que tiene una clase base
  (`ADM_Controller`) con control de sesión, permisos y protección de envíos.
- **Hacia WSO2, Tools se presenta con un permiso de aplicación**, igual para todos, y manda la empresa
  como dato. El permiso por usuario (ADR-008/009) existe para el conector MCP y para los agentes.

### 2.3 De dónde salen los datos

| Módulo | Controladores | Modelos | Pantallas | Accesos directos a la base | Llamadas a APIs |
|---|---|---|---|---|---|
| Raíz de Tools + agente | 15 | 14 | 85 | 3 | 108 |
| Almacenes | 27 | 27 | 60 | **534** | 63 |
| Administración (`traz-comp-adm`) | 9 | 19 | 47 | **178** (excepción provisoria, se cierra en REQ-033) | 72 |
| Formularios | 3 | 1 | 13 | 59 | 1 |
| Pañol | 11 | 7 | 41 | 56 | 57 |
| Mantenimiento (`traz-tools-man`) | 30 | 30 | 67 | **0** | 157 |
| Residuos | 22 | 19 | 105 | 0 | 240 |
| Producción (trazasoft) | 25 | 21 | 88 | 10 | 150 |
| Otros 8 módulos | 24 | 26 | 167 | 25 | 160 |
| **Total** | **166** | **164** | **673** | **865** | **≈ 1.000** |

- **Tools es, sobre todo, una cáscara sobre WSO2.** El acceso directo a la base está concentrado en
  Almacenes (62 %) y Administración (21 %).
- **Los 534 de Almacenes son líneas de código, y cerca de la mitad ya no se usa** (revisado el 2026-12-23 sobre `develop`).
  Siguiendo la cadena pantalla → controlador → modelo, 52 de las 128 funciones con consulta directa siguen en uso: unas
  280 líneas. El resto es código viejo que ninguna pantalla llama. Es un seguimiento por programa, con las operaciones
  principales confirmadas a mano: el número es aproximado 🔶.

  | En Almacenes | Operaciones |
  |---|---|
  | Ya van por servicio | Crear un pedido, ajustes de stock, movimientos internos, histórico, listado de stock, entrega detallada |
  | Siguen directo a la base | Artículos (listar, crear, editar, dar de baja), recepción de materiales, **registrar una entrega**, listados de pedidos y de entregas, stock valorizado, punto de pedido |

  Para artículos ya existen servicios de alta, edición y baja en `ALMDataService`, pero la pantalla no los llama. El
  conector MCP usa servicios propios (`toolsALMAPI`): armarlos no cambió las pantallas. **No frena la migración a PHP 8.5**:
  las consultas directas siguen andando. Se pasan a servicios en la tarea 3.7
  ([REQ-033](../../requerimientos/REQ-033-pasar-consultas-directas-a-servicios.md)).
- **Mantenimiento marca el modelo a seguir:** 30 controladores y ningún acceso a la base (ADR-014).
- **Los agentes no dependen de PHP:** el motor es un servicio aparte en Python (ADR-A14). En Tools hay
  un módulo de 8 archivos que le habla por HTTP.

### 2.4 Lo que está en retirada

| Pieza | Situación | Efecto sobre esta migración |
|---|---|---|
| **Dnato** | **Reemplazado por `traz-comp-adm`** (REQ-018 unido). Las pantallas de Conocimiento ya se mudaron (REQ-020, unido el 2026-12-23). Falta la configuración por servidor y apagarlo | **No se migra.** El servidor nuevo nace sin Dnato |
| **AssetPlanner** | Se está portando a `traz-tools-man`; el original se retira al terminar | **No se migra.** Lo que se migra es Mantenimiento, ya dentro de Tools |
| **Sesión compartida con Dnato** | Ya no hace falta: el ingreso vive en Tools | Ninguno en el servidor nuevo |

---

## 3. Versiones vigentes (verificado el 2026-12-21)

| Versión de PHP | Arreglos de errores hasta | Parches de seguridad hasta | Comentario |
|---|---|---|---|
| 5.6 (hoy) | — | 2019 | 💀 Sin soporte hace 7 años |
| 8.2 (destino del doc canónico) | — | 31/12/2026 | 💀 Se queda sin soporte en días |
| 8.3 | terminó | 31/12/2027 | Corta vida útil |
| 8.4 | 31/12/2026 | 31/12/2028 | Aceptable |
| **8.5** | **31/12/2027** | **31/12/2029** | ✅ **Recomendada** |
| 8.6 (la última) | fin de 2028 🔶 | fin de 2030 | Salió hace un mes; va por la 8.6.1 |

| Framework | Última versión | PHP que exige | Soporte |
|---|---|---|---|
| CodeIgniter 3 oficial | 3.1.13 (2022) | 5.3.7 o más; probado hasta 8.1/8.2 | Solo mantenimiento |
| CodeIgniter 3 comunitario (`pocketarc/codeigniter`) | 3.4.9 | 5.4 a 8.7 | Activo, a cargo de voluntarios. Compatibilidad con PHP y arreglos críticos de seguridad; sin funciones nuevas |
| CodeIgniter 4 | 4.7.x | 8.2 o más | Solo se mantiene la última versión |
| Laravel | 13 (17/03/2026) | 8.3 a 8.6 | Errores hasta fines de 2027, seguridad hasta 17/03/2028. Una versión mayor por año |

---

## 4. ¿Qué tan grande es pasar a CodeIgniter 4?

Es una reescritura. La guía oficial avisa que la versión 4 no es compatible hacia atrás.
Lo que cambia, medido sobre Tools:

| Qué cambia en CodeIgniter 4 | Cuánto código nuestro toca |
|---|---|
| Todas las clases pasan a tener "espacio de nombres" y carga automática | Los 166 controladores y 164 modelos |
| Desaparecen `$this->load->model()` y `$this->load->view()` | Cientos de usos en todos los módulos |
| Desaparece el "super objeto" `get_instance()` | Los 18 ayudantes globales, entre ellos `wso2()` y los de sesión |
| Cambia cómo se lee lo que manda el navegador (`$this->input->post()`) | Casi todos los controladores |
| Cambia la sesión (formato y forma de usarla) | Los 18 ayudantes y todo control de sesión de los controladores |
| **HMVC deja de existir.** Los módulos se arman de otra forma | La estructura de los 16 módulos y sus constantes de carga cruzada |
| La configuración pasa de arreglos a clases | `config.php`, `constants.php`, `database.php`, `autoload.php` |

Lo que **casi no cambia**: el HTML de las pantallas y el JavaScript del navegador.

**Conclusión:** se paga una reescritura para quedar en un framework parecido al actual y con menos
comunidad que Laravel. Si se va a reescribir, conviene hacerlo hacia Laravel.

---

## 5. La decisión de framework: CodeIgniter 3 propio, sin Laravel

### 5.1 Qué significa "apropiarse" de CodeIgniter 3

- El núcleo del framework (la carpeta `system/`, 171 archivos PHP) **ya vive copiado dentro del repo**.
- Se reemplaza una vez por la versión comunitaria 3.4.9. Desde ahí es código nuestro: si hace falta
  tocarlo, se toca, igual que se hizo con Bonita.
- Mientras la comunidad siga activa, se traen sus versiones nuevas (una carpeta, sin tocar los módulos).
  Si se retira, lo seguimos adaptando nosotros.

### 5.2 Qué tan grande es el salto de la 3.1.10 a la 3.4.9

Es un salto **dentro de la misma versión mayor**. Comparación archivo por archivo de los dos núcleos:

| Qué se miró | Resultado |
|---|---|
| Nombres, carpetas y forma de escribir controladores, modelos y vistas | Iguales |
| Ayudantes del framework | La misma lista |
| Librerías del framework | La misma lista, menos `Encrypt` (la vieja). **Tools no la usa** |
| Cambios internos | Casi todos los archivos del núcleo tienen ajustes: unas 3.800 líneas, sin contar comentarios |
| Opciones de configuración que desaparecen | `allow_get_array`, `global_xss_filtering`, `standardize_newlines`, `rewrite_short_tags`. Tools las tiene en los valores que coinciden con el comportamiento nuevo |
| Opciones nuevas | `cookie_samesite`, `sess_samesite`, `log_filename` |
| Otras cosas que quita | El conector viejo de SQLite. Tools no lo usa |
| Sesión | Cambió el manejo interno para PHP 8. Se prueba en la tarea 1.1 |
| Resultado en PHP 5.6 | Tools responde **igual** que con el núcleo actual (sección 7) |

- **Lo que declara el proyecto comunitario:** mantener la compatibilidad con cada PHP nuevo, aplicar
  arreglos críticos de seguridad, no sumar funciones y no cambiar el comportamiento. Parte de la rama
  3.2 oficial, que nunca se publicó, y **repone** lo que esa rama había quitado.
- ⚠️ **Punto a vigilar:** la sesión. Hay que probar entrar, salir, cambiar de empresa y sesión vencida con
  el núcleo nuevo (tarea 1.1).

### 5.3 CodeIgniter 3 propio contra Laravel

| Tema | CodeIgniter 3 propio | Laravel 13 |
|---|---|---|
| Esfuerzo 🔶 | 51 a 82 días | 300 a 360 días **más** |
| Riesgo para producción | Bajo: cambio por cambio, con vuelta atrás | Alto: dos aplicaciones conviviendo más de un año |
| Seguridad de PHP y del servidor | La dan PHP 8.5 y el servidor nuevo | Igual: no depende del framework |
| Arreglos de seguridad del framework | Los trae la comunidad mientras siga activa; después son nuestros. Nadie avisa | Equipo dedicado y avisos públicos |
| Protecciones de fábrica (envíos falsificados, cookies seguras, control central de acceso) | Existen, hay que activarlas y extenderlas. Administración ya las usa | Vienen activas |
| Manejo de base de datos, el punto fuerte de Laravel | No aplica | Se aprovecha poco: los datos van por WSO2 |
| Pantallas | Sin cambios | Ajustes mecánicos en 673 archivos |
| Conocimiento del equipo | El que ya tiene | Hay que aprenderlo |
| Conseguir gente 🔶 | Cada vez más difícil | Fácil |
| Costo de mantenerse al día 🔶 | Pocos días por año, y solo si la comunidad deja de hacerlo | Una versión mayor por año: cada versión tiene unos dos años de soporte |
| Piezas nuevas (colas, tareas programadas, emisor de permisos) | Ninguna | Muchas |

### 5.4 Por qué no Laravel

1. **El motivo de la migración es la seguridad**, y la seguridad sale de tres cosas: PHP con soporte,
   servidor con soporte y configuración bien puesta. Ninguna pide cambiar de framework.
2. **Tools usa poco framework:** rutas, carga de módulos, sesión y pantallas. La regla del proyecto es
   llevar la lógica a las APIs, así que el PHP tiende a achicarse. Invertir más de 300 días en la capa
   que se quiere adelgazar va en contra de esa regla.
3. **Lo mejor de Laravel acá no se usa:** su manejo de base de datos queda afuera porque los datos van
   por WSO2.
4. **Cuesta 5 veces más y tiene riesgo alto**, sin ningún cambio que el usuario vea.
5. **Laravel trae un costo que hoy no existe:** subir de versión mayor todos los años.
6. **Lo nuevo de Trazalog ya vive fuera de PHP:** los agentes en Python, el conector MCP en WSO2.
7. **El núcleo es chico y está sin modificar** (sección 7): mantenerlo adentro es abordable.

**Lo que se resigna:** que alguien más vigile las fallas del framework, las protecciones que Laravel
trae activas de fábrica (acá se activan a mano, segundo plan, 8.6) y la facilidad para conseguir gente.

### 5.5 Cuándo reabrir la decisión

Laravel vuelve a evaluarse si pasa **alguna** de estas cosas:

- La comunidad abandona el proyecto **y** aparece una falla grave que no podamos corregir adentro.
- Una versión nueva de PHP rompe el núcleo y adaptarlo cuesta más de 🔶 10 días.
- Hace falta sumar equipo y no se consigue gente que acepte trabajar en CodeIgniter 3.
- Se decide rehacer las pantallas por otro motivo (por ejemplo, cambiar la interfaz completa).

### 5.6 Referencia: CodeIgniter 4 contra Laravel

Se conserva como respaldo de por qué ninguno de los dos se elige.

| Capacidad | CodeIgniter 4 | Laravel 13 | ¿Le sirve a Trazalog? |
|---|---|---|---|
| Aprendizaje viniendo de CodeIgniter 3 | Bajo: los conceptos se parecen | Medio-alto | Importa: el equipo es chico |
| Manejo de base de datos | Constructor de consultas, modelos simples | Eloquent y migraciones | **Poco**: los datos van por WSO2 |
| Llamar a APIs externas | Cliente básico | Cliente completo (reintentos, simulación para pruebas) | **Mucho**: Tools hace ~1.000 llamadas |
| Control de acceso central | Filtros | "Middleware", integrado | **Mucho**: hoy cada controlador se cuida solo |
| Identidad y permisos | Paquete aparte (Shield) | Integrado; servidor OAuth con paquete oficial | **Mucho**: podría alojar el emisor de permisos, que hoy está en Administración |
| Protección de envíos (CSRF) | Sí | Sí, activa de fábrica | Mucho: hoy solo la tiene Administración |
| Tareas programadas y en segundo plano | Básico | Integrado | Medio |
| Módulos por carpeta | Sí | Sí, con paquetes | Mucho: son 16 módulos |
| Pruebas automáticas | Sí | Sí, más herramientas | Medio: ya existe DocTest |
| Pantallas | PHP común | PHP común o Blade (optativo) | Las pantallas actuales sirven en los dos |
| Comunidad y gente para contratar 🔶 | Chica | La más grande de PHP | Mucho a futuro |
| Ritmo de actualización | Tranquilo | Una versión mayor por año | ⚠️ Laravel exige actualizar todos los años |
| Licencia | Libre, $0 | Libre, $0 | Cumple ADR-005 |

**A favor de CodeIgniter 4:** más parecido a lo que el equipo conoce, más liviano, menos actualizaciones.
**En contra:** comunidad chica, menos piezas hechas, mismo costo de reescritura.

**A favor de Laravel:** resuelve de fábrica lo que hoy se hace a mano en Tools (control de acceso,
protección de envíos, llamadas a APIs con reintentos, emisión de permisos). **En contra:** es el camino
más caro, obliga a actualizar cada año, y su punto más fuerte (la base de datos) acá se usa poco.

---

## 6. Estrategia recomendada

```mermaid
flowchart TD
    H["Hoy<br/>PHP 5.6 · CodeIgniter 3.1.10 · WSO2 EI 6.5"] --> E1["Etapa 1<br/>Código que corre en 5.6 y en 8.5"]
    H --> E2["Etapa 2<br/>WSO2 EI 6.5 a Micro Integrator"]
    H --> E3["Etapa 3<br/>DocTest: módulos comunes y Producción"]
    E1 --> E4["Etapa 4<br/>Servidor nuevo con contenedores<br/>(Tools + Micro Integrator)"]
    E2 --> E4
    E3 --> E5
    E4 --> E5["Etapa 5<br/>Prueba general<br/>con las bases de DEMO"]
    E5 --> E6["Etapa 6<br/>Bases y Bonita en contenedores"]
    E6 --> D["🏁 DEMO nuevo<br/>todo en contenedores, en Google"]
    D -.-> P2["Segundo plan<br/>Pruebas y migración<br/>de producción, en Google"]
    P2 -.-> PR["Mucho después<br/>Buscar otro proveedor"]
```

| Etapa | Qué se hace | Vuelta atrás |
|---|---|---|
| **1. Código doble** | Reemplazar `system/` por CodeIgniter 3 comunitario; corregir los focos de la sección 7. Todo sigue andando en 5.6 | Total: son cambios comunes por PR |
| **2. Micro Integrator** | Llevar todos los objetos del EI 6.5 al MI 4.5 y comparar las respuestas de los dos (8.3) | Total: el EI sigue prendido; volver es cambiar una dirección |
| **3. DocTest** | Escribir los casos y las pruebas que faltan, y correrlos primero contra el sistema de hoy (8.4) | No toca el sistema |
| **4. Servidor nuevo** | Máquina en Google con Tools (PHP 8.5) y el MI en contenedores, apuntando a Bonita y bases de DEMO | No toca producción |
| **5. Prueba general** | Todo DocTest en el servidor nuevo, todavía con las bases y el Bonita del DEMO actual (8.5) | El DEMO actual sigue andando |
| **6. DEMO nuevo** | Entran las bases y Bonita en contenedores, se repite la prueba y el servidor queda como DEMO (8.5) | El DEMO actual sigue prendido 30 días |

**Este plan no cambia el servidor de producción.** Lo único que puede llegarle es el código de la etapa 1, por
los despliegues habituales: sigue andando en PHP 5.6.

**Por qué este orden**

- 🔒 Cierra primero el riesgo de seguridad, con el cambio más chico posible.
- ↩️ En la etapa 1 el mismo código corre en el servidor viejo y en el nuevo: no hay salto al vacío.
- 🧪 DocTest hace de red de seguridad, y se corre **antes** contra el sistema viejo: así se
  distingue lo que rompió la migración de lo que ya estaba roto.
- 🔀 WSO2, PHP y bases se cambian de a uno. Si algo falla, se sabe cuál fue.
- ✅ El paso más delicado (cambiar el núcleo del framework) ya se probó en seco y arranca.
- 🪶 Administración, Mantenimiento y agentes siguen su curso sin reescribirse a mitad de camino.

**Trabajos que siguen valiendo aunque no haya Laravel**

1. **Sacar el acceso directo a la base** de Almacenes, Formularios y los módulos chicos (ya es regla del proyecto). Entró al
   plan como tarea 3.7.
2. **Extender el control central de acceso** de Administración al resto de Tools (deuda H-091).

---

## 7. Qué se probó y qué apareció

Pruebas hechas el 2026-12-22 sobre `origin/develop` con sus 15 submódulos en la versión fijada
(3.849 archivos PHP), en contenedores con **PHP 5.6** y **PHP 8.5.14**. Cómo repetirlas: anexo 13.1.

| Prueba | Resultado |
|---|---|
| ¿Compila cada archivo en PHP 8.5? | ✅ Todos menos **3**: `system/libraries/Profiler.php` (se va con el núcleo nuevo) y 2 pantallas de Residuos que **tampoco compilan en 5.6**, o sea que hoy ya están rotas o sin uso |
| ¿Choca la herencia de clases? (en PHP 8 sería error fatal) | ✅ **0 choques** sobre 534 clases |
| ¿Alguien modificó el núcleo `system/` a mano? | ✅ **No.** Es idéntico al CodeIgniter 3.1.10 original: se puede reemplazar sin perder nada |
| ¿Arranca Tools con el núcleo actual en PHP 8.5? | ✅ Arranca, con 30 a 37 avisos de funciones en desuso por pedido |
| ¿Arranca con el CodeIgniter 3 comunitario (3.4.9) en PHP 8.5? | ✅ Arranca, y los avisos bajan a 10 a 16 (los que quedan son de código nuestro) |
| ¿Y el comunitario en PHP 5.6? | ✅ Arranca y responde **igual** que el núcleo actual |
| Analizador de compatibilidad 5.6 a 8.5 sobre el código propio | ✅ Sin sintaxis prohibida. Solo avisos de funciones en desuso (tabla de abajo) |

⚠️ **Alcance de la prueba de arranque:** se hizo por línea de comandos, con tres direcciones (tablero,
una inexistente y el ingreso de Administración), sin sesión, sin WSO2 y con una base vacía en memoria
para no tocar ninguna base real. Demuestra que el framework y la carga de módulos funcionan; **no
reemplaza** la prueba de los circuitos completos (etapa 5).

**Lo que hay que corregir**

| Foco | Qué es | Cantidad |
|---|---|---|
| A1 | Núcleo de CodeIgniter sin ajustes para PHP 8 | Carpeta `system/` (reemplazo directo) |
| A2 | `wso2()` falla con respuestas vacías o planas | 6 copias |
| A3 | Función eliminada (`each`) en HMVC | 2 copias, 1 línea cada una |
| A4 | Funciones de listas que pueden recibir "nada" o un solo elemento. En 5.6 dan un aviso; en 8 cortan la página | **80** de riesgo alto y **434** de riesgo medio (recontadas el 2026-12-23) |
| A5 | Los errores de base pasan a cortar la página | 1 archivo de configuración |
| A6 | Pantallas de Residuos que no compilan (fuera de este plan, 8.7) | 2 |
| A7 | Funciones en desuso (siguen andando en 8.5) | 5 `strftime`, 5 `utf8_encode`, 18 `curl_close`, 32 `htmlentities` sin opciones, 4 casos a revisar de precedencia |

**Foco A4 por módulo** (heurístico: tiene falsos positivos, cada caso se confirma al tocarlo)

| Módulo | Riesgo alto | Riesgo medio |
|---|---|---|
| Administración | 14 | 143 |
| Mantenimiento | 14 | 54 |
| Almacenes | 13 | 25 |
| Residuos (fuera de este plan, 8.7) | 11 | 13 |
| Producción (trazasoft) | 8 | 29 |
| Pañol | 1 | 46 |
| Raíz de Tools y agente | 3 | 67 |
| Otros 7 módulos | 16 | 57 |
| **Total** | **80** | **434** |

---

## 8. Plan de trabajo y esfuerzo

Todo el esfuerzo está en **días de trabajo de una persona** y es 🔶 **estimación propia**, armada con
las cantidades de la sección 7. No incluye tu tiempo de revisión, los 30 días de observación ni
el segundo plan (producción). Con
agentes trabajando en paralelo el calendario se acorta; el esfuerzo total no.

### 8.1 El plan — PHP 8.5 con CodeIgniter 3 comunitario

> **Ya está bajado a requerimientos:** REQ-021 a REQ-033, en el orden y con las comprobaciones de la
> [guía de Pablo](../../requerimientos/GUIA-MIGRACION-PHP85-PABLO.md).

| # | Tarea | Depende de | Días |
|---|---|---|---|
| **Etapa 0 — Preparación** | | | **3 a 5** |
| 0.1 | Aprobar este documento; ADR nuevo y nota en IDR-004 | — | 1 |
| 0.2 | Control automático en cada PR con el rango 5.6 a 8.5, en Tools y en los 15 submódulos | 0.1 | 2 a 3 |
| 0.3 | Guardar en el repo el inventario y los programas del análisis | 0.1 | 0,5 a 1 |
| **Etapa 1 — Código que corre en 5.6 y en 8.5** | | | **22 a 34** |
| 1.1 | Reemplazar `system/` por el comunitario 3.4.9, con análisis de impacto y regresión en 5.6 | 0.1 | 3 a 5 |
| 1.2 | Corregir `each` en HMVC (A3) | 0.1 | 0,5 |
| 1.3 | Corregir `wso2()` en sus copias, con análisis de impacto (A2). Sin unificarlas: no hacen lo mismo (REQ-022) | 0.1 | 2 a 3 |
| 1.4 | Modo de error de la base (A5) | 0.1 | 1 |
| 1.5 | Revisar y corregir las llamadas de riesgo alto (A4): las 80 menos las de Residuos, DDPE y SEIN | 0.2 | 5 a 7 |
| 1.6 | Revisar las de riesgo medio (A4), con la misma exclusión; corregir las que se confirmen | 0.2 | 6 a 10 |
| 1.8 | Probar los 18 reportes de KoolReport del alcance en 8.5 y corregir (los otros 13 son de Residuos y DDPE) | 1.1 | 3 a 5 |
| 1.9 | Librerías copiadas en Administración (contraseñas, correo, captcha, credencial de los agentes) | 1.1 | 1 a 2 |
| **Etapa 2 — De WSO2 EI 6.5 a Micro Integrator** (8.3) | | | **12 a 22** |
| 2.1 | Inventario de lo que corre en el EI de DEMO y de producción contra lo que hay en el repo: servicios, APIs, secuencias, conectores, librerías agregadas, tareas programadas y registro | 0.1 | 1 a 2 |
| 2.3 | Armar y desplegar el paquete de Tools por ambiente, partiendo de `deploymcp.sh` | 2.1 | 2 a 3 |
| 2.4 | Comparador automático: las 627 consultas de lectura contra el EI y contra el MI, con la misma base. Corregir diferencias | 2.3 | 6 a 11 |
| 2.5 | Tools en PHP 5.6 apuntando al MI: DocTest para las 514 operaciones que escriben y los procesos de Bonita | 2.4 | 2 a 3 |
| 2.6 | Conectores aparte: Firebase y Tango | 2.3 | 1 a 3 |
| **Etapa 3 — DocTest de los módulos comunes y Producción** (8.4) | | | **52 a 85** |
| 3.1 | Mapa de cobertura automático (pantalla por pantalla) y control en cada PR | 0.1 | 2 a 3 |
| 3.2 | Recorredor: abre todas las pantallas de los módulos dentro del alcance y falla ante cualquier error de PHP, de WSO2 o del navegador | 0.1 | 2 a 4 |
| 3.3 | Producción: 🔶 unos 31 casos nuevos con su prueba | 3.1 | 10 a 16 |
| 3.4 | Completar Almacenes y Pañol (🔶 unos 34 casos nuevos) y las 30 pruebas que faltan para casos ya escritos | 3.1 | 15 a 24 |
| 3.5 | Carga de datos de prueba: artículos, stock y producción | 3.1 | 3 a 5 |
| 3.7 | Pasar a servicios las consultas directas en uso: Almacenes, módulos chicos, Formularios y, al final, Administración. Pedido por el PM el 2026-12-23 (REQ-033). Se hace antes de 3.6 | 3.3 y 3.4 | 19 a 31 |
| 3.6 | Correr todo contra el DEMO actual y guardar el resultado como referencia | 3.2 a 3.5 y 3.7 | 1 a 2 |
| **Etapa 4 — Servidor nuevo con contenedores** | | | **7 a 12** |
| 4.1 | Máquina en Google con Rocky Linux 9 y Docker; proxy de entrada con los certificados | 0.1 | 2 a 3 |
| 4.2 | Imagen de Tools (PHP 8.5, Apache, extensiones, los 15 submódulos); configuración por ambiente; carpetas persistentes | 0.1 | 2 a 4 |
| 4.3 | Imagen del Micro Integrator con el paquete de Tools; bases, Bonita y claves por ambiente | 2.4 | 1 a 2 |
| 4.4 | Desplegar apuntando a Bonita y bases de DEMO; adaptar el programa de despliegue | 1.1 y 4.3 | 2 a 3 |
| **Etapa 5 — Prueba general con las bases de DEMO** (8.5) | | | **11 a 18** |
| 5.1 | Regenerar el cliente de Google de las notificaciones | 4.2 | 1 a 2 |
| 5.2 | DocTest completo en el servidor nuevo con bases de DEMO, comparado con la referencia de 3.6 | 3.6 y 4.4 | 3 a 4 |
| 5.3 | Revisión a mano solo de lo que DocTest no puede mirar: impresiones, reportes, avisos al celular, aplicación móvil | 5.2 | 3 a 4 |
| 5.4 | Corregir lo que aparezca (colchón) y repetir 5.2 hasta que dé todo verde | 5.3 | 4 a 8 |
| **Etapa 6 — DEMO nuevo, con todo en contenedores** (8.5) | | | **20 a 38** |
| 6.1 | Prueba de Bonita 7.7 sobre PostgreSQL 16 y sobre 11 (9.4). Se puede adelantar: no depende de nada | 0.1 | 2 a 4 |
| 6.2 | Motor PostgreSQL en contenedor, con copia de las bases de DEMO; ajustar servicios de datos y funciones a la versión nueva | 5.4 y 6.1 | 8 a 15 |
| 6.3 | Bonita 7.7 en contenedor, con sus procesos | 6.2 | 2 a 4 |
| 6.4 | MariaDB en contenedor. AssetPlanner, si todavía no se retiró, también, tal cual está y con PHP 5.6 🔶 | 5.4 | 2 a 4 |
| 6.5 | Streaming Integrator (avisos y Tango) en contenedor | 6.2 | 1 a 3 |
| 6.6 | DocTest completo otra vez, ahora con todo adentro; corregir lo que aparezca | 6.2 a 6.5 | 3 a 5 |
| 6.7 | Encenderlo como DEMO: dominio, tareas programadas, respaldo diario y vigilancia. Escribir el segundo plan | 6.6 | 2 a 3 |
| **Total** | | | **127 a 214** |

**De dónde sale el total:** PHP y servidor 43 a 69 días, Micro Integrator 12 a 22, DocTest 33 a 54, consultas
a servicios 19 a 31, bases y Bonita 20 a 38. Son **26 a 43 semanas de una persona**, o 🔶 **15 a 23 semanas de calendario** con las etapas
1, 2 y 3 en paralelo.

```mermaid
gantt
    title Calendario orientativo (semanas desde la aprobación)
    dateFormat X
    axisFormat %s
    section Preparación
    Etapa 0                        :0, 1
    section En paralelo
    Etapa 1 (código doble)         :1, 6
    Etapa 2 (Micro Integrator)     :1, 5
    Etapa 3 (DocTest)              :1, 7
    Prueba de Bonita (6.1)         :1, 2
    Consultas a servicios (3.7)    :7, 10
    section Servidor
    Etapa 4 (contenedores)         :5, 7
    Etapa 5 (prueba general)       :10, 13
    Etapa 6 (DEMO nuevo)           :13, 18
```

**Qué puede achicar el plan:** tratar la tarea 1.6 como "la detectan las pruebas" en vez de revisarla
entera (ahorra hasta 10 días, y en los módulos con DocTest es razonable; en Yudica
conviene revisarla igual, porque no tiene prueba automática).
**Qué puede agrandarlo:** que el
inventario del EI traiga sorpresas que los reportes de KoolReport fallen de fondo y que
Bonita no ande sobre un PostgreSQL nuevo.

### 8.2 Referencia: cuánto costaría Laravel (camino descartado)

Se conserva para respaldar la decisión de la sección 5 y por si se reabre. Regla usada 🔶: medio día por controlador, un cuarto por modelo y 0,15 por pantalla; más una base
común y un 20 % de pruebas. Sirve para comparar módulos entre sí y dimensionar el proyecto.

| Bloque | Qué incluye | Días |
|---|---|---|
| Base común | Esqueleto, ingreso y sesión, control central de acceso, cliente de WSO2, cliente de Bonita, menú, marca por dominio, los 18 ayudantes globales | 30 a 40 |
| Mantenimiento | 30 controladores, 30 modelos, 67 pantallas | 33 |
| Residuos | 22 / 19 / 105 | 32 |
| Producción (trazasoft) | 25 / 21 / 88 | 31 |
| Almacenes | 27 / 27 / 60 (más pasar a servicios unas 280 líneas en uso, de 534) | 29 + 🔶 10 a 15, como techo |
| Raíz de Tools y agente | 15 / 14 / 85 | 24 |
| Administración | 9 / 19 / 47 | 16 |
| Pañol | 11 / 7 / 41 | 13 |
| Otros 9 módulos | 27 / 27 / 180 | 47 |
| Pruebas y ajustes | 20 % | 50 a 60 |
| **Total** | | **≈ 300 a 360** |

Equivale a **14 a 17 meses de una persona**. Con CodeIgniter 4 el número baja poco (≈ 250 a 300),
porque las pantallas cambian menos y el resto se reescribe igual.

**Orden sugerido:** base común → un módulo chico que solo use APIs (Códigos o Calendario) como piloto →
Mantenimiento (ya no toca la base) → el resto, dejando Almacenes para el final.

### 8.3 De WSO2 EI 6.5 a Micro Integrator

**Por qué ahora.** El soporte del EI 6.5.0 terminó el 09/06/2023; el del MI 4.5.0 llega por lo menos al
31/10/2028. Además desarrollo ya usa el MI y DEMO y producción el EI, y esa diferencia rompió
artefactos varias veces: obligó a reescribir 23 consultas y toda la API de Mantenimiento.

**Qué hay que pasar** (repo, `origin/develop` del 2026-12-23)

| Objeto | Cantidad |
|---|---|
| Servicios de datos de Tools | 22, con 1.141 operaciones: 627 leen y 514 escriben. Sin contar los 2 de Residuos (8.7) |
| APIs de Tools | 8, con 125 recursos |
| Secuencias, plantillas y entradas locales | 13, 2 y 1 |
| Conexiones a bases | 2 (PostgreSQL de Tools y MariaDB de AssetPlanner) |
| Proyectos aparte | Firebase y Tango. La báscula y los gestionadores de residuos quedan afuera (8.7) |

**Qué está probado y qué no**

- ✅ El proyecto **ya se empaqueta para el MI 4.5.0** y ese mismo paquete corre en `mcp-trazalog`. El MI es
  también el entorno local de desarrollo. No hay que convertir el formato.
- ⚠️ **El MCP ejercita solo una parte:** toca **8 de los 22 servicios** (Almacenes, Núcleo, Mantenimiento
  y Equipos, Pañol, Procesos, Tareas e Indicadores) y, de ellos, solo algunas operaciones. Producción
  (5 servicios), Logística, Formularios, Administración, Trazabilidad, QR, avisos,
  bandeja y tareas estándar **no pasan por el MCP**. Por eso existe el comparador de la tarea 2.4.
- ✅ **Producción tiene todos sus servicios en el repo:** `PRDDataService`, `PRDEtapaDataService`,
  `PRDLoteDataService`, `PRDNoConsumiblesDataService` y `ProduccionDataService`, con 223 operaciones.
- 🟡 **Servicios fuera del paquete principal:**

| Servicio | Dónde está | Qué hacer |
|---|---|---|
| `ddpeSicpoaDataService`, `SeinDataService`, los 2 de Residuos y `sema/PRDDataService` | Submódulos, repo y sin versionar | Son de implementaciones que no están en producción: fuera de este plan (8.7) |
| `produccionTest` | Copia vieja en el submódulo de Producción. Lo nombran dos modelos que **ninguna pantalla llama**: los listados de camiones usan Logística | No se migra; borrar los dos modelos |

**Diferencias a resolver**

| Tema | EI 6.5 | MI 4.5 |
|---|---|---|
| Despliegue | Archivos sueltos copiados al servidor | Un paquete (`.car`) que lleva adentro bases, Bonita y claves del ambiente |
| Registro | Se edita en la consola web | Archivos dentro del paquete |
| Consola de administración | `:9443/carbon` | No existe; se usa la línea de comandos o el tablero aparte 🔶 |
| Puerto | 8280 | 8290. En Tools se cambia en `HOST` (`constants.php`) |
| Nombres de servicio | — | Hay llamadas con `PANDataservice` y `PANDataService`: confirmar mayúsculas |

**Quién más llama al EI.** AssetPlanner, los procesos del Streaming Integrator (Tango, avisos,
Yudica y JLMI) y 🔶 la aplicación móvil. El EI se apaga cuando **todos** apunten al MI o estén retirados. Los
dos pueden convivir porque usan las mismas bases. En este plan se apaga el de DEMO; el de producción, en el
segundo; las tareas programadas tienen que correr en uno solo.

**Terminado cuando:** las 627 lecturas dan igual en los dos, DocTest pasa con Tools apuntando al MI, y
el registro de accesos del EI queda sin pedidos durante una semana 🔶.

### 8.4 DocTest: módulos comunes y Producción

**Alcance definido por el PM el 2026-12-23**

| Grupo | Módulos | Cómo se prueba |
|---|---|---|
| ✅ Con DocTest | Administración, Agentes, Mantenimiento, Tareas, Almacenes, Pañol, bandeja de procesos y **Producción** | Prueba automática |
| 🔁 De utilidad | Formularios, Códigos, Calendario, Notificaciones | Sin casos propios: se prueban al usarlos desde los módulos de arriba |
| ✋ A mano | Yudica: en uso, y sus datos no existen en DEMO | En el segundo plan, con producción (8.6) |
| 🚫 Afuera | DDPE, Residuos y SEIN: implementaciones de Procesos que nunca salieron a producción (8.7). Dnato: reemplazado | — |

**Cómo está hoy** (casos vigentes, y cuántos tienen una prueba automática que los nombra)

| Módulo | Casos | Con prueba | Qué falta |
|---|---|---|---|
| Administración | 86 | 86 | ✅ Nada |
| Agentes | 9 | 9 | ✅ Nada |
| Mantenimiento | 43 | 38 | 5 pruebas |
| Tareas | 22 | 17 | 5 pruebas, y que el PM valide los casos |
| Almacenes | 24 | 11 | 13 pruebas y los casos de 15 controladores |
| Pañol | 7 | 0 | 7 pruebas y los casos de 9 controladores |
| **Producción** | **0** | **0** | 🔴 Todo: 22 controladores |

**Cómo se hace**

1. **Primero ancho:** el recorredor (3.2) abre todas las pantallas del alcance y ataja la falla más probable,
   páginas que se cortan en PHP 8.
2. **Después profundidad:** Almacenes → Pañol → lo que falta de Mantenimiento y Tareas → Producción,
   que hoy no tiene clientes (orden definido por el PM el 2026-12-23).
3. **Los módulos de utilidad se cubren de paso:** los casos tienen que incluir por lo menos un formulario
   dinámico, una lectura de código QR, un calendario y una notificación. Sin eso, el supuesto "si anda lo
   común, anda la utilidad" queda sin comprobar.
4. **Referencia antes de migrar** (3.6): la misma corrida contra el DEMO de hoy.
5. **Regla de salida:** toda pantalla del alcance con al menos un caso validado y su prueba en verde. Los
   errores conocidos se aceptan **uno por uno** por el PM.

⚠️ Validar unos 65 casos nuevos lleva tiempo **tuyo**, que no está en los días estimados.

### 8.5 Del servidor nuevo al DEMO nuevo

```mermaid
flowchart LR
    A["Paso 1<br/>Tools y Micro Integrator en<br/>contenedores, con bases y<br/>Bonita del DEMO actual"] --> B{"¿DocTest<br/>todo verde?"}
    B -->|"no"| A
    B -->|"sí"| C["Paso 2<br/>Copiar bases y Bonita<br/>a contenedores"]
    C --> D{"¿DocTest<br/>todo verde?"}
    D -->|"no"| C
    D -->|"sí"| E["🏁 DEMO nuevo"]
```

**Paso 1 — con las bases del DEMO actual** (etapa 5). Prueba PHP 8.5 y el Micro Integrator sin cambiar nada más.
Los dos servidores comparten bases: las tareas programadas quedan apagadas en el nuevo, para que no corran dos
veces. Antes se respaldan las bases, porque la prueba completa crea empresas y datos.

**Paso 2 — todo adentro** (etapa 6). Se **copian** las bases a contenedores del servidor nuevo y se levanta ahí
Bonita. Desde ese momento no depende en nada del DEMO viejo.

- Las bases de Tools y de Bonita se copian **en el mismo momento**: los casos de una apuntan a la otra.
- El control automático de ambiente se arma acá: compara la base y el Bonita que ve cada pieza y frena el
  arranque si no coinciden. En producción va a ser imprescindible.
- Los servidores del conector MCP y del motor de agentes siguen aparte, como dice ADR-011 🔶. Hay que
  apuntarlos al DEMO nuevo.

**Terminado cuando:** DocTest da igual que la referencia de 3.6 con todo en contenedores, el servidor se puede
volver a levantar desde cero con las imágenes y un respaldo, y el DEMO viejo pasa 30 días sin uso.

### 8.6 Lo que sigue: segundo plan, producción en Google

Se escribe al terminar este, con lo aprendido en el DEMO nuevo (PM, 2026-12-23). Tiene su propio plan de pruebas
y su propia migración, **siempre en Google**. Ya se sabe que tiene que cubrir:

| Tema | Qué hay que resolver |
|---|---|
| Copia de las bases | Ventana de corte según el tamaño real (dato I5) y cómo se vuelve atrás: con bases copiadas, lo cargado después del pase no está en el servidor viejo |
| Configuración | Bases, Bonita, claves del emisor, dominios, archivos subidos, tareas programadas, avisos y Tango. Todo junto: si una pieza queda apuntando a DEMO responde sin errores, con datos equivocados |
| Pruebas | DocTest completo **no se corre en producción**: crea empresas y datos, y tiene un bloqueo a propósito. Hace falta una prueba corta de solo lectura (`doctest-smoke-prod.yml`, nombrada pero sin escribir) |
| Yudica | En uso, sin datos en DEMO y sin DocTest. Prueba a mano el mismo día: pedido de punta a punta, stock e integración con Tango 🔶 |
| Limpieza (🔶 5 a 8 días) | Apagar el EI de producción, levantar las reglas "solo 5.6" y "escribir para el EI 6.5", corregir las funciones en desuso (A7), declarar las librerías en Composer |
| Capas de seguridad (🔶 13 a 21 días) | Marcas de seguridad en las cookies (0,5 a 1), verificar certificados (1 a 2), protección contra envíos falsificados (6 a 10), control central de acceso (5 a 8). Se pueden probar antes en el DEMO nuevo |

### 8.7 Fuera de este plan: las implementaciones de Procesos

El módulo de **Procesos** es un juego de herramientas para diseñar procesos y después implementarlos a medida.
No se vende dentro de una suscripción, y se superpone en parte con los pedidos de trabajo de Tareas. Sus
implementaciones no llevan DocTest (PM, 2026-12-23):

| Implementación | Para quién | Situación |
|---|---|---|
| **DDPE** (`ddpe-tools-pro`) | Dirección de Desarrollo Pecuario | Nunca salió a producción |
| **Residuos** (`traz-tools-resi`) | Secretaría de Ambiente | Nunca salió a producción. Si se usa, será en una instalación propia del cliente |
| **SEIN** (`sein-tools-almpantar`) | Servicios industriales | La empresa nunca lo usó |
| **Yudica** (`yudi-tools-almproc`) | Yudica | En uso: prueba a mano (8.6) |

**Qué significa para la migración:** el código de DDPE, Residuos y SEIN queda en el repositorio como está. No
se adapta a PHP 8.5, sus servicios no pasan al Micro Integrator y no se prueba. Como nadie los usa en
producción, no frenan ni este plan ni el de producción. La bandeja de procesos, que es común, sí tiene DocTest.

**Si alguna vez se retoman, ya está relevado:** 24 llamadas de riesgo en PHP 8 y 2 pantallas que no compilan
en Residuos; servicio de DDPE con 43 operaciones en `ddpe-tools-pro/api/dataservice/`; 2 servicios de Residuos
con 189 operaciones; `sema/PRDDataService`, que Residuos llama y no está en el repo; dirección de la báscula
fija en el código; conectores de báscula y de gestionadores de residuos.

---

## 9. Camino de infraestructura

### 9.1 Cómo está hoy

Según la documentación del repo (`doc/infra/`, `doc/v3/deployment-gcp.md`); no se entró a los servidores.

| Servidor (Google, `us-east1-b`) | Sistema | Qué corre |
|---|---|---|
| Producción `vm-production-assetplanner-inst1` | CentOS 7.9 | Apache + PHP 5.6 (Tools, AssetPlanner y Dnato hasta que se apague), WSO2 EI 6.5.0, Bonita 7.x y **tres motores PostgreSQL**. MariaDB de AssetPlanner: 🔶 se supone que también, a confirmar |
| DEMO `vm-demo-trazalog` | CentOS 7.9 | Lo mismo, con dos motores PostgreSQL |
| `mcp-trazalog` | Rocky Linux 9 | WSO2 APIM 4.6 y MI 4.5 para el conector MCP, instalados sin contenedores (ADR-011) |

| Motor PostgreSQL en producción | Puerto | Qué guarda | Sin soporte desde |
|---|---|---|---|
| 9.2.24 | 5432 | **No está documentado.** Hay que relevarlo | Noviembre de 2017 |
| 11.7 | 5434 | La base de Tools (`trazalog_tools`). Le faltan 15 versiones de arreglos: la última de la línea es la 11.22 | Noviembre de 2023 |
| 9.4.26 | 6432 | Bonita | Febrero de 2020 |

**Versiones de PostgreSQL con soporte hoy:** 15 (hasta 11/2027), 16 (hasta 11/2028), 17 (hasta 11/2029),
18 (hasta 11/2030) y 19, que salió el 19/11/2026 (hasta 11/2031).

Todo está en una sola máquina por ambiente: aplicación, integración, procesos y datos comparten
memoria, disco y punto de falla.

### 9.2 Contenedores: qué sistema operativo usar

Hay dos sistemas operativos distintos en juego, y se eligen por separado.

| Nivel | Recomendación | Por qué |
|---|---|---|
| **Dentro del contenedor** de Tools | Imagen oficial `php:8.5-apache`, que viene sobre **Debian 13** | La publica y actualiza el proyecto PHP; trae Apache y PHP ya armados. Se verificó que existe |
| **Servidor anfitrión** | **Rocky Linux 9** | Ya es la decisión vigente (IDR-001) y es lo que corre en `mcp-trazalog`. Soporte hasta 31/05/2032 |

- **Rocky Linux dentro del contenedor no conviene.** No hay imagen oficial de PHP sobre Rocky, y Rocky 9
  no trae PHP 8.5 en sus repositorios: habría que instalarlo desde un repositorio de terceros y
  mantener esa imagen a mano 🔶.
- **Debian 13** tiene parches hasta agosto de 2028 (extendidos hasta junio de 2030). Pesa poco, porque
  la imagen se vuelve a armar con cada actualización de PHP y toma la base vigente en ese momento.
- **Rocky Linux 10** (soporte hasta 31/05/2035) es alternativa para el anfitrión. Rocky no permite
  actualizar de la 9 a la 10 sin reinstalar. Se recomienda la 9 para tener una sola receta 🔶.
- **SELinux:** en Rocky viene activo y ya bloqueó una instalación anterior. Las carpetas que se
  comparten con el contenedor necesitan su etiqueta.

**Contenedor del Micro Integrator:** imagen oficial `wso2/wso2mi:4.5.0` (se verificó que existe; hay una
variante sobre Rocky Linux). Se queda en la 4.5.0 porque es la que ya corre en `mcp-trazalog`; la 4.6.0
salió en mayo de 2026 y puede venir después. Va en el mismo servidor que Tools, en otro contenedor.

**Qué va adentro y qué va afuera del contenedor de Tools**

| Cosa | Dónde | Comentario |
|---|---|---|
| Código de Tools y sus 15 submódulos | Adentro (imagen) | Una imagen por versión; volver atrás es cambiar de imagen |
| `database.php`, `config.php`, `constants.php` | Afuera, montados | Hoy el programa de despliegue los respalda y repone |
| Sesiones | Afuera, carpeta persistente | Hoy son archivos en el disco del servidor |
| Claves del emisor de la credencial de los agentes | Afuera, montadas como secreto | Desde REQ-018 las necesita cada servidor de Tools: `JWT_PRIVATE_KEY_PATH`, `JWT_PUBLIC_KEY_PATH` (o `application/config/keys/`) y `DNATO_ISSUER`. Nunca dentro de la imagen |
| Archivos que suben los usuarios | Afuera, carpeta persistente | Escriben en disco 12 lugares: Mantenimiento (7), Administración (3), Formularios y Notificaciones |
| Dominios y certificados (`cloudtrazalog.com`, Pirkai) | Proxy de entrada, en otro contenedor | Caddy, igual que en `mcp-trazalog` 🔶 |
| Tareas programadas | En el anfitrión, llamando al contenedor | El lanzamiento de OTs de Mantenimiento. La de KPIs queda junto a la base |

| A favor de usar contenedores | En contra |
|---|---|
| La misma imagen corre en local, DEMO y producción | Capa nueva para operar y aprender |
| La versión de PHP queda fijada y se cambia en una línea | Hay que rehacer `deploytools.sh`, que hoy actualiza el código en la carpeta web y además copia los artefactos de WSO2 en la misma máquina |
| Vuelta atrás en minutos | Sesiones y archivos subidos pasan a necesitar carpetas persistentes bien definidas |
| El servidor entero se puede volver a levantar desde cero | Contradice IDR-002: hay que registrarlo como decisión |

### 9.3 Las bases: en contenedor o en un servidor aparte

**Rendimiento.** Un motor de base en contenedor, con su disco propio montado, rinde casi igual que
instalado directo. Las mediciones publicadas no coinciden entre sí: van de "sin diferencia" a 2 a 4 %
menos por la red interna de Docker, y una habla de 18 % cuando los datos quedan en el sistema de
archivos del contenedor en vez de un disco montado. Lo que de verdad mueve el rendimiento es otra cosa:

- **Si la base comparte máquina** con PHP, WSO2 y Bonita, compiten por memoria y disco.
- **La distancia.** Las bases tienen que estar en la misma máquina o en la misma zona que la aplicación.

**Costo.** Precios de lista en Google, `us-east1`, sin compromiso, consultados el 2026-12-22:

| Opción | Costo extra por mes | A favor | En contra |
|---|---|---|---|
| **A. Misma máquina** que la aplicación, motor en su propio contenedor y con disco propio | US$ 0 de máquina | La más barata. Igual que hoy, pero ordenada | Compiten por recursos; si cae la máquina cae todo |
| **B. Máquina aparte** para datos | US$ 24 (2 núcleos compartidos, 4 GB) a US$ 49 (2 núcleos, 8 GB) | Recursos y respaldo independientes; se agranda sin tocar la aplicación | Otra máquina para cuidar |
| **C. Servicio administrado** (Cloud SQL) | ≈ US$ 110 (2 núcleos, 8 GB, 50 GB) 🔶 cálculo propio con la tarifa publicada | Respaldos y parches a cargo de Google | El más caro, y no es un contenedor: no se podría llevar igual a otro lado |

**Recomendación**

1. **Primero se prueba con las bases donde están** (etapa 5) y **después entran en contenedores** (etapa 6).
2. **Nunca dentro del contenedor de la aplicación.** Si van a Docker, en un contenedor propio, con disco
   propio y respaldo diario fuera del servidor.
3. **Destino sugerido 🔶: opción A al principio y B cuando el uso lo pida.** Es un supuesto: falta medir
   cuánta memoria y disco usa hoy producción (9.6). Docker le aporta poco a una base en rendimiento; lo
   que aporta es poder levantar un motor nuevo al lado del viejo y mudarse sin instalar nada.
4. **La opción C se descarta:** el objetivo es tener todo en contenedores.

### 9.4 Bonita y el PostgreSQL 9.4: bajar un motor

**Lo que se sabe**

- Bonita es la **7.7.0** en el servidor de pruebas; en producción figura como "7.x" (a confirmar).
- Su base está en un PostgreSQL **9.4.26**, sin parches desde febrero de 2020.
- La bandeja de tareas nueva lee esa base desde la base de Tools por un enlace entre motores.
- La documentación vieja de Bonita 7.7 ya no está publicada. La herramienta oficial de actualización
  exige pasar a PostgreSQL 11 al cruzar de la 7.8 a la 7.9: de ahí se deduce que **Bonita 7.7 está
  certificado solo para la línea 9.x** 🔶.
- La Bonita actual (2026.2) certifica solo PostgreSQL 16 y Java 17.

**¿Se puede poner todo en un solo motor?** Sí: un motor PostgreSQL aloja muchas bases. Cuatro aclaraciones:

1. **Bases separadas, no esquemas.** Bonita necesita dos lugares propios (motor de procesos y datos de
   negocio) y crea sus tablas en el espacio por defecto de su usuario. Conviene dejarlas como dos bases
   (`bonita` y `bonita_bdm`) dentro del mismo motor que `trazalog_tools`. Se baja un motor igual, cada
   base se respalda y restaura sola, y el enlace de la bandeja solo cambia de puerto. Meterlas como
   esquemas de la base de Tools queda fuera de lo que Bonita documenta 🔶.
2. **Pasarlas al motor 11.7 de producción no resuelve el soporte:** ese motor también está vencido.
3. **Bonita exige un ajuste del motor** (transacciones preparadas activas) que vale para todo el motor.
   No afecta a Tools, pero pide reiniciarlo.
4. **Un solo motor ata las versiones:** Tools y Bonita pasan a actualizarse juntos.

**Opciones**

| Opción | Qué se gana | Riesgo | Esfuerzo 🔶 |
|---|---|---|---|
| **a.** Mover las bases de Bonita al motor 11.7 actual | Un motor menos, ya | Bonita 7.7 sobre la 11 no está certificado; el motor sigue sin soporte | 3 a 5 días |
| **b.** Motor nuevo **PostgreSQL 16** y mudar ahí Tools y Bonita | Un solo motor **con soporte** (hasta 11/2028) | Bonita 7.7 sobre la 16 tampoco está certificado; Tools salta de la 11 a la 16 y hay que repasar DataServices y funciones | 10 a 20 días |
| **c.** Actualizar Bonita a la versión actual y usar la 16 | Todo con soporte y certificado | Proyecto grande: 7.7 → 7.8 → 7.13 → actual, con Java 17, procesos, `BPM.php` y la consulta de la bandeja | Sin estimar |

**Recomendación**

- **Primero una prueba barata** (2 a 4 días 🔶): copiar la base de Bonita de DEMO a un PostgreSQL 16 y a
  un 11 en contenedores, levantar una copia de Bonita 7.7 contra cada uno y correr los casos de
  procesos de DocTest.
- **Si anda en la 16, ir a la opción b.** Es la única versión donde coinciden un motor con soporte y la
  Bonita actual, por si algún día se actualiza. Si solo anda en la 11, la opción a queda como paso intermedio.
- **La opción c no se recomienda** mientras Bonita siga tratado como código propio y congelado.
- **No mezclarlo con la migración de PHP:** va en la etapa 6, con PHP 8.5 ya probado.

### 9.5 El servidor nuevo en Google

```mermaid
flowchart LR
    subgraph E5["Etapa 5"]
        N["Servidor nuevo<br/>proxy + Tools PHP 8.5<br/>+ Micro Integrator"]
        V["DEMO actual<br/>Bonita, bases,<br/>AssetPlanner"]
        N -->|"red interna"| V
    end
    subgraph E6["Etapa 6 — DEMO nuevo"]
        T["Un solo servidor, todo en contenedores:<br/>proxy, Tools, Micro Integrator, Bonita,<br/>PostgreSQL, MariaDB, Streaming Integrator"]
    end
    E5 --> E6
```

| Tema | Qué pasa | Qué hacer |
|---|---|---|
| Archivos subidos | Están en el disco del servidor actual | Copiarlos y montarlos como carpeta persistente |
| Red entre servidores (solo etapa 5) | Tools y el Micro Integrator tienen que llegar a Bonita, PostgreSQL y MariaDB del DEMO actual | Reglas de red internas. El PostgreSQL ya acepta conexiones de red, hoy más abiertas de lo debido (hallazgo previo) |
| Dominios y certificados | Viven en el Apache del servidor actual | Pasarlos al proxy del servidor nuevo |
| Despliegue | Un solo programa actualiza PHP y WSO2 en la misma máquina | Separarlo en dos |
| AssetPlanner | Sigue en PHP 5.6 hasta su retiro, y llama al EI | Apuntarlo al Micro Integrator y, en la etapa 6, ponerlo en su propio contenedor tal cual está 🔶 |

**Costo 🔶:** en la etapa 5 alcanza con una máquina de 8 GB (US$ 49 por mes). Con todo adentro conviene una de
16 GB, unos US$ 98 por mes (el doble de la anterior), a confirmar con el uso real (dato I2). El DEMO viejo se
paga en paralelo hasta apagarlo.

**Otro proveedor: fuera de este plan** (PM, 2026-12-23). Se busca recién cuando producción funcione bien en
contenedores en Google. Cuando llegue, se muda **todo, bases incluidas**: dejar una parte en Google sumaría
demora en cada consulta y lo haría inviable.

### 9.6 Datos que faltan relevar

Todos se obtienen **mirando, sin modificar nada**, en los servidores o en la consola de Google:

| # | Dato | Para qué |
|---|---|---|
| I1 | Tamaño de cada máquina y factura mensual actual | Elegir el tamaño del servidor nuevo |
| I2 | Memoria, procesador y disco que usa hoy producción | Decidir entre las opciones A y B de 9.3 |
| I3 | Qué guarda el PostgreSQL 9.2 y quién lo usa | Saber si se puede apagar |
| I4 | Versión exacta de Bonita en producción y de su conector a la base | Armar la prueba de 9.4 |
| I5 | Tamaño de las bases de Tools y de Bonita | Estimar la ventana de corte |
| I6 | Dónde corre la MariaDB de AssetPlanner en producción | Completar el mapa de 9.1 |
| I7 | Carpetas donde quedan los archivos subidos y las sesiones | Definir las carpetas persistentes |
| I8 | Lista completa de lo desplegado en el EI de DEMO y de producción, y quién lo llama según su registro de accesos | Tarea 2.1; saber cuándo se puede apagar |

---

## 10. El resto de los componentes afectados

### 10.1 Se tocan por la migración de PHP

| Componente | Hoy | Problema | Qué hacer | Etapa |
|---|---|---|---|---|
| CodeIgniter | 3.1.10 | Sin ajustes para PHP 8.2+; `Profiler.php` no compila | Pasar a la versión comunitaria | 1 |
| HMVC (MX de wiredesignz) | 5.5 | Abandonado; usa una función eliminada en PHP 8 (`each`) | Corregir 1 línea en 2 copias | 1 |
| Ayudante `wso2()` | 6 copias | Falla con respuestas vacías o planas | Corregir cada una sin unificarlas: no hacen lo mismo (núcleo: con análisis de impacto; REQ-022) | 1 |
| KoolReport (reportes) | 12 carpetas en 6 módulos, 31 reportes propios (18 dentro del alcance) | Anterior al soporte de PHP 8. El analizador solo le marca el conector de Oracle, que no se usa | Probar los 18 del alcance; dejar una sola copia | 1 a 5 |
| Cliente de Google (notificaciones) | con Guzzle 6 | Dependencias viejas | Regenerar con versiones actuales (no corre en 5.6) | 5 |
| Conexión a la base | PDO hacia PostgreSQL, mysqli hacia `assetv2` | En PHP 8 un error de consulta corta la página en vez de devolver "falso" | Fijar el modo de error en la configuración | 1 |
| Librerías copiadas en Administración | `Password`, `Sendmail`, `Recaptcha`, `Curl` | Vienen de Dnato; hay que probarlas en PHP 8 | Incluirlas en la nueva corrida del análisis | 1 |
| Emisor de la credencial de los agentes (en Administración) | firebase/php-jwt 5.5.1 🔶 (la copia que venía de Dnato) | Rama vieja de la librería | Probarla en PHP 8.5; subirla de versión después del pase | 1 |
| Composer (gestor de librerías) | Sin uso real; librerías copiadas a mano | No se sabe qué versión hay de cada cosa | Empezar a declararlas ahí | Segundo plan |
| Servidor | CentOS 7 | Sin soporte | Servidor nuevo con Rocky Linux 9 y Tools en contenedor (sección 9.2) | 4 |
| Regla de escritura de código | "Nada de sintaxis de PHP 7" | Hay que sostenerla hasta el cambio | Control automático con el rango 5.6 a 8.5 | Todas, hasta migrar producción |
| phpqrcode (códigos QR) | — | Ninguno (probado en 8.3) | Nada | — |

### 10.2 En desuso, sin relación con esta migración

| Componente | Estado | Recomendación |
|---|---|---|
| PostgreSQL 9.2, 9.4 y 11 | Los tres sin soporte | En DEMO, etapa 6 (sección 9.4); en producción, segundo plan. PHP 8 se conecta igual |
| WSO2 EI 6.5.0 (producción y DEMO) | Sin soporte desde junio de 2023 | Entra en el plan: etapa 2 (sección 8.3) |
| Bootstrap 3, AdminLTE 2, Bower | Sin soporte | Son del navegador. No mezclar con esta migración |
| Seguridad pendiente en Tools | Protección de envíos apagada fuera de Administración; cookie de sesión sin las marcas de seguridad; verificación de certificados desactivada en las llamadas a WSO2 | Segundo plan (sección 8.6) |

### 10.3 No se afectan

Bonita, MariaDB, el conector MCP, el motor de agentes (Python), el receptor de WhatsApp y la aplicación
móvil. PHP los llama por HTTP y eso no cambia con la migración de
PHP. Bonita y MariaDB sí cambian de lugar en la etapa 6.

---

## 11. Riesgos

| Riesgo | Probabilidad 🔶 | Cómo se cubre |
|---|---|---|
| Errores que solo aparecen usando el sistema (listas vacías o de un solo elemento) | Alta | Recorredor de pantallas y DocTest (8.4), mirando el registro de errores |
| CodeIgniter 3 comunitario pierde a sus voluntarios | Media | Lo desplegado sigue andando en PHP 8.5 hasta 2029; el núcleo vive en el repo y se mantiene adentro. Condiciones para reabrir Laravel en 5.5 |
| Aparece una falla de seguridad en el núcleo y nadie avisa | Baja a media | Revisar las novedades del proyecto comunitario al menos cada tres meses 🔶 |
| Dnato no se puede apagar en el servidor viejo porque Conocimiento sigue ahí | Baja | ✅ Resuelto: REQ-020 unido el 2026-12-23. Falta la configuración por servidor (REQ-018) |
| Los reportes de KoolReport fallan en PHP 8 | Media | Probarlos primero: es el componente menos verificado |
| Otros frentes escriben código "solo 5.6" o "solo 8" durante la transición | Media | Control automático en cada PR |
| Las capas de seguridad se postergan indefinidamente | Media | Incluirlas en el segundo plan, con fecha (8.6) |
| Producción sigue en PHP 5.6 y CentOS 7 mientras dure este plan | Segura | Es el costo de probar todo en DEMO primero. Escribir el segundo plan apenas cierre la etapa 6 |
| Bonita 7.7 no funciona sobre un PostgreSQL nuevo | Media | Prueba previa de la sección 9.4, antes de comprometer nada |
| Se pierden archivos subidos o sesiones al pasar a contenedor | Media | Relevar las carpetas (dato I7) y montarlas como persistentes |
| Un servicio que vive solo en el EI, o una versión distinta a la del repo, se pierde al apagarlo | Media | Inventario de la tarea 2.1. El único caso conocido (`sema/PRDDataService`) es de Residuos y queda fuera del plan |
| El MI contesta distinto que el EI en módulos que el MCP nunca tocó | Media | Comparador de la tarea 2.4 |
| Una pieza queda apuntando a otro ambiente | Media | Control automático de ambiente (8.5) |
| Yudica falla recién en producción | Media | Revisión previa de su código, comparador EI / MI y prueba a mano el mismo día (segundo plan, 8.6) |
| Un módulo de utilidad falla en un uso que los módulos comunes no cubren | Media | Los casos incluyen al menos un uso de cada uno (8.4) |

---

## 12. Decisiones que necesita el PM

> El PM validó el documento el 2026-12-23: las filas sin ✅ quedan según la recomendación. La 11 espera la prueba de
> REQ-029 y la 10, el uso real medido.

| # | Decisión | Opciones | Recomendación |
|---|---|---|---|
| 1 | Camino de framework | CodeIgniter 3 propio / reescribir | ✅ **Definido por el PM el 2026-12-22:** CodeIgniter 3 comunitario, tratado como propio |
| 2 | Versión de PHP de destino | 8.5 / 8.6 | **8.5**; pasar después a 8.6 es un salto chico |
| 3 | Dnato | — | ✅ **Definido por el PM:** no se migra; lo reemplaza Administración |
| 4 | Laravel | Descartar / dejar fecha de revisión | ✅ **Definido por el PM:** descartado. Falta aprobar las condiciones para reabrirlo (5.5) |
| 5 | CodeIgniter 4 | Descartar / mantener como opción | Descartar |
| 6 | Emisor de permisos de los agentes | Dentro de Tools / servicio chico aparte | ✅ **Definido por el PM:** pasa a Administración tal cual, con las mismas claves y el mismo emisor (ADR-020) |
| 7 | Documento canónico | Actualizar IDR-004 e IDR-002 y abrir un ADR | ✅ **Hecho:** ADR-021 |
| 8 | Contenedores | — | ✅ **Definido por el PM el 2026-12-23:** todo, bases incluidas, en un DEMO nuevo |
| 9 | Sistema del servidor anfitrión | Rocky Linux 9 / Rocky Linux 10 | Rocky Linux 9 |
| 10 | Dónde van las bases | Misma máquina / máquina aparte | Misma máquina, en su propio contenedor y con disco propio; separarlas cuando el uso lo pida (9.3) |
| 11 | PostgreSQL 9.4 de Bonita | Dejarlo / pasar al 11 actual / motor nuevo 16 para todo | Hacer la prueba de 9.4 y, si anda, motor 16 para todo |
| 12 | Capas de seguridad | En el segundo plan / después | En el segundo plan (8.6) |
| 13 | Otro proveedor | — | ✅ **Definido por el PM el 2026-12-23:** fuera de este plan. Recién cuando producción funcione en contenedores en Google, y mudando todo junto |
| 14 | WSO2 EI 6.5 | Dejarlo / pasar a Micro Integrator | ✅ **Definido por el PM el 2026-12-23:** todo pasa al MI antes de armar los contenedores |
| 15 | Alcance de DocTest | — | ✅ **Definido por el PM el 2026-12-23:** módulos comunes y Producción. Los de utilidad, sin casos propios. Yudica, a mano al migrar producción. **DDPE, Residuos y SEIN, fuera del plan:** son implementaciones de Procesos que nunca salieron a producción |
| 16 | Hasta dónde llega este plan | — | ✅ **Definido por el PM el 2026-12-23:** hasta el DEMO nuevo con todo en contenedores. Producción, con un segundo plan de pruebas y migración, en Google |

---

## 13. Anexos

### 13.1 Cómo repetir las pruebas

Todo en la **terminal local** de la máquina de desarrollo. Hace falta Docker (imágenes `php:5.6-cli` y
`php:8.5-cli`), `phpcs` con PHPCompatibility **10** (la 9.3.5 instalada globalmente no trae reglas de
PHP 8) y los programas de `scripts/php83-compat/`, que hoy viven **solo en la rama
`docs/analisis-migracion-php83`, sin unir a `develop`**.

1. Armar una copia con solo los `.php` de `origin/develop` y de cada submódulo en el commit fijado
   (`git archive`), en una carpeta dentro del directorio personal: el Docker instalado por snap no ve `/tmp`.
2. Compilación: `php -l` sobre cada archivo, una vez con cada imagen.
3. Herencia: `classmap.php` y `check.php` dentro del contenedor de 8.5.
4. Inventario del foco A4: `typeerr_scan.php` y después `refine.py`.
5. Analizador: `phpcs --standard=PHPCompatibility --runtime-set testVersion 5.6-8.5 --extensions=php`,
   excluyendo `koolreport`, `third_party`, `vendor`, `codigo_qr` y `system`.
6. Arranque: `php index.php <ruta>` con `CI_ENV=development`, una vez con el `system/` del repo y otra
   con el de `pocketarc/codeigniter`, cambiando en la copia el grupo de base por uno en memoria.

El análisis de octubre (`doc/v3/analisis-migracion-php83.md`, misma rama) queda **superado** por la
sección 7: apuntaba a PHP 8.3 y no incluía Administración, Mantenimiento ni el módulo de agentes.
Conserva valor por las explicaciones de cada foco y por su lista de casos de Dnato y AssetPlanner.

### 13.2 Cómo se midió el código

Sobre la misma copia del anexo 13.1, contando archivos en `controllers/`, `models/` y `views/` y usos
de `$this->db->`, `wso2(`, `$this->rest->` y `requestBox(`, sin librerías de terceros.

### 13.3 De dónde salen los esfuerzos

Son 🔶 **estimaciones propias**. El plan: suma de las tareas de la sección 8.1, con unos 30 minutos por
llamada de riesgo alto y 10 por una de riesgo medio. Laravel: regla por controlador, modelo y pantalla
de la sección 8.2. DocTest: controladores sin caso por 1,4
(la relación que tiene Mantenimiento), a 0,3 a 0,5 días por caso nuevo con su prueba y 0,15 a 0,25 por
prueba de un caso ya escrito. Infraestructura y Micro
Integrator: orden de magnitud por tarea, sin haber visto los servidores.
Sirven para comparar caminos y armar el plan; no alcanzan para comprometer fechas.

### 13.4 Fuentes externas (consultadas del 21 al 23 de diciembre de 2026)

- Versiones de PHP con soporte: https://www.php.net/supported-versions.php
- Anuncio de PHP 8.6.0: https://www.php.net/releases/8_6_0.php
- Requisitos de CodeIgniter 4: https://codeigniter4.github.io/userguide/intro/requirements.html
- Cambios de CodeIgniter 4.7.0: https://codeigniter4.github.io/userguide/changelogs/v4.7.0.html
- CodeIgniter 3 comunitario (versión probada: 3.4.9): https://github.com/pocketarc/codeigniter
- Versiones y soporte de Laravel: https://laravel.com/docs/13.x/releases
- WSO2, fechas de soporte (el sitio se mudó a `choreolabs.com`): https://wso2.com/products/support-matrix/
- Imagen oficial del Micro Integrator: https://hub.docker.com/r/wso2/wso2mi/tags
- Versiones de PostgreSQL con soporte: https://www.postgresql.org/support/versioning/
- Rocky Linux, fechas de soporte: https://endoflife.date/rocky-linux
- Debian, fechas de soporte: https://endoflife.date/debian
- Imagen oficial de PHP: https://hub.docker.com/_/php
- Imagen oficial de PostgreSQL: https://hub.docker.com/_/postgres
- Bonita, requisitos de la versión actual: https://documentation.ofelia.com/bonita/latest/runtime/hardware-and-software-requirements
- Bonita, herramientas de actualización: https://documentation.ofelia.com/bonita/latest/version-update/update-with-migration-tool
- Bonita, configuración de la base: https://documentation.ofelia.com/bonita/latest/runtime/database-configuration
- Rendimiento de bases en contenedores (mediciones de terceros, no coinciden entre sí):
  https://dev.mysql.com/blog-archive/mysql-with-docker-performance-characteristics/ y
  https://docs.docker.com/guides/postgresql/
- Precios de máquinas de Google por región (sitio de terceros): https://gcloud-compute.com/us-east1.html
- Precio de salida de datos de Google: https://cloud.google.com/vpc/network-pricing
- Precios de Cloud SQL: https://cloud.google.com/sql/pricing

La documentación de Bonita se mudó de `documentation.bonitasoft.com` a `documentation.ofelia.com`; las
páginas de versiones viejas (7.7) hoy muestran el contenido de la versión actual.
