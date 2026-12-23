# REQ-023 · DocTest: mapa de cobertura, recorredor de pantallas y datos de prueba

## Objetivo

Requerimiento para tener tres herramientas de prueba antes de empezar a corregir módulos: un **mapa** que dice
qué pantalla no tiene prueba, un **recorredor** que abre todas las pantallas y avisa cuál se rompe, y una
**carga de datos** con artículos, stock y producción. Lo lee Pablo para armar el plan con DeepSeek y Rodolfo para
aprobarlo. **No** escribe los casos de cada módulo ([REQ-025](REQ-025-doctest-produccion.md) y
[REQ-026](REQ-026-doctest-almacenes-panol-y-referencia.md)). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-022 |
| Origen | Tareas 3.1, 3.2 y 3.5 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools`, carpeta `doctest/` |
| Riesgo | 🟢 Son pruebas. La carga de datos escribe en DEV y, más adelante, en DEMO: nunca en producción |
| Esfuerzo 🔶 | 7 a 12 días |
| Casos de uso | No agrega. Usa los que hay en `doctest/catalogo/` |

---

## Qué módulos entran

| Entra | No entra |
|---|---|
| Administración (ADM), Agentes (AGE), Mantenimiento (MAN), Tareas (TAR), Almacenes (ALM), Pañol (PAN), **Producción (PRD)** y la bandeja de procesos | DDPE, Residuos, SEIN, Yudica y DNATO |
| Formularios, Códigos, Calendario y Notificaciones: **solo en el recorredor**, sin exigirles casos propios | |

---

## Qué tiene que hacer

### Paso 1 — Mapa de cobertura

- **Qué:** el comando `npm run cobertura`, en `doctest/`. Cruza los controladores de cada módulo con los archivos
  que nombran los casos del catálogo, y con las pruebas que nombran cada caso. Escribe
  `doctest/cobertura/mapa.md`, con una tabla por módulo: controlador, funciones, casos y si tienen prueba.
- **Tiene que distinguir tres situaciones:** pantalla sin caso, caso sin prueba y caso con prueba. Un caso en
  `obsoleto` no cuenta.
- **Lista de excepciones** (`doctest/cobertura/sin-caso.yaml`), con motivo obligatorio: ingresos viejos, páginas
  de prueba y ayudantes sin pantalla (`Login`, `Test`, `Tabla`, `Snapshot`).
- **Comprobación:** los números tienen que coincidir con lo medido el 2026-12-23, o explicarse la diferencia:

| Módulo | Casos vigentes | Sin prueba |
|---|---|---|
| ADM | 88 (2 en borrador) | 0 de los validados |
| AGE | 9 | 0 |
| MAN | 43 | 5: MAN-UC-002, 023, 025, 027 y 032 |
| TAR | 22, todos en borrador | 5: TAR-UC-007, 008, 012, 013 y 015 |
| ALM | 24 | 13: ALM-UC-003, 004, 011 a 017, 019, 021, 022 y 025 |
| PAN | 7 | 7: todos |
| PRD | 0 | — (22 controladores sin caso 🔶 según las excepciones) |

### Paso 2 — Control en cada propuesta de cambio

- **Qué:** sumar a `doctest-validate.yml` un paso que falle si se agrega un controlador sin caso ni excepción.
  Compara contra lo que ya falta: no puede dar rojo por la deuda de hoy.
- **Comprobación al revés:** una propuesta de prueba con un controlador nuevo vacío da **rojo**. Se cierra sin unir.

### Paso 3 — Recorredor de pantallas

- **Qué:** el comando `npm run recorredor -- --entorno local`, en `doctest/`. Entra con los usuarios por rol del
  perfil del ambiente, saca del menú todas las pantallas de los módulos que entran, las abre de a una y además abre
  las que estén en `doctest/recorredor/rutas.yaml` (pantallas que se abren desde un botón).
- **Da error cuando ve:**

| Señal | Ejemplo |
|---|---|
| Respuesta 500 o página vacía | |
| Texto de error de PHP | `A PHP Error was encountered`, `Fatal error`, `Uncaught`, `Warning:`, `Deprecated:` |
| Error de base | `Database Error` |
| Error del integrador | `Fault`, `DATA_SERVICE_FAULT` |
| Error en la consola del navegador | Se informa como aviso 🔶: hoy puede haber varios |
| Vuelve al ingreso sin haber salido | |

- **Solo mira, nunca escribe.** Abre pantallas; no pulsa Guardar, Eliminar ni Finalizar, y no abre direcciones con
  nombres como `guardar`, `eliminar`, `borrar`, `finalizar`, `cerrar` o `set`. Es una regla del programa, con
  su propia prueba.
- **Informe:** `doctest/recorredor/informe-<entorno>-<php>.md`, una fila por pantalla con el resultado, el tiempo
  y, si falló, la captura.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Correrlo contra Tools en 5.6 | Lista de pantallas con error **de hoy**. Cada una se anota en `doc/hallazgos/REGISTRO.md`, sin arreglarla |
| Correrlo contra Tools en 8.5 | Lista de pantallas que fallan **solo** en 8.5: es el trabajo de REQ-024 |
| Al revés: poner `count(null);` en un controlador | La pantalla aparece en rojo en 8.5 |
| Contar filas en 5 tablas principales antes y después 🔶 | Iguales: no escribió nada |

### Paso 4 — Datos de prueba

- **Qué:** sumar a `casi-full` y `full` la carga de lo que necesitan Almacenes, Pañol y Producción. Modelo:
  `doctest/tests/e2e/flows/seed-man.ts`.

| Dato | Cantidad mínima |
|---|---|
| Artículos con unidad de medida, uno con lote y uno sin | 6 |
| Stock inicial en dos depósitos | 6 artículos |
| Artículo por debajo del punto de pedido | 1 |
| Establecimiento, dos depósitos y tres recipientes | 1 juego |
| Etapas de producción encadenadas, con sus artículos de entrada y salida | 3 |
| Fórmula | 1 |
| Herramientas, una con certificación vencida, y su pañol | 3 |

- **Cómo:** por las pantallas o por los servicios, como hace un usuario. **Nada de insertar directo en las tablas**,
  salvo lo que no tenga pantalla, y en ese caso se pide el OK.
- **Se puede repetir** sin duplicar ni romper, y solo en empresas de prueba.
- **Dónde:** DEV, con VPN. Avisar antes a Rodolfo.
- **Comprobación:** en `doctest/`, `npm run doctest -- casi-full --entorno local` termina bien **dos veces
  seguidas**. Entrando con el usuario `almacen@`, se ven los 6 artículos con stock.

---

## Qué NO hace

- No arregla las pantallas que el recorredor encuentre rotas.
- No valida los 22 casos de Tareas que están en borrador: eso es de Rodolfo (ver Dudas).

## Puertas de aprobación

- La lista de excepciones del mapa: la aprueba Rodolfo, porque define qué se deja **sin probar**.
- 🔴 Cualquier carga de datos que necesite escribir directo en la base.

## Vuelta atrás

Son archivos dentro de `doctest/`: se revierte el commit. Las empresas de prueba creadas quedan, como hoy.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| Los 22 casos de Tareas siguen en borrador aunque 17 ya tienen prueba. ¿Los validás? | Rodolfo | Sí, con `npm run hoja:validacion`, mientras Pablo hace el paso 1 |
| ¿Hay pantallas del menú que ya no usa nadie? | Rodolfo | Marcarlas en la lista de excepciones y ahorrar sus casos |

## Terminado cuando

- [ ] `npm run cobertura` da la tabla de arriba y el control de GitHub se vio fallar.
- [ ] El recorredor abre todas las pantallas en 5.6 y en 8.5, y hay dos informes para comparar.
- [ ] Se comprobó que el recorredor no escribe.
- [ ] La carga de datos corre dos veces seguidas sin error.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
