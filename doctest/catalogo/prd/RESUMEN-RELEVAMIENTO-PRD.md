# Relevamiento de Producción, y casos nuevos de Almacenes y Pañol

## Objetivo

Guía para que Rodolfo valide los 48 casos nuevos que se escribieron el 2026-12-23: 32 de Producción, 9 de Almacenes y
7 de Pañol. Dice en qué orden mirarlos, qué preguntas conviene contestar primero y qué pantallas se dejaron afuera.
**No** es el catálogo: los casos están en los YAML de `doctest/catalogo/prd`, `alm` y `pan`. Las pruebas las hace
Pablo con [REQ-025](../../../requerimientos/REQ-025-doctest-produccion.md) y
[REQ-026](../../../requerimientos/REQ-026-doctest-almacenes-panol-y-referencia.md).

> 🔶 = supuesto de quien escribió esto. Los casos salen de **leer el código** de `develop` y la
> [especificación de Producción](../../../doc/specs/PRD-modulo-produccion.md). **No se abrió ninguna pantalla** en DEV
> ni en DEMO.

## Cómo validar

**Dónde:** terminal local, parado en `doctest/`. Un comando por módulo:

| Comando | Qué deja |
|---|---|
| `npm run hoja:validacion -- prd` | `.validacion/prd.html` |
| `npm run hoja:validacion -- alm` | `.validacion/alm.html` |
| `npm run hoja:validacion -- pan` | `.validacion/pan.html` |

1. Abrí el archivo con doble clic.
2. Marcá tu decisión en cada caso y contestá sus preguntas.
3. Tocá **Copiar** al final y pegale el texto a Claude, que lo aplica al catálogo.

## Lo que ya contestó Rodolfo (2026-12-23)

| Tema | Respuesta | Qué se hizo |
|---|---|---|
| Perfil | Se agrega «Responsable de Producción». Ya lo crea el alta de empresa | 29 casos pasaron de «Usuario» a ese perfil |
| Camiones, no consumibles y fórmulas | Se usaban. **Hoy el módulo Producción no tiene clientes** | Los casos se quedan |
| Establecimientos y depósitos | Son los mismos que usa Almacenes | 006 se queda. Falta saber desde dónde se cargan los depósitos siguientes al primero |
| Pedido de materiales de una etapa | Está bien que se apruebe solo | 014 lo da por correcto |

**ALM-UC-028 no se valida todavía** (cerrar un pedido entregando menos de lo pedido, H-112). Rodolfo pidió no cambiarlo:
lo analiza Pablo a mano, en el paso 2 bis de REQ-026.

## Orden propuesto

| Tanda | Casos | Tema |
|---|---|---|
| 1 | ALM-UC-026 a 034, menos 028 | Almacenes |
| 2 | PAN-UC-008 a 014 | Pañol |
| 3 | PRD-UC-001 a 004, 007 a 012 | Etapas, recipientes e inicio de un lote |
| 4 | PRD-UC-013 a 019, 029 y 032 | Vida del lote, trazabilidad y anulación |
| 5 | PRD-UC-005, 006, 020 a 028, 030 y 031 | Fraccionamiento, camiones, no consumibles y reportes |

Pablo puede empezar por la tanda 1 mientras se validan las demás.

## Casos que describen lo correcto y hoy fallarían

| Caso | Qué pasa hoy | Referencia |
|---|---|---|
| PRD-UC-029 | Con dos orígenes, el árbol pierde ramas | B1 de la especificación |
| PRD-UC-030 | «Prod. Responsable» muestra datos de todas las empresas | A3 |
| PRD-UC-031 | La trazabilidad no filtra por empresa | A3 |
| PRD-UC-032 | Anular un lote libera el recipiente aunque tenga otro | A1 |
| ALM-UC-028 | La entrega parcial queda como «Entregado» | H-112 |
| ALM-UC-034 | Se leen datos de otra empresa cambiando el número | H-036 y H-037 |

## Lo que se dejó afuera

| Propuesta original | Por qué no lleva caso |
|---|---|
| Almacenes: editar un pedido, quitar un artículo | Editar está obsoleto desde el 2026-08-25 (ALM-UC-008). Quitar un artículo antes de enviar es parte de ALM-UC-006 |
| Almacenes: remito de compra | Ya es ALM-UC-009. Se agregó solo consultar e imprimir (030) |
| Almacenes: pedido desde una orden de trabajo | Ya está en ALM-UC-006 |
| Almacenes: filtros de stock, histórico, informe de entregas, código repetido | Ya están en ALM-UC-005, 018, 012 y 002 |
| Almacenes: lotes de un artículo | Es la ventana para elegir de qué lote se entrega: está en ALM-UC-010 |
| Almacenes: pedido especial y extraordinario | Ninguna pantalla del módulo los abre 🔶 |
| Almacenes: orden de insumo | Solo se llama a sí misma: parece reemplazada por Entrega Materiales 🔶 |
| Almacenes: vencidos, tablas, parámetros, pedido a medio cargar | No encontré desde dónde se abren. No figuran en las pantallas del menú relevadas en agosto |
| Almacenes: depósitos y encargados | El módulo solo los consulta; no tiene pantalla para cargarlos |
| Pañol: reimprimir un vale | Ya está en PAN-UC-004 |
| Pañol: estanterías, entrega y ubicación de componentes | Solo figuran en un menú viejo del módulo, y la lista de estanterías usa siempre el pañol 3 |
| Pañol: reporte histórico | Es una copia sin terminar del reporte de Producción |

- **Si alguna de estas pantallas se usa, avisá y se escribe el caso.**
- **Falta confirmar el menú real:** está en la base (`seg.menues`) y no en el repositorio. Lo saca Pablo con el mapa de
  [REQ-023](../../../requerimientos/REQ-023-doctest-mapa-recorredor-datos.md).
