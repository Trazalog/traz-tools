# REQ-030 · Servidor nuevo en Google con contenedores

## Objetivo

Requerimiento para tener en Google un servidor nuevo con Tools (PHP 8.5) y el Micro Integrator en contenedores,
usando todavía el Bonita y las bases del DEMO actual. Lo lee Pablo para armar el plan con DeepSeek, y Rodolfo, que
ejecuta lo que necesita acceso a Google. **No** valida que el sistema funcione completo
([REQ-031](REQ-031-prueba-general-bases-demo.md)) ni muda las bases ([REQ-032](REQ-032-demo-nuevo-en-contenedores.md)).
La forma de trabajar está en la [guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Borrador** — se revisa al terminar REQ-024 y REQ-028 |
| Origen | Tareas 4.1 a 4.4 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md); secciones 9.2 y 9.5 |
| Repos | `traz-tools` (`deploy/`, `scripts/deploy/`, `doc/infra/`) |
| Riesgo | 🟡 Servidor nuevo, que nadie usa. 🔴 Las reglas de red tocan el DEMO actual |
| Esfuerzo 🔶 | 7 a 12 días |
| Costo 🔶 | Unos US$ 49 por mes la máquina de 8 GB, más el disco. Lo aprueba Rodolfo |

---

## Cómo queda

```mermaid
flowchart LR
    U["Navegador"] --> P
    subgraph N["Servidor nuevo — Rocky Linux 9 + Docker"]
      P["Proxy de entrada<br/>Caddy, certificados"] --> T["Tools<br/>PHP 8.5"]
      T --> M["Micro Integrator 4.5"]
      T --- V[("Carpetas persistentes:<br/>sesiones, archivos, claves")]
    end
    subgraph D["DEMO actual"]
      B["Bonita"]
      PG[("PostgreSQL")]
      MA[("MariaDB")]
    end
    M --> PG & MA & B
    T --> B
```

---

## Qué tiene que hacer

### Paso 1 — La máquina 🔴

- **Quién:** Pablo, en la consola de Google, después del OK de Rodolfo. Si no tiene permiso en la consola 🔶, lo hace
  Rodolfo. En los dos casos se sigue la guía que escribe Pablo: `doc/infra/servidor-nuevo-demo.md`,
  **un clic por renglón**, diciendo en qué pantalla.
- **Qué:** Rocky Linux 9, 8 GB 🔶, región `us-east1`, misma red interna que DEMO, disco de datos aparte del de
  sistema, Docker y arranque automático. Entran solo los puertos 80 y 443; SSH, solo desde donde ya se usa hoy.
- **Reglas de red:** el servidor nuevo llega a Bonita, PostgreSQL y MariaDB de DEMO **solo por la red interna**.
- **Dominio:** uno provisorio, a definir por Rodolfo.
- **Comprobación** (por SSH en el servidor nuevo):

| Prueba | Resultado esperado |
|---|---|
| `docker run --rm hello-world` | Responde |
| Reiniciar la máquina | Docker vuelve solo |
| Conexión a los tres puertos de DEMO | Abre |
| Desde una máquina **de afuera**, a los puertos de bases, Bonita y el integrador del servidor nuevo | **No** abre |
| `getenforce` | `Enforcing`: no se desactiva para que ande |

### Paso 2 — Imagen de Tools

- **Qué:** la misma definición de REQ-021, completada para servidor. **Una sola definición para local y servidor.**
- **Adentro:** PHP 8.5, Apache y el código con los 12 submódulos del plan, más DDPE, Residuos y SEIN como están 🔶
  (no se usan, pero sacarlos podría romper el menú).
- **Afuera, montado:**

| Qué | Cómo |
|---|---|
| `constants.php`, `database.php`, `config.php` | Archivos del servidor, solo lectura |
| Claves del emisor de la credencial de los agentes | Secreto. **Nunca** en la imagen |
| Sesiones | Carpeta persistente. En `config.php`, `sess_save_path` está vacío: hay que darle una ruta |
| Archivos que suben los usuarios | Carpeta persistente. Se escribe en 12 lugares: Mantenimiento (7), Administración (3), Formularios y Notificaciones |
| Registros | Afuera, con límite de tamaño |

- **La etiqueta es la versión**, por ejemplo `tools:3.6.0`. Nunca `latest`.
- **Dónde se guarda:** Artifact Registry de Google, privado 🔶.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Buscar claves dentro de la imagen, con los nombres de las variables de `database.php` y `bpmconf.xml` | Nada real. ⚠️ Hoy hay claves escritas en archivos versionados: la imagen no puede llevarlas. Se avisa y se resuelve con Rodolfo |
| Subir un archivo, borrar el contenedor y crearlo de nuevo | El archivo sigue y la sesión también |
| Comparar `php -m` y `php -i` (límites de subida, memoria, tiempo, zona horaria) con DEMO | Mismos valores, o diferencia justificada |
| Arrancar sin un archivo de configuración | Se niega y dice cuál falta |

### Paso 3 — Imagen del Micro Integrator

- **Qué:** `wso2/wso2mi:4.5.0` con el paquete **montado desde afuera**, porque lleva claves adentro. Se arma con el
  comando de REQ-027 y la configuración de DEMO.
- **Las tareas programadas quedan APAGADAS** en este servidor: comparte base con el DEMO actual y correrían dos veces.
- **Comprobación:** arranca sin `ERROR` ni `Faulty`. Una lectura de cada servicio responde 200. La lista de tareas
  programadas activas está **vacía**.

### Paso 4 — Proxy de entrada

- **Qué:** Caddy en otro contenedor, siguiendo `deploy/gcp/reverse-proxy/`. Certificado automático y paso a `https`.
- **Lo que no se publica:** el integrador, Bonita ni ninguna consola.
- **Comprobación:** el candado del navegador está bien. `http://` pasa a `https://`. Tools arma sus enlaces con
  `https` y el dominio correcto. La marca Pirkai sigue funcionando por dominio ([REQ-019](REQ-019-marca-por-dominio.md)).

### Paso 5 — Desplegar con un comando

- **Qué:** `scripts/deploy/desplegar-contenedores.sh`, que corre **una persona en el servidor**: baja la versión
  pedida, revisa la configuración, prende, espera a que responda, y si algo no anda **vuelve solo a la anterior**. Es
  otro programa: `deploytools.sh` sigue igual para el DEMO actual y producción.
- **Comprobación:**

| Prueba | Resultado esperado |
|---|---|
| Desplegar una versión nueva | Queda andando y lo informa |
| Desplegar una versión rota a propósito | Vuelve sola a la anterior |
| Volver a la versión anterior a mano | Un comando. Se mide cuánto tarda |

### Paso 6 — Primera prueba

- **Antes de entrar** 🔴: Pablo saca un respaldo de las bases de DEMO.
- **Comprobación:** en `doctest/`, el recorredor contra el servidor nuevo da `0 pantallas con error` nuevas respecto de la
  referencia. La batería completa va en REQ-031.

---

## Qué NO hace

- No apaga ni cambia el DEMO actual, salvo las reglas de red que apruebe Rodolfo.
- No toca producción.
- No usa Kubernetes ni herramientas nuevas: Docker y `docker compose`.

## Puertas de aprobación 🔴

1. Costo, tamaño y dominio.
2. Crear la máquina y cambiar reglas de red.
3. Dónde y cómo se guardan las claves.
4. El primer arranque contra las bases de DEMO.

**DeepSeek no se conecta al servidor.** Escribe los programas y la guía; los ejecuta una persona.

## Vuelta atrás

Apagar la máquina nueva y quitar la regla de red. El DEMO actual sigue andando.

## Datos que hay que juntar antes

Los saca Pablo por SSH; la factura la da Rodolfo.

Memoria, procesador y disco que usa hoy DEMO; carpetas de archivos subidos y su tamaño; `php -m` y `php -i` de DEMO;
versión y puertos de cada base; factura mensual actual.

## Terminado cuando

- [ ] El servidor se armó siguiendo **solo** la guía, sin pasos de memoria.
- [ ] Tools en PHP 8.5 y el integrador andan por `https`, con las tareas programadas apagadas.
- [ ] Se probó volver atrás.
- [ ] No hay claves en las imágenes ni en el repositorio.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
