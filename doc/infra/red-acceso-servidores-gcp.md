# Red y accesos de los servidores de DEMO y PRODUCCIÓN (Google Cloud)

## Objetivo

Describe **qué se puede alcanzar desde internet y qué no** en los servidores del proyecto de Google Cloud
`trazasuite-cloud` (DEMO y PRODUCCIÓN), cómo quedaron las reglas de red después del cierre del 2026-12-30 y
cómo operar sobre ellas sin volver a exponer nada. Para quien administre esos servidores, cree uno nuevo o
necesite que un servidor llegue a otro. Hay que leerlo **antes de crear un servidor o tocar una regla de
red**. No cubre el entorno de desarrollo ni cómo se instala cada servicio (ver
[`ambientes.md`](ambientes.md)), ni el dominio Pirkai (guías `pirkai-0*.md`).

| Dato | Valor |
|---|---|
| Proyecto de Google Cloud | `trazasuite-cloud` |
| Zona | `us-east1-b` |
| Red | `default` (subred `10.142.0.0/20`) |
| VPN | No hay |
| Regla del negocio | A las bases de datos **solo se llega desde adentro del proyecto** |
| Fecha del cierre | 2026-12-30, aprobado por el PM |

---

## 1. La regla del negocio

Nadie se conecta a las bases de datos (PostgreSQL 5434, MariaDB 3306) desde afuera del proyecto. Quien
necesita consultarlas entra primero al **puente** (`ubuntu-remote-desktop-prod`), que es un escritorio
remoto dentro del proyecto, y trabaja desde ahí. No se dejan excepciones para computadoras personales.

```mermaid
flowchart LR
    I["Internet"] -->|"80, 443"| P["PRODUCCIÓN"]
    I -->|"8243 APIs de clientes<br>3651 avisos"| P
    I -->|"80, 443"| D["DEMO"]
    I -->|"80, 443"| M["mcp-demo / mcp-trazalog"]
    I -.->|"❌ bases de datos"| P
    I -.->|"❌ todo"| G["Integrador<br>vm-pruebas-wso2"]
    I -.->|"❌ todo"| B["Puente"]
    T["Túnel de Google (IAP)<br>y Chrome Remote Desktop"] --> B
    B -->|"todo"| P
    B -->|"todo"| D
    B -->|"todo"| G
    P -->|"8280"| G
    G -->|"5434"| P
```

## 2. Los servidores

| Servidor | IP interna | Para qué | Etiquetas de red |
|---|---|---|---|
| `ubuntu-remote-desktop-prod` ("el puente") | 10.142.0.4 | Escritorio remoto para llegar a todo lo demás | `ubuntu-desktop`, `allow-ubuntu`, `http-server`, `https-server` |
| `vm-production-assetplanner-inst1` | 10.142.0.2 | **PRODUCCIÓN**: Tools, AssetPlanner, WSO2, Bonita y las bases | `vm-prod`, `deny-ingress`, `http-server`, `https-server` |
| `vm-pruebas-wso2` ("el integrador") | 10.142.0.16 | **PRODUCCIÓN, a pesar del nombre**: integrador de eventos hacia sistemas de clientes, y API Manager / Micro Integrator por donde entran los clientes con instalación propia | `vm-integrador`, `deny-ingress`, `https-server`, `default-allow-ssh` |
| `vm-demo-trazalog` | 10.142.0.11 | DEMO | `vm-demo`, `deny-ingress`, `http-server`, `https-server`, `allow-webhook` |
| `mcp-demo` | 10.142.0.19 | Agentes de DEMO | `mcp-demo`, `deny-ingress` |
| `mcp-trazalog` | 10.142.0.18 | Agentes (todavía sin clientes) | `mcp-gateway`, `deny-ingress` |

**Dos cosas que no son obvias:**

- `vm-pruebas-wso2` atiende a clientes. Apache de PRODUCCIÓN recibe las llamadas en el puerto 8243 y las
  deriva a `http://10.142.0.16:8280/`. Cualquier cambio sobre ese servidor se trata como PRODUCCIÓN.
- La dirección pública del puente **no está reservada**: cambia cada vez que se suspende y se enciende.
  No importa, porque nunca se entra por esa dirección (ver sección 4).

## 3. Cómo funcionan las reglas

La protección se apoya en **etiquetas**. Un servidor con la etiqueta `deny-ingress` rechaza todo lo que
entra, salvo lo que una regla de prioridad más alta (número más chico) permita expresamente.

| Prioridad | Regla | Desde | Hacia (etiqueta) | Permite |
|---|---|---|---|---|
| 900 | `allow-ssh-iap-puente` | Túnel de Google `35.235.240.0/20` | `ubuntu-desktop` | tcp 22 |
| 900 | `allow-ssh-iap-mcp`, `allow-ssh-iap-mcp-demo` | Túnel de Google | `mcp-gateway`, `mcp-demo` | tcp 22 |
| 900 | `allow-prod-pg-desde-integrador` | `vm-integrador` | `vm-prod` | tcp 5434 |
| 900 | `allow-integrador-desde-prod` | `vm-prod` | `vm-integrador` | tcp 8280 |
| 900 | `allow-bases-desde-mcp` | `mcp-gateway` | `vm-demo`, `vm-prod` | tcp 5434, 3306 |
| 900 | `allow-demo-desde-mcp-demo` | `mcp-demo` | `vm-demo` | tcp 5434, 3306, 8080, 8280 |
| 900 | `allow-agente-desde-demo` | `vm-demo` | `mcp-demo` | tcp 8098 |
| 900 | `allow-web-mcp-demo` | Internet | `mcp-demo` | tcp 80, 443 |
| 998 | `allow-webhook` | Internet | `http-server`, `https-server` | tcp 3651 |
| 999 | `allow-ubuntu` | `ubuntu-desktop` (el puente) | `deny-ingress` | todo |
| 1000 | `default-allow-http` | Internet | `http-server` | tcp 80 |
| 1000 | `default-allow-https` | Internet | `https-server` | tcp 443, 8243 |
| 1000 | `allow-mcp-http-https` | Internet | `mcp-gateway` | tcp 80, 443 |
| 1000 | `allow-bonita-desde-mcp` | `mcp-gateway` | `vm-demo`, `vm-prod` | tcp 8080 |
| 1000 | `allow-postgres-from-mcp` | `mcp-gateway` | `vm-demo` | tcp 5432 |
| **1001** | **`deny-all-ingress`** | Internet | `deny-ingress` | **bloquea todo** |
| 65534 | `default-allow-internal` | `10.128.0.0/9` (servidores del proyecto) | todos | todo |
| 65534 | `default-allow-ssh` | Túnel de Google | todos | tcp 22 |
| 65534 | `default-allow-icmp` | Internet | todos | ping |
| 65534 | `default-allow-rdp` | — | — | **deshabilitada** |

**Qué responde desde internet después del cierre:**

| Servidor | Puertos abiertos a internet |
|---|---|
| PRODUCCIÓN | 80, 443, 8243 (APIs de clientes), 3651 (receptor de avisos) |
| DEMO | 80, 443 |
| `mcp-demo`, `mcp-trazalog` | 80, 443 |
| Integrador | ninguno |
| Puente | ninguno |
| Bases de datos (cualquier servidor) | ninguno |

## 4. Cómo se entra

| A dónde | Cómo |
|---|---|
| Puente, con escritorio | Chrome Remote Desktop. Es una conexión que sale del puente hacia Google: no necesita puertos de entrada. |
| Puente, por terminal | **Dónde:** terminal de la computadora propia. `gcloud compute ssh USUARIO@ubuntu-remote-desktop-prod --tunnel-through-iap` (túnel de Google). Requiere permiso de túnel en el proyecto. |
| PRODUCCIÓN, DEMO, integrador | Desde el puente, por SSH a la IP interna. No aceptan SSH directo. |
| `mcp-demo`, `mcp-trazalog` | **Dónde:** terminal de la computadora propia, por el túnel de Google, igual que el puente. |
| Bases de datos | Desde el puente (por ejemplo con DBeaver) o localmente en cada servidor. |

Si el puente está suspendido, **no hay forma de entrar** a PRODUCCIÓN, DEMO ni al integrador. Las reglas de
red, en cambio, se administran con `gcloud` desde la computadora propia y no dependen del puente.

## 5. Tareas habituales

Todos los comandos se corren en **una terminal de la computadora propia**, con `gcloud` instalado, sesión
iniciada y el proyecto `trazasuite-cloud` seleccionado.

### 5.1 Crear un servidor nuevo

Ponerle la etiqueta `deny-ingress` **al crearlo**, más una etiqueta propia que lo identifique. Desde el
cierre, un servidor sin etiqueta ya no queda abierto a internet, pero queda alcanzable por todos los
servidores del proyecto: la etiqueta sigue siendo la regla.

```bash
gcloud compute instances add-tags NOMBRE_DEL_SERVIDOR \
  --zone=us-east1-b \
  --tags=deny-ingress,ETIQUETA_PROPIA
```

### 5.2 Permitir que un servidor llegue a otro

Crear una regla de prioridad 900 entre etiquetas, con el puerto justo. Nunca usar `0.0.0.0/0` como origen
para un puerto de base de datos.

```bash
gcloud compute firewall-rules create allow-DESTINO-desde-ORIGEN \
  --network=default --priority=900 --direction=INGRESS \
  --source-tags=ETIQUETA_ORIGEN --target-tags=ETIQUETA_DESTINO \
  --allow=tcp:PUERTO \
  --description="Para qué sirve y quién lo pidió"
```

Las reglas por etiqueta de origen valen solo para tráfico por **IP interna**. Las aplicaciones tienen que
apuntar a `10.142.0.x`, no al dominio público.

### 5.3 Publicar un puerto nuevo a internet

Es una decisión del PM. Se hace con una regla propia para la etiqueta del servidor (como `allow-webhook`),
no agregando puertos a `default-allow-http` ni a `default-allow-https`, que son compartidas por varios
servidores.

### 5.4 Comprobar que nada quedó expuesto

**Dónde:** terminal de una computadora **fuera** del proyecto. Reemplazar por la dirección pública vigente
de cada servidor (consola web de Google Cloud → Compute Engine → Instancias de VM).

```bash
nc -zv -w 4 IP_PUBLICA 5434 ; nc -zv -w 4 IP_PUBLICA 3306
```

Las dos tienen que fallar por tiempo agotado. Existe además una prueba automática de 48 chequeos de solo
lectura, armada para el cierre, que compara contra una línea de base. Se guarda **fuera del repositorio**;
pedírsela al PM.

## 6. Qué se cambió el 2026-12-30 y cómo volver atrás

| # | Cambio | Vuelta atrás |
|---|---|---|
| 1 | Reglas nuevas: `allow-ssh-iap-puente`, `allow-prod-pg-desde-integrador`, `allow-integrador-desde-prod`, `allow-bases-desde-mcp`. Etiqueta `vm-integrador` en `vm-pruebas-wso2` | No hace falta: solo agregan permisos internos |
| 2 | `default-allow-http` pasó de tcp 80, 5434, 3306, 3651 a **tcp 80** | `gcloud compute firewall-rules update default-allow-http --allow=tcp:80,tcp:5434,tcp:3306,tcp:3651` |
| 3 | Etiqueta `deny-ingress` en `vm-pruebas-wso2` | `gcloud compute instances remove-tags vm-pruebas-wso2 --tags=deny-ingress` |
| 4 | `default-allow-internal` pasó a aceptar solo `10.128.0.0/9` (antes incluía todo internet) | `gcloud compute firewall-rules update default-allow-internal --source-ranges=10.128.0.0/9,10.142.0.4,10.142.0.7,10.142.0.2,10.142.0.16,0.0.0.0/0` |
| 5 | `default-allow-ssh` pasó a aceptar solo el túnel de Google | `gcloud compute firewall-rules update default-allow-ssh --source-ranges=0.0.0.0/0,10.142.0.7` |
| 6 | `default-allow-rdp` deshabilitada | `gcloud compute firewall-rules update default-allow-rdp --no-disabled` |

Volver atrás cualquiera de las filas 2 a 6 **vuelve a exponer** servidores o bases a internet: solo con
aprobación del PM y por el menor tiempo posible.

**Cómo se comprobó:** antes y después de cada paso se verificó, sin modificar datos, que las aplicaciones
de PRODUCCIÓN y DEMO usan las bases por `localhost`, que el integrador sigue leyendo PostgreSQL de
PRODUCCIÓN, que PRODUCCIÓN llega al puerto 8280 del integrador, que los servidores de agentes llegan a las
bases y que el puente llega a todo.

## 7. Pendientes conocidos

- El API Manager y el Micro Integrator de `vm-pruebas-wso2` se arrancan a mano y hoy están apagados; por eso
  el puerto 8243 de PRODUCCIÓN responde 503. Cuando se enciendan, hay que probar una consulta real de un
  cliente de punta a punta.
- PostgreSQL de PRODUCCIÓN conserva una copia continua sin uso (`jmli`) que ocupa disco; el PM decidió
  borrarla después del cierre.
- Quedan etiquetas heredadas que ya no hacen nada (`default-allow-ssh` y `https-server` en
  `vm-pruebas-wso2`, `allow-webhook` en DEMO). No molestan.
