# REQ-029 · Prueba de Bonita 7.7 sobre PostgreSQL 16

## Objetivo

Requerimiento para averiguar, con una prueba barata y descartable, si Bonita 7.7 funciona sobre PostgreSQL 16 o al
menos sobre el 11. De eso depende si todas las bases entran en un solo motor con soporte. Lo lee Pablo para armar el
plan con DeepSeek y Rodolfo para **decidir** con el resultado. **No** migra ninguna base real: eso es
[REQ-032](REQ-032-demo-nuevo-en-contenedores.md). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Listo para Pablo** — no depende de nada. Se hace en los tiempos de espera de REQ-021, porque un "no" cambia el plan |
| Origen | Tarea 6.1 y sección 9.4 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools` (`deploy/contenedores/`, `doc/`) |
| Riesgo | 🟢 Todo en contenedores descartables, con copias |
| Esfuerzo 🔶 | 2 a 4 días |
| Casos de uso | Los que pasan por Bonita: pedidos de materiales, tareas y órdenes de trabajo |

> Conviene usar DeepSeek **Pro**: es Bonita.

---

## De qué se parte

- Bonita es la 7.7.0 en el servidor de pruebas; en producción figura como «7.x», a confirmar.
- Su base está en PostgreSQL 9.4. Oficialmente la 7.7 está certificada solo para la línea 9.x 🔶.
- La bandeja de tareas lee la base de Bonita **desde la base de Tools**, por un enlace entre las dos
  (`_backend/database/scripts/versiones/bandeja_bonita_dblink.sql`).
- Existe la imagen `bonita:7.7.0` en Docker Hub (verificado el 2026-12-23).

---

## Qué tiene que hacer

### Paso 1 — Conseguir la copia

- **Quién:** Pablo, que es administrador, por SSH en el servidor DEMO. DeepSeek escribe los comandos y **los corre
  Pablo**: DeepSeek no se conecta ni recibe claves. Avisar antes a Rodolfo qué día y a qué hora.
- **Qué:** respaldo de las bases de Bonita (motor
  y datos de negocio) y de Tools, **sacados en el mismo momento**, y de la carpeta de configuración de Bonita.
- 🔴 **Es información real de DEMO:** queda en la máquina de Pablo, fuera del repositorio, y se borra al terminar.
- **Comprobación:** los respaldos se restauran sin error en un PostgreSQL de la **misma versión** de origen, y la
  cantidad de tareas y casos abiertos coincide con DEMO.

### Paso 2 — Tres montajes iguales

`deploy/contenedores/docker-compose.bonita.yml`, con el mismo Bonita sobre tres motores:

| Montaje | PostgreSQL | Para qué |
|---|---|---|
| A | 9.4 | **Control.** Si algo falla acá, el problema es el montaje |
| B | 11 | Plan de respaldo |
| C | 16 | El que queremos |

- Dos bases separadas, `bonita` y `bonita_bdm`, y `max_prepared_transactions` mayor que cero: Bonita lo exige.
- El conector de PostgreSQL que trae Bonita es viejo y puede no entender la forma nueva de guardar claves
  (`scram-sha-256`). Probar primero el conector original con `md5`, y después uno más nuevo. **Anotar cuál sirvió.**
- 🔴 **Antes de prender, cortar la salida:** la copia puede mandar correos o llamar a servicios reales. Los
  contenedores van en una red sin salida, salvo el integrador de prueba. Se verifica: desde adentro, pedir una
  dirección externa tiene que fallar.

### Paso 3 — Probar

Contra los tres, en el orden A, B, C:

| # | Prueba | Resultado esperado |
|---|---|---|
| 1 | Bonita arranca | Sin `ERROR` en el registro |
| 2 | Ingresar a la consola | Se ven los procesos y los casos, en la misma cantidad que en DEMO |
| 3 | Continuar un caso que ya estaba empezado en la copia | Avanza. **Es la más importante:** prueba los datos viejos |
| 4 | Crear un caso nuevo de cada proceso usado: Pedido de Materiales, Tarea Planificada y Mantenimiento | Llega al final |
| 5 | Tools en contenedor contra este Bonita: DocTest de los casos con procesos | Mismo resultado en A, B y C |
| 6 | La bandeja de Tools, que usa el enlace | Muestra las mismas tareas que Bonita |
| 7 | 20 pedidos de materiales a la vez | Todos terminan, ninguno trabado |
| 8 | Reiniciar los contenedores | No se pierde nada |
| 9 | Dejarlo prendido una noche | Sin errores nuevos. Memoria estable |

### Paso 4 — De paso: Tools en PostgreSQL 16

- **Qué:** restaurar la copia de Tools en el 16 y anotar todo error o aviso. No se corrige: es para afinar los días de
  REQ-032. Correr DocTest de lectura y el recorredor contra esa base.
- **Comprobación:** lista de objetos que fallan (funciones, extensiones, tipos), con cantidad.

### Paso 5 — Informe para decidir

`doc/infra/prueba-bonita-postgresql16.md`: tabla de las 9 pruebas por los 3 motores, qué ajustes hicieron falta y la
recomendación:

| Resultado | Qué se propone |
|---|---|
| Anda en 16 | Un solo motor PostgreSQL 16 para Tools y Bonita |
| Solo en 11 | Tools en 16 y Bonita en un contenedor aparte con 11: sin soporte, pero aislado |
| Ni en 11 | Tools en 16 y Bonita en 9.4 aparte. Se avisa a Rodolfo: vuelve a la mesa actualizar Bonita |

---

## Qué NO hace

- No toca DEMO ni ninguna base real.
- No actualiza Bonita ni modifica procesos.

## Puertas de aprobación 🔴

- La copia de DEMO en la máquina de Pablo: **autorizada por Rodolfo el 2026-12-23**. Se borra al terminar.
- **La decisión final sobre los motores es de Rodolfo.**

## Vuelta atrás

`docker compose -f deploy/contenedores/docker-compose.bonita.yml down -v` y borrar los respaldos.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| Versión exacta de Bonita en DEMO y en producción | Pablo | Sacarla junto con la copia. Si no coinciden, se prueba también la de producción |

## Terminado cuando

- [ ] Las 9 pruebas están hechas en los 3 motores.
- [ ] El informe tiene una recomendación y Rodolfo decidió.
- [ ] Se borraron las copias.
- [ ] Verificación M3 aprobada.
