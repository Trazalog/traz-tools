# REQ-027 · Inventario del EI y paquete del Micro Integrator

## Objetivo

Requerimiento para saber exactamente qué corre hoy en el WSO2 EI 6.5 y poder armar, con un comando, el paquete
equivalente para el Micro Integrator (MI) 4.5 de cualquier ambiente. Lo lee Pablo para armar el plan con DeepSeek
y Rodolfo para aprobarlo. **No** compara respuestas ni cambia a Tools de
integrador: eso es [REQ-028](REQ-028-comparar-ei-y-mi.md). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — no depende de los anteriores: se puede adelantar si Rodolfo quiere |
| Origen | Tareas 2.1 y 2.3 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md) |
| Repos | `traz-tools` (`scripts/`, `deploy/`, `doc/`) |
| Riesgo | 🟢 En los servidores solo se mira. No se despliega nada |
| Esfuerzo 🔶 | 3 a 5 días |
| Casos de uso | Ninguno |

---

## De qué se parte

- El proyecto `_backend/api/ToolsAPIProject/ToolsAPIProject` **ya se empaqueta para el MI 4.5** y corre en el
  servidor del conector MCP. No hay que convertir el formato.
- `scripts/deploy/deploymcp.sh` ya arma el paquete con las bases y el Bonita de cada ambiente. Con `SOLO_BUILD=1`
  lo arma **sin desplegar**.
- Hay que pasar: 22 servicios de datos, 8 APIs, 13 secuencias, 2 plantillas, 1 entrada local y 2 conexiones. Quedan
  afuera los 2 servicios de Residuos, DDPE, SEIN y la báscula.

---

## Qué tiene que hacer

### Paso 1 — Sacar la foto de los servidores

- **Quién:** Pablo, que es administrador, por SSH: primero en DEMO y después en producción 🔶. DeepSeek escribe el
  programa y no se conecta. Antes de correrlo en producción, Rodolfo revisa que solo lea.
- **Qué:** `scripts/wso2/inventario-ei.sh`. **Solo lee**: lista archivos y copia nombres, tamaños, fechas y huellas
  (`sha256sum`). No abre consolas, no reinicia y **no copia claves**.
- **Qué lista** (rutas dentro de la carpeta de instalación del EI):

| Qué | Dónde 🔶 |
|---|---|
| Servicios de datos | `repository/deployment/server/dataservices/` |
| Conexiones | `repository/deployment/server/data-sources/`, `repository/conf/datasources/`: **solo el nombre** |
| APIs, secuencias, plantillas, entradas y tareas | `repository/deployment/server/synapse-configs/default/` |
| Paquetes y conectores | `repository/deployment/server/carbonapps/` y `synapse-libs/` |
| Librerías agregadas | `repository/components/lib/` y `dropins/` |
| Archivos del registro | Se listan desde la consola, a mano, con instrucciones |

- **Quién lo llama:** del registro de accesos del EI de los últimos 30 días, la lista de dirección de origen,
  método y ruta con su cantidad. **Sin los valores**: `/usuario/juan@x.com` queda como `/usuario/{…}`.
- **Comprobación:** correrlo primero contra un integrador local. Después, revisar juntos que la salida no tenga
  claves ni datos de clientes. Recién ahí se corre en los servidores.

### Paso 2 — Comparar contra el repositorio

- **Qué:** `doc/infra/inventario-ei-vs-repo.md`, con una fila por objeto:

| Situación | Qué se hace |
|---|---|
| Igual en el servidor y en el repo | Nada |
| Distinto | Mirar cuál es el bueno. **Primera hipótesis: el del servidor funciona** |
| Está en el servidor y no en el repo | Averiguar quién lo llama. Si se usa, se agrega al repo 🔴 |
| Está en el repo y no en el servidor | Anotarlo: puede ser nuevo sin desplegar |
| Fuera del plan (Residuos, DDPE, SEIN, báscula) | Se lista y se deja |

- **Mayúsculas:** hay llamadas a `PANDataservice` y a `PANDataService`. Buscar con
  `git grep -n -i "pandataservice"` (y en cada submódulo) y decidir un solo nombre.
- **Quién llama al EI además de Tools:** AssetPlanner, los procesos del Streaming Integrator, y 🔶 la aplicación
  móvil. Con el registro de accesos se confirma.
- **Comprobación:** ningún objeto sin clasificar. La suma de filas coincide con la cantidad de archivos del inventario.

### Paso 3 — Paquete por ambiente, en un comando

- **Qué:** `scripts/deploy/armar-car.mjs`, que toma un archivo de configuración y deja el paquete listo en una
  carpeta, sin tocar el código ni ningún servidor. Se reutiliza la lógica de `deploymcp.sh`, que **sigue
  funcionando igual**.
- **Tiene que andar en Windows** (usa Docker con Java y Maven, si hace falta) y **sin** `git reset`: el programa
  original descarta cambios locales, y en la máquina de Pablo eso borraría su trabajo.
- **Dentro del paquete no van** los servicios fuera del plan.
- **Si falta un dato, no arma nada** y dice cuál.
- **Las claves** van en `.env.car.<ambiente>`, ignorado por git. El ejemplo se sube vacío. ⚠️ El paquete armado
  **lleva las claves adentro**: tampoco se sube ni se manda por chat.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Armar el de DEV | Un `.car`. Al abrirlo (es un `.zip`), las bases y el Bonita son los de DEV |
| Armarlo con un dato vacío | Se niega y nombra el dato |
| Armar el de DEMO y buscar adentro la dirección de DEV | No aparece |
| `git status` después de armar | Limpio |

### Paso 4 — Micro Integrator en la máquina local

- **Qué:** sumar a `deploy/contenedores/docker-compose.local.yml` un contenedor con `wso2/wso2mi:4.5.0` y el paquete
  de DEV. Puerto 8290. Con la VPN prendida y aviso previo a Rodolfo.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Registro de arranque | Los 22 servicios y las 8 APIs desplegados, **sin** `ERROR` ni `Faulty` |
| Una consulta de lectura de cada servicio | Responde 200 |
| Prender el contenedor con la base inaccesible | Lo dice claro en el registro |

---

## Qué NO hace

- No despliega en ningún servidor ni apaga nada.
- No cambia `HOST` en Tools.
- No modifica servicios ni APIs: si hay que hacerlo, va en REQ-028.

## Puertas de aprobación 🔴

- La corrida del inventario **en producción**: la hace Pablo, con el OK previo de Rodolfo.
- Agregar al repositorio un objeto que hoy está solo en el servidor.

## Vuelta atrás

Son programas nuevos: se borran. Nada depende de ellos todavía.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Hay tareas programadas dentro del EI? | Pablo, con el inventario | Si hay, se listan aparte: no pueden correr en dos integradores a la vez |

## Terminado cuando

- [ ] El inventario de DEMO y el de producción están clasificados, sin objetos sueltos.
- [ ] Se sabe quién llama al EI.
- [ ] El paquete de DEV corre en un contenedor local, sin errores de arranque.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
