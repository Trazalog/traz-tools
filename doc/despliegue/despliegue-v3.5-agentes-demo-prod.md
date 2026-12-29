# Despliegue de la versión 3.5 (`develop` con agentes y Administración) — DEMO y después PRODUCCIÓN

## Objetivo

Qué es: el procedimiento, paso a paso y en orden, para pasar lo que hoy está en `develop` **primero a DEMO, como ensayo general, y recién después a PRODUCCIÓN, en olas**. Cubre todo lo que no existe todavía en DEMO: el motor de los agentes (Quirqui, Kuntur y Faustino), su servidor y su base, las piezas que cambian en Tools, Dnato y WSO2, y el orden para encajarlo con Administración y el Tablero nuevo. Para quién: el PM o quien ejecute el despliegue. Cuándo leerlo: el día anterior a la ventana de DEMO (sección 4, controles previos) y durante la ventana (sección 5). Qué NO cubre:

- El detalle de los 23 scripts de Administración: está en [`REQ-016-orden-ejecucion.md`](../v3/administracion/REQ-016-orden-ejecucion.md). Lo corre Pablo y acá solo se ubica en el orden.
- La operación diaria y el diagnóstico de los agentes: [`doc/agente/instalar-y-operar.md`](../agente/instalar-y-operar.md).
- El diseño de los avisos y su procedimiento genérico: [`doc/notificaciones/instalacion-avisos.md`](../notificaciones/instalacion-avisos.md). Acá van solo el orden y los valores de DEMO (sección 5.12).

**Metadata**

- **Estado:** listo para usar en DEMO, 2026-12-22; **puesto al día el 2026-12-28** con la decisión D11 del PM: en este pase DEMO entra por Administración y no por Dnato (REQ-018), y Conocimiento (la consola de Faustino) se usa desde Administración (REQ-020). Incluye las respuestas del PM a D1-D5 (sección 3.1), el servidor nuevo `mcp-demo` (clon de `mcp-trazalog`, decisión del PM del 2026-12-22) y la consulta al equipo de los agentes sobre los avisos (sección 5.12). **Nada de esto se ejecutó todavía en DEMO ni en PRODUCCIÓN.**
- **Base:** `origin/develop` del día del despliegue: desde el 2026-12-28 incluye además REQ-018 Etapas A y B (#750, `traz-comp-adm` #24), REQ-020 (#751, `traz-comp-adm` #25) y las correcciones #752 y #753. La versión anterior de este documento se escribió sobre `7582efbf` (#745), que ya tiene unidos los agentes (`develop-v3.5`), Administración (REQ-004 a REQ-019) y el Tablero igual a AssetPlanner (KPI-DISP-01). En Dnato, `origin/develop` en `d9e815c` (#62).
- **Quién hace cada paso:** desde el 2026-12-28, Rodolfo hace todo lo de los agentes en `mcp-demo` y Pablo todo lo de Tools en `vm-demo-trazalog`. El reparto, los pases entre los dos y los pedidos para Claude Code y DeepSeek están en [`despliegue-v3.5-demo-reparto-y-pedidos.md`](despliegue-v3.5-demo-reparto-y-pedidos.md).
- **Supuestos:** lo marcado con 🔎 **es un supuesto o una recomendación propia**, no un dato verificado. Se confirma antes de ejecutar; la sección 4 dice cómo.
- **Convenciones:** cada paso dice **dónde** se ejecuta. Lo que va entre `<` y `>` se reemplaza por el valor real. Las contraseñas y claves **nunca** se escriben en el repositorio ni en este documento.

---

## 1. Qué hay hoy y qué se suma

### 1.1 Los servidores

Datos de [`doc/infra/kpi-cron-refresh.md`](../infra/kpi-cron-refresh.md), [`deployment-gcp.md`](../v3/deployment-gcp.md) y [`REQ-016-orden-ejecucion.md`](../v3/administracion/REQ-016-orden-ejecucion.md):

| Servidor | Dirección interna | Qué tiene | Ambiente |
|---|---|---|---|
| `vm-demo-trazalog` | `10.142.0.11` | Tools y Dnato (PHP, en `/var/www/html`), WSO2 Enterprise Integrator 6.5, Bonita DEMO, PostgreSQL 11 en el puerto **5434**, base `trazalog_tools`. CentOS 7.9 | DEMO |
| `vm-production-assetplanner-inst1` | `10.142.0.2` | Lo mismo, de PRODUCCIÓN | PRODUCCIÓN |
| `mcp-trazalog` | `10.142.0.18` | La puerta de entrada que existe hoy: API Manager + Micro Integrator, público en `https://mcp.cloudtrazalog.com`. **No es la de DEMO** y **no se toca en este pase**: solo se copia su disco | La que usa hoy el conector de Claude.ai |
| **`mcp-demo`** | (nueva, se anota en 5.2.1) | **Todo lo de agentes de DEMO.** Clon de `mcp-trazalog` (paso 5.2.1), apuntado a DEMO: su propio API Manager + Micro Integrator, el motor de los agentes, **la base nueva de los agentes** (PostgreSQL 16 con pgvector) y el Streaming Integrator de los avisos. Público en `https://mcp-demo.cloudtrazalog.com` 🔎 | DEMO |

### 1.2 Qué cambia de `master` (lo que corre en PRODUCCIÓN) a `develop`

```mermaid
flowchart LR
  subgraph HOY["Ya existe en DEMO"]
    PHP["Tools + Dnato (PHP)"]
    EI["WSO2 de Tools<br/>(EI 6.5)"]
    PG["Base de Tools<br/>(PostgreSQL 11)"]
    AS["Base de AssetPlanner<br/>(MariaDB)"]
  end
  subgraph NUEVO["mcp-demo: no existe, se clona de mcp-trazalog"]
    GW["Puerta de entrada<br/>mcp-demo.cloudtrazalog.com"]
    MOT["Motor de agentes<br/>(Python, puerto 8098)"]
    PGV["Base del motor<br/>(PostgreSQL 16 + pgvector)"]
    CRON["Tareas programadas<br/>del motor"]
  end
  PHP -->|"panel de Quirqui y Kuntur"| MOT
  PHP -->|"Conocimiento: consola de Faustino (Administración)"| MOT
  MOT --> PGV
  MOT -->|"pide datos con el permiso del usuario"| GW
  GW --> PG
  GW --> AS
  CRON --> MOT
```

| Pieza | ¿Nueva o cambia? | Riesgo para lo que ya anda |
|---|---|---|
| **`mcp-demo`: puerta de entrada de DEMO, base de los agentes (42 scripts) y motor** | **Nuevos**, aparte de todo | 🟢 Bajo: si se cae, Tools sigue andando (ADR-A14) |
| Base de Tools: 23 scripts de Administración | Nuevos, la mayoría suman; **REQ-016 paso 20 cambia filas de `core.empresas`** | 🟠 Alto en el paso 20: lo aprueba el PM antes |
| Base de Tools: `v2.8.1.5` a `v2.8.1.10` | Esquemas nuevos (`ntf`), tablas nuevas de `kpi`; **`kpi_objetivos.sql` reemplaza `kpi.publicar()`**; el disparador de alta de empresa cambia | 🟡 Medio: toca el Tablero y el alta de empresa |
| Base de AssetPlanner (MariaDB): 3 scripts | El número de serie pasa a texto; indicadores nuevos | 🟡 Medio: el primero cambia una columna |
| WSO2 de Tools (`ToolsAPIProject`): 11 servicios y APIs cambiados, 2 servicios y 1 API nuevos, 5 secuencias nuevas | Cambian | 🟠 Alto: es núcleo |
| Puerta de entrada de DEMO (`mcp-demo`, nueva): la fachada pasa de **25 a 36 operaciones** | Nueva | 🟢 Bajo: es un servidor nuevo; `mcp-trazalog` no se toca |
| PHP de Tools: `constants.php`, `config.php`, `menu_helper.php`, `BPM.php`, `REST.php`, `Admin.php`, `perfil.php`, Tablero; submódulo nuevo `traz-comp-adm` | Cambian | 🟠 Alto: es núcleo |
| **Ingreso de Tools y credencial de los agentes: pasan de Dnato a Administración** (REQ-018, ADR-020, D11) | Cambian | 🔴 Alto: es el ingreso de todos los usuarios. Se mitiga con las mismas claves de firma que Dnato y una vuelta atrás de una línea (sección 8) |
| Conocimiento (consola de Faustino): pasa de Dnato a la Consola de Administración (REQ-020) | Cambia | 🟢 Bajo: solo la usan expertos y curadores de Trazalog |
| Dnato | **No se despliega**: queda como está, sin uso, para volver atrás | 🟢 Bajo |
| Conector de Firebase, Streaming Integrator y avisos al celular | Cambian / nuevo en DEMO | 🟡 Medio: el conector nunca se probó en el EI 6.5 y el puente nuevo **reemplaza** al envío de avisos de AssetPlanner (sección 5.12-B) |

---

## 2. La estrategia de bajo riesgo

1. **Una etiqueta, no una rama.** Se etiqueta `develop` (`v3.5`) en `traz-tools` (Dnato no se despliega en este pase, D11), y **esa** etiqueta va a DEMO. Si hay que corregir algo, se etiqueta la corrección (`v3.5.0.1`, `v3.5.0.2`…) y se repite. Así lo que se probó en DEMO es exactamente lo que después va a PRODUCCIÓN.
2. **Instalar apagado, prender después.** Todo se instala con los agentes **apagados**: sin la opción de menú asignada a nadie, sin tareas programadas, sin permisos de máquina. Primero se verifica que **lo de siempre sigue andando**; recién después se prende, primero para la empresa interna de Trazalog y después para la empresa de prueba.
3. **Lo nuevo y aislado, antes.** El servidor del motor se puede armar **el día anterior**: no toca nada que ya ande.
4. **Foto del disco antes de tocar cada servidor** y respaldo de las dos bases. Cada paso tiene su vuelta atrás escrita (sección 8).
5. **DEMO es el ensayo general.** Se anotan tiempos y sorpresas, se corrige este documento, y PRODUCCIÓN se agenda con DEMO estable 🔎 una semana.

```mermaid
flowchart TD
  P["Día anterior<br/>4. Controles previos (solo leen)<br/>5.2 Servidor del motor (aislado)"] --> V["Día de la ventana"]
  V --> A["5.3 Fotos y respaldos"]
  A --> B["5.4 Base de Tools<br/>(Administración, después agentes y Tablero)"]
  B --> C["5.5 Base de AssetPlanner"]
  C --> D["5.6 Código de Tools + WSO2 de Tools<br/>y configuración a mano"]
  D --> E["5.7 Dnato"]
  E --> F["5.8 Puerta de entrada<br/>(paquete + republicar)"]
  F --> G{"5.9 ¿Lo de siempre<br/>sigue andando?"}
  G -- no --> RB["Vuelta atrás (sección 8)"]
  G -- sí --> H["5.10 Prender agentes<br/>Trazalog → empresa de prueba"]
  H --> I["5.11 Permisos de máquina<br/>y tareas programadas"]
  I --> J["5.12-A Avisos de los agentes<br/>en la campanita"]
  J --> K["5.12-B Push al celular"]
```

---

## 3. Decisiones que tiene que tomar el PM

### 3.1 Antes de DEMO — respondidas por el PM el 2026-12-21

| # | Pregunta | Respuesta | Qué implica |
|---|---|---|---|
| **D1** | **¿Dónde corren el motor y su base en DEMO?** | ✅ **En un servidor nuevo, `mcp-demo`, clon de `mcp-trazalog`** (decisión del PM, 2026-12-22) | Todo lo de agentes de DEMO va ahí: puerta de entrada, motor, base nueva y Streaming Integrator. Se crea con 8 GB de memoria para que entre todo. No va en `vm-demo-trazalog` porque la base del motor necesita PostgreSQL 13+ con pgvector (el de DEMO es 11) y el motor Python 3.12 (CentOS 7.9 no lo tiene) |
| **D2** | **¿La puerta de entrada lee los datos de la base de DEMO?** | ✅ Se resuelve al clonar (paso 5.2.1, punto 6) | El motor no lee la base de Tools directamente: pide los datos a la puerta de entrada, y esta los saca de la base que tiene configurada. El clon nace con la configuración de `mcp-trazalog`; el paso 5.2.1 la cambia a la de DEMO antes de usarlo |
| **D3** | **¿La consola de Faustino llama al motor directo por la red interna?** | ✅ **Sí, en DEMO** | Desde el 2026-12-28 la consola está en Administración, dentro de Tools (REQ-020). Igual que el panel de Tools, con el cortafuegos del paso 5.2.1: solo `vm-demo-trazalog` llega al motor. En PRODUCCIÓN, esperar la ruta del API Manager que pide ADR-016 |
| **D4** | **¿Avisos al celular de los agentes en este pase?** | ✅ **Sí: se prueban directo en DEMO** | Sección 5.12: primero los agentes publican en la campanita (5.12-A), después el push al celular (5.12-B): conector de Firebase en el EI 6.5 de DEMO, Streaming Integrator en `mcp-trazalog`, clave de Firebase sin rotar por ahora (D-83) |
| **D5** | **REQ-016 paso 20 (plan «Completo» a todas las empresas)** | ✅ **Aprobado para DEMO** | Pablo lo corre en el paso 5.4 |
| **D12** | **¿Se sigue usando la opción de menú `agente_minero`?** | ✅ **Sí, solo como interruptor** (decisión del PM, 2026-12-28) | El panel de los agentes aparece solo si el menú del usuario la tiene (`application/views/layout/Admin.php`), y el panel la esconde: el usuario ve el botón redondo y ningún ítem nuevo. La da de alta Pablo (4.5 y 5.10). Prender el agente por plan, sin opción de menú, queda para después |
| **D11** | **¿En este pase DEMO entra por Administración o sigue por Dnato?** | ✅ **Por Administración** (decisión del PM, 2026-12-28) | Es la Etapa D de REQ-018 para DEMO. El ingreso, la salida, el cambio de clave y la credencial de los agentes los atiende Administración. Dnato no se despliega y queda como está para volver atrás. Pasos 4.7, 5.2.1 punto 7, 5.6, 5.7, 5.9 y 5.11 |

### 3.2 Antes de PRODUCCIÓN (no frenan DEMO)

| # | Pregunta | Recomendación 🔎 |
|---|---|---|
| D6 | Servidor del motor de PRODUCCIÓN | El mismo criterio que en DEMO: todo lo de agentes en la puerta de entrada de PRODUCCIÓN (D7), con 8 GB |
| D7 | Puerta de entrada de PRODUCCIÓN | Decidir si es `mcp-trazalog` (agrandada a 8 GB) u otro clon, con la misma receta del paso 5.2.1 |
| D8 | Revisión legal (`doc/agente/revision-legal.md`) | Mandarla antes de prender un cliente real |
| D9 | `core.empresas.empr_id_mysql` sin migración en el repo | Escribir la migración idempotente («agregar si no existe») antes de PRODUCCIÓN. En DEMO la columna ya existe |
| D10 | Cuota de IA: los agentes no descuentan de la cuota que muestra Administración (S-8 del análisis de la unión) | Tarea aparte. Hasta entonces el contador no se mueve |

---

## 4. El día anterior — controles previos (solo leen)

Ninguno de estos pasos cambia nada. Si alguno no da lo esperado, se resuelve **antes** de la ventana.

### 4.1 Lo que necesita el servidor nuevo `mcp-demo`

1. **El nombre en internet.** **Dónde:** Google Cloud, proyecto `trazasuite-cloud`, Cloud DNS, zona `cloudtrazalog` (los servidores de nombres del dominio son los de Google: un registro cargado en otro panel no tiene efecto). Tener a mano el acceso: en el paso 5.2.1 se crea el registro `mcp-demo.cloudtrazalog.com` apuntando a la dirección pública nueva.
2. **El emisor de Administración de DEMO**, que la puerta de entrada nueva tiene que validar. Es la dirección de Tools de DEMO más `traz-comp-adm/oauth` (control 4.7, punto 1). 🔎 Se espera `https://demo.cloudtrazalog.com/traz-tools/traz-comp-adm/oauth`. Se usa en los pasos 5.2.1 (punto 7) y 5.6.
3. **Las contraseñas de las bases de DEMO** para la puerta de entrada: la de PostgreSQL (`postgres`, puerto 5434), la de MariaDB (base `asp2sim`) y la de Bonita de DEMO. Se cargan en el paso 5.2.1, punto 6. Sin ellas, el armado del paquete se niega a seguir (a propósito).

### 4.2 Qué tiene DEMO de Administración

**Dónde:** SSH a `vm-demo-trazalog`.

```
/usr/pgsql-11/bin/psql -U postgres -p 5434 -d trazalog_tools \
  -c "SELECT script, resultado, fecha FROM seg.migracion_scripts ORDER BY fecha;"
```

- Si dice `relation "seg.migracion_scripts" does not exist`: Administración nunca se aplicó en DEMO y van los 23 pasos.
- Si lista filas: los que dicen `ok` se saltean solos (regla del procedimiento de Pablo).

### 4.3 Dnato de DEMO ya tiene las tablas del ingreso por OAuth

**Dónde:** SSH a `vm-demo-trazalog`.

```
/usr/pgsql-11/bin/psql -U postgres -p 5434 -d trazalog_tools \
  -c "SELECT table_name FROM information_schema.tables WHERE table_schema = 'seg' AND table_name LIKE 'oauth%';"
```

Tiene que listar `oauth_codes` y `oauth_clients`. 🔎 Se supone que Dnato usa la misma base que Tools; si no, correrlo contra la base de Dnato. Si falta `oauth_clients`, se aplica en el paso 5.7.

### 4.4 Qué constantes propias tiene el servidor

`deploytools.sh` **guarda y vuelve a poner** los archivos de configuración de cada servidor (`config.php`, `constants.php`, `database.php`, `.htaccess`, `manifest.json`). Por eso las constantes nuevas de `develop` **no llegan solas**: se agregan a mano en el paso 5.6. Para saber de antemano cuántas son, **dónde:** SSH a `vm-demo-trazalog`:

```
cd /var/www/html/traz-tools && git fetch -q origin && \
diff <(git show origin/develop:application/config/constants.php | grep -oE "define\('[A-Z0-9_]+'" | sort -u) \
     <(grep -oE "define\('[A-Z0-9_]+'" application/config/constants.php | sort -u)
```

Las líneas que empiezan con `<` son constantes que el servidor no tiene. Se esperan, como mínimo: `ADM`, `AGE`, `REST_AGENTE`, `AGENTE_OAUTH_CLIENT_ID`, `AGENTE_DNATO_OAUTH`, `REST_MAN`, `MAN_DIAS_LANZAMIENTO`. Repetir en `/var/www/html/traz-comp-dnato`.

### 4.5 La opción de menú del agente (el interruptor del panel, D12)

**Dónde:** desde una terminal con VPN, contra la base de **desarrollo** (`10.142.0.13`, base `tools_prod_t`), para copiar la fila tal cual está:

```
psql -h 10.142.0.13 -U <usuario> -d tools_prod_t -x \
  -c "SELECT * FROM seg.menues WHERE modulo = 'CORE' AND opcion = 'agente_minero';"
```

Anotar `texto`, `orden`, `url_icono`, `texto_onmouseover`, `tipo` y `publicacion`: se usan en el paso 5.10. No hay todavía un script versionado que la cree (pendiente de la sección 9).

### 4.6 Etiquetar la versión

**Dónde:** terminal local, en una copia de `traz-tools`. Solo después de que el PM dé el visto bueno a `develop`:

```
git fetch origin && git tag -a v3.5 origin/develop -m "Versión 3.5" && git push origin v3.5
```

Solo en `traz-tools`: Dnato no se despliega en este pase (D11).

### 4.7 Ingreso por Administración: datos del servidor (D11)

**Dónde:** SSH a `vm-demo-trazalog`. Todo solo lee.

1. **La dirección de Tools de DEMO**:
   ```
   grep -n "base_url" /var/www/html/traz-tools/application/config/config.php
   ```
   🔎 Se espera `https://demo.cloudtrazalog.com/traz-tools/`. De ahí salen la dirección de Administración (`<Tools>traz-comp-adm/`), su ingreso (`<Tools>traz-comp-adm/main/login`) y su emisor (`<Tools>traz-comp-adm/oauth`). Anotar las tres.
2. **Dónde están las claves con las que firma Dnato de DEMO.** Administración tiene que firmar con **las mismas**, así las credenciales salen iguales:
   ```
   grep -nE "JWT_PRIVATE_KEY_PATH|JWT_PUBLIC_KEY_PATH|DNATO_ISSUER" /var/www/html/traz-comp-dnato/.htaccess ; ls -l /var/www/html/traz-comp-dnato/application/config/keys/
   ```
   Anotar las dos rutas: las del `.htaccess` si están, o los archivos `jwt_private.pem` y `jwt_public.pem` de la carpeta `keys`. Si no aparecen en ninguno de los dos lugares, **se para** y se avisa al PM.
3. **Que Apache puede leerlas** (cambiar `apache` por el usuario de Apache del servidor si es otro):
   ```
   sudo -u apache test -r <ruta de la clave privada> && echo puede-leer
   ```
   Tiene que decir `puede-leer`.
4. **Qué valor tiene hoy `DNATO` en Tools**, para la vuelta atrás:
   ```
   grep -n "define('DNATO'" /var/www/html/traz-tools/application/config/constants.php
   ```
   Copiar la línea entera en las notas del despliegue.

---

## 5. Fase 1 — DEMO

Anotar en cada paso la hora de inicio y de fin: sirve para estimar la ventana de PRODUCCIÓN.

### 5.1 Antes de arrancar la ventana

- [ ] Lo del control 4.1 a mano: acceso al dominio, emisor de Administración de DEMO y contraseñas de las bases de DEMO.
- [ ] Lo del control 4.7: dirección de Tools, rutas de las claves de firma y la línea de `DNATO` de hoy.
- [ ] Los controles de la sección 4 dieron lo esperado.
- [ ] Hay saldo en OpenRouter y una clave para DEMO.
- [ ] Pablo está disponible para los scripts de Administración (paso 5.4) y la corrida de sus pruebas (paso 5.9).

### 5.2 Servidor `mcp-demo`: clon de `mcp-trazalog`, base y motor (se puede hacer el día anterior)

**Todo este paso es nuevo y aislado: arma un servidor nuevo y no cambia nada de lo que ya anda.** Lo único que toca `mcp-trazalog` es una pausa de unos minutos para copiar su disco (punto 2).

```mermaid
flowchart LR
  A["mcp-trazalog<br/>(no se toca)"] -->|"copia del disco"| B["mcp-demo<br/>8 GB"]
  B --> C["Apuntarlo a DEMO<br/>(bases, Dnato, dominio)"]
  C --> D["Base nueva de los agentes<br/>PostgreSQL 16 + pgvector"]
  D --> E["Motor de los agentes"]
```

En el resto del documento, **«servidor del motor»** es `mcp-demo`.

#### 5.2.1 Clonar `mcp-trazalog` en `mcp-demo`

Receta base: [`doc/mcp/publicar-y-operar.md`](../mcp/publicar-y-operar.md), «Apéndice — Clonar la VM para un ambiente nuevo». Acá, con los valores de DEMO y una diferencia: el clon **no** lleva la etiqueta de red `mcp-gateway`, así no puede llegar a las bases a las que llega `mcp-trazalog`.

**1. Datos del original.** **Dónde:** Cloud Shell (consola web de Google Cloud):

```
gcloud compute instances describe mcp-trazalog --zone=us-east1-b \
  --format="value(disks[0].source.basename(),tags.items)"
```

Anotar el nombre del disco y las etiquetas. Ver también qué reglas de cortafuegos dependen de la etiqueta `mcp-gateway` (las que el clon va a necesitar con su propia etiqueta):

```
gcloud compute firewall-rules list \
  --filter="targetTags:mcp-gateway OR sourceTags:mcp-gateway" \
  --format="table(name,direction,sourceRanges.list(),sourceTags.list(),targetTags.list(),allowed[].map().firewall_rule().list())"
```

Y la etiqueta de `vm-demo-trazalog`, para las reglas de abajo:

```
gcloud compute instances describe vm-demo-trazalog --zone=us-east1-b --format="value(tags.items)"
```

🔎 En el resto del paso se supone que esa etiqueta es `vm-demo`; si es otra, cambiarla en los comandos.

**2. Copia del disco.** El API Manager guarda su configuración en una base interna que se copia mejor con el servicio parado. **Corta el conector de Claude.ai unos 5 minutos:** hacerlo fuera de horario. **Dónde:** SSH a `mcp-trazalog` (`gcloud compute ssh mcp-trazalog --zone=us-east1-b --tunnel-through-iap`):

```
sudo systemctl stop wso2mi wso2am
```

**Dónde:** Cloud Shell:

```
gcloud compute disks snapshot <disco-de-mcp-trazalog> --zone=us-east1-b \
  --snapshot-names=mcp-trazalog-para-demo-$(date +%Y%m%d)
```

**Dónde:** SSH a `mcp-trazalog`, apenas termina la copia:

```
sudo systemctl start wso2am && sleep 60 && sudo systemctl start wso2mi
```

**3. Crear `mcp-demo`.** **Dónde:** Cloud Shell. Con **8 GB** (`e2-standard-2`), porque además de lo que ya tiene va a llevar la base de los agentes, el motor y el Streaming Integrator. En `--tags`, **las etiquetas del original menos `mcp-gateway`**, más `mcp-demo`:

```
gcloud compute addresses create mcp-demo-ip --region=us-east1
```
```
gcloud compute disks create mcp-demo-disk --zone=us-east1-b \
  --source-snapshot=mcp-trazalog-para-demo-<fecha-del-punto-2>
```
```
gcloud compute instances create mcp-demo --zone=us-east1-b \
  --machine-type=e2-standard-2 \
  --disk=name=mcp-demo-disk,boot=yes,auto-delete=yes \
  --address=mcp-demo-ip \
  --tags=<etiquetas-del-original-sin-mcp-gateway>,mcp-demo
```

Anotar las dos direcciones:

```
gcloud compute instances describe mcp-demo --zone=us-east1-b \
  --format="value(networkInterfaces[0].networkIP,networkInterfaces[0].accessConfigs[0].natIP)"
```

La primera es la **dirección interna de `mcp-demo`** (se usa en 5.6, 5.7 y 5.12); la segunda, la pública.

**4. Cortafuegos.** **Dónde:** Cloud Shell. La prioridad `900` es obligatoria: con la de fábrica (1000) la regla empata con `deny-ingress` y no habilita nada.

- Entrada web para el dominio (Caddy pide el certificado por el 80 y atiende por el 443):
  ```
  gcloud compute firewall-rules create allow-web-mcp-demo \
    --network=default --direction=INGRESS --action=ALLOW \
    --rules=tcp:80,tcp:443 --source-ranges=0.0.0.0/0 \
    --target-tags=mcp-demo --priority=900 \
    --description="mcp-demo: dominio publico (Caddy)"
  ```
- De `mcp-demo` a DEMO: PostgreSQL, MariaDB, Bonita y el WSO2 de Tools (este último, para los avisos):
  ```
  gcloud compute firewall-rules create allow-demo-desde-mcp-demo \
    --network=default --direction=INGRESS --action=ALLOW \
    --rules=tcp:5434,tcp:3306,tcp:8080,tcp:8280 \
    --source-tags=mcp-demo --target-tags=vm-demo --priority=900 \
    --description="Bases, Bonita y EI de DEMO desde mcp-demo"
  ```
- De Tools y Dnato de DEMO al motor, **solo** desde `vm-demo-trazalog`:
  ```
  gcloud compute firewall-rules create allow-agente-desde-demo \
    --network=default --direction=INGRESS --action=ALLOW \
    --rules=tcp:8098 --source-tags=vm-demo --target-tags=mcp-demo \
    --priority=900 --description="Motor de agentes: solo Tools y Dnato de DEMO"
  ```
- Si la lista del punto 1 mostró otra regla que el clon necesite (por ejemplo, la del SSH por IAP, si apunta a `mcp-gateway`), crear una igual con `--target-tags=mcp-demo`.

> ⚠️ **El motor no puede quedar abierto a internet.** Lee el permiso del usuario sin validar la firma (eso lo hace la puerta de entrada). El motor va en el **8098** y no en el 8099 de desarrollo, porque en `mcp-demo` el 8099 lo usa el API Manager (`wss_endpoint`). Por eso el 8098 se abre solo desde `vm-demo-trazalog`, y Caddy **no** reenvía nada a ese puerto.

**5. Primer ingreso: parar el integrador.** El clon nace con el paquete y la configuración de `mcp-trazalog`. Hasta el paso 5.8 no tiene que atender nada. **Dónde:** SSH a `mcp-demo` (`gcloud compute ssh mcp-demo --zone=us-east1-b --tunnel-through-iap`):

```
sudo systemctl stop wso2mi && free -h && df -h /
```

`df` tiene que mostrar **10 GB libres** o más. Si no, agrandar el disco desde la consola de Google Cloud antes de seguir.

**6. Apuntar el paquete a DEMO (D2).** **Dónde:** SSH a `mcp-demo`. Editar a mano `~/git/traz-tools/deploy/gcp/.env.car` (`nano`): comentar el bloque que esté activo y dejar estos valores de DEMO (el bloque «DEMO» de `deploy/gcp/.env.car.example` los trae comentados), con las contraseñas del control 4.1:

```
PG_HOST=10.142.0.11
PG_PORT=5434
PG_DB=trazalog_tools
PG_USER=postgres
MY_HOST=10.142.0.11
MY_PORT=3306
MY_DB=asp2sim
MY_USER=<usuario de MariaDB de DEMO>
BPM_URL=http://10.142.0.11:8080/bonita
BPM_USER=<usuario de Bonita de DEMO>
```

Comprobar que llega a las tres:

```
for p in 5434 3306 8080; do \
  timeout 5 bash -c "</dev/tcp/10.142.0.11/$p" 2>/dev/null \
  && echo "10.142.0.11:$p ABIERTO" || echo "10.142.0.11:$p CERRADO"; \
done
```

Los tres tienen que decir `ABIERTO`. Que el puerto esté abierto no alcanza: las bases tienen que aceptar al usuario **desde la dirección de `mcp-demo`**. **Dónde:** SSH a `vm-demo-trazalog`:

```
sudo grep -v "^#" /var/lib/pgsql/11/data/pg_hba.conf | grep -v "^$" ; \
mysql -u root -p -e "SELECT user, host FROM mysql.user WHERE user = '<usuario de MariaDB de DEMO>';"
```

🔎 (la carpeta de datos de PostgreSQL 11 puede ser otra: `sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -tAc "show hba_file"` la dice). Si ninguna línea de `pg_hba.conf` cubre la dirección interna de `mcp-demo` (o su red, por ejemplo `10.142.0.0/24`), agregar `host trazalog_tools postgres <dirección-interna-de-mcp-demo>/32 md5` y recargar PostgreSQL. Si el usuario de MariaDB no tiene `%` ni esa dirección como `host`, crearle el acceso desde esa dirección.

El paquete con estos valores se arma recién en 5.8: **hasta ese momento `wso2mi` queda parado**.

**7. Dominio y emisor (Administración de DEMO, D11).** **Dónde:** Cloud DNS (control 4.1, punto 1): crear el registro `A` `mcp-demo.cloudtrazalog.com` → la dirección pública del punto 3. **Dónde:** SSH a `mcp-demo`. Son cinco lugares, todos a mano y con copia previa de cada archivo:

| Qué | Dónde | Valor |
|---|---|---|
| `MCP_DOMAIN` | `/etc/caddy/gcp.env` | `mcp-demo.cloudtrazalog.com` |
| `-Dtrazalog.mcp.resource.url` y `-Dtrazalog.dnato.oauth.url` | Servicio del API Manager: `sudo systemctl edit --full wso2am` | `https://mcp-demo.cloudtrazalog.com/trazalog/mcp/1.0/mcp`, y el emisor de Administración de DEMO (control 4.1) |
| `https_endpoint` | `/opt/wso2/wso2am-4.6.0/repository/conf/deployment.toml` | `https://mcp-demo.cloudtrazalog.com` |
| `[[apim.jwt.issuer]]` (nombre y JWKS) | El mismo `deployment.toml` | El emisor de Administración de DEMO y `<emisor>/.well-known/jwks.json` |
| Gestor de claves «Dnato» | Portal de administración del API Manager (`https://localhost:9443/admin`, por túnel SSH, `deployment-gcp.md` §3.2) → Key Managers | Solo si existe uno con ese nombre (`deployment-gcp.md` §6 dice que en GCP no se registra): cambiar su JWKS a `<emisor de Administración de DEMO>/.well-known/jwks.json`. El nombre «Dnato» se deja igual |

Después:

```
sudo systemctl daemon-reload && sudo systemctl restart caddy wso2am
```

Caddy pide solo el certificado del dominio nuevo. ⚠️ **No cambiar `hostname`** (línea 2 de `deployment.toml`): el Publisher y el DevPortal quedaron registrados con `mcp.cloudtrazalog.com` al clonar, y con otro nombre rechazan el ingreso (`callback.not.match`). No influye en el dominio público ni en el emisor.

**Para entrar a las pantallas del API Manager de `mcp-demo`** hace falta el túnel y, además, un navegador que mande ese nombre al túnel; si no, la página redirige y se queda colgada. **Dónde:** terminal local, dos ventanas:

```
gcloud compute ssh mcp-demo --project=trazasuite-cloud --zone=us-east1-b \
  --tunnel-through-iap -- -N -L 9443:localhost:9443
```
```
google-chrome --user-data-dir=$HOME/.chrome-mcp-demo \
  --host-resolver-rules="MAP mcp.cloudtrazalog.com 127.0.0.1" \
  https://mcp.cloudtrazalog.com:9443/publisher
```

La barra va a decir `mcp.cloudtrazalog.com`, pero lo que se ve es `mcp-demo`: manda el túnel.

⚠️ **No correr `setup-reverse-proxy.sh` en el clon:** pisa `/etc/caddy/Caddyfile` con el del repositorio, y el del servidor tiene ajustes que ese no trae (`server/discover` y `tools/call`).

**Después de cada reinicio del API Manager**, esperar unos 4 minutos y llamar a una herramienta sin credencial. Tiene que dar **401**. Si da **403** («No matching resource found»), el arranque cargó la fachada a medias: reiniciar `wso2am` otra vez (pasó en `mcp-trazalog` el 2026-12-28).

```
curl -s -o /dev/null -w "%{http_code}\n" -X POST https://mcp-demo.cloudtrazalog.com/trazalog/mcp/1.0/mcp \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"man_get_kpi_fallas","arguments":{"fec_inicio":"2026-01-01","fec_fin":"2026-01-02"}}}'
```
**Verificar** (desde cualquier terminal), cuando el dominio ya resuelve:

```
curl -s https://mcp-demo.cloudtrazalog.com/.well-known/oauth-protected-resource | python3 -m json.tool
```

El campo `resource` tiene que decir `mcp-demo.cloudtrazalog.com`.

> 🔎 La clave pública con la que el integrador valida los permisos viaja en el paquete (`dnato-public-key.pem` del registro, se arma en 5.8). Administración firma con las mismas claves que el Dnato de DEMO (paso 5.6). Se supone que son las mismas que la del repo; la prueba de 5.8 lo confirma. Si falla con «firma inválida», es esto.

#### 5.2.2 Python 3.12 y git

**Dónde:** SSH a `mcp-demo`. Si ya están, `dnf` los saltea. 🔎 Paquetes estándar de Rocky Linux 9.

```
sudo dnf install -y python3.12 git
```

#### 5.2.3 Bajar el código

**Dónde:** SSH al servidor del motor. Con el mismo acceso a GitHub que usan los otros servidores (token o clave de despliegue).

```
sudo useradd -r -m -d /opt/trazalog -s /bin/bash agente && sudo chmod 711 /opt/trazalog
```
```
sudo -u agente git clone --branch v3.5 https://github.com/Trazalog/traz-tools.git /opt/trazalog/traz-tools
```

El `chmod 711` hace falta: `useradd` crea la carpeta cerrada, y el paso 5.2.4 corre los scripts como el usuario `postgres`, que tiene que poder entrar (pasó en DEMO: `Permission denied` en `001-extensiones.sql`).

El motor necesita el repositorio **completo**, no solo `agente/`: lee `prompts/`, `ayuda/` y `doctest/catalogo/`. No hacen falta los submódulos.

#### 5.2.4 Instalar la base nueva de los agentes (PostgreSQL 16 + pgvector)

**Dónde:** SSH a `mcp-demo`. Generar antes dos contraseñas (una por usuario) y guardarlas en el gestor de contraseñas del equipo; se usan acá y en el paso 5.2.6:

```
openssl rand -base64 24
```

Un solo script hace todo, y se puede correr dos veces sin romper nada:

```
sudo bash /opt/trazalog/traz-tools/deploy/gcp/install-agente-db.sh /opt/trazalog/traz-tools
```

Qué hace, en orden:

1. Corta si ya hay otro PostgreSQL en el puerto 5432 (en ese caso, **parar y consultar**).
2. Instala PostgreSQL 16 y pgvector desde el repositorio oficial de PostgreSQL, inicializa la base de datos y la deja arrancando sola, escuchando **solo dentro del servidor**.
3. Crea la base `agente_minero` y le aplica los scripts `db/agente/001` a `042` en orden, parando en el primer error.
4. Pide por teclado las contraseñas (cada una dos veces) y crea `agente_orq` (motor) y `agente_cur` (curador). **Nunca** superusuarios: un superusuario se saltea el aislamiento entre empresas.
5. Habilita el ingreso con contraseña de esos dos usuarios desde el mismo servidor.
6. Corre las dos pruebas de la base (estructura y aislamiento entre empresas).

Tiene que terminar con `install-agente-db.sh COMPLETADO`. Si para, el mensaje dice en qué script y cómo volver a empezar.

#### 5.2.5 Instalar el motor

**Dónde:** SSH al servidor del motor.

```
cd /opt/trazalog/traz-tools && \
sudo -u agente python3.12 -m venv .venv-agente && \
sudo -u agente .venv-agente/bin/pip install --quiet --upgrade pip && \
sudo -u agente .venv-agente/bin/pip install --quiet -r agente/requirements.txt
```

#### 5.2.6 Configuración del motor

**Dónde:** SSH al servidor del motor. Crear la carpeta y el archivo con permisos que solo deja leer al usuario del motor:

```
sudo mkdir -p /etc/trazalog /var/log/agente && sudo chown agente /var/log/agente && \
sudo touch /etc/trazalog/agente.env && sudo chown agente /etc/trazalog/agente.env && sudo chmod 600 /etc/trazalog/agente.env
```

Editar `/etc/trazalog/agente.env` a mano (`sudo nano /etc/trazalog/agente.env`) y dejar estas líneas, completando las que van entre `<>`:

```
AGENTE_DB_HOST=127.0.0.1
AGENTE_DB_NAME=agente_minero
AGENTE_DB_USER=agente_orq
AGENTE_DB_PASSWORD=<contraseña-1>
AGENTE_DB_CURADOR_USER=agente_cur
AGENTE_DB_CURADOR_PASSWORD=<contraseña-2>
OPENROUTER_API_KEY=<clave de OpenRouter de DEMO>
AGENTE_MCP_MODO=apim
AGENTE_MCP_URL=https://mcp-demo.cloudtrazalog.com/trazalog/mcp/1.0/mcp
AGENTE_EMPRESA_TRAZALOG=<número de la empresa de Trazalog en DEMO; 9000 en desarrollo>
AGENTE_ENTREVISTA_OBLIGATORIA_DESDE=0
AGENTE_MODELO_EMBEDDINGS=nvidia/nemotron-3.5-embed-1b
AGENTE_FUENTES_DIR=/opt/trazalog/traz-tools
AGENTE_AVISOS_URL=
AGENTE_DNATO_TOKEN_URL=
AGENTE_CLAVE_CREDENCIALES=
AGENTE_WEB_URL=
```

- `AGENTE_MODELO_EMBEDDINGS`: OpenRouter dio de baja la versión gratuita (`:free`), que es el valor de fábrica de la etiqueta `v3.5` (responde 404 y no se carga el conocimiento). Es el mismo modelo, pago.
- `OPENROUTER_API_KEY`: empieza con `sk-or-v1-` y tiene 73 caracteres. El identificador de 64 caracteres que muestra la página de OpenRouter no sirve (401).
- `AGENTE_MODELO` **no va**: vacía, el motor usa la lista de modelos pagos por tipo de tarea (`agente/modelos-ia.toml`).
- Las tres variables vacías del final **apagan** los avisos, las tareas programadas y la búsqueda en internet. Se completan en el paso 5.11.
- 🔎 Confirmar en DEMO el número de la empresa interna de Trazalog: es la de los expertos y curadores de la consola.

#### 5.2.7 Que el motor arranque solo

**Dónde:** SSH al servidor del motor. Crear a mano el archivo `/etc/systemd/system/agente.service` (`sudo nano /etc/systemd/system/agente.service`) con este contenido:

```
[Unit]
Description=Motor de los agentes de IA de Trazalog
After=network-online.target postgresql-16.service
Wants=network-online.target

[Service]
User=agente
WorkingDirectory=/opt/trazalog/traz-tools
EnvironmentFile=/etc/trazalog/agente.env
ExecStart=/opt/trazalog/traz-tools/.venv-agente/bin/python -m uvicorn agente.api:app --host 0.0.0.0 --port 8098 --workers 1
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

Un solo proceso (`--workers 1`) a propósito: el motor sincroniza las ayudas y los casos de uso cada 10 minutos desde adentro, y con varios procesos lo haría varias veces.

```
sudo systemctl daemon-reload && sudo systemctl enable --now agente
```

**Verificar**, en el mismo servidor:

```
curl -s http://127.0.0.1:8098/salud | python3 -m json.tool
```

`problemas_config` y `prompt_bloques_sin_definir` tienen que estar **vacíos**, y `mcp_modo` en `apim`. Si algo falla: `sudo journalctl -u agente -n 50`.

A los 10 minutos del arranque, el motor tiene que haber cargado solo las ayudas y los casos de uso al conocimiento (lo hace porque tiene el usuario curador). Comprobar:

```
sudo -u postgres /usr/pgsql-16/bin/psql -d agente_minero -c "SELECT tipo, count(*) FROM agente.fuente GROUP BY tipo;"
```

Desde **`vm-demo-trazalog`** (SSH), comprobar que llega por la red interna:

```
curl -s -o /dev/null -w "%{http_code}\n" http://<dirección-interna-de-mcp-demo>:8098/salud
```

Tiene que decir `200`. **Si falla:** `sudo systemctl stop agente`. Nada más depende de él todavía.

### 5.3 Fotos y respaldos (empieza la ventana)

**Dónde:** Cloud Shell. Una foto del disco de cada servidor que se toca:

```
gcloud compute disks snapshot vm-demo-trazalog \
  --zone=us-east1-b \
  --snapshot-names=vm-demo-trazalog-antes-v350-<fecha>
```

`mcp-demo` es nuevo y `mcp-trazalog` no se toca: no necesitan foto.

🔎 Esto supone que cada disco se llama como su servidor; si no, verlo con `gcloud compute instances describe <servidor> --zone=us-east1-b --format="value(disks[0].source)"`.

**Dónde:** SSH a `vm-demo-trazalog`. Respaldo de la base de Tools y de la de AssetPlanner:

```
sudo -u postgres /usr/pgsql-11/bin/pg_dump -p 5434 -Fc -f /var/lib/pgsql/trazalog_tools-antes-v350.dump trazalog_tools
```
```
mysqldump -h <host-asset> -u <usuario> -p --routines --events asp2sim > ~/asp2sim-antes-v350.sql
```

### 5.4 Base de Tools de DEMO

**Dónde:** SSH a `vm-demo-trazalog`, con una copia de la etiqueta del repo a mano. Siempre `/usr/pgsql-11/bin/psql -p 5434`: el `psql` por defecto del servidor es 9.2 y conecta al puerto equivocado.

**A — Administración (lo corre Pablo).** Los 23 pasos de [`REQ-016-orden-ejecucion.md`](../v3/administracion/REQ-016-orden-ejecucion.md), en su orden, con su registro en `seg.migracion_scripts`. El paso 20 requiere D5 aprobada. **Ojo:** el informe del paso 22 compara las herramientas del agente contra las **25** de antes; ahora son 36, así que puede marcar diferencias en ese punto que no son un error.

**B — Agentes y Tablero.** Después de A, en este orden, cada uno con el mismo comando:

```
sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools -v ON_ERROR_STOP=1 \
  -f /var/www/html/traz-tools/_backend/database/scripts/versiones/<carpeta>/<script>
```

| Orden | Carpeta / script | Qué hace | Ojo |
|---|---|---|---|
| 1 | `v2.8.1.5/configuracion_inicial_empresa_trg_func.sql` | Disparador del alta de empresa | Lo reemplazan el 4 y el 7: se corren igual, en orden |
| 2 | `v2.8.1.5/ntf_avisos.sql` | Esquema `ntf` (campanita) y rol `ntf_transporte` | Nuevo |
| 3 | `v2.8.1.6/kpi_objetivos.sql` | Historia y metas de indicadores | **Reemplaza `kpi.publicar()`** |
| 4 | `v2.8.1.7/configuracion_inicial_empresa_trg_func.sql` | Disparador: Proceso Estándar, tipo «General», menús | — |
| 5 | `v2.8.1.7/hitos_numero_por_pedido.sql` | Número de hito por pedido | — |
| 6 | `v2.8.1.7/pedidos_sin_formulario.sql` | Pedidos de trabajo sin formulario | — |
| 7 | `v2.8.1.8/configuracion_inicial_empresa_trg_func.sql` | Disparador, versión final | De Administración (REQ-017) |
| 8 | `v2.8.1.8/formularios_globales_pase_minimo.sql` | Formularios globales | De Administración (REQ-017) |
| 9 | `v2.8.1.9/kpi_metas_pedido_hito.sql` | Metas atadas a pedido e hito | Requiere el 3 |
| 10 | `v2.8.1.10/kpi_tablero_indicadores.sql` | Galería y elección de indicadores del Tablero | KPI-DISP-01 |

**Verificar:** el refresco de indicadores sigue corriendo (lo hace la tarea programada de `postgres` cada 5 minutos) y la historia se llena:

```
sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools \
  -c "select nombre, count(*), max(fecha) from kpi.historico group by nombre;"
```

### 5.5 Base de AssetPlanner de DEMO (MariaDB)

**Dónde:** una terminal con cliente de MySQL que llegue a la base `asp2sim` de DEMO, parado en `_backend/database/scripts/assetplanner/` de la etiqueta. En este orden:

```
mysql -h <host-asset> -u <usuario> -p asp2sim < equipos-numero-serie-texto.sql
```
```
mysql -h <host-asset> -u <usuario> -p asp2sim < kpi-mantenimiento.sql
```
```
mysql -h <host-asset> -u <usuario> -p asp2sim < kpi-tablero-assetplanner.sql
```

`REQ-014-procedimientos-carga-assetv2-2026-12-09.sql` **no se corre**: es una foto de cómo están los procedimientos, no una migración (lo dice su encabezado).

Comprobar que el programador de eventos está prendido: `mysql -h <host-asset> -u <usuario> -p -e "SHOW VARIABLES LIKE 'event_scheduler';"` tiene que decir `ON`.

### 5.6 Código de Tools y WSO2 de Tools

**Dónde:** SSH a `vm-demo-trazalog`, en `/var/www/html`.

```
cd /var/www/html && sh traz-tools/scripts/deploy/deploytools.sh v3.5 traz-tools
```

Ese único comando actualiza el código y los submódulos (incluido el nuevo `traz-comp-adm`) y copia al WSO2 de Tools los servicios de datos y las APIs. No despliega `data-sources/` ni el registro, y **vuelve a poner** la configuración propia del servidor. Si termina con errores, el log lo dice; no seguir.

Reglas que valen para este paso:

- **Orden:** los scripts de la base (5.4) **antes** de este paso, porque los servicios nuevos usan tablas nuevas.
- **WSO2 de Tools es Enterprise Integrator 6.5**, distinto del Micro Integrator 4.5 de desarrollo, y ya rompió artefactos que andaban allá (`doc/infra/ambientes.md` §7). Las consultas nuevas ya se corrigieron para eso (#745 y `352002b0`), pero es lo primero que hay que mirar si un servicio falla.
- **En DEMO no se arman paquetes (CAR).** El WSO2 de DEMO es Enterprise Integrator 6.5 y `deploytools.sh` copia cada archivo suelto a su carpeta: los servicios de datos (`.dbs`) a `dataservices/`, y las APIs, secuencias, plantillas y entradas locales a `synapse-configs/default/`. Los paquetes solo se usan en `mcp-demo` (paso 5.8).
- **Conexiones a base (`data-sources/`): nada nuevo.** Los dos servicios nuevos (`ADMDataService` y `NTFDataService`) usan las conexiones que DEMO ya tiene (`ToolsDataSource` y `AssetPlannerDataSource`).
- **Registro: nada nuevo para Tools.** Comparado con git, `develop` no cambia ningún archivo del registro respecto de `master`, y lo nuevo solo lee claves que ya existen (`api_url` y `dataservices_url` de `conf:tools/apiconfig.xml`, y `conf:tools/setIdEnHijos.js`). Si en algún momento hay que subir algo al registro, va **a mano** desde la consola del EI (`https://<servidor>:9443/carbon` → Registro). Lo único a mano de este pase es el conector de Firebase (5.12-B, que no está en el proyecto de Tools y por eso `deploytools.sh` no lo copia).

**Configuración a mano** (porque `deploytools.sh` dejó la del servidor). Editar con `nano`:

1. `/var/www/html/traz-tools/application/config/constants.php` — agregar al final las constantes que listó el control 4.4, copiándolas de la versión del repo (`git -C /var/www/html/traz-tools show HEAD:application/config/constants.php`). Para el motor, en lugar de la línea del repo, poner la dirección real:

   ```
   define('REST_AGENTE', 'http://<dirección-interna-de-mcp-demo>:8098');
   ```

2. Marca por dominio: los ajustes de [`pirkai-04-configuracion-post-despliegue.md`](../infra/pirkai-04-configuracion-post-despliegue.md) (envolver `DNATO` con `marca_url_host()` y, si corresponde, detectar `https` en `config.php`). **Primero desplegar, después editar**: al revés, Tools deja de abrir.

3. **Ingreso por Administración (D11).** Todo va en archivos de **Tools**, que `deploytools.sh` conserva. La configuración propia del módulo (`traz-comp-adm/config/`) no se toca: el despliegue la pisa, y el módulo toma estos valores de Tools.

   En `/var/www/html/traz-tools/application/config/constants.php`:
   - Cambiar la línea de `DNATO` para que apunte a Administración, conservando `marca_url_host()` si estaba (punto 2):
     ```
     define('DNATO', marca_url_host('<Tools de DEMO>traz-comp-adm/'));
     ```
   - Agregar al final:
     ```
     define('DS', '<Tools de DEMO>traz-comp-adm/main/login');
     define('AGENTE_MOTOR_URL', 'http://<dirección-interna-de-mcp-demo>:8098');
     ```
     Y `define('AGENTE_EMPRESA_TRAZALOG', <número>);` con el número del paso 5.2.6, si no es 9000. Las dos últimas son las de la consola de Faustino (REQ-020).
   - Si el archivo tiene `define('AGENTE_DNATO_OAUTH', ...)` con una dirección fija de Dnato, cambiarla por `<Tools de DEMO>traz-comp-adm/`. Si es el bloque del repositorio, que la calcula a partir de `DNATO`, no se toca. Es la que usa el panel de Quirqui y Kuntur para conectarse.

   En `/var/www/html/traz-tools/.htaccess`, agregar al final, con las rutas del control 4.7:
   ```
   SetEnv JWT_PRIVATE_KEY_PATH <ruta de la clave privada>
   SetEnv JWT_PUBLIC_KEY_PATH <ruta de la clave pública>
   SetEnv DNATO_ISSUER <emisor de Administración de DEMO>
   SetEnv JWT_AZP <Consumer Key de la aplicación TrazalogDnatoMCP-GCP de mcp-demo>
   ```
   El `Consumer Key` lo pasa Rodolfo (DevPortal de `mcp-demo`, `Applications` → la aplicación → `Production Keys`). **No se copia el que tenga Dnato**: la aplicación de DEMO se creó de nuevo al publicar (5.8). Sin esta línea sale el valor de desarrollo, y con uno que no coincide el API Manager no encuentra la suscripción y rechaza las herramientas.

Verificar que no quedó un error de sintaxis:

```
php -l /var/www/html/traz-tools/application/config/constants.php
```

Y que Administración ya atiende el ingreso por OAuth: el `issuer` tiene que ser el emisor de Administración de DEMO y `grant_types_supported` tiene que incluir `client_credentials`:

```
curl -s <Tools de DEMO>traz-comp-adm/oauth/.well-known/oauth-authorization-server | python3 -m json.tool
```

### 5.7 Dnato: no se despliega (D11)

Dnato queda **como está**: no se le cambia nada, para poder volver atrás (sección 8). Lo único de este paso es la tabla de clientes de máquina, que usa Administración en el paso 5.11 y está en la misma base.

**Dónde:** SSH a `vm-demo-trazalog`. Si el control 4.3 mostró que falta `oauth_clients`, aplicarla:

```
sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools -v ON_ERROR_STOP=1 \
  -f /var/www/html/traz-comp-dnato/doc/identity/migrations/002_create_seg_oauth_clients.sql
```

Redirigir las direcciones viejas de Dnato al ingreso de Administración y apagar Dnato **no** se hace en este pase: va cuando DEMO esté estable, junto con PRODUCCIÓN (sección 9).

### 5.8 Puerta de entrada de DEMO (`mcp-demo`)

**Dónde:** SSH a `mcp-demo`. Este paso es el que deja al clon trabajando sobre DEMO: arma el paquete con los valores del paso 5.2.1, punto 6.

```
sh ~/git/traz-tools/scripts/deploy/deploymcp.sh v3.5
```

Arma el paquete con los valores de `deploy/gcp/.env.car` (paso 5.2.1, punto 6), lo verifica, guarda el que estaba andando y reinicia el Micro Integrator. Al terminar **va a avisar que cambió la cantidad de operaciones** (de 25 a 41): eso obliga a republicar en el API Manager.

**Republicar:** [`doc/mcp/publicar-y-operar.md`](../mcp/publicar-y-operar.md), Parte 2, pasos 2 a 6 (probar cada ruta nueva contra el Micro Integrator, subir `doc/api/trazalog-operaciones.yaml`, recrear la API, recrear el servidor MCP desde la API y suscribir la aplicación). Al API Manager se entra por túnel SSH (`deployment-gcp.md` §3.2). Dos avisos del ensayo en DEMO: `deploymcp.sh` necesita `JAVA_HOME` definido (`sudo systemctl show wso2am -p Environment` lo muestra), y antes de recrear la API hay que sacar la **suscripción** de la aplicación, no borrar la aplicación: si se borra, cambia el `Consumer Key` y hay que actualizar `JWT_AZP` (5.6).

**Verificar:** con un permiso emitido por Administración **de DEMO**, `validar-tools-e2e.py` ([`publicar-y-operar.md`](../mcp/publicar-y-operar.md), Parte 3 §1) contra `https://mcp-demo.cloudtrazalog.com`, y la prueba de aislamiento entre dos empresas (`deployment-gcp.md` §6.5). Las operaciones tienen que devolver datos **de DEMO**. Si devuelven 401 por firma, ver la nota 🔎 del paso 5.2.1, punto 7. `mcp-trazalog` y el conector de Claude.ai de siempre no cambian.

### 5.9 Verificar que lo de siempre sigue andando (agentes todavía apagados)

**Dónde:** navegador, `demo.cloudtrazalog.com`, y la suite de pruebas automáticas.

- [ ] Pablo: la corrida de pruebas de Administración contra DEMO, incluidas las cargas masivas `ADM-UC-230` a `234` que quedaron para DEMO.
- [ ] Login, registración de empresa nueva, Tablero del Administrador (con la galería nueva de indicadores).
- [ ] **Ingreso por Administración (D11):** sin sesión, abrir `<Tools de DEMO>dash` y una pantalla de Almacenes: las dos llevan a `traz-comp-adm/main/login`, y al entrar vuelven a Tools. Salir: termina en la página de salida. Desde el menú, «Cambiar clave» abre `perfil/password` y «Usuarios» abre `portal/usuarios`.
- [ ] Entrar por el dominio de Pirkai: el ingreso de Administración muestra la marca de Pirkai (REQ-019).
- [ ] Almacenes: pedido de materiales completo, con su caso de Bonita.
- [ ] Tareas: crear pedido, planificar, ver hitos.
- [ ] Mantenimiento: alta de un equipo con número de serie con letras; entrar a AssetPlanner y ver equipos.
- [ ] Avisos de AssetPlanner al celular: siguen como antes. Todavía no se tocó el conector ni el Streaming Integrator: eso es la sección 5.12, con los agentes ya prendidos.
- [ ] El Tablero de una empresa con Mantenimiento muestra los mismos números que el escritorio de AssetPlanner, con los mismos filtros.

Si algo falla, **se para** y se compara contra lo que había antes (regla de `CLAUDE.md`): el primer sospechoso es el cambio, no lo que ya andaba. Si no se puede resolver en la ventana, sección 8.

### 5.10 Prender los agentes, de a poco

**Dónde:** SSH a `vm-demo-trazalog`, con `psql` a la base de Tools.

1. **Crear la opción de menú**, con los valores que se copiaron en el control 4.5 (si ya existe en DEMO, no hace nada):

   ```
   sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools -c \
   "INSERT INTO seg.menues (modulo, opcion, texto, url, orden, url_icono, texto_onmouseover, opcion_padre, tipo, publicacion, usuario_app) \
    SELECT 'CORE', 'agente_minero', '<texto>', 'traz-comp-agente/agente', <orden>, '<url_icono>', '<texto_onmouseover>', NULL, '<tipo>', '<publicacion>', 'despliegue-v350' \
    WHERE NOT EXISTS (SELECT 1 FROM seg.menues WHERE modulo = 'CORE' AND opcion = 'agente_minero');"
   ```

2. **Ver cómo se llaman el grupo y el rol** del administrador de la empresa a prender (el grupo es el nombre de la empresa):

   ```
   sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools -c \
   "SELECT DISTINCT \"group\", role FROM seg.memberships_menues WHERE \"group\" ILIKE '%<parte del nombre de la empresa>%' AND eliminado = 0;"
   ```

3. **Asignarla.** Primero la empresa interna de Trazalog, después la empresa de prueba:

   ```
   sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools -c \
   "INSERT INTO seg.memberships_menues (modulo, opcion, \"group\", role, usuario_app) VALUES ('CORE', 'agente_minero', '<grupo>', 'Administrador', 'despliegue-v350');"
   ```

4. **Plan de acción de Kuntur** para la empresa de prueba (crea el Proceso Estándar; **toca núcleo**, va con OK del PM):

   ```
   sudo -u postgres /usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools -v ON_ERROR_STOP=1 -v empr_id=<número> \
     -f /var/www/html/traz-tools/scripts/dev/habilitar-plan-accion-empresa.sql
   ```

5. **Probar** con el administrador de la empresa: salir y volver a entrar. Tiene que aparecer el botón redondo de Quirqui y, por ser administrador, la pestaña de Kuntur. Hacerles dos o tres preguntas de la [guía de prueba](../agente/guion-prueba-agentes.md) y verificar que las cifras coinciden con las pantallas. Si el panel dice «no disponible», el detalle está en `https://demo.cloudtrazalog.com/traz-tools/traz-comp-agente/agente/salud`.
6. **Consola de Faustino** (D3): crear en la empresa interna de Trazalog los roles «Experto Trazalog» y «Curador Trazalog» desde la pantalla de roles, asignárselos a las personas que corresponda y entrar desde Tools con el botón 🎓, que abre Conocimiento en la Consola de Administración (REQ-020). No hay todavía un script que cree esos roles (sección 9).

### 5.11 Permisos de máquina y tareas programadas

Pueden ir el mismo día o los siguientes. Hacen que Kuntur siga las metas y avise sin que nadie esté conectado.

1. **Clave de cifrado.** **Dónde:** SSH al servidor del motor. Generar una y guardarla en el gestor de contraseñas del equipo. **Si se pierde, hay que volver a cargar todas las credenciales.**

   ```
   openssl rand -hex 32
   ```

   Completar en `/etc/trazalog/agente.env`:

   ```
   AGENTE_CLAVE_CREDENCIALES=<la clave>
   AGENTE_DNATO_TOKEN_URL=<emisor de Administración de DEMO>/token
   ```

   Y reiniciar: `sudo systemctl restart agente`.

2. **Un cliente de máquina por empresa prendida.** **Dónde:** SSH a `vm-demo-trazalog`, en `/var/www/html/traz-tools` (D11: lo hace Administración):

   ```
   php index.php traz-comp-adm cli oauth_cliente_alta <empr_id> "Agentes de <nombre de la empresa>"
   ```

   🔎 La forma de llamar al comando del módulo no se probó en DEMO. Si responde con un error de página, probar `php index.php traz-comp-adm/cli/oauth_cliente_alta <empr_id> "<nombre>"`.

   Imprime el `client_id` y el secreto **una sola vez**. **Dónde:** SSH al servidor del motor, en `/opt/trazalog/traz-tools`, cargarlo (pide el secreto por teclado):

   ```
   sudo -u agente bash -c "set -a && . /etc/trazalog/agente.env && set +a && .venv-agente/bin/python -m agente.credenciales alta --empresa <empr_id> --client-id <client_id>"
   ```

   Verificación completa del permiso: `instalar-y-operar.md`, Parte 4, paso 2.4.

3. **Tareas programadas.** **Dónde:** SSH al servidor del motor. Editar el crontab del usuario del motor con `sudo crontab -e -u agente` y agregar:

   ```
   0 7-19 * * 1-6 cd /opt/trazalog/traz-tools && set -a && . /etc/trazalog/agente.env && set +a && .venv-agente/bin/python -m agente.monitoreo >> /var/log/agente/monitoreo.log 2>&1
   0 6 * * * cd /opt/trazalog/traz-tools && set -a && . /etc/trazalog/agente.env && set +a && .venv-agente/bin/python -m agente.mediciones >> /var/log/agente/mediciones.log 2>&1
   0 8 * * * cd /opt/trazalog/traz-tools && set -a && . /etc/trazalog/agente.env && set +a && .venv-agente/bin/python -m agente.coach >> /var/log/agente/coach.log 2>&1
   30 8 * * * cd /opt/trazalog/traz-tools && set -a && . /etc/trazalog/agente.env && set +a && .venv-agente/bin/python -m agente.agenda >> /var/log/agente/agenda.log 2>&1
   ```

   🔎 El horario de `agente.agenda` es propio: el instructivo no lo fija.

4. **Avisos de los agentes en la campanita y al celular:** sección 5.12.

### 5.12 Avisos de los agentes (D4)

Procedimiento base: [`doc/notificaciones/instalacion-avisos.md`](../notificaciones/instalacion-avisos.md). Acá van el orden y los valores de DEMO, según la consulta al equipo de los agentes del 2026-12-21. Va **después** de 5.11, con los agentes ya prendidos. Hay dos partes:

```mermaid
flowchart LR
  A["5.12-A<br/>los agentes publican<br/>en la campanita"] --> B["5.12-B<br/>push al celular"]
```

- **La campanita de Tools ya queda andando con el paso 5.6:** Tools lee los avisos directo del servicio de datos `NTFDataService`, que `deploytools.sh` copió al WSO2 de Tools. Esas piezas ya se probaron en un Enterprise Integrator 6.5 (el de desarrollo).
- **«Al celular» es aviso del navegador:** el usuario abre Tools en el navegador del celular, acepta las notificaciones y queda registrado. Necesita HTTPS en DEMO. La app de AssetPlanner **no** recibe los avisos de los agentes.

#### 5.12-A — Que los agentes publiquen en la campanita

| Orden | Qué | Dónde |
|---|---|---|
| 1 | **Publicar `toolsNTFAPI` en el API Manager**, con el mismo ingreso (Dnato) y el backend JWT que la fachada MCP (sin `empr_id` y `sub`, responde 503). Backend: `http://localhost:8290/tools/ntf`, el Micro Integrator de la misma `mcp-demo`, que ya la tiene desde el paso 5.8 y lee la base de DEMO. Recursos: `POST /avisos`, `GET /avisos/mios`, `GET /avisos/no-leidos`, `POST /avisos/{aviso_id}/leido`, `POST /avisos/leidos`, `POST /dispositivos`, `DELETE /dispositivos/{token}`. ⚠️ **Nunca se probó: es el paso de más riesgo de esta sección** | Publisher de `mcp-demo`, por túnel SSH (`deployment-gcp.md` §3.2) |
| 2 | En `/etc/trazalog/agente.env`, `AGENTE_AVISOS_URL` = el recurso `POST /avisos` que publicó el paso 1, y `sudo systemctl restart agente` | SSH al servidor del motor |
| 3 | **Quién recibe:** sin suscriptos no le llega nada a nadie, y no hay pantalla. Cargar por empresa y usuario: `insert into ntf.suscripcion (empr_id, tipo, usuario) values (<empr_id>, '*', '<nick>') on conflict do nothing;`. Tipos posibles en lugar de `*`: `stock_critico`, `material_por_vencer`, `certificacion_por_vencer`, `hallazgo` | SSH a `vm-demo-trazalog`, `/usr/pgsql-11/bin/psql -p 5434 -d trazalog_tools` |
| 4 | **Probar:** con las tareas programadas de 5.11 cargadas, correr a mano el monitoreo de la empresa de prueba (`.venv-agente/bin/python -m agente.monitoreo`, con el `.env` cargado como en 5.11). Lo que encuentre tiene que aparecer en la campanita del usuario suscripto, firmado por el agente | SSH al servidor del motor, y navegador |

**Vuelta atrás:** dejar vacía `AGENTE_AVISOS_URL` y reiniciar el motor. El monitoreo vuelve a guardar lo que encuentra en la corrida, sin avisar.

#### 5.12-B — Push al celular (también en este pase)

El PM decidió (2026-12-21) probar el push directo en DEMO, que hoy hace de banco de pruebas. Va **después** de 5.12-A, cuando la campanita ya anda.

```mermaid
flowchart LR
  T["ntf.envio<br/>(base de DEMO)"] --> SI["Streaming Integrator<br/>mcp-demo"]
  SI -->|"POST /tools/firebase/send"| EI["Conector de Firebase<br/>EI 6.5 de DEMO"]
  EI --> G["Firebase"] --> C["Navegador del celular"]
  AP["Cola de AssetPlanner<br/>(asp2sim)"] --> SI
```

| Decisión | Qué se hace en DEMO |
|---|---|
| **Clave de Firebase** | Se instala la que está en el repo, sin rotar (decisión D-83 del PM). Rotarla, o sacarla del código, queda pendiente para antes de PRODUCCIÓN: sacarla del código es un cambio de núcleo y necesita análisis de impacto aprobado. ⚠️ Es del proyecto de Firebase **de producción** (`traz-prod-assetplanner`): DEMO manda desde ahí |
| **Conector de Firebase** | En el **Enterprise Integrator 6.5 de DEMO**. 🔎 Lo más probable es que **ya esté instalado**, porque está en PRODUCCIÓN (lo usa AssetPlanner) y DEMO es copia de producción (PM, 2026-12-22): el control previo lo confirma. Si está, solo se cambia el archivo del API, sin reiniciar. Lo que nunca se probó en el EI 6.5 es ese archivo nuevo (responde 410 cuando el código del celular ya no sirve) |
| **Streaming Integrator** | En **`mcp-demo`** (ya tiene Java 21 y el usuario `wso2`), con desplazamiento de puertos 10 |

##### Controles previos (solo leen)

**Dónde:** SSH a `vm-demo-trazalog`. `<EI_HOME>` es `/usr/lib64/wso2/wso2ei/6.5.0` o `/usr/lib/wso2/wso2ei/6.5.0` (la que exista; es la que usa `deploytools.sh`).

```
ls <EI_HOME>/repository/deployment/server/synapse-libs/ ; \
ls <EI_HOME>/repository/deployment/server/synapse-configs/default/api/ | grep -i firebase ; \
ls <EI_HOME>/lib | grep -i firebase ; \
ls <EI_HOME>/repository/carbonapps | grep -i firebase ; \
ps -eo args | grep -i "wso2si\|streaming" | grep -v grep
```

- **Lo esperado:** que aparezcan el conector (`googlefirebase-connector-*.zip`), `FirebaseConnectorAPI.xml` y jars `firebase-admin`. Entonces DEMO ya tiene el conector y solo se reemplaza el archivo del API (paso B2, caso «ya está»). Si falta alguno, es el caso «no está».
- En DEMO no se usan paquetes, así que `repository/carbonapps` no debería mostrar nada de Firebase. Si muestra algo, **parar y consultar**: copiar el archivo suelto del API encima lo dejaría repetido («already exists»).
- Si la última línea muestra un Streaming Integrator corriendo en DEMO: buscar en su carpeta `siddhi-files` un `NotificacionesAssetSynch.siddhi`. Si está, se saca en el paso B6, **en el mismo momento** que se ponen los nuevos.

**Dónde:** SSH a `mcp-demo`. Que llegue a la base de Tools, a la de AssetPlanner y al EI de DEMO:

```
timeout 3 bash -c "</dev/tcp/10.142.0.11/5434" && echo pg-ok ; \
timeout 3 bash -c "</dev/tcp/10.142.0.11/3306" && echo mariadb-ok ; \
timeout 3 bash -c "</dev/tcp/10.142.0.11/8280" && echo ei-ok
```

🔎 Se supone que la base `asp2sim` está en `vm-demo-trazalog`, puerto 3306; si no, cambiar la dirección. Lo que no diga `-ok`: revisar la regla `allow-demo-desde-mcp-demo` del paso 5.2.1, punto 4.

##### B1. Usuarios de base

- **Tools — dónde:** SSH a `vm-demo-trazalog`. Elegir una contraseña y guardarla en el gestor de contraseñas:
  ```
  /usr/pgsql-11/bin/psql -U postgres -p 5434 -d trazalog_tools \
    -c "CREATE ROLE si_avisos LOGIN PASSWORD '<contraseña>' IN ROLE ntf_transporte"
  ```
  Y en el `pg_hba.conf` de DEMO, si la dirección de `mcp-demo` todavía no tiene una línea que deje entrar a `trazalog_tools` (paso 5.2.1, punto 6), agregar `host trazalog_tools si_avisos <dirección-interna-de-mcp-demo>/32 md5` y recargar (`sudo systemctl reload postgresql-11` 🔎; el nombre del servicio puede variar).
- **AssetPlanner — dónde:** cliente `mysql` en `vm-demo-trazalog`, con un usuario que pueda crear usuarios:
  ```
  mysql -u root -p asp2sim \
    -e "CREATE USER 'si_puente'@'<dirección-interna-de-mcp-demo>' IDENTIFIED BY '<contraseña>'; GRANT SELECT, UPDATE, DELETE ON asp2sim.synch_notificacion_queue TO 'si_puente'@'<dirección-interna-de-mcp-demo>';"
  ```

##### B2. Conector de Firebase en el EI 6.5 de DEMO

**Dónde:** SSH a `vm-demo-trazalog`, con el repo ya actualizado por 5.6 en `/var/www/html/traz-tools`. Todo a mano, sin paquete: `deploytools.sh` no lo copia porque el conector no está en el proyecto de Tools. Los archivos salen de `_backend/api/FirebaseConnectorAPI/FirebaseConnectorAPICompositeExporter/src/main/wso2mi/`. Se copian con `sudo install -o wso2 -g wso2 -m 644 <archivo> <carpeta>` (como en DEV; 🔎 confirmar que el usuario del EI de DEMO se llama `wso2` con `ls -l <EI_HOME>`).

1. Respaldo (si existe el archivo): `sudo mkdir -p /root/respaldo-v3.5 && sudo cp <EI_HOME>/repository/deployment/server/synapse-configs/default/api/FirebaseConnectorAPI.xml /root/respaldo-v3.5/`.
2. **Caso «ya está»** (el esperado): copiar solo `artifacts/apis/FirebaseConnectorAPI.xml` encima. Se toma en caliente, sin reiniciar. Ir al punto 7. ⚠️ Desde ese momento, un código de celular vencido responde **410** en vez de 200 con el error adentro. Si en DEMO hay un envío viejo de AssetPlanner (`NotificacionesAssetSynch.siddhi`, ver el control previo), hacer este punto en el mismo momento que B5 y B6, que lo reemplazan.
3. **Caso «no está»:** copiar `resources/connectors/googlefirebase-connector-1.0.2.zip` a `<EI_HOME>/repository/deployment/server/synapse-libs/`, `artifacts/sequences/MessageCreateSeq.xml` a `synapse-configs/default/sequences/` y `artifacts/apis/FirebaseConnectorAPI.xml` a `synapse-configs/default/api/`.
4. Crear a mano (`sudo nano`) el archivo `<EI_HOME>/repository/deployment/server/synapse-configs/default/imports/{org.wso2.carbon.connector}googlefirebase.xml` con esta única línea:
   `<import xmlns="http://ws.apache.org/ns/synapse" name="googlefirebase" package="org.wso2.carbon.connector" status="enabled"/>`
5. El SDK de Firebase (`firebase-admin` 6.12.2 y sus dependencias; corre con Java 7 o más nuevo, así que sirve el Java 8 del EI): armarlo como dice [`instalar-y-operar.md`](../agente/instalar-y-operar.md) Parte 3 §1-bis.3, **pero comparando contra `<EI_HOME>/lib`, `<EI_HOME>/dropins` y sobre todo `<EI_HOME>/wso2/components/plugins`** de DEMO, donde el EI tiene casi todas sus librerías. Copiar a `<EI_HOME>/lib` solo los que no estén en ninguna de las tres. **Nunca copiar** `httpclient-*`, `httpcore-*` ni los `netty-*` sueltos (`grpc-netty-shaded` sí va): pisarlos puede romper el transporte HTTP de todo Tools. 🔎 La lista exacta de jars que se pisan en el EI 6.5 no está medida.
6. **Reiniciar el EI de DEMO** (solo en el caso «no está»; corta Tools un par de minutos): `sudo systemctl restart wso2ei` 🔎 (el nombre del servicio puede variar: `systemctl list-units | grep -i wso2`). Mirar el log `<EI_HOME>/repository/logs/wso2carbon.log`: tiene que decir `Successfully created Synapse Import: googlefirebase` y no tener `NoClassDefFoundError`.
7. **Prueba 1, token inválido** (no le manda nada a nadie). **Dónde:** SSH a `vm-demo-trazalog`:
   ```
   curl -s -o /dev/null -w "%{http_code}\n" \
     -H Content-Type:application/json \
     -X POST http://localhost:8280/tools/firebase/send \
     -d '{"xformValues":{"registrationToken":"TOKEN_INVALIDO","notificationTitle":"Prueba","webPushNotificationBody":"smoke test","webPushNotificationDirection":"AUTO"}}'
   ```
   Tiene que dar **410** (el API lo reconoce porque Google contesta «not a valid FCM registration token»). Si da 200, quedó el archivo viejo del API; si da 404, mirar el log. Si da **500** y el log tiene `NoSuchMethodError` o `NoClassDefFoundError` de `com.google.common.*`, la guava del EI 6.5 es vieja para el SDK 🔎: **no buscarle arreglo**, ir directo a la vuelta atrás de abajo.
8. La **prueba 2, token válido**, sale sola en B7.

**Si el EI 6.5 no lo toma** (errores de clases que no se arreglan en una hora): sacar los jars agregados y los archivos nuevos, reiniciar, y poner el conector en el Micro Integrator 4.5 de `mcp-demo` con el procedimiento de §1-bis, donde ya se probó. En ese caso `NTF_FIREBASE_URL` es `http://localhost:8290/tools/firebase/send`.

##### B3. Instalar el Streaming Integrator

**Dónde:** SSH a `mcp-demo`, como el usuario `wso2` (`sudo -iu wso2`). Seguir [`instalar-y-operar.md`](../agente/instalar-y-operar.md) Parte 3, §1.2 a §1.5, con `JAVA_HOME` del Java 21 que ya usa el API Manager (`sudo systemctl show wso2am -p Environment` lo muestra) y dejándolo en `/opt/wso2/wso2si-4.4.0` 🔎 (al lado del API Manager y el MI). Es obligatorio:

- desplazamiento de puertos **10** (§1.3, los dos archivos);
- controladores de PostgreSQL y MySQL convertidos a bundles (§1.4);
- §1.5 (CDC) no hace falta: las dos apps de avisos no lo usan.

##### B4. Configurar el Streaming Integrator

**Dónde:** SSH a `mcp-demo`, editando a mano `/opt/wso2/wso2si-4.4.0/conf/server/deployment.yaml` (hacer una copia antes).

1. Los dos datasources y `rdbms:cud`, como dice [`instalacion-avisos.md`](../notificaciones/instalacion-avisos.md) §5.1 y §5.2, con estos valores de DEMO:
   - `NTF_DB`: `jdbcUrl: "jdbc:postgresql://10.142.0.11:5434/trazalog_tools"`, usuario `si_avisos`.
   - `ASSET_DB`: `jdbcUrl: "jdbc:mysql://10.142.0.11:3306/asp2sim?useSSL=false&allowPublicKeyRetrieval=true"`, usuario `si_puente`.
   - Los dos con `isAutoCommit: true` (sin eso, se pierde lo que toma el transporte).
2. Las variables. Crear `/etc/trazalog/si.env` (`sudo nano`, después `sudo chown root:wso2 /etc/trazalog/si.env && sudo chmod 640 /etc/trazalog/si.env`) con dos líneas:
   ```
   NTF_FIREBASE_URL=http://10.142.0.11:8280/tools/firebase/send
   NTF_ICONOS_URL=https://demo.cloudtrazalog.com/traz-tools/assets/agentes/iconos
   ```
   (🔎 la segunda es la dirección pública de Tools en DEMO, sin barra final; los cuatro íconos ya vienen con el código).
3. El servicio. **Dónde:** SSH a `mcp-demo`, en una copia del repo `traz-tools` (la de `deploymcp.sh`, `~/git/traz-tools`). Reemplaza los tres valores y deja la unidad en su lugar:
   ```
   sed -e "s#{{SI_HOME}}#/opt/wso2/wso2si-4.4.0#g" \
       -e "s#{{WSO2_USER}}#wso2#g" \
       -e "s#{{JAVA_HOME}}#<el JAVA_HOME del API Manager>#g" \
     deploy/gcp/systemd/wso2si.service | sudo tee /etc/systemd/system/wso2si.service
   ```
   ```
   sudo restorecon -R /opt/wso2/wso2si-4.4.0 ; sudo systemctl daemon-reload && sudo systemctl enable --now wso2si
   ```
4. Verificar: `sudo journalctl -u wso2si --since "-3 min" | grep -i "started\|error"` tiene que decir `Streaming Integrator started` y ningún error de datasource. Medir otra vez la memoria con `free -h`: tiene que quedar algo libre.

##### B5. Las dos apps

**Dónde:** SSH a `mcp-demo`. Copiar `_backend/siddhi/AvisosPush.siddhi` y `_backend/siddhi/PuenteAsset.siddhi` del repo a `/opt/wso2/wso2si-4.4.0/wso2/server/deployment/siddhi-files/` (con `sudo install -o wso2 -g wso2 -m 644`). Se toman en caliente. En el registro tienen que aparecer `Siddhi App AvisosPush deployed successfully` y lo mismo con `PuenteAsset`.

##### B6. Si DEMO tenía el envío viejo de AssetPlanner

Solo si el control previo encontró `NotificacionesAssetSynch.siddhi`: sacarlo de su carpeta (moverlo a `/root/respaldo-v3.5/`) **en el mismo momento** que B5. Si conviven, cada aviso de AssetPlanner sale dos veces.

##### B7. Probar con un celular

1. **Dónde:** navegador del celular. Entrar a Tools de DEMO con un usuario de prueba, abrir la campanita y aceptar «Recibir avisos en este navegador».
2. **Dónde:** SSH a `vm-demo-trazalog`. Publicar un aviso para ese usuario:
   ```
   /usr/pgsql-11/bin/psql -U postgres -p 5434 -d trazalog_tools \
     -c "select ntf.publicar(p_empr_id => <empr_id>, p_origen => 'alm', p_tipo => 'prueba_avisos', p_titulo => 'Prueba de avisos', p_destinatarios => ARRAY['<nick>'])"
   ```
3. En menos de 15 segundos tiene que llegar al celular (**prueba 2 del conector, token válido**). Ver cómo quedó:
   ```
   /usr/pgsql-11/bin/psql -U postgres -p 5434 -d trazalog_tools \
     -c "select estado, intentos, ultimo_error from ntf.envio order by envio_id desc limit 5"
   ```
   `enviado` es lo esperado; `descartado` quiere decir que Firebase no reconoció el token.
4. Con el monitoreo de 5.12-A: un hallazgo de un agente tiene que llegar al celular con el ícono del agente.
5. Si hay manera de disparar un aviso de AssetPlanner en DEMO: que llegue **una sola vez**.

**Vuelta atrás:** `sudo systemctl disable --now wso2si` en `mcp-demo`; si se sacó `NotificacionesAssetSynch.siddhi`, volver a ponerlo; en el EI de DEMO, volver a poner el `FirebaseConnectorAPI.xml` respaldado (y, si era el caso «no está», sacar lo agregado y reiniciar). La campanita sigue andando sin nada de esto.

### 5.13 Cerrar el ensayo

- Corregir este documento con lo que salió distinto y con los tiempos de cada paso.
- Dejar DEMO andando 🔎 una semana con uso real. Mirar todos los días el costo y los errores (consultas en `instalar-y-operar.md`, «Dónde mirar cuando algo salió mal», cambiando el servidor por el del motor).
- Si hubo que corregir código: etiqueta nueva de corrección (`v3.5.0.1`, `v3.5.0.2`…) y se repiten los pasos que correspondan.

---

## 6. Fase 2 — PRODUCCIÓN, en olas

**Ambiente:** `cloudtrazalog.com`, servidor `vm-production-assetplanner-inst1` (`10.142.0.2`), PostgreSQL 11 en el puerto 5434, base `trazalog_tools`. Mismos pasos que DEMO, con la **misma etiqueta** que pasó DEMO (`v3.5` o su última corrección, `v3.5.0.x`), separados en olas con días entre medio. 🔎 Ventanas fuera del horario de uso (los clientes de minería trabajan de lunes a sábado). Avisar a los clientes antes de la Ola 2.

| Ola | Qué incluye (pasos de DEMO) | Riesgo para los clientes | Vuelta atrás |
|---|---|---|---|
| **Ola 1** | 5.2 en el servidor del motor de PRODUCCIÓN (D6), apagado para los usuarios | Ninguno: nadie lo ve | Apagar el servicio |
| **Ola 1-bis** | Puerta de entrada de PRODUCCIÓN (D7) | Ninguno: nueva y aparte | Apagar el servidor |
| **Ola 2** (ventana) | 5.3 a 5.9 | **El único momento con riesgo real** | Sección 8 |
| **Ola 3** | 5.10, primero la empresa de Trazalog; días después **una empresa piloto**, con su acuerdo | Solo la empresa piloto ve algo nuevo | Sacar la opción de menú |
| **Ola 4** | 5.11 | Avisos nuevos a la empresa piloto | Sacar la tarea programada; dar de baja la credencial |
| **Ola 5** | 5.12-B, push al celular, con la clave de Firebase ya resuelta (rotada o fuera del código) | Cambia cómo salen los avisos de AssetPlanner | Sección 5.12-B, vuelta atrás |

Diferencias de PRODUCCIÓN:

- **No** sembrar datos de prueba ni correr `habilitar-plan-accion-empresa.sql` sin OK del PM por empresa.
- **No** prender a ningún cliente real hasta resolver D8 (revisión legal).
- **No** habilitar la consola de Faustino hasta que exista la ruta de ADR-016 (D3).
- AssetPlanner de PRODUCCIÓN: los eventos van **prendidos**.
- D9 (`empr_id_mysql`) resuelta antes de la Ola 2.

### Criterios para pasar de una ola a la siguiente

- [ ] Lo de siempre anda: los controles de 5.9, en PRODUCCIÓN.
- [ ] `/salud` del motor sin problemas de configuración.
- [ ] Ningún error nuevo en el log de WSO2 ni de Apache en 24 h.
- [ ] Prueba de aislamiento entre dos empresas en verde.
- [ ] Costo y latencia del día anterior dentro de lo esperado (Olas 3 y 4).

---

## 7. Formas de prender y apagar sin desplegar

Sirven para el «instalar apagado» y para reaccionar rápido si algo sale mal.

| Interruptor | Alcance | Cómo |
|---|---|---|
| Opción de menú `agente_minero` asignada a un rol | **Por empresa y rol** | Sin ella, el panel del agente no se carga (`application/views/layout/Admin.php`). Se apaga con `UPDATE seg.memberships_menues SET eliminado = 1 WHERE modulo = 'CORE' AND opcion = 'agente_minero' AND "group" = '<grupo>';` |
| Credencial de máquina | **Por empresa** | `python -m agente.credenciales baja`: sin credencial, las tareas programadas no procesan esa empresa |
| Proceso Estándar (`habilitar-plan-accion-empresa.sql`) | Por empresa | Sin él, Kuntur no crea el pedido del plan |
| `agente.agente.activo` | **Global**, por agente | Apaga Kuntur, Quirqui o Faustino para todos. Ojo: volver a aplicar `011` lo prende |
| `sudo systemctl stop agente` en el servidor del motor | Global | El panel dice «no disponible» y Tools sigue andando |
| `AGENTE_AVISOS_URL`, `AGENTE_DNATO_TOKEN_URL`, `AGENTE_WEB_URL` vacías | Global | Apagan avisos, tareas programadas y búsqueda en internet |
| `AGENTE_ENTREVISTA_OBLIGATORIA_DESDE=0` | Global | La entrevista inicial no es obligatoria |
| `menu_resuelto_en_tools` (Administración) | Global | Queda en «no» en este pase. Prenderlo lo decide el PM con Pablo; con el menú nuevo, una empresa cuyo plan no tenga la opción del agente no ve el panel |

**No existe** un interruptor «este agente solo para esta empresa».

---

## 8. Vuelta atrás, pieza por pieza

| Pieza | Cómo se vuelve atrás | Qué se pierde |
|---|---|---|
| Motor | `sudo systemctl stop agente`; sacar `REST_AGENTE` del `constants.php` de Tools | Nada de Tools |
| Base del motor | Borrar la base `agente_minero` | Conocimiento, conversaciones y memoria |
| `mcp-demo` entero | Apagarlo (`gcloud compute instances stop mcp-demo --zone=us-east1-b`), o borrarlo junto con `mcp-demo-ip`, el registro del dominio y las tres reglas del paso 5.2.1 (`allow-web-mcp-demo`, `allow-demo-desde-mcp-demo`, `allow-agente-desde-demo`). `mcp-trazalog` no se tocó | Lo mismo |
| Opción de menú | Quitar la asignación (sección 7) | Nada |
| Scripts de Administración | Su `-vuelta-atras.sql`, en orden inverso ([`REQ-016-orden-ejecucion.md`](../v3/administracion/REQ-016-orden-ejecucion.md)) | Lo cargado desde Administración |
| `ntf_avisos.sql` | Su `.rollback.sql` | Todos los avisos de la campanita |
| `kpi_objetivos.sql`, `kpi_metas_pedido_hito.sql`, `kpi_tablero_indicadores.sql` | Su `.rollback.sql`, en orden inverso | Historia, metas y la elección de indicadores |
| Disparador del alta de empresa | Volver a aplicar el de `v2.8.1.4` o anterior | Nada |
| AssetPlanner | `kpi-tablero-assetplanner.rollback.sql`. El número de serie como texto **no se revierte** (volver a número perdería los que tienen letras) | — |
| **Ingreso por Administración (D11)** | En `constants.php` de Tools, volver a poner la línea de `DNATO` que se copió en el control 4.7 y sacar `DS`. En `.htaccess` de Tools, sacar las cuatro líneas `SetEnv` del paso 5.6. En el `.htaccess` de Dnato, poner en `JWT_AZP` el `Consumer Key` nuevo de `mcp-demo`: el que tenía era de una aplicación que ya no existe. En `mcp-demo`, volver el emisor y el JWKS del paso 5.2.1 (punto 7) al Dnato de DEMO, y `AGENTE_DNATO_TOKEN_URL` a `https://demo.cloudtrazalog.com/traz-comp-dnato/oauth/token`. Dnato no se tocó: vuelve a atender solo | Las credenciales de los agentes emitidas por Administración dejan de valer por el cambio de emisor: los clientes, Claude incluido, se vuelven a conectar una vez 🔎 |
| Código de Tools y WSO2 de Tools | `deploytools.sh` con la etiqueta anterior (hace `git reset --hard` y actualiza submódulos). **Ojo:** no borra lo que la versión anterior no tenía (`ADMDataService`, `NTFDataService`, `toolsNTFAPI` quedan; son nuevos y no molestan) | Nada |
| Puerta de entrada | `deploymcp.sh` guarda el paquete anterior y, si algo falla, imprime el comando exacto para volver | Nada |
| Todo un servidor | Restaurar la foto del disco del paso 5.3 | **Todo lo que pasó desde la foto**. Último recurso |
| Una base | `pg_restore` del respaldo del paso 5.3 (o `mysql <` para AssetPlanner) | Lo mismo |

---

## 9. Pendientes conocidos

| Pendiente | Fuente | Bloquea |
|---|---|---|
| Script versionado que cree la opción de menú `agente_minero` (hoy se copia de desarrollo, control 4.5) | Este documento | Nada; conviene antes de PRODUCCIÓN |
| Script de los roles «Experto Trazalog» y «Curador Trazalog» | Análisis de la unión, C-8 | Consola de Faustino en PRODUCCIÓN |
| Unidad de servicio y configuración del motor versionadas en el repo (hoy están escritas en 5.2.6 y 5.2.7) | `deployment-gcp.md` §8 | Nada; conviene antes de PRODUCCIÓN |
| `.env.example` trae `AGENTE_MCP_MODO=mi` y le faltan variables (las de 5.2.6 son las correctas para un servidor) | `.env.example` | Nada |
| La tabla de `db/agente/README.md` no lista `038` a `042` | `db/agente/README.md` | Nada |
| Clave privada de Firebase en el repo | `STATE.md`, Bloqueos | Avisos al celular |
| `empr_id_mysql` sin migración | `STATE.md`, Bloqueos | PRODUCCIÓN (D9) |
| Ruta del API Manager para la consola de Faustino | ADR-016 | Consola en PRODUCCIÓN (D3) |
| Kuntur no vigila MTTR, MTTF, MTBF ni confiabilidad (puede dar un número distinto al del gráfico si se le pregunta) | `doc/agente/hallazgos.md`, H-96 | Nada; avisar a quien pruebe |
| Herramientas de Kuntur contra servicios **simulados** (ABM de Mantenimiento, Dnato v3, carga masiva) | `STATE.md`, «Deuda técnica»; H-93 | Nada; Kuntur lo dice en la tarjeta |
| La cuota de IA no descuenta | Análisis de la unión, S-8 | Nada (D10) |
| Revisión legal sin mandar | `doc/agente/revision-legal.md` | Clientes reales (D8) |
| Redirigir las direcciones viejas de Dnato al ingreso de Administración y apagar Dnato | REQ-018, Etapa D | Nada en DEMO; se hace con DEMO estable y en PRODUCCIÓN, con fecha y aviso al cliente |
| En DEV, el ingreso por OAuth falla con 401 al pedir las membresías de Bonita; le pasa igual a Dnato | REQ-018, hallazgo 1 | Si pasa en DEMO, el conector de Claude no puede entrar: revisarlo en el paso 5.8 |
| Usuarios de prueba de Conocimiento en el `doctest/.env` de cada ambiente | REQ-020, «Después» | Las 6 pruebas de Conocimiento quedan salteadas en DEMO |

---

## De dónde salió este documento

Primera versión el 2026-12-17 (sobre la rama de prueba de los agentes); reescrito el 2026-12-21 sobre `origin/develop` ya unido (`7582efbf`), comparando con git contra `origin/master` (versión 2.5.1.17). Se leyeron: `doc/infra/ambientes.md`, `doc/infra/kpi-cron-refresh.md`, `doc/infra/pirkai-04-configuracion-post-despliegue.md`, `doc/agente/instalar-y-operar.md`, `doc/v3/deployment-gcp.md`, `doc/mcp/publicar-y-operar.md`, `doc/v3/administracion/REQ-016-orden-ejecucion.md`, `doc/despliegue/req-015-formularios-demo.md`, `doc/historial/agente/analisis-impacto-union-develop-y-adm.md`, `doc/historial/agente/kpi-disp-01-implementacion.md`, `doc/v3/STATE.md`, `db/agente/README.md`, `agente/config.py`, `scripts/deploy/deploytools.sh` y `deploymcp.sh`, y Dnato en `origin/develop` (`d9e815c`).
