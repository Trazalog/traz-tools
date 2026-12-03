# REQ-009 · Decisiones tomadas

Fecha: 2026-12-03. Este archivo registra qué se decidió, por qué y qué se descartó.
Las decisiones de arquitectura o de núcleo que no estaban aprobadas quedan como
**preguntas abiertas** al final; no se resolvieron solas.

## 1. Punto de partida y rama

- **Rama:** `feature/req-009-administracion-menus`, creada desde `origin/develop`
  (la `develop` local estaba atrasada respecto de los merges de REQ-008).
- El repo estaba en `feature/req-008-consola-empresas`; el cambio de rama movió el
  puntero del submódulo `traz-comp-adm`. **No se commiteó nada.**
- El plan decía que REQ-004 ya podía haber creado las tablas `seg.menus_*`. Se
  verificó contra DEV: **existen**, con otras columnas. Decisión: no recrearlas; se
  agregaron solo las columnas que faltaban.

## 2. Base de datos

### 2.1 Columnas nuevas (aditivas)

- `seg.menus_custom`: `eliminado`, `fec_alta`, `usuario`.
- `seg.menus_custom_items`: `padre_id` (grupo → opción).
- `seg.menus_asignaciones`: `usuario`, más dos índices únicos parciales (un menú por
  rol y uno por persona en la empresa).
- `seg.empresas_funcionalidades`: `origen` (marca de la carga M-4).

**Por qué:** REQ-004 creó las tablas sin baja lógica ni jerarquía explícita. Agregar
columnas es aditivo y no cambia ninguna fila existente. Se descartó recrear las tablas
(rompería REQ-004) y se descartó deducir el padre por el orden (frágil).

### 2.2 Funciones de base en vez de lógica repartida en el módulo

Las operaciones de menú (`guardar`, `copiar`, `baja`, `asignar`, `quitar`) y R3 se
resolvieron como funciones `seg.*` llamadas por el DataService. **Por qué:** es el
mismo patrón que ya usan REQ-005, REQ-006 y REQ-007 (`plan_guardar`, `rol_acceso`,
`funcionalidad_empresa`), valida y audita en una sola operación, y deja una sola
regla para el módulo y para Tools.

### 2.3 R3 devuelve filas planas

`seg.menu_resuelto` devuelve una fila por opción con `orden_grupo`, `grupo`,
`orden_opcion`, etc. El módulo y Tools arman el árbol. **Por qué:** el DataService de
WSO2 no devuelve JSON anidado de forma confiable; todas las consultas existentes son
planas. Se descartó devolver un JSON armado en la base porque el DataService lo
devolvería como texto escapado.

### 2.4 M-4

- REQ-006 ya había corrido un M-4 básico (964 filas) y su vuelta atrás borraba toda la
  tabla. Se descartó volver a correrlo tal cual.
- Se agregó `REQ-009-M4-hijas.sql`: completa raíces faltantes e hijas publicadas de
  toda raíz activa. Marca lo cargado con `origen = 'M4-REQ009'` para que la vuelta
  atrás borre **solo** eso. Es idempotente.
- **Por qué no se movió a REQ-006:** el requerimiento ya está cerrado; el complemento
  queda documentado acá y se puede mover si Rodolfo lo pide.
- Resultado en DEV: **3.015 filas nuevas**, total 3.979.

### 2.5 M-8

- Se escribió `REQ-009-M8-comparacion.sql` (solo lectura). Compara el menú de hoy
  (`seg.menues_users_vw` + regla "todos los hijos") contra las opciones `visible` del
  predeterminado.
- Resultado en DEV: **43 diferencias, todas explicadas**: 15 funcionalidades apagadas
  a mano en la empresa y 28 de otro plan (el menú nuevo las muestra sombreadas).
- **No se corrió en una copia de DEMO** (no hay acceso a esa copia desde esta sesión).
  El resultado de DEV es orientativo; la condición de encendido sigue pendiente.

## 3. Regla R3 y pantallas

- **Roles:** la pantalla usa los roles de `seg.memberships_users` (el mismo texto que
  guarda la asignación), no Bonita. **Por qué:** Bonita puede no estar disponible y
  agregaría una dependencia externa a una pantalla de configuración; la lista de
  personas ya se lee de la base. Se muestra el rol sin el sufijo de la empresa.
- **Ícono de grupo:** texto libre (emoji o clase Font Awesome), como en la maqueta.
  Se descartó limitarlo a `core.iconos` en esta entrega.
- **Predeterminado:** se calcula, no se guarda. Grupos = opciones raíz en orden del
  catálogo; dentro, activas primero y de otro plan después. Si una raíz tiene `url`
  propia, se incluye también como opción (si no, se perdían pantallas raíz como
  "Mis Tareas").
- **Herramientas de IA:** nunca entran al constructor ni al menú resuelto.
- **Opción oculta:** queda en el árbol con la marca "oculta" y el motivo; no se borra.
- **Aviso en Funcionalidades:** se consulta `GET /empresa/{empr}/menus/con/...` antes
  de apagar. Cancelar no cambia el interruptor.
- **"Ver como…":** usa el mismo recurso que el servicio. El servidor valida que el rol
  o la persona sean de la empresa de la sesión.

## 4. Pruebas y puertas

- Los casos `ADM-UC-130` a `135` siguen en **`borrador`** en el catálogo. No los pasé a
  `validado`: eso lo hace Rodolfo. Por la regla del repo, una prueba no debe colgar de
  un caso en borrador; por eso los specs nuevos quedan escritos pero **no se declaran
  en verde**.
- `typecheck` de DocTest: **en verde**.
- `validate:catalog`: **no se pudo ejecutar** en esta sesión: `tsx/esbuild` falla con
  `spawn EPERM` por el aislamiento del entorno.
- DocTest E2E: no se pudo correr; no hay Apache local ni MI escuchando en `:8290`.
- Build del proyecto de APIs: el `.car` se genera, pero `./mvnw clean install` falla al
  copiar a `~/.m2` por **acceso denegado del aislamiento del entorno**. No se pudo
  desplegar el `.car` al MI local (misma causa). Ver `REQ-009-PRUEBAS.md`.

## 5. Estado de las puertas

1. **Comodín `TODOS` de `seg.menues_users_vw` — aprobado por Pablo el 2026-12-03.**
   En DEV la vista reparte permisos con filas de `"group"` vacío y
   `role = 'Admin'/'Administrador'`, además de `TODOS`. En esta entrega R3 sigue
   leyendo `seg.memberships_menues`; M-8 no encontró diferencias atribuibles al
   comodín. Cambiar R3 a la vista es un cambio de función de base aparte.
2. **Análisis de impacto y Tarea 13 (núcleo) — aprobados e implementados.** `Dash.php`,
   `Dashs.php` y `menu_helper.php` ya leen `menu_resuelto_en_tools` y dibujan el menú
   resuelto, con respaldo al menú de hoy. La variable sigue en `'no'` por defecto.
3. **Casos `ADM-UC-130` a `135` en borrador.** Falta la validación de Rodolfo para
   habilitar los specs y darlos por verdes.
4. **M-8 en copia de DEMO.** El script está listo; falta correrlo en la copia y que
   Rodolfo autorice encender la variable.

## 6. Descartado

- Recrear `seg.menus_*` o tocar `seg.memberships_menues`.
- Cambiar la lógica de `menu()` o `COREDataService.dbs`: `menu()` solo suma los
  atributos de prueba; la lógica del menú de hoy queda intacta.
- Guardar el menú predeterminado como un menú custom.
- Resolver R3 en PHP: habría dos reglas distintas (módulo y Tools).
- Cachear el menú resuelto: RNF-06 pide ≤ 60 s y sin cache se cumple.

## 7. Tarea 13 implementada (2026-12-03)

- `Dash::index` consulta `menu_resuelto_en_tools` con `Tablas->obtenerTabla`; solo
  con `si` usa el menú nuevo.
- `Dashs::obtenerMenuResuelto()` llama al recurso con **3 s** de tiempo máximo por
  cURL directo. **Por qué no `REST::callAPI`:** ante un fallo de conexión esa
  librería dispara `trigger_error(E_USER_ERROR)` y corta la página; acá el requisito
  es caer al menú de hoy.
- `menu_resuelto()` escapa etiquetas e íconos, arma los mismos grupos del menú de hoy
  y muestra lo de otro plan sombreado, en cursiva y sin navegar.
- Respaldo: si el servicio falla, tarda, devuelve algo inválido o no trae opciones,
  se dibuja `menu()` y se registra el motivo y los milisegundos.
- `menu()` y `menu_resuelto()` llevan `data-testid="adm-tools-menu"` y
  `data-origen="respaldo|resuelto"` para ADM-UC-135.
- No se tocó `layout/Admin.php`; el estilo va en el HTML del helper.
