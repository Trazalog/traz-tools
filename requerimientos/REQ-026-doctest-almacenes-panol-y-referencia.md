# REQ-026 · DocTest de Almacenes, Pañol y lo que falta, y corrida de referencia

## Objetivo

Requerimiento para completar las pruebas automáticas de los módulos comunes y guardar una **corrida de referencia**
contra el DEMO actual: la foto con la que después se compara el servidor nuevo. Lo lee Pablo para armar el plan
con DeepSeek y Rodolfo para validar los casos. **No** cubre Producción ([REQ-025](REQ-025-doctest-produccion.md)).
La forma de trabajar está en la [guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — los casos nuevos están escritos; falta que Rodolfo los valide (paso 2) |
| Origen | Tareas 3.4 y 3.6 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools` (`doctest/`). En los módulos, solo marcas `data-testid` |
| Riesgo | 🟢 Pruebas. La corrida de referencia crea empresas y datos en DEMO, como hoy |
| Esfuerzo 🔶 | 16 a 26 días, calculados con 34 casos nuevos: con 16 debería bajar. Se recalcula al validar. Sin contar el tiempo de validación de Rodolfo |
| Casos de uso | 30 ya escritos sin prueba, y 16 nuevos en borrador |

> **Va antes que Producción** (Rodolfo, 2026-12-23): Producción hoy no tiene clientes. Se hacen los pasos 1 a 3, después
> [REQ-025](REQ-025-doctest-produccion.md) y [REQ-033](REQ-033-pasar-consultas-directas-a-servicios.md) completos, y al
> final los pasos 4 y 5.

---

## Qué tiene que hacer

### Paso 1 — Las 30 pruebas que faltan para casos ya escritos

Se empieza por acá: los casos ya están, falta la prueba.

| Módulo | Casos sin prueba |
|---|---|
| Pañol (7) | PAN-UC-001 listado y certificación vencida · 002 alta con QR · 003 inhabilitar · 004 entregar y emitir el vale · 005 recibir · 006 trazabilidad · 007 consultar por QR sin ingresar (borrador) |
| Almacenes (13) | ALM-UC-003 editar artículo · 004 dar de baja · 011 entrega directa · 012 detalle de entregas · 013 stock valorizado · 014 ajuste · 015 punto de pedido · 016 y 017 movimiento entre depósitos · 019 stock por lote (borrador) · 021 imprimir remito · 022 ciclo de un movimiento · 025 comprobante de ajuste (borrador) |
| Mantenimiento (5, borrador) | MAN-UC-002 alta de equipo · 023 contratistas · 025 historial de lecturas · 027 documentación · 032 ciclo de un preventivo |
| Tareas (5, borrador) | TAR-UC-007 consultar hito · 008 materiales de un hito · 012 asignar equipos · 013 materiales de una tarea · 015 filtrar calendario |

- **Los que están en borrador necesitan primero la validación de Rodolfo.** No se escribe una prueba contra un
  caso en borrador. Son **13**.
- **Comprobación por caso:** en verde en 5.6 y en 8.5, declarada en `derivados.test_e2e`.

### Paso 2 — Casos nuevos 🔴

**Lo que ya había (revisado el 2026-12-23 en `develop`):**

| Módulo | Casos escritos | Con prueba automática |
|---|---|---|
| Almacenes | 25: 22 validados, 2 en borrador y 1 obsoleto | 11 |
| Pañol | 7: 6 validados y 1 en borrador | Ninguno |

**Lo que se agregó, en borrador:** de los 34 propuestos quedaron **16**. El resto ya estaba cubierto o es de pantallas
que no se abren desde ningún lado. El detalle y el orden de validación están en el
[resumen del relevamiento](../doctest/catalogo/prd/RESUMEN-RELEVAMIENTO-PRD.md).

| Módulo | Casos nuevos |
|---|---|
| **Almacenes (9)** | ALM-UC-026 aprobar un pedido · 027 rechazarlo y comunicarlo · 028 cerrarlo sin entregar todo · 029 ver cuánto se entregó · 030 consultar e imprimir una recepción · 031 consultar y reimprimir una entrega · 032 transportistas de un movimiento · 033 remito por QR sin ingresar · 034 una empresa no ve el almacén de otra |
| **Pañol (7)** | PAN-UC-008 certificar · 009 checklist · 010 entrega asociada a una orden de trabajo · 011 editar · 012 eliminar · 013 consultar y filtrar movimientos · 014 una empresa no ve herramientas de otra |

- **Antes de hacer cada prueba**, Pablo mira en el mapa si la pantalla está en el menú y la recorre: los casos salieron
  de leer el código.
- Rodolfo valida con `npm run hoja:validacion -- alm` y `npm run hoja:validacion -- pan`, en `doctest/`.
- **Comprobación:** `npm run validate:catalog` da 0 problemas.

### Paso 2 bis — Análisis a mano: cerrar un pedido con entrega parcial 🔴

- **Quién:** Pablo, a mano. **No se cambia nada del código** (Rodolfo, 2026-12-23).
- **Qué pasa hoy:** se piden 10, se entregan 6 y se cierra con «Cerrar Tarea con Finalizado Parcial». El pedido queda
  **Entregado**, y no «Finalizado Ent. Parcial» (H-112).
- **Por qué, según el código:** `cerrarTareaParcial()` manda `completa=true`, y `getContrato()` en
  `models/Almtareas.php` mira `completa` antes que `parcial`.
- **Qué tiene que averiguar**, en DEMO, con una empresa de prueba:

| # | Pregunta | Cómo |
|---|---|---|
| 1 | ¿Pasa como dice el hallazgo? | Hacer el circuito y anotar el estado, el saldo y qué queda en la bandeja |
| 2 | ¿Es a propósito? | Mirar el historial de esa función y qué espera el proceso de Bonita |
| 3 | ¿Qué efecto tiene en el stock? | Ver si lo no entregado deja de descontar del disponible |
| 4 | ¿Quién usa ese estado? | Listados, informes, órdenes de trabajo y conector MCP |

- **Entrega:** el resultado en H-112 del registro de hallazgos, con una recomendación. **Decide Rodolfo.**
- Hasta entonces, ALM-UC-028 queda en borrador y sin prueba automática.

### Paso 3 — Una prueba por caso nuevo

Igual que en REQ-025, paso 2: pedido M2 más el pedido B. Entre todos tiene que haber por lo menos **una
notificación y un calendario** en uso.

### Paso 4 — Cobertura completa

| Comprobación, en `doctest/` | Resultado esperado |
|---|---|
| `npm run cobertura` | Ningún controlador sin caso ni excepción en ADM, AGE, MAN, TAR, ALM, PAN y PRD |
| `npm run doctest -- full --entorno local`, en 5.6 y en 8.5 | Mismo resultado. Tarda más de 105 minutos 🔶 |

### Paso 5 — Corrida de referencia contra el DEMO actual

- **Antes, con Rodolfo:** DEMO tiene que tener desplegado **el mismo código** que se va a llevar al servidor nuevo
  (con REQ-022, REQ-024 y REQ-033), todavía con PHP 5.6 y el EI. Así, después, lo único distinto es el servidor.
- **Avisar** qué día se corre: crea empresas y mueve stock.
- **Dónde:** terminal local, en `doctest/`.

| Orden | Comando | Resultado |
|---|---|---|
| 1 | `npm run doctest -- full --entorno demo` | Corrida completa |
| 2 | `npm run doctest -- --entorno demo` | Segunda pasada de la regresión: una prueba que dé distinto que en la primera es inestable, y **se arregla antes de seguir** |
| 3 | `npm run recorredor -- --entorno demo` | Informe de pantallas |

- **Se guarda** en `doctest/referencia/demo-php56-ei65.json`: la versión de cada repositorio, la fecha y, por prueba,
  su resultado. **Sin** usuarios, claves ni datos de empresas.
- **Comparador:** el comando `npm run referencia:comparar -- <archivo>` muestra solo las diferencias entre dos
  corridas. Se usa en REQ-028, REQ-031 y REQ-032.
- **Comprobación del comparador:** comparar la referencia consigo misma da `0 diferencias`. Cambiar a mano un
  resultado en una copia da `1 diferencia` y la nombra.

---

## Qué NO hace

- No corrige errores de los módulos: van al registro de hallazgos.
- No agrega casos para Formularios, Códigos, Calendario ni Notificaciones: se prueban al usarlos.

## Puertas de aprobación 🔴

1. Validación de los casos, por Rodolfo: 16 nuevos y 13 que ya estaban en borrador.
2. **Errores conocidos:** los acepta Rodolfo **uno por uno**. La lista queda dentro de la referencia.
3. Fecha de la corrida en DEMO.
4. Qué se hace con el cierre parcial de un pedido, con el análisis del paso 2 bis.

## Vuelta atrás

Son pruebas: se revierte el commit.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Alguien usa alguna de las pantallas que quedaron afuera? | Rodolfo | Mirar «Lo que se dejó afuera» en el resumen del relevamiento |

## Terminado cuando

- [ ] El mapa no muestra huecos en los 7 módulos.
- [ ] DocTest completo da igual en 5.6 y en 8.5.
- [ ] El análisis del cierre parcial está escrito y Rodolfo decidió.
- [ ] La referencia está guardada, se corrió dos veces y los errores conocidos están aceptados.
- [ ] Verificación M3 aprobada y tabla caso por caso en la propuesta.
