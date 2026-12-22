# Reglas para cualquier agente de programación en este repo

## Objetivo

Reglas de trabajo que tiene que seguir **cualquier agente de IA que programe en `traz-tools`**
(DeepSeek, u otro) que no sea Claude Code: ramas, commits, pull requests, pruebas y qué partes del
sistema no se tocan sin aprobación. Lo lee el agente al arrancar: Pablo lo nombra una vez en las
instrucciones permanentes de su agente (ver `doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md`,
sección 2.16). **No** reemplaza a `CLAUDE.md`,
que es la fuente original y tiene además contexto de arquitectura; si los dos se contradicen, manda
`CLAUDE.md` y hay que corregir este archivo.

> Si se cambia una regla de Git o de pull requests en `CLAUDE.md`, se cambia también acá, en el mismo
> pull request.

---

## 1. Ramas: nunca directo a las ramas de integración

- **PROHIBIDO** hacer commit o push directo a `develop`, `develop-v3`, `develop-v3.5`, `master` o `main`. Todo cambio
  entra por pull request.
- Si un push a una de esas ramas es rechazado, es lo correcto: **no** forzar (`--force`) ni intentar
  desactivar la protección. Mover los commits a una rama de trabajo y abrir pull request.
- **Rama base:** `develop` (es la que se despliega en DEMO). `develop-v3` y `develop-v3.5` quedaron
  congeladas el 2026-12-21: todo su contenido ya está en `develop` y no se les abren pull requests.
- **Una rama por requerimiento:** `feature/req-###-desc-corta`. Para trabajos sueltos:
  `<tipo>/<id>-<desc-corta>`, con tipo `feat`, `fix`, `docs`, `chore` o `refactor`.

Flujo:

```bash
git checkout develop && git pull origin develop
git checkout -b feature/req-###-desc-corta
# ... commits ...
git push origin feature/req-###-desc-corta
```

### Módulos con repositorio propio (submódulos)

Varios módulos de `application/modules/` tienen **su propio repositorio** en GitHub y Tools solo guarda
en qué commit de ese repositorio está parado (la lista está en `.gitmodules`). El módulo Administración
es uno: **`https://github.com/Trazalog/traz-comp-adm.git`**, en `application/modules/traz-comp-adm`.

- **El código de un submódulo se commitea en SU repositorio, nunca en `traz-tools`.** Los comandos de
  git se corren parado dentro de la carpeta del módulo (`application/modules/<módulo>/`): ahí `git`
  habla con el repositorio del módulo.
- Dentro del submódulo valen las mismas reglas: rama propia desde `develop` del módulo, con el mismo
  nombre que la rama de `traz-tools` (`feature/req-###-desc-corta`), pull request a `develop` **del
  módulo**, nunca directo a `develop` ni a `main`.
- En `traz-tools` solo se commitea el **puntero** (la carpeta del módulo como un todo, con
  `git add application/modules/<módulo>`), y `.gitmodules` cuando se monta un módulo nuevo.
- Por eso un cambio en un submódulo lleva **dos pull requests**: el del módulo (con el código) y el de
  `traz-tools` (con el puntero). En la descripción de cada uno va el enlace del otro.
- El pull request del módulo se une **primero**. Recién después se mueve el puntero en `traz-tools` a
  ese commit de `develop` del módulo.
- Antes de cada commit en el módulo, `git status` **dentro** de la carpeta del módulo: si dice
  `HEAD detached`, crear o pasar a la rama de trabajo antes de commitear (si no, el commit queda suelto
  y se pierde).

## 2. Commits

- Formato: `tipo(scope): descripción [ID]` — por ejemplo `feat(man): alta de equipo con componentes [REQ-012]`.
- Un commit por tarea del plan, **solo con DocTest en verde** (sección 4).
- Nunca commitear secretos: `.env`, `doctest/.env`, `doctest/entornos/*.json`, claves, tokens,
  contraseñas. Revisar `git status` antes de cada commit.
- **No hacer commit si el agente no lo tiene pedido**: lo decide Pablo después de ver las pruebas en
  verde.

## 3. Pull requests

- **Solo requerimientos en "Listo para Pablo".** El estado de cada uno está en
  `requerimientos/README.md`. Un requerimiento en **Borrador** se puede leer para entender hacia dónde
  va el trabajo, pero **no** se planifica ni se programa.
- **Uno por requerimiento**, a `develop`. Se abre **en borrador** con solo el plan
  (`requerimientos/REQ-###-….plan.md`) y no se programa hasta que Rodolfo deja el comentario
  **`✅ Plan aprobado`**. Con todas las tareas hechas, se pasa a "Ready for review".
- **Nunca unir (merge) un pull request** sin la aprobación explícita de Rodolfo (botón "Approve" en
  GitHub).
- Antes de pasarlo a listo:
  - DocTest en verde (sección 4);
  - sin marcadores de conflicto: `grep -rn "^<<<<<<<\|^=======\|^>>>>>>>" .`;
  - sin secretos en el diff;
  - si se tocó el proyecto de APIs: `cd _backend/api/ToolsAPIProject/ToolsAPIProject && ./mvnw clean install` en verde.
- Descripción, siempre con este formato:

```markdown
## Qué cambia
[1-2 líneas, en términos funcionales]

## Por qué
[requerimiento / issue / decisión que lo origina. Casos de uso: MAN-UC-###, ...]

## Cómo lo verifiqué
[salida REAL de npm run doctest -- --entorno local, pegada; build si aplica]

Closes #NNN
```

## 4. Pruebas: DocTest

- Se corre en `doctest/`: `npm run doctest -- --entorno local` **antes de cada commit**. La primera
  vez en la máquina: `npm run doctest -- casi-full --entorno local`.
- **La prueba automática (`.spec.ts`) la escribís vos, el agente.** Ningún comando la genera:
  `npm run features` solo genera los `.feature`, y `npm run ayudas` solo arma el sitio de ayudas.
- Cada tarea lleva su prueba, escrita contra un caso de uso **validado** del catálogo
  (`doctest/catalogo/`). Nada se escribe contra un caso en `borrador`.
- **Un caso está terminado** cuando su prueba está escrita, declarada en `derivados.test_e2e`, **ejecutada
  en la máquina local y en verde**, con su `.feature` generado y, si tiene pantalla, su ayuda. Detalle en la sección 2.6 de
  `doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md`.
- **DEMO no es parte de la tarea:** no desplegar ni probar ahí. Se prueba aparte, después.
- **Salteada no es verde.** No usar `test.skip` ni `test.fixme` para esquivar un dato o un servicio que
  falta: prepararlo, o informar el caso como **pendiente** con el motivo.
- **Si da rojo**, corregir lo que esté mal (el código o la prueba) y volver a ejecutar. Nunca cambiar el
  caso ni sacar comprobaciones para que dé verde.
- Los casos de uso los valida Rodolfo. Si falta uno, el agente redacta un borrador y **para**.
- Las pruebas **nunca** apuntan a producción.
- Si algo falla dos veces seguidas, **parar** y mostrar el error completo, sin seguir tocando.
- **Verde** quiere decir que en el informe de la corrida (`npm run doctest:consola`) no hay ninguna
  prueba en `falla`, `otro-punto` ni `dejo-de-fallar`. Un `error-conocido` no frena el commit.
- Si una prueba choca con un error **ya anotado** (hallazgo `H-NNN` de `doc/hallazgos/REGISTRO.md`), se
  marca con `debeFallarCon(/.../)` + `test.fail(true, 'H-NNN: ...')`. Un error **nuevo** no se marca: se
  avisa a Rodolfo. Nunca abrir issues por cuenta propia.

## 5. Sistema productivo: lo que no se toca sin aprobación

v2 corre en producción. Antes de modificar el **núcleo**, el agente **para y pide aprobación a
Rodolfo** con un análisis de impacto (qué cambia, quién lo usa, qué se puede romper). Es núcleo:

- objetos de los esquemas `core` y de `dnato` (tablas, columnas, triggers, procedimientos);
- `application/config/constants.php` (de Tools o de cualquier submódulo);
- los DataServices (`.dbs`) y sus consultas;
- las APIs y sequences de WSO2 (`_backend/api/**`);
- los procesos de Bonita;
- el módulo de formularios (`traz-comp-formularios`) y el flujo de registración y login.

Primera hipótesis siempre: **"esto funciona en producción"**. Comparar contra `master` antes de
suponer que es un bug.

## 6. Reglas de código

- **Destino PHP 5.6:** nada de sintaxis de PHP 7 (sin `??`, sin tipos de retorno, sin tipos escalares
  en parámetros, sin `<=>`, sin clases anónimas).
- **Compatibilidad con v2:** solo cambios que agregan. Nunca cambiar lo que una API, una consulta o una
  función ya devuelve.
- **La lógica de negocio va en las APIs**, no en los controllers. PHP no consulta la base directo:
  todo pasa por WSO2 con `wso2($url, $method, $data)` de `wso2_helper.php`.
- PHP: PSR-12. APIs: URLs en kebab-case, claves JSON en snake_case. Base: tablas y columnas en snake_case.
- Log: `log_message('DEBUG', '#TRAZA | <MODULO> | <Clase> | <metodo>() ...')`.

## 7. Cuándo parar y preguntar

| Duda | Qué hace el agente |
|---|---|
| Técnica menor (dos formas válidas de hacer lo mismo) | Decide y lo anota en la descripción del pull request |
| Funcional o de negocio (cambia lo que ve o paga el usuario) | **Para** y pregunta, con opciones y recomendación |
| Arquitectura, o toca el núcleo (sección 5) | **Para**: necesita aprobación de Rodolfo |

Ante la duda de si algo es menor o funcional: preguntar.
