# REQ-007 · Análisis de impacto del núcleo

Qué toca REQ-007 del sistema que hoy usa la producción, quién lo consume y qué se puede romper. Lo
aprueba Rodolfo **antes** de construir las Tareas 6 a 9 del plan.

## 1. `seg.memberships_menues` — de ahí sale el menú de Tools

### La cadena completa (verificada en el repo y en la base de DEV)

```mermaid
flowchart LR
    A["seg.memberships_menues<br/>(rol → opción)"] --> V["seg.menues_users_vw<br/>(correo + grupo + opción)"]
    B["seg.memberships_users<br/>(persona → rol)"] --> V
    V --> Q["COREDataService<br/>getMenuByUserPermission"]
    C["seg.menues<br/>(eliminado = 0)"] --> Q
    Q --> H["application/helpers/menu_helper.php<br/>menu($json)"]
    H --> M["Menú lateral de Tools<br/>(todas las pantallas)"]
```

- `getMenuByUserPermission` (`COREDataService.dbs:8`) arma el árbol `seg.menues` con `eliminado = 0` y
  marca cada opción `habilitado` según `seg.menues_users_vw` (correo = el de la sesión o `TODOS`; grupo =
  la empresa o `TODOS`).
- `seg.menues_users_vw` (definición real en `pg_views`) une `seg.memberships_menues` con
  `seg.memberships_users` por **grupo + rol**, con tres ramas: rol de la persona, rol `TODOS`
  (`role` nulo/vacío) y global `TODOS` (`group` y `role` nulos).
- `menu_helper.php` decide qué nivel 1 y nivel 2 se ven.

### Qué escribe "Roles y accesos" (ADM-UC-097)

- Marcar: INSERT de la fila (`grupo = nombre de la empresa`, `rol = "<rol base> <empresa>"`, módulo,
  opción) o volver a habilitar una que estaba dada de baja.
- Desmarcar: `eliminado = 1` en su fila (como propone REQ-007, imitando a DNATO).

### 🔎 Hallazgo que hay que resolver antes de construir

**La vista `seg.menues_users_vw` NO filtra `eliminado`.** Verificado en DEV:

- `seg.memberships_menues`: **4.727 filas `eliminado = 0`** y **2 filas `eliminado = 1`**.
- De las 2 dadas de baja, **1 sigue apareciendo en la vista** (y por lo tanto en el menú).

Consecuencia: si "Roles y accesos" desmarca con `eliminado = 1`, **el menú de Tools no se entera** y la
opción sigue visible. La baja lógica no cumple su función en el menú.

**Opciones (una hay que elegir):**

| Opción | Qué implica | Riesgo |
|---|---|---|
| **A. Arreglar la vista** (`and mm.eliminado = 0`) | El `eliminado = 1` empieza a funcionar; la fila vieja de DEV deja de verse | Cambia el menú de esas 2 filas ya dadas de baja (una hoy se ve) |
| **B. Borrar la fila** al desmarcar en el recurso nuevo | No se toca la vista; el menú deja de ver la opción | Va contra el criterio de DNATO (`eliminado = 1`), pero es local al módulo |
| **C. Escribir explícitas las hermanas** (lo que ya hace el diseño) | No resuelve el desmarcado de una opción suelta | No alcanza sola |

👉 **Recomendación:** **A + C juntas**. Arreglar la vista (una línea, y deja el `eliminado` que DNATO ya
escribe funcionando como se esperaba) y escribir las hermanas explícitas para el caso "hija que solo tenía
por el padre". La opción B queda de respaldo si Rodolfo no quiere tocar la vista.

### Otros riesgos

- **DNATO escribe en la misma tabla en paralelo** ("Menú por rol"). Dos escritores con criterios distintos
  sobre `eliminado` pueden pelearse. Mitigación: la nueva pantalla manda **solo lo que cambió** y deja
  intactas las filas de otros roles.
- **Rol `TODOS`**: la vista incluye filas con `role`/`group` nulos. La nueva pantalla **no crea ni toca**
  esas filas (son globales); solo escribe el rol concreto de la empresa.
- **Orden del menú**: `menu_helper.php` no ordena; lo hace `camino` en la consulta (`orden` del catálogo).
  La pantalla nueva no cambia `orden`.

## 2. `seg.users` / `seg.memberships_users` — escritura desde el módulo

- **Alta de usuario**: siempre `API_CORE/usuario` (existente, no se modifica). El módulo solo la llama.
- **Roles**: siempre `API_CORE/rol/asignar` y `/rol/desasignar` (existentes).
- **Recursos nuevos** que escriben `seg.users`: `PUT /usuario/activar`, `PUT /usuario/cambiar-password`,
  `PUT /usuario/perfil`, `PUT /usuario/password`. Escriben **solo columnas aditivas o del perfil**:
  `status`, `password`, `cambiar_password`, nombre, apellido, teléfono, `image`/`image_name`, `idioma`,
  `zona_horaria`.
- **DNATO lee esas mismas columnas** (`Main::updateuser`, `Main.php:611-660` para la foto; el login de
  DNATO valida `status`). Riesgo: que un cambio de formato de la foto rompa la vista vieja. Mitigación:
  mismo formato que hoy (JPG/PNG en `image`, `image_name`), sin cambiar el tipo de las columnas.
- **Nada borra usuarios**: la baja es estado + quitar roles (no toca `seg.users_business`, que DNATO sigue
  leyendo).

## 3. La barra de Tools (`application/views/layout/perfil.php`)

Estado actual verificado:

- **"Editar Perfil"** (línea 103) → `base_url('Login/edit')` (DNATO).
- **"Usuarios"** (líneas 127-131, solo si `role == 1`) → `base_url('Login/list_usuarios')` (DNATO).

Cambios propuestos:

| Elemento | Hoy | Después | Condición |
|---|---|---|---|
| "Usuarios" del menú del perfil | `Login/list_usuarios` | **se saca** | solo si el módulo está montado |
| "Editar Perfil" | `Login/edit` | `traz-comp-adm/perfil` | solo si el módulo está montado; si no, queda como hoy |

Riesgos:

- **La barra se copia en submódulos** (`traz-comp-pan` y otros): el cambio se hace en la vista de Tools y
  las copias quedan como están hasta que se toquen (ver la duda de ADM-UC-030 de REQ-004).
- **Si el módulo no está montado**, la barra tiene que comportarse igual que hoy (`Login/edit`,
  `Login/list_usuarios`). Se resuelve con un chequeo de "¿existe el módulo?" y no con un error.
- **Tools corta sesiones de baneados** (H-123) sigue fuera de alcance.

## 4. Pruebas de regresión propuestas (para la Tarea 10 y la revisión)

1. Menú de Tools de un **Supervisor de prueba** antes y después de desmarcar una hija que solo tenía por
   el padre: las demás hijas siguen, la desmarcada desaparece (con la vista arreglada).
2. Menú de un usuario **sin cambios** cuando no se toca nada: idéntico.
3. Barra de Tools con el módulo montado (sin "Usuarios", "Perfil" al módulo) y sin el módulo (como hoy).
4. DNATO-UC-001 a 008 contra el ingreso copiado: sin cambios (el paso nuevo solo aplica con la marca).
5. Un correo de otra empresa responde "no existe" en todos los recursos y acciones.

## 5. Conclusión

- El cambio de esquema es **aditivo** (columnas optativas) y no afecta a DNATO.
- El punto delicado es **`seg.memberships_menues` + la vista del menú**: sin arreglar el `eliminado`, la
  pantalla de accesos no puede quitar una opción del menú. Se propone **arreglar la vista** (una línea) y
  mantener la escritura de solo el cambio.
- La barra de Tools se cambia **con resguardo** para cuando el módulo no está montado.

## 6. Estado

- **Análisis de impacto aprobado por Pablo** (2026-12-02). Los casos ADM-UC-090 a 098 quedan validados
  (misma fecha) y atados a sus pruebas en el catálogo.
- **Recomendación (A + C) aplicada en DEV**:
  - La vista `seg.menues_users_vw` **ya filtra `eliminado`** (`REQ-007-fix-vista-menues.sql` + vuelta atrás).
  - "Roles y accesos" escribe con `seg.rol_acceso` (crea la fila o la da de baja) y aplica la **regla del
    padre**; al desmarcar una hija que venía por el padre, escribe explícitas las hermanas
    (`REQ-007-funciones.sql` + vuelta atrás).
- Resultado del arreglo de la vista en DEV: **3.029 → 3.020 filas**; **9 → 0 filas dadas de baja visibles**.
- La vuelta atrás de la vista y de la función fue probada (deja todo como estaba).
- DocTest: 10/10 en verde (ADM-UC-090 a 098).

