# REQ-021 · Banco de pruebas de PHP 5.6 y 8.5

## Objetivo

Requerimiento para construir las herramientas con las que se comprueba todo el resto de la migración: un
comando único que analiza el código en PHP 5.6 y en 8.5, un control automático en cada propuesta de cambio y
Tools prendido en la máquina de Pablo en las dos versiones. Lo lee Pablo para armar el plan con DeepSeek y
Rodolfo para aprobarlo. **No** corrige código de Tools: solo mide. Las correcciones empiezan en
[REQ-022](REQ-022-nucleo-php85.md). La forma de trabajar está en la
[guía de Pablo](GUIA-MIGRACION-PHP85-PABLO.md).

| Campo | Valor |
|---|---|
| Estado | **Listo para Pablo** al unirse la propuesta de cambio que trae este archivo |
| Origen | Tareas 0.2 y 0.3 de [`estrategia-migracion-php.md`](../doc/v3/estrategia-migracion-php.md), validada por Rodolfo el 2026-12-23. El paso 4 adelanta parte de la 4.2 |
| Repos | `traz-tools`. En los submódulos, solo un archivo de control (paso 6) |
| Riesgo | 🟢 No cambia nada de lo que corre en DEMO ni en producción |
| Esfuerzo 🔶 | 2,5 a 4 días |
| Casos de uso | Ninguno: es una herramienta interna. Cada paso trae su comprobación |

---

## Para qué sirve

Hoy no hay forma de saber si un cambio rompe Tools en PHP 8.5 sin desplegarlo. Con esto, una persona corre un
comando y lo sabe en minutos; y si se olvida, lo avisa GitHub.

## De qué se parte

En [`adjuntos/REQ-021/`](adjuntos/REQ-021/) están los programas usados en el análisis y sus resultados:

| Archivo | Qué hace |
|---|---|
| `classmap.php` y `check.php` | Buscan clases que chocan en PHP 8.5 (error fatal) |
| `typeerr_scan.php` y `refine.py` | Buscan llamadas que en 5.6 avisan y en 8.5 cortan la página |
| `inventario-riesgo-2026-12-23.tsv` | El resultado: 468 llamadas dentro del plan y 46 afuera |

**Lo medido el 2026-12-23** sobre `develop` y los submódulos en su versión fijada. Es lo que tiene que
reproducir el comando nuevo:

| Medición | Resultado |
|---|---|
| No compilan en 8.5 | 3: `system/libraries/Profiler.php` y dos pantallas de `traz-tools-resi/views/layout/Establecimiento/` |
| No compilan en 5.6 | 3: las mismas dos de Residuos y `scripts/dev/dnato-jwks-server.php` (una ayuda de desarrollo, no es de Tools) |
| Clases que chocan en 8.5 | 0 |
| Llamadas de riesgo alto | 80: 65 dentro del plan y 15 en Residuos y SEIN |
| Llamadas de riesgo medio | 434: 403 dentro del plan y 31 en Residuos, DDPE y SEIN |

---

## Qué tiene que hacer

### Paso 1 — Comando único `compat.mjs`

- **Qué:** `scripts/compat-php/compat.mjs`, en Node (ya está instalado para DocTest). Usa las imágenes
  `php:5.6-cli` y `php:8.5-cli` de Docker, para que dé igual en Windows y en Linux. Los cuatro programas adjuntos
  pasan a `scripts/compat-php/`; `refine.py` se reescribe en PHP o en Node, así no hace falta Python.
- **Uso:** `node scripts/compat-php/compat.mjs <compila | herencia | analizador | riesgo | arranque | todo>`, con
  `--modulo <carpeta>` opcional. Sale con 0 si está todo bien y con 1 si hay algo **nuevo**.
- **No analiza** librerías de terceros: `vendor`, `koolreport`, `third_party` (salvo `third_party/MX`, que sí),
  `codigo_qr`, `google-api-php-client`, `bower_components`. `system/` sí se mira en `compila`.
- **Tiene que contemplar nombres de archivo con espacios:** los hay en Almacenes y Residuos.
- **Comprobación:**

| Comando | Resultado esperado |
|---|---|
| `node scripts/compat-php/compat.mjs compila` | Encuentra los archivos de la tabla de arriba y los da por conocidos: `0 archivos nuevos que no compilan` |
| `node scripts/compat-php/compat.mjs herencia` | `0 choques` |
| `node scripts/compat-php/compat.mjs riesgo` | `alto: 65`, `medio: 403`, `fuera del plan: 46`. Si `develop` avanzó, la diferencia se explica archivo por archivo |

### Paso 2 — Línea de base

- **Qué:** `scripts/compat-php/linea-de-base.json`, con lo que ya está mal hoy. El comando falla solo por lo
  **nuevo**. Cada llamada de riesgo se identifica por archivo, función y argumento, **sin el número de línea**
  (si no, mover una línea la haría pasar por nueva). Admite marcarla `revisada`, con el motivo; lo usa REQ-024.
- **Comprobación (prueba al revés, obligatoria):** agregar a mano en un controlador cualquiera
  `$x = null; count($x);` y correr `riesgo`: tiene que **fallar** y nombrar ese archivo. Sacarlo y volver a correr:
  tiene que pasar. Un control que nunca vimos fallar no sirve.

### Paso 3 — Analizador de compatibilidad

- **Qué:** la opción `analizador` corre `phpcs` con **PHPCompatibility 10** y el rango `5.6-8.5`. La versión 9.3.5
  no sirve: no tiene reglas de PHP 8. Va dentro de una imagen de Docker propia
  (`scripts/compat-php/Dockerfile`), con las versiones fijas.
- **Comprobación:** da `0 errores nuevos`. Prueba al revés: agregar `$a = $b ?? 1;` tiene que fallar (no anda en
  5.6), y agregar `each($a);` también (no existe en 8).

### Paso 4 — Tools prendido en las dos versiones

- **Qué:** `deploy/contenedores/` con una definición de imagen para Tools (`Dockerfile`, con la versión de PHP
  como parámetro) y `docker-compose.local.yml`, que levanta la misma carpeta de código dos veces:

| Contenedor | PHP | Dirección |
|---|---|---|
| `tools56` | 5.6 | `http://localhost:8056/` |
| `tools85` | 8.5 | `http://localhost:8085/` |

- **Extensiones:** `pdo_pgsql`, `pgsql`, `mysqli`, `gd`, `mbstring`, `zip`, `soap`, `curl` 🔶. Confirmar la lista
  final con lo que usa el código y con el `php -m` del servidor DEMO (se lo pedís a Rodolfo).
- **Apache** con `mod_rewrite` y `AllowOverride All`: Tools usa `.htaccess`.
- **Configuración aparte:** cada contenedor monta copias locales de `constants.php` y `database.php`
  **que no se suben**. La constante `DNATO` tiene que apuntar a Administración **en el mismo contenedor**
  (por ejemplo `http://localhost:8085/traz-comp-adm/`): si apunta a otro lado, la sesión no se comparte y no se
  puede entrar.
- **Detalles que ya se conocen:** la imagen `php:5.6-apache` es de 2019 y sus paquetes ya no están en los
  servidores normales de Debian; hay que apuntarla a `archive.debian.org`. Los dos contenedores comparten el
  nombre `localhost`, así que en el navegador hay que usar ventanas privadas distintas.
- **Dónde se ejecuta:** terminal local, con la VPN prendida (los datos salen de DEV). Avisar antes a Rodolfo.
- **Comprobación:**

| Qué | Resultado esperado |
|---|---|
| `docker compose -f deploy/contenedores/docker-compose.local.yml up -d` | Dos contenedores prendidos |
| `docker compose -f deploy/contenedores/docker-compose.local.yml exec tools85 php -v` | `PHP 8.5.x` |
| `node scripts/compat-php/compat.mjs arranque` | Pide la página de ingreso a los dos. `5.6 OK`. En 8.5 **puede fallar todavía**: se anota qué falla, y lo corrige REQ-022 |
| Entrar a mano en `http://localhost:8056/` y ver el tablero | Igual que en tu XAMPP |

### Paso 5 — Control en cada propuesta de cambio

- **Qué:** `.github/workflows/php-compat.yml`, siguiendo el modelo de `dbs-validate.yml`. Corre `compila`,
  `herencia`, `analizador` y `riesgo` cuando cambia un `.php`, un submódulo o `scripts/compat-php/`.
- **Tiene que traer los submódulos.** Si algún repositorio es privado y GitHub no puede leerlo, hace falta un
  permiso que carga Rodolfo 🔶.
- **Comprobación (al revés otra vez):** abrir una propuesta de cambio de prueba con `$a = $b ?? 1;`. El control
  tiene que dar **rojo**. Cerrarla sin unir y pegar el enlace como evidencia.

### Paso 6 — El mismo control en los submódulos

- **Qué:** un archivo chico en cada submódulo que llama al control de `traz-tools`, para no copiarlo 15 veces.
  Quedan afuera `ddpe-tools-pro`, `traz-tools-resi` y `sein-tools-almpantar`: **son 12**.
- **Comprobación:** una propuesta de prueba en un solo submódulo (Pañol) da rojo con el mismo error y después se
  cierra. En los otros 11 alcanza con ver que el control corre.
- **Para no llenar a Rodolfo de revisiones:** estas 12 propuestas de cambio son idénticas. Preparalas todas y
  pedile una sola aprobación con la lista de enlaces.

### Paso 7 — Documentar

- **Qué:** `scripts/compat-php/README.md`, con su `## Objetivo`, cómo se corre cada opción, cómo se marca una
  llamada como revisada y cómo se prende Tools en las dos versiones.

---

## Qué NO hace

- No corrige ningún archivo de Tools, aunque el comando muestre errores.
- No instala PHP 8.5 en ningún servidor.
- No agrega pruebas de DocTest.

## Puertas de aprobación

- El plan. Ningún paso toca el núcleo.
- Si `deploy/contenedores/` necesita cambiar `constants.php` o `database.php` **versionados**, pará: tiene que
  resolverse con copias montadas.

## Vuelta atrás

Borrar `scripts/compat-php/`, `deploy/contenedores/` y el archivo de control. No afecta a nadie.

## Dudas abiertas

| Duda | Para quién | Propuesta |
|---|---|---|
| ¿Pablo tiene Docker en su máquina? 🔶 | Pablo | Instalar Docker Desktop antes de armar el plan |
| ¿GitHub puede leer los 12 submódulos? 🔶 | Rodolfo | Probarlo en el paso 5; si no, cargar un permiso de solo lectura |

## Terminado cuando

- [ ] Los cinco comandos andan en la máquina de Pablo y dan los números de «De qué se parte».
- [ ] Se vio **fallar** cada control con un error puesto a propósito.
- [ ] Tools se usa en `localhost:8056` (5.6), y se sabe qué le falta en `localhost:8085` (8.5).
- [ ] `traz-tools` y los 12 submódulos tienen el control en cada propuesta de cambio.
- [ ] Verificación M3 aprobada y tabla de evidencia en la propuesta.
