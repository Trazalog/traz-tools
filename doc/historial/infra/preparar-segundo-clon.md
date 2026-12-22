# Preparar un segundo clon (soporte y desarrollo en paralelo)

> ⚠️ **Obsoleto desde el 2026-12-21.** `develop-v3.5` se unió a `develop` (#742): soporte y desarrollo trabajan sobre `develop`, así que ya no hace falta un clon por rama. Para levantar una máquina, ver [`doc/infra/levantar-tools-y-agentes-en-local.md`](../../infra/levantar-tools-y-agentes-en-local.md). Se guarda como historial.

> Checklist para tener **dos carpetas del mismo repositorio** en la misma máquina: una para trabajo
> de **soporte** (v2, rama `develop`) y otra para **desarrollo** (v3, rama `develop-v3.5`), sin que
> las dos sesiones de agente se peleen por la rama.

**Ramas confirmadas por Pablo (2026-11-25):**

- **Soporte:** siempre `develop`. Nunca `master`.
- **Desarrollo:** `develop-v3.5`.
- `master` es producción: **no se toca desde ninguna de las dos carpetas**. Todo entra por pull
  request.

## Por qué dos clones y no una carpeta

Cada sesión de agente trabaja sobre **la carpeta donde se abre**. Si la carpeta es una sola, las dos
sesiones comparten la rama parada y cualquier `git checkout` de una rompe el trabajo de la otra. Con
dos carpetas, cada una tiene su rama parada al mismo tiempo y no hay cruce.

```
C:\xampp\htdocs\traz-tools-soporte   →  rama develop       →  sesiones de soporte
C:\xampp\htdocs\traz-tools           →  rama develop-v3.5  →  sesiones de desarrollo
```

**Supuestos (míos, de sentido común — confirmar si no coinciden):**

- El clon que ya existe es `C:\xampp\htdocs\traz-tools` y va a quedar como **desarrollo**; el nuevo es
  el de **soporte**. Si es al revés, se invierten los nombres y las ramas.
- Los dos clones van a apuntar **a la misma base de datos** (la que está en
  `application/config/database.php`). Eso sirve para probar, pero no para cargar datos distintos en
  cada uno.
- El servidor web ya está corriendo (XAMPP/Apache) y sirve automáticamente cualquier carpeta que se
  cree dentro de `htdocs`.

---

## Paso 1 — Clonar

```powershell
git clone https://github.com/Trazalog/traz-tools.git C:\xampp\htdocs\traz-tools-soporte
```

Si el repositorio es privado, va a pedir usuario y token de GitHub. No hace falta clonar a mano cada
módulo: son submódulos y los trae el paso 3.

## Paso 2 — Pararse en la rama que corresponde

```powershell
cd C:\xampp\htdocs\traz-tools-soporte
git fetch origin
git checkout develop
git pull origin develop
```

Verificar que quedó en la rama correcta:

```powershell
git branch --show-current
```

Tiene que decir `develop`. (Para el clon de desarrollo, lo mismo con `develop-v3.5`.)

## Paso 3 — Traer los módulos (submódulos)

El repositorio tiene 16 módulos que viven en su propio repositorio de GitHub. Sin este paso, las
carpetas de `application/modules/` quedan vacías y la aplicación no arranca.

```powershell
git submodule update --init --recursive
```

Comprobar que no quedó ninguno sin bajar (no debe haber líneas que empiecen con `-`):

```powershell
git submodule status
```

> Los submódulos tienen su **propia rama parada**. Si en el clon de desarrollo trabajás dentro de un
> módulo, el `git checkout` se hace **dentro de la carpeta del módulo**, no en la raíz. Aplica igual
> en los dos clones.

## Paso 4 — Copiar los archivos que NO vienen de git

Estos archivos están excluidos del repositorio (por `.gitignore` o por el `.gitignore` propio de cada
carpeta), así que el clon nuevo **nace sin ellos**. Hay que copiarlos desde el clon que ya funciona:

```powershell
Copy-Item C:\xampp\htdocs\traz-tools\AGENTS.md C:\xampp\htdocs\traz-tools-soporte\AGENTS.md
Copy-Item C:\xampp\htdocs\traz-tools\doctest\.env C:\xampp\htdocs\traz-tools-soporte\doctest\.env
```

- **`AGENTS.md`** — son las reglas que lee el agente al arrancar. Está en `.gitignore` (queda solo en
  la máquina), así que el clon nuevo no lo tiene y sus sesiones arrancarían **sin reglas**.
  Conviene agregarle arriba una línea que diga qué clon es este, por ejemplo:
  `> ESTE CLON ES EL DE SOPORTE: rama base develop. No tocar develop-v3.5 ni master.` (para el clon de
  desarrollo: `> ESTE CLON ES EL DE DESARROLLO: rama base develop-v3.5. El soporte va en develop y
  master no se toca.`).
- **`doctest/.env`** — tiene las credenciales y URLs de las pruebas. **Después de copiarlo hay que
  cambiar la URL de Tools** para que apunte a la carpeta nueva:
  `DOCTEST_LOCAL_URL_TOOLS=http://localhost/traz-tools-soporte` (sin barra al final).
- **`_backend/api/ToolsAPIProject/ToolsAPIProject/.env`** — existe pero está vacío en esta máquina; no
  hace falta copiarlo salvo que tenga contenido.

**No hace falta copiar** `application/config/database.php` ni
`application/config/constants.php`: los dos **sí** están versionados y vienen en el clon, con el mismo
contenido que en la otra carpeta.

Solo si en el clon de soporte se va a **compilar la API** (WSO2), copiar también el lanzador de Maven,
que está excluido del repositorio:

```powershell
Copy-Item C:\xampp\htdocs\traz-tools\_backend\api\ToolsAPIProject\ToolsAPIProject\mvnw C:\xampp\htdocs\traz-tools-soporte\_backend\api\ToolsAPIProject\ToolsAPIProject\mvnw
```

## Paso 5 — La sesión y el login: NO cambiar el nombre de la cookie ⚠️

Esto lo verifiqué armando este clon y **me equivoqué en la primera versión de este documento**. Va la
versión correcta:

**El login no lo hace Tools: lo hace Dnato**, que vive en otra carpeta (`C:\xampp\htdocs\traz-comp-dnato`).
Tools manda al usuario a `.../traz-comp-dnato/main/login`, Dnato valida el usuario y la empresa, guarda
la identidad en la **sesión**, y recién ahí devuelve al usuario a Tools. Las dos aplicaciones comparten
la misma sesión porque usan el mismo nombre de cookie (`ci_session`) sobre el mismo servidor
(`localhost`) y el mismo almacenamiento de PHP. **Ese acople es el que hace que el login funcione.**

Por eso, **no** hay que cambiar `$config['sess_cookie_name']` en un clon: si se cambia, ese clon deja de
ver la sesión que abrió Dnato y el login no se completa.

**Consecuencias prácticas:**

- Los dos clones comparten el **mismo usuario logueado**. No se puede estar con el usuario A en una
  carpeta y el usuario B en la otra desde el mismo navegador: hay que usar **dos perfiles de navegador**
  (o una ventana privada) para probar dos usuarios a la vez.
- Al terminar el login, Dnato devuelve siempre a donde dice la constante `DE`, en
  `C:\xampp\htdocs\traz-comp-dnato\application\config\constants.php`:

  ```php
  define('DE', 'http://localhost/traz-tools/');
  ```

  Es decir: **siempre cae en el clon de desarrollo**. Para que caiga en el de soporte hay que cambiar esa
  línea a `http://localhost/traz-tools-soporte/` (con barra al final). Ese archivo **sí está
  versionado** en el repositorio de Dnato: es un cambio local, **no se commitea**. Lo más simple es no
  tocarlo y, después de loguearse, entrar a mano a `http://localhost/traz-tools-soporte/`: la sesión ya
  está abierta para las dos carpetas.

## Paso 6 — Verificar

```powershell
cd C:\xampp\htdocs\traz-tools-soporte
git branch --show-current
git status
git submodule status
```

Esperado: rama `develop`, **árbol limpio** y todos los submódulos con un commit (sin `-` adelante).
Después, abrir en el navegador:

```
http://localhost/traz-tools-soporte/
```

Tiene que aparecer la pantalla de login (la sirve Dnato). Si aparece, el clon quedó operativo. El login
con un usuario real queda pendiente de probar con las credenciales de Pablo.

## Paso 7 — Convivencia de las dos sesiones

- Poner en el **nombre de la sesión** si es "soporte" o "desa": con dos carpetas casi iguales es fácil
  confundirse y terminar commiteando en la rama equivocada.
- Antes de cualquier tarea, cada sesión confirma en qué carpeta y rama está (`git branch
  --show-current`) — es la única defensa real contra el error de carpeta.
- Lo que sirva a los dos (reglas, documentación, ayudas) **no se sincroniza solo** entre carpetas: o se
  mergea por pull request, o se copia a mano y se avisa. Nunca copiar carpetas enteras de un clon al
  otro.
- Nunca commitear: `AGENTS.md`, `doctest/.env`, `.env`, ni una `constants.php` retocada para apuntar a
  esta máquina.
- El mismo requerimiento **no** se programa en las dos carpetas a la vez: soporte y desarrollo tienen
  ramas base distintas y el cruce se resuelve con la sincronización semanal `develop` → `develop-v3.5`
  (no a mano).
- **`master` no se toca nunca** desde ninguno de los dos clones: es producción y solo recibe merges.
- La rama de trabajo de cada tarea sale de la base del clon: `feature/...` desde `develop` en soporte,
  `feature/...` desde `develop-v3.5` en desarrollo.

## Estado de esta instalación (2026-11-25)

Lo que quedó armado y verificado en esta máquina:

| Paso | Estado |
|---|---|
| Clon en `C:\xampp\htdocs\traz-tools-soporte` | ✅ hecho |
| Rama `develop` parada y al día | ✅ (`git branch --show-current` = `develop`) |
| Los 15 módulos (submódulos) bajados | ✅ (ninguno falta, todos con carpeta con contenido) |
| `AGENTS.md` copiado y marcado como clon de soporte | ✅ |
| `doctest/.env` copiado, con la URL apuntando a la carpeta nueva | ✅ (`DOCTEST_LOCAL_URL_TOOLS=http://localhost/traz-tools-soporte`) |
| Árbol de git limpio (nada modificado sin querer) | ✅ |
| La aplicación responde en `http://localhost/traz-tools-soporte/` | ✅ HTTP 200, aparece el login (Pablo lo abrió el 2026-11-25) |
| El clon de desarrollo sigue respondiendo en `http://localhost/traz-tools/` | ✅ HTTP 200 |
| Login con un usuario real | ⏳ pendiente (no hay credenciales verificadas para probar) |

Notas:

- El lanzador de Maven (`mvnw`) se copió también, para poder compilar la API desde el clon de soporte.
- El clon de desarrollo **no** se tocó: sigue en la rama `feature/req-004-base-y-atributos` con el
  módulo `traz-comp-adm` modificado. Para que sea "el de desarrollo" hay que crear cada rama nueva
  desde `origin/develop-v3.5`.
- La regla de `doc/metodologia/REGLAS-PARA-AGENTES.md` (y la tabla de `CLAUDE.md`) todavía dice que la
  base de desarrollo es `develop-v3`: **decisión de Pablo no cambiarla por ahora**. Queda anotado como
  desfasaje conocido.

## Preguntas abiertas

| Duda | Por qué importa |
|---|---|
| ¿Los dos clones pueden compartir la misma base? | Si se cargan datos desde los dos, se pisan entre sí; y si la base es la de producción, ninguna prueba debe correr contra ella |
| ¿El soporte también publica ayudas/docs que después hay que mergear a desarrollo? | Lo que se escriba en un clon no aparece en el otro hasta que se mergea: conviene saber de antemano quién es el dueño de `doc/` en cada línea |
