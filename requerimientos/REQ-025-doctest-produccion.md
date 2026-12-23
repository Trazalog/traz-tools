# REQ-025 · DocTest del módulo de Producción

## Objetivo

Requerimiento para que Producción (`traz-prod-trazasoft`), que hoy no tiene ninguna prueba automática, tenga sus
casos de uso validados y con prueba en verde en PHP 5.6 y en 8.5. Lo lee Pablo para armar el plan con
DeepSeek y Rodolfo para validar los casos. **No** corrige errores del módulo ni cubre Almacenes y Pañol
([REQ-026](REQ-026-doctest-almacenes-panol-y-referencia.md)). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Cuándo | Después de los pasos 1 a 3 de [REQ-026](REQ-026-doctest-almacenes-panol-y-referencia.md) |
| Estado | **Borrador** — los casos están escritos; falta que Rodolfo los valide (paso 1) |
| Origen | Tarea 3.3 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Se apoya en | [`doc/specs/PRD-modulo-produccion.md`](../doc/specs/PRD-modulo-produccion.md): cómo funciona el módulo. La sección 13 trae 15 situaciones de borde |
| Repos | `traz-tools` (`doctest/`). En `traz-prod-trazasoft`, solo marcas `data-testid` |
| Riesgo | 🟢 Pruebas. Escriben en empresas de prueba |
| Esfuerzo 🔶 | 10 a 16 días, sin contar el tiempo de validación de Rodolfo |
| Casos de uso | PRD-UC-001 a 032, escritos en borrador en `doctest/catalogo/prd/` |

---

## Quién lo usa

**Hoy el módulo no tiene clientes; los tuvo, y usaban camiones, no consumibles y fórmulas** (Rodolfo, 2026-12-23).

Responsable de Producción (arma etapas, planifica y cierra lotes), operario (carga avances), responsable de
Almacén (entrega materiales) y administrador (establecimientos y depósitos) 🔶: los perfiles exactos se confirman
en cada caso.

## Los casos

Escritos el 2026-12-23 leyendo el código, sin abrir las pantallas. Preguntas, orden de validación y exclusiones, en el
[resumen del relevamiento](../doctest/catalogo/prd/RESUMEN-RELEVAMIENTO-PRD.md).

| # | Caso | Pantalla o controlador |
|---|---|---|
| **Configuración** | | |
| 001 | Ver y filtrar las etapas y los lotes | `general/Etapa` |
| 002 | Dar de alta y editar una etapa | `general/Etapa` |
| 003 | Asignar artículos de entrada, producto y salida a una etapa | `general/Etapa` |
| 004 | Borrar una etapa, y no poder si tiene lotes | `general/Etapa` |
| 005 | Crear, editar y borrar una fórmula | `general/Formula` |
| 006 | Registrar un establecimiento | `general/Establecimiento` |
| 007 | Administrar los recipientes de un depósito | `general/Establecimiento`, `Recipiente` |
| **El lote** | | |
| 008 | Planificar un lote, sin mover stock | `general/Etapa` |
| 009 | Iniciar un lote planificado: conserva su número | `general/Etapa` |
| 010 | Iniciar un lote en un recipiente vacío | `general/Etapa`, `Lote` |
| 011 | Recipiente ocupado con otro artículo: avisa y no guarda nada | `general/Etapa` |
| 012 | Recipiente ocupado con el mismo artículo y lote: suma la cantidad | `general/Etapa` |
| 013 | Asignar responsables y turno | `general/Etapa` |
| 014 | Pedir materiales desde la etapa | `general/Etapa` |
| 015 | Entregar esos materiales desde Almacenes y ver el lote de origen enlazado | `general/Etapa`, Almacenes |
| 016 | Cargar el avance de producción | `general/Reporte` |
| 017 | Completar el formulario de calidad | `general/Etapa` |
| 018 | Reportar la producción consumiendo todo: finaliza el lote y libera el recipiente | `general/Etapa` |
| 019 | Reportar la producción consumiendo una parte: el lote sigue en curso | `general/Etapa` |
| 020 | Fraccionar y pedir los envases | `general/Etapa` |
| 021 | Finalizar un fraccionamiento | `general/Etapa` |
| 032 | Anular un lote | `general/Etapa`, `Lote` |
| **Transporte** | | |
| 022 | Registrar la entrada de un camión | `general/Camion` |
| 023 | Cargar un camión y darle salida | `general/Camion` |
| 024 | Recibir y descargar un camión | `general/Camion`, `Listado_camion` |
| 025 | Consultar e imprimir los remitos (se emiten en 023) | `general/Remito` |
| **No consumibles** | | |
| 026 | Alta, edición y alta masiva | `general/Noconsumible` |
| 027 | Recibir y liberar | `general/Noconsumible` |
| 028 | Ver su recorrido e imprimir el QR | `general/Noconsumible`, `CodigoQR` |
| **Consultas** | | |
| 029 | Trazabilidad de un lote, hacia atrás (hacia adelante no existe hoy) | `general/Lote` |
| 030 | Reportes: producción, por responsable, ingresos y salidas | `Reportes` |
| 031 | Una empresa no ve etapas, lotes ni recipientes de otra | Todos |

Además, un circuito largo (`@ciclo`): planificar → pedir → entregar → avanzar → finalizar → fraccionar → ver la
trazabilidad completa.

---

## Qué tiene que hacer

### Paso 1 — Validar los casos 🔴

- **Quién:** ya los escribió Claude, **en borrador**, en `doctest/catalogo/prd/`. Los valida Rodolfo.
- **Si al hacer una prueba falta un caso:** lo propone Pablo con DeepSeek Pro (pedido C).
- **De dónde sale lo que tiene que pasar:** del código y de la especificación. Si se contradicen, va como duda.
- **Antes de hacer la prueba:** Pablo mira en el mapa de REQ-023 si la pantalla está en el menú y la recorre. Si nadie
  la puede abrir, el caso se retira y va a la lista de excepciones. Si se comporta distinto que el caso, es una duda.
- **Rodolfo valida** con `npm run hoja:validacion -- prd`, en `doctest/`, en las tandas del resumen.
- **Comprobación:** en `doctest/`, `npm run validate:catalog` da 0 problemas y los casos figuran `validado`.

### Paso 2 — Una prueba por caso

- **Una tarea por caso**, o dos muy parecidos. Pedido M2 más el **pedido B** de la metodología. Modelo:
  `doctest/tests/e2e/pages/prod/EtapaAbmPage.ts` y las pruebas de Almacenes.
- Los datos salen de la carga de REQ-023. **No se saltea una prueba porque falte un dato:** se prepara.
- Lo que pasa por Bonita (casos 014, 015 y 020) se programa con DeepSeek **Pro** desde el principio.
- Entre todos los casos tiene que aparecer por lo menos **un formulario dinámico y un código QR**: así se prueban
  de paso los módulos de utilidad.
- **Comprobación por caso:** la prueba en verde en **5.6** y en **8.5**, declarada en `derivados.test_e2e`, con su
  `.feature` (`npm run features`) y su ayuda.

### Paso 3 — Errores que ya se conocen

La especificación documenta estos. **No se corrigen acá.** El caso describe lo correcto, y la prueba se marca como
error conocido con su número de hallazgo:

| Situación | Hoy |
|---|---|
| Anular un lote en un recipiente compartido | Vacía el recipiente aunque haya otro lote |
| Trazabilidad de un lote con dos orígenes | Se pierden ramas en el gráfico |
| Trazabilidad y reporte «Prod. Responsable» | No filtran por empresa |

### Paso 4 — Cierre del módulo

| Comprobación | Resultado esperado |
|---|---|
| `npm run cobertura` | PRD: ningún controlador sin caso ni excepción, ningún caso sin prueba |
| `npm run doctest -- --entorno local`, en 5.6 y en 8.5 | Mismo resultado |
| Correr las pruebas de PRD **tres veces seguidas** | Las tres iguales: no hay pruebas inestables |

---

## Qué NO hace

- No corrige errores del módulo ni cambia pantallas, salvo marcas `data-testid`.
- No usa `produccionTest`, una copia vieja que ninguna pantalla llama.

## Puertas de aprobación

- 🔴 Validación de los casos, por Rodolfo.
- 🔴 Si para preparar datos hace falta tocar un `.dbs` o la base.

## Vuelta atrás

Son pruebas: se revierte el commit. Las marcas `data-testid` no cambian nada para el usuario.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Los camiones se usan en Producción, o eran de DDPE? | — | **Contestada el 2026-12-23:** se usaban en Producción. Los casos 022 a 025 se quedan |
| ¿Hay algún cliente que use fórmulas? | — | **Contestada el 2026-12-23:** hoy ninguno, pero se usaban. El caso 005 se queda |

## Terminado cuando

- [ ] Todos los casos validados, con prueba en verde en 5.6 y en 8.5.
- [ ] El circuito largo pasa.
- [ ] El mapa no muestra huecos en PRD.
- [ ] Verificación M3 aprobada y tabla caso por caso en la propuesta.
