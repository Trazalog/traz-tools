# Detalle por caso de uso — pruebas ADM (2026-12-18)

> **Qué es este documento:** el detalle, caso por caso, del resultado y la fecha de la prueba de
> cada uno de los 86 casos de uso del módulo Administración (ADM). Cierra el último pendiente
> anotado en [`PLAN-PRUEBAS-GENERAL-ADM.md`](PLAN-PRUEBAS-GENERAL-ADM.md) (§7).
> **Fecha del informe:** 2026-12-18.
> **Alcance:** catálogo ADM completo (`doctest/catalogo/adm/`, 86 casos validados) y la regresión
> DNATO que entró en la misma corrida. DEMO y producción no se tocaron.
> **Fuentes reales usadas:** corrida final local del 2026-12-18 sobre el commit `c224a1e6`
> ([`FASE-3-CORRIDA-ADM-2026-12-18.md`](FASE-3-CORRIDA-ADM-2026-12-18.md)); verificación en el
> entorno de desarrollo del 2026-12-18
> ([`VERIFICACION-REQ-016-017-DEV-2026-12-18.md`](VERIFICACION-REQ-016-017-DEV-2026-12-18.md));
> contrato de REQ-014 del 2026-12-16
> ([`FASE-2-CORRIDA-LOCAL-2026-12-16.md`](FASE-2-CORRIDA-LOCAL-2026-12-16.md)); y la aceptación
> del PM del 2026-12-17 para probar la carga masiva en DEMO tras el pasaje. Los archivos crudos
> (JSON y logs de la corrida) quedaron en `.dsh-local/`, fuera del repositorio.

## Resultado general

| Concepto | Resultado |
|---|---|
| Casos de uso ADM | **86**, todos validados |
| Con prueba escrita, `.feature` y ayuda | **86 / 86** |
| Con prueba en verde | **81** (fecha de prueba: 2026-12-18; incluye las 7 de interfaz de REQ-016 corridas aparte contra la copia el 2026-12-17) |
| Pendientes con aceptación escrita del PM para DEMO | **5** (ADM-UC-230 a 234, carga masiva REQ-014) |
| Casos sin probar fuera de carga masiva | **0** (los 81 casos restantes tienen prueba ejecutada y en verde) |
| Corrida final local (2026-12-18, commit `c224a1e6`, 57 archivos) | **388 pruebas · 381 pasan · 7 de UI de la copia verificadas aparte 7/7 · 0 fallan · 0 no corrieron** |
| Verificación en desarrollo (2026-12-18) | REQ-016: 74/74 contrato y 20/20 datos en verde, "Ambiente listo"; REQ-017: 14/14 en verde |
| Contrato REQ-014 (2026-12-16) | **82/82 en verde**; las cargas reales quedan para DEMO |

**Cómo leer la tabla:** `Verde (x/y)` = pruebas etiquetadas con ese caso que pasaron sobre el
total de ese caso. Cuando una misma prueba cubre varios casos (por ejemplo los specs
`ADM-UC-090-091-093` o `ADM-UC-250-255`), se cuenta en cada caso que le corresponde.

**Sobre las 7 pruebas de interfaz de REQ-016 (ADM-UC-270):** en la corrida final única no se
ejecutaron porque la interfaz apuntaba a la base de desarrollo y esas pruebas miran la copia
descartable. **No son un caso sin probar ni un salto permitido:** se corrieron aparte con la
interfaz apuntando a la copia y dieron **7/7 en verde el 2026-12-17** (5/5 en la primera pasada y
las 2 restantes en la repetición; logs `migracion-ui.log` y `migracion-ui2.log`). Además, la
verificación en desarrollo del 2026-12-18 dio en verde los datos y el contrato de REQ-016. En la
tabla, ADM-UC-270 figura como verde con esa aclaración. **El único caso que queda sin probar es
la carga masiva REQ-014 (ADM-UC-230 a 234), aceptada por el PM para DEMO.**

## Regresión que viajó en la misma corrida final (2026-12-18)

| Caso | Título | Resultado | Fecha |
|---|---|---|---|
| DNATO-UC-002-005 | Registro completo por la identidad copiada y alta de empresa | Verde (1/1) | 2026-12-18 |
| DNATO-UC-023 | Alta de empresa desde la Consola: queda apuntando al global, sin copiar formularios | Verde (3/3) | 2026-12-18 |

## Detalle por caso de uso

### Bloque A — REQ-002 a REQ-004 (acceso, sesión, base, barra de Tools)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-001 | Entrar al Portal de la empresa | `ADM-UC-001.portal.spec.ts` | Verde (6/6) | 2026-12-18 |
| ADM-UC-002 | Entrar a la Consola de Trazalog | `ADM-UC-002.consola.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-003 | Rechazar envíos falsificados en el módulo | `ADM-UC-003.envios-falsificados.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-010 | Entrar sin sesión solo a las páginas públicas de identidad del módulo | `ADM-UC-010.lista-publica.spec.ts` | Verde (8/8) | 2026-12-18 |
| ADM-UC-011 | Ingresar por el módulo y seguir trabajando en Tools y en DNATO | `ADM-UC-011.sesion-compartida-1.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-012 | Ingresar por DNATO y entrar al módulo sin volver a ingresar | `ADM-UC-012.sesion-compartida-2.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-013 | Los enlaces de los correos llevan al módulo | `ADM-UC-013.enlaces-correo.spec.ts` | Verde (1/1) | 2026-12-18 |
| ADM-UC-014 | Volver a la pantalla del módulo que pidió, después de ingresar | `ADM-UC-014.volver-a-pantalla.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-030 | Llegar al Portal y a la Consola desde la barra de Tools | `ADM-UC-030.barra-tools.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-031 | Ser superusuario por la marca en el usuario | `ADM-UC-031.superusuario-marca.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-032 | Ser administrador de la empresa por una sola definición | `ADM-UC-032.administrador-unico.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-033 | Editar las variables de sistema y volver atrás | `ADM-UC-033.variables-sistema.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-034 | Dejar rastro de cada cambio sin que se pueda borrar | `ADM-UC-034.auditoria-inmutable.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-035 | Preparar la base nueva sin que el sistema actual note nada | `ADM-UC-035.preparar-base.spec.ts` | Verde (3/3) | 2026-12-18 |

### Bloque B — REQ-005 a REQ-008 (catálogo, planes, funcionalidades, usuarios, roles, Consola)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-050 | Administrar los planes de Trazalog | `ADM-UC-050.planes-administrar.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-051 | Definir qué trae cada plan | `ADM-UC-051.matriz-restriccion.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-052 | Publicar funcionalidades del catálogo | `ADM-UC-052.catalogo-publicar.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-053 | Administrar la estructura del menú global | `ADM-UC-053.estructura-menu.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-070 | Ver qué funcionalidades tiene la empresa | `ADM-UC-070.funcionalidades-ver.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-071 | Activar, apagar y ordenar funcionalidades | `ADM-UC-071.funcionalidades-activar.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-072 | Preguntar si una funcionalidad está habilitada para mí | `ADM-UC-072.funcionalidad-visible.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-090 | Ver las personas de la empresa y los lugares del plan | `ADM-UC-090-091-093.usuarios.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-091 | Invitar a una persona a la empresa | `ADM-UC-090-091-093.usuarios.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-092 | Aceptar la invitación con el enlace del correo | `ADM-UC-092.invitacion.spec.ts` | Verde (1/1) | 2026-12-18 |
| ADM-UC-093 | Crear un usuario con contraseña inicial | `ADM-UC-090-091-093.usuarios.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-094 | Banear y reactivar a una persona en la empresa | `ADM-UC-094-095-096.membresia.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-095 | Dar de baja a una persona de la empresa | `ADM-UC-094-095-096.membresia.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-096 | Cambiar el rol de una persona en línea | `ADM-UC-094-095-096.membresia.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-097 | Elegir a qué funcionalidades accede cada rol | `ADM-UC-097-098.roles-perfil.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-098 | Cambiar mis datos, mi foto y mi contraseña | `ADM-UC-097-098.roles-perfil.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-110 | Ver y filtrar todas las empresas de la plataforma | `ADM-UC-110-112.consola-empresas.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-111 | Dar de alta una empresa desde la Consola | `ADM-UC-110-112.consola-empresas.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-112 | Ver y editar la ficha de una empresa | `ADM-UC-110-112.consola-empresas.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-113 | Cambiar el plan de una empresa y su vencimiento | `ADM-UC-113-116.consola-plan-estado.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-114 | Suspender y reactivar una empresa | `ADM-UC-113-116.consola-plan-estado.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-115 | Dar de baja una empresa y recuperarla | `ADM-UC-113-116.consola-plan-estado.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-116 | Vencer los planes gratuitos o de prueba cada día | `ADM-UC-113-116.consola-plan-estado.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-117 | Revisar registros y aprobar o rechazar planes pendientes | `ADM-UC-117-119.consola-registros-usuarios.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-118 | Ver, filtrar y exportar las personas de la plataforma | `ADM-UC-117-119.consola-registros-usuarios.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-119 | Marcar superusuarios y aplicar el ban global | `ADM-UC-117-119.consola-registros-usuarios.spec.ts` | Verde (5/5) | 2026-12-18 |

### Bloque C — REQ-009 (menús por empresa)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-130 | Armar un menú para la empresa | `ADM-UC-130.menus-constructor.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-131 | Asignar un menú a roles y a personas | `ADM-UC-131.menus-asignaciones.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-132 | Ver el menú que le toca a cada persona | `ADM-UC-132.menus-ver-como.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-133 | Apagar una funcionalidad que está en menús | `ADM-UC-133.funcionalidades-aviso.spec.ts` | Verde (1/1) | 2026-12-18 |
| ADM-UC-134 | Cargar lo que usa hoy cada empresa sin cambiar su menú | `ADM-UC-134.m4.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-135 | Ver en Tools el menú que me toca | `ADM-UC-135.tools-menu.spec.ts` | Verde (4/4) | 2026-12-18 |

### Bloque D — REQ-010 (planes y pedidos)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-150 | Comparar los planes y ver lo que gano | `ADM-UC-150.plan-comparativa.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-151 | Pedir un cambio de plan y cancelarlo | `ADM-UC-151.plan-pedir.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-152 | Resolver un pedido de cambio de plan | `ADM-UC-152.plan-resolver.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-153 | Cambiar el plan directamente con un pedido pendiente | `ADM-UC-153.plan-cambio-directo.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-154 | Elegir el plan al registrar la empresa | `ADM-UC-154.registro-plan.spec.ts` | Verde (2/2) | 2026-12-18 |

### Bloque E — REQ-011 (cuota de IA)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-170 | Descontar una consulta del agente de IA | `ADM-UC-170-171-173.cuota-servicio.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-171 | Renovar la cuota cada período y al cambiar de plan | `ADM-UC-170-171-173.cuota-servicio.spec.ts` | Verde (5/5) | 2026-12-18 |
| ADM-UC-172 | Ver el uso de IA de mi empresa | `ADM-UC-172-174-175.cuota.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-173 | Recibir el aviso de que se está acabando la cuota de IA | `ADM-UC-170-171-173.cuota-servicio.spec.ts` | Verde (3/3) | 2026-12-18 |
| ADM-UC-174 | Regalar consultas de IA a una empresa | `ADM-UC-172-174-175.cuota.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-175 | Ver cuánta IA queda desde la barra | `ADM-UC-172-174-175.cuota.spec.ts` | Verde (2/2) | 2026-12-18 |

### Bloque F — REQ-012 (visibilidad y presentación)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-190 | Ver qué trae una funcionalidad de otro plan | `ADM-UC-190.presentacion.spec.ts` | Verde (7/7) | 2026-12-18 |
| ADM-UC-191 | Avisarle al administrador que me interesa una funcionalidad | `ADM-UC-191.interes.spec.ts` | Verde (4/4) | 2026-12-18 |
| ADM-UC-192 | Ver cuántos "Me interesa" tiene cada funcionalidad | `ADM-UC-192.contador-intereses.spec.ts` | Verde (2/2) | 2026-12-18 |

### Bloque G — REQ-013 (auditoría, actividad, Inicio y tablero)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-210 | Consultar la auditoría de la plataforma | `ADM-UC-210-211-214.auditoria-actividad.spec.ts` | Verde (22/22) | 2026-12-18 |
| ADM-UC-211 | Comprobar que cada acción administrativa queda auditada | `ADM-UC-210-211-214.auditoria-actividad.spec.ts` | Verde (10/10) | 2026-12-18 |
| ADM-UC-212 | Ver cuánto se usa la plataforma por empresa | `ADM-UC-212.uso-mensual.spec.ts` | Verde (15/15) | 2026-12-18 |
| ADM-UC-213 | Registrar los accesos a cada empresa y ver el último acceso | `ADM-UC-213.base-accesos.spec.ts` | Verde (12/12) | 2026-12-18 |
| ADM-UC-214 | Ver la actividad de mi empresa | `ADM-UC-210-211-214.auditoria-actividad.spec.ts` | Verde (21/21) | 2026-12-18 |
| ADM-UC-215 | Ver el Inicio del Portal de mi empresa | `ADM-UC-215-216.inicio-avisos.spec.ts` | Verde (25/25) | 2026-12-18 |
| ADM-UC-216 | Ver los avisos que requieren mi atención | `ADM-UC-215-216.inicio-avisos.spec.ts` | Verde (25/25) | 2026-12-18 |
| ADM-UC-217 | Ver mi plan y uso en el tablero de Tools | `ADM-UC-217-218.tablero-tools.spec.ts` | Verde (13/13) | 2026-12-18 |
| ADM-UC-218 | Ver datos reales de mi cuenta en el tablero de Tools | `ADM-UC-217-218.tablero-tools.spec.ts` | Verde (13/13) | 2026-12-18 |

### Bloque H — REQ-014 (cargas masivas)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-230 | Elegir qué cargar y bajar la plantilla | `9 specs de REQ-014 (contrato y pantalla)` | Pendiente en DEMO (aceptado por el PM el 2026-12-17) | 2026-12-16 (contrato) |
| ADM-UC-231 | Cargar una planilla y ver el resultado en el historial | `9 specs de REQ-014 (contrato y pantalla)` | Pendiente en DEMO (aceptado por el PM el 2026-12-17) | 2026-12-16 (contrato) |
| ADM-UC-232 | Cargar una planilla en Mantenimiento | `9 specs de REQ-014 (contrato y pantalla)` | Pendiente en DEMO (aceptado por el PM el 2026-12-17) | 2026-12-16 (contrato) |
| ADM-UC-233 | Cargar usuarios desde una planilla sin pasar el tope del plan | `9 specs de REQ-014 (contrato y pantalla)` | Pendiente en DEMO (aceptado por el PM el 2026-12-17) | 2026-12-16 (contrato) |
| ADM-UC-234 | Rechazar una carga con un procedimiento que no está en el catálogo | `9 specs de REQ-014 (contrato y pantalla)` | Pendiente en DEMO (aceptado por el PM el 2026-12-17) | 2026-12-16 (contrato) |

### Bloque I — REQ-015 (formularios de la empresa)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-250 | Ver y activar o inactivar los formularios de mi empresa | `ADM-UC-250-255.formularios.spec.ts` | Verde (2/2) | 2026-12-18 |
| ADM-UC-251 | Armar un formulario con el constructor | `ADM-UC-250-255.formularios.spec.ts` | Verde (1/1) | 2026-12-18 |
| ADM-UC-252 | Ver cómo queda un formulario sin cargar una respuesta | `ADM-UC-250-255.formularios.spec.ts` | Verde (1/1) | 2026-12-18 |
| ADM-UC-253 | Copiar un formulario global o uno propio | `ADM-UC-250-255.formularios.spec.ts` | Verde (1/1) | 2026-12-18 |
| ADM-UC-254 | Elegir qué formulario muestra cada pantalla de Tools | `ADM-UC-250-255.formularios.spec.ts` | Verde (1/1) | 2026-12-18 |
| ADM-UC-255 | Mantener los formularios globales y los puntos de uso | `ADM-UC-250-255.formularios.spec.ts` | Verde (1/1) | 2026-12-18 |

### Bloque J — REQ-016 (migración completa)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-270 | Pasar las empresas actuales al plan Completo sin que pierdan nada | `ADM-UC-270.plan-completo.spec.ts` + `ADM-UC-270-272.migracion-completa.spec.ts` | Verde (39 de 46 en la corrida local; las 7 de interfaz de la copia se verificaron aparte el 2026-12-17; en desarrollo, 18-12, en verde) | 2026-12-18 |
| ADM-UC-271 | Correr toda la migración en un ambiente, en orden y sin romper nada | `ADM-UC-271.control-migracion.spec.ts` + `ADM-UC-270-272.migracion-completa.spec.ts` | Verde (31/31 en la corrida local; en desarrollo, 18-12, en verde) | 2026-12-18 |
| ADM-UC-272 | Verificar que el ambiente quedó listo antes del cambio | `ADM-UC-272.verificacion.spec.ts` + `ADM-UC-270-272.migracion-completa.spec.ts` | Verde (24/24 en la corrida local; en desarrollo, 18-12, en verde) | 2026-12-18 |

### Bloque K — REQ-017 (formularios globales)

| Caso | Título | Prueba | Resultado | Fecha |
|---|---|---|---|---|
| ADM-UC-290 | Elegir un formulario global para una tarea estándar, una subtarea o una etapa | `ADM-UC-290-292.formularios-globales.spec.ts` | Verde (9/9) + verificación en desarrollo 2026-12-18 (14/14 en el spec) | 2026-12-18 |
| ADM-UC-291 | Dar de alta una empresa que usa los formularios globales sin copiarlos | `ADM-UC-290-292.formularios-globales.spec.ts` | Verde (13/13; incluye 4 de regresión DNATO del alta de empresa) + verificación en desarrollo 2026-12-18 (14/14 en el spec) | 2026-12-18 |
| ADM-UC-292 | Pasar a global el formulario de la empresa plantilla que usa el alta de empresa | `ADM-UC-290-292.formularios-globales.spec.ts` | Verde (10/10) + verificación en desarrollo 2026-12-18 (14/14 en el spec) | 2026-12-18 |


## Notas y pendientes

- **Único pendiente: cinco casos de carga masiva (ADM-UC-230 a 234, REQ-014):** el PM aceptó por
  escrito el 2026-12-17 que se prueban en **DEMO después del pasaje**. Tienen sus 9 archivos de
  prueba escritos (contrato y pantalla) y el contrato dio **82/82 en verde el 2026-12-16**. En
  local, las dos cargas reales no se pudieron cerrar por un límite de la pila (la ruta de Windows
  donde PHP escribe la planilla no la ve el PostgreSQL remoto), no por un defecto del producto. No
  se registran como verdes: quedan pendientes hasta DEMO. **Fuera de la carga masiva no queda
  ningún caso sin probar.**
- **DEMO y producción no se tocaron** en esta etapa (metodología 1.8: DEMO se prueba aparte con una
  corrida `full`; producción solo con autorización del PM y nunca con la suite automática).
- **Evidencia cruda:** `.dsh-local/adm-final-20261218c.json` y `.log`, los logs de verificación de
  REQ-016/017 y los de corridas anteriores. No se versionan porque contienen datos del entorno.
- **Estado de los PRs:** el trabajo de cierre quedó en `develop` (traz-comp-adm #23 y traz-tools
  #739 unidos el 2026-12-18). Este documento se agrega por PR a `develop`.