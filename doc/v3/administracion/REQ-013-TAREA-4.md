# REQ-013 · Tarea 4 — DataService de accesos y "Último acceso" por empresa

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la Tarea 4
> del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente al programar el
> DataService y la vista del Portal, para que Pablo y Rodolfo las revisen. No reemplaza al plan ni
> al análisis de impacto: los complementa.

## Qué se agregó

### En `traz-tools`

En `_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`:

| Recurso / consulta | Qué hace |
|---|---|
| `POST /acceso` (`setAcceso`) | **NUEVO**. Inserta una fila por sesión y empresa en `seg.accesos`. |
| `GET /empresa/{empr_id}/personas` (`getEmpresaPersonas`) | **SE AMPLÍA** con la clave `ultimo_acceso`. No se quitó ni cambió ninguna clave existente. |

No hay `UPDATE` ni `DELETE` sobre `seg.accesos`: el recurso nuevo solo inserta.

### En `traz-comp-adm`

En `views/portal_usuarios.php`, la celda "Último acceso" ahora lee `$p->ultimo_acceso` y, si esa
clave no viene (por ejemplo, DataService anterior todavía desplegado), cae a `$p->last_login` como
antes. Es el hallazgo **F4** del análisis de impacto de la Tarea 1: el plan le asignaba a la Tarea 4
solo el DataService, pero ADM-UC-213 también pide cambiar la vista.

## Contrato de los recursos

### `POST /acceso`

| Parámetro | Qué recibe |
|---|---|
| `email` | Correo de la persona que entra (se guarda en minúsculas) |
| `empr_id` | Empresa activa de la sesión |

Devuelve `resultado` (`"ok"`), `acce_id` y `fecha` (UTC, `YYYY-MM-DD HH24:MI:SS`) para poder
verificar el alta con un `curl`.

### `GET /empresa/{empr_id}/personas`

Agrega la clave `ultimo_acceso`, que es:

1. `max(seg.accesos.fecha)` de esa persona **en esa empresa**, si tiene accesos registrados;
2. `seg.users.last_login` si todavía no tiene ninguno (accesos anteriores a este requerimiento).

`last_login` sigue viajando con el mismo nombre y el mismo valor que antes. Los consumidores viejos
no se rompen.

## Decisiones menores tomadas (para revisar)

1. **Clave nueva `ultimo_acceso`, no se pisa `last_login`.** Así el cambio es aditivo y compatible:
   el Portal puede mostrar el acceso por empresa y la Consola sigue usando `last_login` de toda la
   plataforma (ADM-UC-213, flujo alternativo "Usuarios de la plataforma no cambia").
2. **El acceso se formatea en UTC** (`YYYY-MM-DD HH24:MI:SS`), igual que la Auditoría de la Tarea 3.
   El respaldo `last_login` se devuelve tal cual está guardado, para que quien no tiene accesos vea
   **exactamente lo de antes**. *Supuesto mío, de sentido común.*
3. **Solo se registra si la empresa existe y no está dada de baja.** El `INSERT ... SELECT` filtra
   por `core.empresas.empr_id` y `eliminado = false`. Evita filas huérfanas si la empresa se borra o
   el `empr_id` de la sesión quedó viejo.
4. **No se exige membresía.** Un superusuario puede entrar a una empresa sin ser miembro; si se
   exigiera, su acceso no quedaría registrado y el uso real se subestimaría. El correo y la empresa
   ya vienen de la sesión del servidor, no del navegador.
5. **La deduplicación por sesión no va en la base.** La tabla acepta varias filas de la misma persona
   y empresa en sesiones distintas (es uso, no padrón). El control de "una por sesión y empresa" es
   la marca `adm_accesos` en la sesión de Tools (Tarea 10, según el análisis de impacto).
6. **El alta devuelve `acce_id` y `fecha`.** No cambia el comportamiento: el controlador de la
   Tarea 10 solo necesita saber si respondió. Sirve para el `curl` de verificación de esta tarea.
7. **La vista del Portal tolera que el DataService todavía no tenga la clave.** Si no está
   `ultimo_acceso`, usa `last_login`; el módulo se puede desplegar antes que el DataService sin
   romper la pantalla.
8. **Consola → Usuarios no se toca.** `getConsolaPersonas` sigue devolviendo `u.last_login` y no
   consulta `seg.accesos`; el último acceso de la plataforma es otro dato (ADM-UC-213, flujo
   alternativo).

## Cómo se verificó

- XML del `.dbs`: bien formado; la consulta `setAcceso` y el recurso `POST /acceso` existen.
- Prueba de contrato DocTest de ADM-UC-213 (Tareas 2 + 4): **12/12 en verde**.
  - 4 pruebas de la Tarea 2 (tabla e índices) siguen verdes.
  - 8 pruebas nuevas de la Tarea 4: recurso, `INSERT`, fecha UTC, empresa vigente, solo inserta,
    parámetros no repetidos, `max(fecha)` por empresa, respaldo `last_login`, vista del Portal y
    Consola sin cambios.
- `npm run typecheck`: sin errores.
- `./mvnw clean install`: **BUILD SUCCESS**. Los avisos de `querysServicios.sql` y
  `identity/dnato-public-key.pem` ya estaban en el proyecto y no frenan el build.
- `npm run doctest -- --entorno local`: **rojo en el ingreso, antes de ejecutar las pruebas**:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila
  local (BPM + MI) caída, el riesgo ya anotado en el plan. Las pruebas de contrato se corrieron
  aparte, sin login, y dieron 12/12 en verde.

## Pendiente / límites

- No se pudieron hacer los `curl` de alta y de la columna contra el MI local: la pila (BPM + MI) no
  está levantada. Quedan para la Tarea 10, cuando `Dash::index` llame al recurso, o para un entorno
  con MI.
- La llamada desde `Dash::index` (y la marca `adm_accesos` en sesión) es la **Tarea 10**.
- La prueba funcional de ADM-UC-213 en pantalla (fecha visible, cambio de empresa, recarga sin
  duplicar) es la **Tarea 11**.
- El formato "hoy", "ayer" de la maqueta no se aplica en esta tarea: la vista sigue mostrando el
  valor crudo, como antes. Si Rodolfo lo quiere, es un cambio de presentación en la Tarea 11.
