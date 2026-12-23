# REQ-033 · Pasar a servicios las consultas directas a la base

## Objetivo

Requerimiento para que las pantallas de Tools dejen de consultar la base desde PHP y pasen por los servicios de datos de
WSO2, empezando por Almacenes, que concentra casi todo. Lo lee Pablo para armar el plan con DeepSeek y Rodolfo para
aprobar el análisis de impacto. **No** cubre Administración, que tiene una excepción aprobada, ni cambia cómo funciona
ninguna pantalla. La forma de trabajar está en la [guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-025 |
| Cuándo | Después de los pasos 1 a 3 de [REQ-026](REQ-026-doctest-almacenes-panol-y-referencia.md) y de [REQ-025](REQ-025-doctest-produccion.md), y **antes** de la corrida de referencia (REQ-026, pasos 4 y 5) |
| Origen | Pedido de Rodolfo del 2026-12-23. Tarea 3.7 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools` (`_backend/api/`), `traz-comp-almacenes`, `traz-comp-bpm`, `traz-comp-notificaciones`, `traz-comp-tareasestandar`, `traz-prod-trazasoft`, `traz-comp-formularios` |
| Riesgo | 🔴 Núcleo: servicios de datos y Formularios, con el sistema en producción |
| Esfuerzo 🔶 | 15 a 24 días: Almacenes 10 a 15, módulos chicos 2 a 4, Formularios 3 a 5 |
| Casos de uso | Los de Almacenes, Producción, Tareas y bandeja. No hacen falta nuevos |

> Conviene usar DeepSeek **Pro**: son servicios de WSO2.

---

## Por qué en este momento

- **Después de las pruebas:** sin DocTest de Almacenes no hay cómo saber si algo cambió. Producción también usa las
  funciones de Almacenes.
- **Antes de la corrida de referencia:** así la foto del DEMO ya incluye los servicios nuevos.
- **Antes de comparar los integradores** ([REQ-028](REQ-028-comparar-ei-y-mi.md)): los servicios nuevos entran en esa
  comparación.
- **La migración a PHP 8.5 no depende de esto.** Las consultas directas también andan en 8.5. Si el plan se atrasa,
  Rodolfo puede pasarlo para después del DEMO nuevo.

---

## De qué se parte

Contado sobre `develop` el 2026-12-23 🔶, con un programa que lee el código. Puede escapársele una llamada armada de forma
rara, y por eso el paso 1 lo vuelve a comprobar.

| Módulo | Dónde | Qué se hace |
|---|---|---|
| **Almacenes** | 128 funciones de los modelos con consulta directa: **52 en uso** y 76 sin llamada encontrada. Dos consultas más en controladores | Tramo 1 |
| Tareas | `models/Tareas.php`: `obtenerform`, `obtenerValores` | Tramo 2 |
| Notificaciones | `models/Notificaciones.php`: `fetch_image`, `insert_image` | Tramo 2 |
| Bandeja (`traz-comp-bpm`) | `models/Pedidotrabajos.php`: `obtener`, `pedidosTrabajoPaginados` | Tramo 2 |
| Producción | `models/general/Etapas.php`: `listarResponsables`. `models/Tablas.php`: `obtener` | Tramo 2 |
| Raíz de Tools | `libraries/BPM.php`, `application/helpers/info_helper.php` (repetido en Pañol y en la bandeja), `models/Tablas-sacar.php` | Tramo 2: ver primero cuáles se usan |
| Pañol | `models/Trazacomps.php`: componentes y estanterías, que solo figuran en un menú viejo | No se pasa, salvo que el mapa de REQ-023 muestre que se usa |
| **Formularios** | `models/Forms.php`: 10 funciones | Tramo 3 |

**Quedan afuera:** Administración (excepción aprobada), los reportes de KoolReport (su conexión es parte de la librería),
Residuos, DDPE y SEIN.

### Lo que está en uso en Almacenes

| Grupo | Funciones |
|---|---|
| Artículos | `Articulos`: `getList`, `articulosPaginados`, `get`, `getLotes`, `guardar`, `editar`, `verificarStock`, `eliminar` |
| Recepción | `Remitos`: `getRemitosList`, `getConfigPrecios`, `getcodigo`, `getConsulta`, `getDetaRemitos`, `getlote`, `insert_orden`, `insert_lote`, `guardar_detalles`, `verificar_lote`, `actualizar_lote`. `Proveedores`: `obtener`. `Lotes`: `verificarExistencia` |
| Entrega | `Ordeninsumos`: `insert_entrega_materiales`, `actualizar_entregas`, `actualizar_lote`, `get_detalle_entrega`. `new/Entregasmateriales`: `listado`, `getEntregasPedido`, `obtenerDetalles`, `obtenerCabecera` |
| Pedidos | `Notapedidos`: `notaPedidos_List`, `get`, `getXCaseId`, `setCaseId`, `getNotaPedidoIds`, `setCabeceraNota`, `setDetaNota`, `setMotivoRechazo`, `updateaDeposito`. `new/Pedidosmateriales`: `obtener`, `setEstado`, `setCaseId`. `Pedidoextra`: `set`, `setMotivoRechazo`, `getXCaseId`, `setPemaId` |
| Depósitos y stock | `Depositos`: `obtener`, `obtenerEstablecimientos`, `Get_depo_x_estaid`, `obtenerDepositoxEncargado`. `Lotes`: `getPuntoPedido`. `Stockvalorizados`: `getStockValorizado`, `filtrarListado` |

**Ya hay servicios que sirven de base** en `ALMDataService`: alta, edición y baja de artículos; estado y número de caso de
un pedido; detalle y entregas de un pedido. **Se miran primero**, antes de crear uno.

---

## Reglas

1. **La pantalla no se entera.** Cada función conserva su nombre, sus parámetros y la forma de lo que devuelve. Cambia
   solo lo de adentro.
2. **Solo se agrega.** No se modifica ni se borra un servicio que ya existe: puede usarlo producción. Si no alcanza, se crea
   otro con dirección propia. 🔴 Nunca dos con el mismo método y la misma dirección: el EI 6.5 puede rechazar el servicio
   completo.
3. **Una operación, un servicio.** Si algo guarda en varias tablas, va en **una** API que hace todo o nada, y no en varias
   llamadas desde PHP. Es la regla del proyecto y deja la operación lista para el conector MCP.
4. **La empresa sale siempre de la sesión** y va en el pedido, también cuando se busca por número.
5. **Direcciones en kebab-case y claves JSON en snake_case.** Se llama con `wso2()`.
6. **PHP 5.6 y 8.5**, como todo el plan. El servicio tiene que andar en el EI 6.5 y en el Micro Integrator.
7. **De a un grupo.** No se empieza el siguiente con el anterior sin probar.

### Trampas conocidas

| Trampa | Qué hacer |
|---|---|
| Para guardar, el servicio espera los datos envueltos en `_post_` más la dirección con guiones bajos | Mirar `setCabeceraNotaV2()` en `Notapedidos.php`, que ya lo resuelve |
| Los números sin comillas dan error de tipo | Mandar todo como texto y declarar los parámetros como `STRING` |
| La base y el servicio pueden devolver distinto los verdadero o falso, los vacíos, las fechas y las listas de un solo elemento 🔶 | Comparar función por función (paso 3) |
| El despliegue copia archivos y no borra los viejos | No renombrar artefactos. Si uno se renombró, borrar el viejo del servidor antes de reiniciar: dos con el mismo `name` pueden dejar a Tools sin menú |

---

## Qué tiene que hacer

### Paso 1 — Confirmar la lista

- **Dónde:** terminal local, en la carpeta de Tools, con `develop` al día.
- **Qué:** `scripts/compat-php/consultas-directas.mjs`, que lista cada función con consulta directa y quién la llama. Se
  cruza con el mapa de REQ-023 y con los otros módulos: Producción y la bandeja usan funciones de Almacenes.
- **Comprobación:** agregar a mano una consulta directa en una función en uso; el programa la tiene que mostrar. Después se
  deshace.

### Paso 2 — Análisis de impacto 🔴

- **Qué:** `doc/specs/consultas-directas-a-servicios.md`. Por función: qué hace, quién la llama, qué servicio la reemplaza
  (existente o nuevo), si lee o escribe, y qué se rompe si sale mal. Comparado contra `master`.
- **Rodolfo lo aprueba antes de programar.** Se puede aprobar por tramo.

### Paso 3 — Tramo 1: Almacenes

En este orden, del menor al mayor riesgo:

| Orden | Grupo | Cuidado especial |
|---|---|---|
| 1 | Listados y consultas de todos los grupos | Paginado, orden y buscador tienen que dar lo mismo |
| 2 | Artículos: alta, edición y baja | Ya hay servicios. Comprobar que cubran todos los campos |
| 3 | Pedidos: estado, motivo, número de caso, depósito | El proceso de Bonita depende de esos datos |
| 4 | Recepción de materiales | Guarda la recepción y crea o suma lotes: **una sola operación** |
| 5 | Entrega de materiales | Guarda la entrega, descuenta el lote y actualiza el pedido: **una sola operación** |

> **La entrega es la más delicada.** Hoy son varias consultas sueltas: si se corta en el medio, puede quedar la entrega
> guardada sin descontar el stock, y la pantalla igual dice que salió bien (H-127). El servicio nuevo tiene que guardar
> todo o nada, y la pantalla tiene que avisar si falló. **Ese aviso cambia lo que ve el usuario: va en el análisis.**

**Comprobación de cada función que lee:** pedir lo mismo por el camino viejo y por el nuevo, con la misma empresa, y
comparar. Tiene que dar `0 diferencias`, con al menos tres casos: con datos, sin datos y con un solo resultado.

**Comprobación de cada función que escribe:**

| Qué | Resultado esperado |
|---|---|
| Hacer la operación por la pantalla | Las mismas filas y los mismos valores en la base que con el camino viejo |
| Hacerla fallar a propósito en el último paso | No queda **nada** guardado |
| DocTest de Almacenes, en `doctest/` | Igual que antes del cambio, en PHP 5.6 y en 8.5 |

### Paso 4 — Tramo 2: módulos chicos

Mismo método, con las funciones de la tabla. Comprobación: DocTest de Tareas, Producción y bandeja.

### Paso 5 — Tramo 3: Formularios 🔴

- Lo usa casi todo el sistema. **Análisis aparte y cambio mínimo**, sin tocar lo que devuelve cada función.
- **Comprobación:** los casos que usan formularios dinámicos: PAN-UC-009, PRD-UC-017 y los de Tareas.

### Paso 6 — Código sin uso

- Lista de las funciones que nadie llama, módulo por módulo. **No se borra nada sin el OK de Rodolfo.** Si se aprueba, va en
  un commit aparte.

### Paso 7 — Que no vuelva a pasar

- El control automático de cada propuesta avisa si aparece una consulta directa **nueva** fuera de Administración y de la
  lista aprobada. **Comprobación:** una propuesta de prueba con una consulta nueva tiene que dar rojo.

---

## Cómo se despliega

1. **Primero los servicios**, después el código de las pantallas. Al revés, la pantalla llama a algo que no existe.
2. En DEMO, por SSH, lo hace Pablo con aviso previo a Rodolfo. DeepSeek no se conecta.
3. **Producción:** solo con el OK de Rodolfo, después de probado en DEMO.

## Qué NO hace

- No cambia pantallas ni reglas del negocio, salvo el aviso de error de la entrega si Rodolfo lo aprueba.
- No resuelve el cierre parcial de un pedido (H-112): sigue como está hasta que Rodolfo decida.
- No toca Administración.

## Puertas de aprobación 🔴

1. Análisis de impacto de cada tramo.
2. Filtrar por empresa las consultas por número (cierra H-036 y H-037): es lo correcto, y cambia una respuesta que hoy existe.
3. Borrar código sin uso.
4. Despliegue en producción.

## Vuelta atrás

Se revierte el commit de la pantalla o del grupo. Los servicios nuevos quedan en el servidor sin que nadie los llame, así
que no molestan.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Pasar todo a servicios hace más lentos los listados grandes? | Pablo | Medir artículos y pedidos antes y después, con la empresa que más datos tenga en DEMO |
| ¿El EI 6.5 y el Micro Integrator guardan «todo o nada» de la misma forma? | Pablo | Probarlo en los dos con la entrega, antes de hacer el resto. Si no, la operación va en una función de la base |

## Terminado cuando

- [ ] `consultas-directas.mjs` da 0 en uso, fuera de Administración y de las excepciones aprobadas.
- [ ] Cada función que lee dio `0 diferencias` y cada una que escribe pasó la prueba de falla.
- [ ] DocTest da igual que antes, en 5.6 y en 8.5.
- [ ] El control automático está andando.
- [ ] Verificación M3 aprobada.
