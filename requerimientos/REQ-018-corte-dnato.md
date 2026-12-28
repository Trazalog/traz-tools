# REQ-018 · Corte de DNATO — Tools ingresa por Administración y DNATO queda en desuso

## Objetivo

Requerimiento para que Tools deje de depender de DNATO: el ingreso, la salida, el cambio de clave, la
lista de usuarios y la credencial que usan los agentes pasan al módulo Administración (`traz-comp-adm`),
y DNATO queda en desuso con la versión 3.5. Lo leen Rodolfo, para aprobar, y quien lo construya. Es
requisito previo del pasaje de Tools al servidor nuevo con PHP 8.5 (estrategia en
`doc/v3/estrategia-migracion-php.md`, rama de la sesión Architect). **No** cubre la mudanza de las
pantallas de Conocimiento (REQ-020, se describe acá solo como dependencia) ni el pasaje de servidor.

| Campo | Valor |
|---|---|
| Estado | **En construcción** — análisis aprobado por Rodolfo (unió #749 el 2026-12-22). Etapas A y B programadas: `traz-comp-adm` #24 y la propuesta de `traz-tools` que mueve el puntero. Etapa C hecha con REQ-020 (unido el 2026-12-23). Falta la Etapa D |
| Origen | Pedido de Rodolfo del 2026-12-22, por la sesión Architect: «hay que empezar a usar el módulo adm y deprecar dnato ahora mismo, sino no puedo hacer el pasaje». Cambia la nota del 2026-12-16 que dejaba REQ-018 afuera |
| Decisión de arquitectura | Rodolfo, 2026-12-22: **el emisor de la credencial de los agentes se lleva a Administración tal cual funciona hoy** (opción 1 de 3; ver «Decisión del emisor») |
| Repos | `traz-tools` (núcleo: `constants.php` por servidor) y `traz-comp-adm` (submódulo). `traz-comp-dnato` no se modifica: se deja de usar |
| Riesgo | 🔴 identidad e ingreso de todos los usuarios. Se mitiga manteniendo el mismo contrato (mismas claves, mismo emisor, mismos datos en la credencial) y con vuelta atrás de una línea (ver «Vuelta atrás») |

---

## Por qué ahora

- Tools y DNATO comparten la sesión de PHP: se guarda en archivos de la misma máquina
  (`sess_driver = files`, `sess_save_path = NULL`, cookie `ci_session`, en `application/config/config.php`).
  DNATO hace el ingreso, escribe la sesión, y Tools la lee.
- Si Tools se muda a otro servidor y DNATO se queda, Tools no ve la sesión y nadie puede entrar.
- Rodolfo no quiere llevar DNATO (PHP 5.6) al servidor nuevo.
- Administración ya corre **dentro** de Tools: comparte la sesión sin depender de la máquina.

```mermaid
flowchart LR
  subgraph Hoy
    U1[Usuario] --> D1[DNATO<br/>ingreso y credencial] -->|sesión en archivos<br/>de la misma máquina| T1[Tools]
  end
  subgraph Después
    U2[Usuario] --> T2[Tools]
    T2 --- A2[Administración<br/>ingreso y credencial<br/>dentro de Tools]
  end
```

## Qué usa Tools de DNATO hoy (relevado el 2026-12-22)

### 1. Redirecciones del ingreso

Todas arman la dirección con la constante `DNATO` (`application/config/constants.php` línea 98; su valor
se ajusta **a mano en cada servidor**).

| Dónde | Qué hace | A dónde va en DNATO |
|---|---|---|
| `application/helpers/login_helper.php:7` | Sin sesión → ingresar | `main/setdir` (en DNATO solo llama a `login()`) |
| `application/helpers/login_helper.php:15` | Salir | `main/logout` |
| `application/helpers/login_helper.php:23` | Cambiar la clave propia | `main/changeuser` |
| `application/helpers/login_helper.php:32` | Lista de usuarios | `main/users` |
| `application/controllers/Dash.php:87` y `:167` | Sin sesión → ingresar | `main/login` |
| `application/helpers/sesion_helper.php:554` | Sesión vencida → salir | `main/logout` |
| Submódulos (copias propias de los ayudantes o de la verificación de sesión) | Sin sesión → ingresar / salir / cambiar clave | `main/login`, `main/setdir`, `main/logout`, `main/changeuser`, `main/users` |

Submódulos con referencias (copia local del 2026-12-22): `ddpe-tools-pro` (4), `sein-tools-almpantar` (1),
`traz-comp-almacenes` (2), `traz-comp-codigos` (1), `traz-comp-notificaciones` (1), `traz-comp-pan` (5,
con su propio `login_helper.php`), `traz-prod-trazasoft` (5, con su propio `login_helper.php`). En
`traz-tools-man` son solo comentarios.

Contra `master` (producción): los mismos 4 de `login_helper.php`, 2 de `Dash.php` y 1 de `sesion_helper.php`
ya están; lo nuevo en `develop` es el bloque del agente en `constants.php` (líneas 265-288).

### 2. Credencial de los agentes (OAuth y firma)

| Pieza en DNATO (`develop`, d9e815c) | Líneas | Qué hace |
|---|---|---|
| `libraries/JwtIssuer.php` | 159 | Firma la credencial (RS256): `issue` (usuario), `issueMaquina` (trabajos sin usuario), `issueConsola` (Conocimiento, ADR-016) |
| `controllers/Oauth.php` | 451 | `oauth/authorize`, `oauth/token`, `oauth/.well-known/jwks.json`, datos del servidor de autorización, alta de clientes |
| `controllers/Oauthlogin.php` | 488 | Pantallas de ingreso de OAuth (usuario y clave, elegir empresa) |
| `models/OauthCode_model.php`, `OauthClient_model.php` | 85 + 98 | Tablas `seg_oauth_codes` y `seg_oauth_clients` |
| `config/jwt.php`, `config/oauth_clients.php` | 95 + 26 | Claves (por variables de entorno `JWT_PRIVATE_KEY_PATH`, `JWT_PUBLIC_KEY_PATH`) y emisor (`DNATO_ISSUER`) |
| `controllers/Cli.php` | 191 | Comandos para dar de alta clientes de máquina y emitir credenciales a mano |
| `controllers/Consola.php` + 12 vistas | 304 | Pantallas de Conocimiento; usa `issueConsola` (pasa con REQ-020) |

Quién la recibe y la valida:

- **Tools:** `traz-comp-agente/models/Agentes.php` llama a `AGENTE_DNATO_OAUTH/oauth/authorize` y `/oauth/token`.
  `AGENTE_DNATO_OAUTH` sale de `DNATO` o de la variable de entorno `DNATO_OAUTH_URL`.
- **Motor de agentes:** `agente/credenciales.py` pide credenciales de máquina a `AGENTE_DNATO_TOKEN_URL`.
- **WSO2 (integrador):** `JwtValidator.xml` valida con una clave pública fija guardada en el registro
  (`dnato-public-key.pem`) y exige el emisor `trazalog-dnato`. **No llama a DNATO.**
- **WSO2 (APIM):** Key Manager federado «Dnato» con dirección de las claves públicas (JWKS) y emisor; el
  descubrimiento de OAuth (`ApimDiscoveryProject/oauth-discovery.xml`) informa la dirección de DNATO por la
  propiedad del sistema `trazalog.dnato.oauth.url`.

## Decisión del emisor

| Opción | Qué implica | Resultado |
|---|---|---|
| **1. Llevarlo a Administración tal cual** | Mismas claves, mismo emisor (`iss`), mismos datos en la credencial. Cambian solo direcciones | ✅ **Elegida** (Rodolfo, 2026-12-22) |
| 2. Que lo emita WSO2 (APIM) | Cambian los agentes y las validaciones; prueba completa de nuevo | Descartada: más larga |
| 3. Dejar un DNATO mínimo solo para emitir | Igual habría que llevar DNATO al servidor nuevo | Descartada: no resuelve el bloqueo |

Consecuencia de la opción 1: **el integrador de WSO2 y el motor de agentes no cambian código**. Cambian
direcciones en la configuración (ver Etapa D).

## Qué ya tiene Administración

| DNATO `main/...` | En Administración (`traz-comp-adm`) | Falta |
|---|---|---|
| `login`, `seleccionar_empresa` | `main/login`, `main/seleccionar_empresa` (copiados tal cual en REQ-003) | — |
| `setdir` | — | Alias que llame a `login()` |
| `logout` | `main/logout` | Volver a `marca_url_host(DS)` como en DNATO (REQ-019); hoy usa `DS` sin la marca |
| `changeuser` (cambiar la clave propia) | `perfil/password` (REQ-007) | Alias que redirija |
| `users` (lista de usuarios) | `portal/usuarios` (REQ-007) | Alias que redirija |
| `forgot`, `reset_password`, `register` | Ya están | — |
| OAuth y firma | — | Todo (Etapa A) |
| Modelos que usa el emisor | `User_model`, `Empresas`, `Tablas` ya copiados | `OauthCode_model`, `OauthClient_model` |

## Cómo se construye

```mermaid
flowchart TD
  A[Etapa A<br/>Emisor en Administración] --> B[Etapa B<br/>Redirecciones del ingreso]
  B --> C[Etapa C<br/>Conocimiento: REQ-020]
  C --> D[Etapa D<br/>Configuración por servidor<br/>y DNATO en desuso]
```

### Etapa A — Emisor en Administración (submódulo `traz-comp-adm`)

1. Copiar tal cual `JwtIssuer.php`, `OauthCode_model.php`, `OauthClient_model.php`, `config/jwt.php` y
   `config/oauth_clients.php`, cambiando solo lo de carga del módulo (prefijo `ADM` en las cargas).
2. Controladores `Oauth` y `Oauthlogin` copiados tal cual, con las mismas rutas relativas
   (`oauth/authorize`, `oauth/token`, `oauth/.well-known/jwks.json`, `oauth/.well-known/oauth-authorization-server`,
   `oauth/.well-known/openid-configuration`, `oauth/register`, `oauth/login`, `oauth/login/credentials`,
   `oauth/login/empresa`, `oauth/resume`) en las rutas del módulo.
3. `Cli.php`: copiar solo el alta de clientes de máquina y la emisión a mano.
4. Mismas variables de entorno: `JWT_PRIVATE_KEY_PATH`, `JWT_PUBLIC_KEY_PATH`, `DNATO_ISSUER`. Se conserva
   el nombre para no tocar servidores; el valor del emisor sigue siendo el mismo (`trazalog-dnato`).
5. Las tablas `seg_oauth_codes` y `seg_oauth_clients` **no se crean ni se migran**: se usan las mismas.
   Supuesto a verificar: que DNATO y Tools apuntan a la misma base PostgreSQL en DEV, DEMO y producción.
6. PHP 5.6: sin sintaxis de PHP 7. Se prueba además que no dé avisos en PHP 8.5.

### Etapa B — Redirecciones del ingreso

1. En Administración, `Main`: alias `setdir()`, `changeuser()` y `users()` (ver tabla «Qué ya tiene»), y
   `logout()` con `marca_url_host(DS)`.
2. **Una sola línea por servidor:** la constante `DNATO` pasa a valer la dirección de Administración
   (por ejemplo `http://localhost/traz-tools/traz-comp-adm/`). Con eso cambian a la vez el núcleo, los 7
   submódulos y `AGENTE_DNATO_OAUTH`, **sin tocar sus archivos**.
3. En el núcleo versionado solo cambia el valor de ejemplo de `constants.php` y su comentario.
4. No se renombra la constante `DNATO`: hacerlo obligaría a tocar los 7 submódulos. Queda como deuda menor.

### Etapa C — Conocimiento (dependencia: REQ-020)

Las pantallas de Conocimiento (expertos y curadores de Trazalog) vivían en DNATO (`Consola.php` y 12
vistas) y usan `issueConsola`. **DNATO no se puede apagar sin mudarlas.** 🆕 2026-12-22: programado en
[REQ-020](REQ-020-conocimiento-en-consola.md), en una rama aparte. Ya están analizadas en
`doc/historial/agente/analisis-impacto-union-develop-y-adm.md` (etapa 3) y siguen la regla de Rodolfo del
2026-12-18: todo en una rama aparte y a `develop` recién al final. Se escriben como REQ-020.

### Etapa D — Configuración por servidor y DNATO en desuso

En cada servidor (DEV, DEMO, producción), con orden de Rodolfo para DEMO y producción:

> **DEMO (decisión de Rodolfo del 2026-12-28):** se hace en el despliegue de la 3.5, con los pasos de
> [`despliegue-v3.5-agentes-demo-prod.md`](../doc/despliegue/despliegue-v3.5-agentes-demo-prod.md) (D11). Redirigir
> las direcciones viejas y apagar DNATO quedan para cuando DEMO esté estable.

| Qué | Dónde | Cambio |
|---|---|---|
| `DNATO` | `application/config/constants.php` del servidor | Dirección de Administración |
| `DNATO_OAUTH_URL` (si está definida) | `.htaccess` o entorno de Apache de Tools | Dirección de Administración + `oauth` |
| `JWT_PRIVATE_KEY_PATH`, `JWT_PUBLIC_KEY_PATH`, `DNATO_ISSUER`, `JWT_AZP`, `DNATO_PUBLIC_URL` (si está) | `.htaccess` o entorno de Apache de Tools | Los mismos valores que hoy tiene DNATO; las claves pueden ir en `application/config/keys/` (fuera del repositorio). `DNATO_PUBLIC_URL` pasa a la dirección de Administración |
| `DS` | `application/modules/traz-comp-adm/config/constants.php` del servidor | Ingreso de Administración del servidor |
| `AGENTE_DNATO_TOKEN_URL` | entorno del motor de agentes | Dirección de Administración + `oauth/token` |
| Key Manager «Dnato» | consola del APIM | Dirección de las claves públicas (JWKS) |
| `trazalog.dnato.oauth.url` | arranque del APIM (descubrimiento de OAuth) | Dirección de Administración + `oauth` |
| Direcciones viejas de DNATO | Apache del servidor de DNATO | Redirección permanente al ingreso de Administración (para favoritos guardados) |

Recién con todo verificado, DNATO se apaga. Su repositorio queda congelado, sin borrar.

## Vuelta atrás

- Etapas A y B: volver la constante `DNATO` (y las variables de la tabla anterior) a la dirección de DNATO.
  DNATO sigue intacto hasta la Etapa D.
- Las credenciales emitidas por uno u otro son iguales (mismas claves y mismo emisor): las que estén
  vigentes al volver atrás siguen sirviendo.

## Casos de prueba

Se escriben en `doctest/catalogo/` como `ADM-UC-330` a `ADM-UC-349` (número a confirmar con Pablo):

| Caso | Qué se verifica |
|---|---|
| Ingreso | Sin sesión, cualquier pantalla de Tools lleva al ingreso de Administración; al entrar vuelve a Tools |
| Ingreso desde submódulos | Lo mismo desde una pantalla de Almacenes y una de PAN |
| Salida y sesión vencida | Salir y sesión vencida terminan en la página de salida, con la marca del dominio (REQ-019) |
| Cambiar clave y usuarios | Los enlaces del menú abren `perfil/password` y `portal/usuarios` |
| Credencial de usuario | Un cliente OAuth (Claude o el panel de agentes de Tools) obtiene la credencial de Administración y el integrador la acepta |
| Credencial de máquina | `agente/credenciales.py` obtiene credencial de máquina y un trabajo programado llama a un servicio |
| Credencial igual | Mismos datos (`iss`, `empr_id`, `role`, `rol_trazalog`) que la emitida por DNATO para el mismo usuario |
| Pruebas actuales | La batería de Administración y los 57 casos de `tests/test_trazalog.py` siguen igual que en `develop` |

## Efectos que se aceptan

- Los usuarios que tengan guardada la dirección de DNATO pasan por una redirección.
- Los clientes OAuth ya registrados (por ejemplo, Claude Desktop) pueden tener que volver a conectarse
  una vez, si guardaron la dirección vieja. Supuesto propio: no lo probé.
- La constante sigue llamándose `DNATO` aunque apunte a Administración.

## Pendientes de definir con Rodolfo

1. Fecha de corte en producción y aviso a Tierra Capayán.

Quién construye: las Etapas A y B las armó Claude Code (recomendación aceptada al unir #749); las revisa
Pablo porque tocan su módulo.

## Qué se hizo (Etapas A y B, 2026-12-22)

| Dónde | Cambio |
|---|---|
| `traz-comp-adm` #24 | Emisor copiado tal cual (`Oauth`, `Oauthlogin`, `Cli`, `JwtIssuer`, modelos, `config/jwt.php`, `config/oauth_clients.php`, 3 vistas) y `config/routes.php` para las direcciones con punto. `Main`: `setdir`, `changeuser`, `users`; `logout` con `marca_url_host(DS)`; `DS` = ingreso de Administración |
| `traz-tools` | Constante `DNATO` → `http://localhost/traz-tools/traz-comp-adm/` (valor de desarrollo; cada servidor pone el suyo). `.gitignore` con `application/config/keys/`. Puntero del submódulo |

Adaptaciones al copiar: direcciones con `ADM`; la librería JWT 5.5.1 que Tools ya trae en
`lib/google-api-php-client` (misma rama que DNATO, apta para PHP 5.6); sin `DNATO_ISSUER`, el emisor se
deriva de Tools (`.../traz-comp-adm/oauth`); en `cli issue_test_token` el email va con `%40`, porque Tools
no admite `@` en la dirección.

### Cómo se verificó

Tools servido con PHP 7.3 en un puerto aparte (`php -S 127.0.0.1:8611 index.php`), contra la base de DEV.

| Prueba | Resultado |
|---|---|
| `jwks.json`, `oauth-authorization-server`, `openid-configuration` | ✅ 200, con direcciones de Administración |
| Credencial de usuario de Administración contra la de DNATO, mismo usuario y mismas claves | ✅ misma cabecera y mismas 12 claves; ninguna diferencia salvo `iat` y `exp`. Las dos firmas verifican con la clave pública |
| `dash` y `traz-comp-almacenes/lote` sin sesión | ✅ van a `traz-comp-adm/main/login` |
| `main/setdir`, `main/changeuser`, `main/users`, `main/logout` | ✅ ingreso, `perfil/password`, `portal/usuarios` y salida |
| `AGENTE_DNATO_OAUTH` | ✅ queda en la dirección de Administración |
| Ingreso de OAuth completo (como Claude) | ⚠️ llega hasta las membresías de Bonita y WSO2 de DEV responde 401. **DNATO falla igual** con el mismo recorrido: es del ambiente, no de este cambio |
| Credencial de máquina | ⚠️ sin probar: `seg.oauth_clients` no existe en DEV, tampoco para DNATO (ADR-A10 nunca se instaló) |
| Sintaxis | ✅ `php -l` sin errores en PHP 5.6 y 8.5 |

Con `php -S`, las direcciones con punto (`.well-known/jwks.json`) se prueban como
`/index.php/traz-comp-adm/oauth/...`; con Apache y su `.htaccess` no hace falta.

### Hallazgos que quedan abiertos

1. **WSO2 de DEV:** `GET /tools/bpm/memberships/xUserid/{id}/session/dd` responde 401 aunque se llame
   directo. Sin eso, el ingreso de OAuth no funciona en DEV, ni con DNATO ni con Administración.
2. **ADR-A10:** falta crear `seg.oauth_clients` (migración `doc/identity/migrations/002` de DNATO) en
   cada ambiente antes de dar credenciales de máquina a los agentes.
3. **Claves en Tools:** el emisor necesita la clave privada en el servidor de Tools: por las variables
   `JWT_PRIVATE_KEY_PATH` y `JWT_PUBLIC_KEY_PATH`, o en `application/config/keys/`, que queda fuera del
   repositorio. Se suma a la Etapa D.
