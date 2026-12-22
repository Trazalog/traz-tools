# Guía rápida — levantar Tools con los agentes en la máquina del desarrollador

## Objetivo

Qué es: los pasos mínimos para tener **Tools + Dnato + los agentes de IA (Quirqui, Kuntur, Faustino)** andando en la máquina local, contra las bases y el integrador de desarrollo (DEV). Para quién: cualquier desarrollador que arranca, y el PM. Cuándo leerla: la primera vez en una máquina nueva (parte A) y cada vez que se quiere trabajar (parte B). Qué NO cubre: qué probar y qué tiene que aparecer (eso está en el [guion de prueba](../agente/guion-prueba-agentes.md) y su [hoja rápida](../agente/pruebas/hoja-rapida.md)); variables y diagnóstico del motor (en [`agente/instalar-y-operar.md`](../agente/instalar-y-operar.md)); los ambientes compartidos (en [`ambientes.md`](ambientes.md)).

> Todos los comandos van en la **terminal local** (Linux). Los ejemplos usan la carpeta de la máquina del PM, `/mnt/win/dev/git`, que es la raíz de `traz-comp.local` en Apache: si la tuya es otra, cambiala en los comandos.

---

## Cómo encaja todo

```mermaid
flowchart LR
  N["🌐 Navegador<br/>traz-comp.local"] --> A["Apache (XAMPP)<br/>puerto 80"]
  A --> T["Tools<br/>(este repo)"]
  A --> D["Dnato<br/>(ingreso y consola)"]
  T -->|chat de los agentes| M["Motor de los agentes<br/>puerto 8099"]
  T -->|resto de los datos| W["Integrador de DEV<br/>10.142.0.13:8280 (VPN)"]
  T -->|tablero e indicadores,<br/>solo si hay servicios nuevos| P["Integrador de prueba<br/>puerto 8301"]
  M --> P
  M --> B[("Base de los agentes<br/>Docker, puerto 55432")]
  P --> X[("Bases de DEV<br/>Tools y AssetPlanner (VPN)")]
  W --> X
```

| Pieza | Puerto | Para qué |
|---|---|---|
| Apache (XAMPP, PHP 7.3) | 80 | Sirve Tools y Dnato |
| Motor de los agentes (Python 3.12) | 8099 | Quirqui, Kuntur y Faustino |
| Base de los agentes (Docker, `agentes-pg-prueba`) | 55432 | Memoria y conocimiento de los agentes |
| Integrador de prueba (copia del Micro Integrator 4.5, Java 21) | 8301 | Los servicios de **tu rama**, sin tocar el integrador de nadie |
| Puente 8290 → 8301 | 8290 | Solo si no tenés tu propio integrador en el 8290: Dnato pregunta ahí la empresa de AssetPlanner |
| Integrador de DEV | 10.142.0.13:8280 | El resto de Tools (por la VPN) |

---

## Parte A — La primera vez en una máquina nueva

1. **VPN a DEV** prendida (la de siempre). Sin ella no hay bases ni integrador de DEV.
2. **Programas** (una sola vez): XAMPP con PHP 7.3 en `/opt/lampp`, `git`, `gh`, Docker, Python 3.12 y Java 21. Java 21 y el Micro Integrator 4.5 van en `~/.wso2-mi/` (ver [`wso2.md`](wso2.md)); los scripts los copian, nunca los modifican.
3. **Apache con `traz-comp.local`**: en `/opt/lampp/etc/extra/httpd-vhosts.conf`, un sitio con `ServerName traz-comp.local`, `DocumentRoot "/mnt/win/dev/git"` y `AllowOverride All`; y en `/etc/hosts` la línea `127.0.0.1 traz-comp.local`. ⚠️ Entrá siempre por `traz-comp.local`, no por `localhost` (ver [instalar-y-operar](../agente/instalar-y-operar.md), «Entrá por traz-comp.local»).
4. **Tools, con sus submódulos** (sin `--recurse-submodules` faltan módulos y Tools da errores):
   ```
   cd /mnt/win/dev/git/traz-v35 && \
     git clone --recurse-submodules -b develop https://github.com/Trazalog/traz-tools.git traz-tools-agentes-prueba
   ```
   No hace falta `composer install`: la carpeta `vendor/` ya viene en el repositorio.
   Si una descarga se corta (pasa con submódulos grandes), repetí: `git -c http.version=HTTP/1.1 submodule update --init`.
5. **Dnato** (ingreso y consola de Trazalog), también en `develop`, con las claves y dependencias de un Dnato que ya tengas:
   ```
   cd /mnt/win/dev/git/traz-v35 && \
     git clone -b develop https://github.com/Trazalog/traz-comp-dnato.git traz-comp-dnato-faustino && \
     cp -r /mnt/win/dev/git/traz-comp-dnato/application/config/keys traz-comp-dnato-faustino/application/config/ && \
     ln -s /mnt/win/dev/git/traz-comp-dnato/vendor traz-comp-dnato-faustino/vendor
   ```
6. **Archivos de claves**, fuera del repositorio y con permisos 600. Te los pasa el PM; **nunca** se guardan en git ni se pegan en el chat:
   - `~/.agente-minero.env`: base de los agentes (`AGENTE_DB_*`), `OPENROUTER_API_KEY` y el usuario de prueba de la empresa 191.
   - `~/.agentes-prueba.env`: integrador de prueba (`AGENTE_MCP_URL=http://127.0.0.1:8301/tools/mcp/mcp`), bases de DEV (`TOOLS_DB_*`, `ASSET_DB_*`), Bonita y la clave de los usuarios de prueba (`PRUEBA_CLAVE`).
7. **Base de los agentes** en Docker (una sola vez; la clave es la de administrador que figura en `PRUEBA_AGENTES_ADMIN_DSN`):
   ```
   docker run -d --name agentes-pg-prueba \
     -p 127.0.0.1:55432:5432 \
     -e POSTGRES_PASSWORD='<clave de administrador>' \
     pgvector/pgvector:0.8.7-pg16-bookworm
   ```
8. **Entorno de Python del motor** (una sola vez, desde la copia de Tools):
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     python3.12 -m venv .venv-agente && \
     .venv-agente/bin/pip install -r agente/requirements-dev.txt
   ```
9. **Datos de partida** (empresas, usuarios y conocimiento de ejemplo; la primera vez gasta unos centavos de OpenRouter):
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     RAMA_PRUEBA=develop scripts/dev/agentes-prueba/todo.sh
   ```
   Termina con **🎉 Listo para probar**. Qué crea y qué no toca: [guion de prueba, §9](../agente/guion-prueba-agentes.md).

---

## Parte B — Cada vez que querés trabajar (3 pasos)

1. 🔐 **VPN a DEV** prendida.
2. 🌐 **Apache** (pide tu contraseña; si ya estaba prendido, no pasa nada):
   ```
   sudo /opt/lampp/lampp startapache
   ```
3. 🤖 **Integrador de prueba, base y motor** (no toca datos ni código; hasta 2 minutos):
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     scripts/dev/agentes-prueba/todo.sh prender
   ```
   Termina mostrando todo con ✅. Para ver qué está prendido: `todo.sh estado`. Para apagar al terminar: `todo.sh parar`.

**Entrar:**

| Para | Dirección |
|---|---|
| Ingresar | `http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/main/login` (después de ingresar puede mostrar «Access forbidden»: es esperable) |
| Tools con Quirqui y Kuntur | `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/` |
| Consola de Trazalog (Faustino, curaduría) | `http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/consola` |

Usuarios: [guion de prueba, §2](../agente/guion-prueba-agentes.md). La clave, en la terminal: `grep PRUEBA_CLAVE ~/.agentes-prueba.env`.

---

## Trabajar sobre tu propia rama

- **Código de Tools (PHP, vistas, motor):** cambiá de rama en la copia y listo; el motor no toma solo los cambios de programa: `todo.sh parar` y `todo.sh prender`.
- **Servicios del integrador (`.dbs`, APIs):** el integrador de prueba toma los de la copia **al prenderse**. Después de cambiar un `.dbs`: `todo.sh parar` y `todo.sh prender`.
- **Servicios que el integrador de DEV todavía no tiene** (por ejemplo los del tablero de indicadores, KPI-DISP-01): Tools los busca en DEV salvo que le digas que use el de prueba. Agregá, **solo en tu copia y sin subirla**, esta línea al final del `.htaccess` de Tools, y marcá el archivo para que git no lo vea:
  ```
  SetEnv KPI_OBJETIVOS_URL http://127.0.0.1:8301/services/ToolsKPIDataService
  ```
  ```
  git update-index --skip-worktree .htaccess
  ```
  Para deshacerlo: borrá la línea y `git update-index --no-skip-worktree .htaccess`.
- **Cambios de base de datos:** nunca a mano en las bases compartidas sin el análisis aprobado (ver [CLAUDE.md](../../CLAUDE.md), «Sistema PRODUCTIVO»).

---

## Si algo no anda

| Síntoma | Qué hacer |
|---|---|
| `todo.sh` dice que falta Apache o la VPN | Pasos 1 y 2 de la parte B |
| Tools da error en una pantalla de un módulo | Faltan submódulos: `git submodule update --init` en la copia de Tools |
| El chat de los agentes dice que no puede leer datos | El integrador de prueba está apagado: `todo.sh estado` y `todo.sh prender` |
| El Tablero muestra la lista fija vieja, sin «Elegir indicadores» | El integrador de prueba está apagado o falta la línea `SetEnv` (ver arriba) |
| Quirqui dice «No hay órdenes de trabajo» con la minera | Salí y volvé a entrar: Dnato toma la empresa de AssetPlanner al ingresar |
| Más casos | [Guion de prueba, §8](../agente/guion-prueba-agentes.md) y [instalar-y-operar, Troubleshooting](../agente/instalar-y-operar.md) |

🚫 Nada de esto toca producción, el integrador del puerto 8290 de otra persona, ni la base `agente_minero` de tu Postgres.
