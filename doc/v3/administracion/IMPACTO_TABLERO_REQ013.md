# REQ-013 · Tarea 1 — Análisis de impacto del tablero de Tools (núcleo)

> **Estado:** análisis terminado para revisión de Rodolfo. **No habilita por sí solo** la
> construcción de las Tareas 3 y 10: falta su comentario de aprobación en el PR.
>
> **Verificado contra:** rama `feature/req-013-actividad-auditoria`, commit `554b88b2`
> (`origin/develop` = `2f2f3e7d`), el 2026-12-09.
>
> **Qué cubre:** `Dash::index()` (registro de accesos), `Dash::dashboard()`,
> `application/views/dashboard/admin_dashboard.php` y el servicio `Contexto` del módulo
> (`application/modules/traz-comp-adm/models/Contexto.php`). No cubre las pantallas nuevas
> (Tareas 7 a 9), los recursos del DataService (Tareas 3 a 6) ni el script de base (Tarea 2).

---

## 1. Resumen para decidir

- 🟢 **La vista del tablero es aditiva.** Hoy el sector "Suscripción" se dibuja con datos fijos;
  el cambio agrega una tarjeta, reemplaza tres valores por los reales y agrega una lista. Si no
  hay datos, se sigue dibujando **exactamente** el HTML de hoy.
- 🟡 **El registro de accesos es un POST más en `Dash::index()`.** No cambia el flujo de ingreso
  ni el de cambio de empresa; si falla, la página carga igual. Se registra una vez por sesión y
  empresa, no por recarga.
- 🔴 **Tres puntos necesitan una decisión antes de programar** (detalle en §5):
  1. El `Contexto` actual **no cae de forma segura** si el servicio no responde: `REST::callAPI`
     termina en `trigger_error(E_USER_ERROR)` y corta la página. Sin arreglar eso, la promesa
     "el tablero se ve como hoy" (ADM-UC-218) **no se cumple**.
  2. `plan.editar` **no guarda** el tope ni la cuota anteriores/nuevos. Con la auditoría actual
     no se puede saber si una edición fue restrictiva, que es lo que pide el aviso
     "El plan ahora permite…" de ADM-UC-216.
  3. `plan.funcionalidad.quitar` **no guarda** cuántas empresas afectó. ADM-UC-210 espera ver
     ese número en el detalle de la fila.
- ⚠️ **El plan tiene dos afirmaciones desactualizadas** que corregimos acá:
  - Las líneas de `Dash.php` y `admin_dashboard.php` cambiaron desde el 2026-11-10.
  - **Sí existe una prueba DocTest que abre el tablero**: `MAN-UC-042`
    (`doctest/tests/e2e/specs/man/MAN-UC-042.indicadores.spec.ts`). El plan decía "cero
    resultados". No se rompe si la tarjeta nueva se agrega arriba de los KPI, pero hay que
    tenerla en la regresión.

**Pedido concreto a Rodolfo:** aprobar este análisis y resolver los tres puntos 🔴. Los puntos
técnicos menores ya están decididos y anotados en §7 para que Pablo los revise.

---

## 2. Qué hay hoy, verificado contra el código real

### 2.1 `application/controllers/Dash.php`

| Lugar | Qué hace hoy | Líneas |
|---|---|---|
| `index()` | Arma la cáscara de Tools: sesión, memberships, menú, aterrizaje, copyright/logo y contexto de la barra | 18-83 |
| `index()` · control de sesión | Si no hay `empr_id`, redirige al login de DNATO | 20-21 y 79-82 |
| `index()` · aterrizaje | `Dashs::esAdminEmpresa()` decide `Dash/dashboard` o `DEF_VIEW` | 56-58 |
| `index()` · contexto de la barra | Llama a `adm_contexto()` y lo pasa a la vista como `adm_contexto` | 76 |
| `adm_contexto()` | Si el módulo no está montado (`is_dir`) o falla, devuelve un contexto vacío; si no, `Contexto->obtener()` | 122-150 |
| `dashboard()` | Arma el tablero y carga `dashboard/admin_dashboard` | 157-198 |
| `dashboard()` · control | **Solo verifica sesión**; no verifica que sea administrador | 159-162 |
| `dashboard()` · datos fijos | `tipo_suscripcion = 'Freemium'` (189), `modulos` de la config (190), `actividad` de la config (191) | 188-191 |
| `dashboard()` · KPIs | `kpis` de la config y `empr_id_dash` para el orden guardado | 193-195 |
| `cambiarDeEmpresa()` | Guarda `empr_id` y `groupBpm` en la sesión; el navegador recarga | 241-249 |

### 2.2 `application/views/dashboard/admin_dashboard.php`

| Lugar | Qué hace hoy | Líneas |
|---|---|---|
| Estilos `.tzdash` | Todo el CSS del tablero, scopeado | 10-100 |
| Saludo + empresa | `.tz-hero`: saludo, mensaje y tarjeta de empresa con logo | 104-126 |
| Píldora de la empresa | Muestra `tipo_suscripcion` ("Freemium" fijo) | 123 |
| Tres cajas | "Usuarios generados", "Suscripción" (muestra `tipo_suscripcion`) y "Módulos habilitados" | 128-153 |
| Módulos | Recorre `$modulos` de la config: MAN, ALM y HER fijos | 139-152 |
| KPI | `#tz-kpis-wrap` con las cajas de la config y el JS que las carga | 155-196 |
| "Actividad" | **No se dibuja.** `$data['actividad']` se pasa pero la vista no lo usa; solo quedan los estilos `.tz-timeline` (60-62) sin ningún elemento que los use | — |

### 2.3 `application/config/dashboard.php` y `Dashs`

| Lugar | Qué hace hoy | Líneas |
|---|---|---|
| `dashboard_welcome_msg` | Saludo configurable | 26 |
| `dashboard_freemium_desde` | Umbral de "Freemium"; **no se usa en ningún lado** (verificado con búsqueda) | 29 |
| `dashboard_modulos` | MAN, ALM y HER fijos con color y "Operativo" | 32-36 |
| `dashboard_actividad` | Texto fijo por módulo; **la vista no lo usa** | 39-43 |
| `dashboard_kpis` | Ocho cajas de KPI | 48-103 |
| `Dashs::esAdminEmpresa()` | Define el aterrizaje contra Postgres (no Bonita) | 178-196 |
| `Dashs::contarUsuariosEmpresa()` | Cuenta usuarios por `GET /users/{empr_id}` | 148-169 |
| `Dashs::obtenerKPI()` / `obtenerKpiMan()` | Leen la caché de KPI; **no se tocan** | 204-284 |
| `Dashs::obtenerMenuResuelto()` | Precedente de llamada HTTP con timeout corto y caída segura (no usa `REST`) | 40-103 |

### 2.4 El servicio `Contexto` del módulo

| Lugar | Qué hace hoy | Líneas |
|---|---|---|
| `Contexto::obtener()` | Devuelve `empr_id`, `empresa`, `es_admin`, `es_super`, `url_portal` y `url_consola` | 35-58 |
| `Contexto::pedir()` | Hace `REST->callAPI('GET', …)` y devuelve `null` si no hay `data` | 129-141 |
| `REST::callAPI()` | Si la conexión falla, lanza una excepción y la convierte en `trigger_error(E_USER_ERROR)` | `application/libraries/REST.php:117-123` |

**Consecuencia:** el `try/catch (Exception)` de `Dash::adm_contexto()` y de `Contexto::pedir()` no
atrapa un `E_USER_ERROR`. Si el `ADMDataService` está caído, `Dash::index()` puede terminar en la
página de error de CodeIgniter. Hoy eso ya afecta a la barra; con REQ-013 afectaría también al
tablero, que es la primera pantalla del administrador. **Es el punto 🔴 1.**

### 2.5 Lo que ya existe en el DataService y en la base

- `POST /auditoria` (`ADMDataService.dbs:83-92`) y `GET /consola/empresa/{empr_id}/auditoria`
  (`:764-768`, limitado a 30 filas). El segundo es de REQ-008 y **no se toca**; el recurso nuevo
  `/consola/auditoria` es otro.
- `GET /empresa/{empr_id}/personas` (`:516-520`) ya devuelve `last_login`, `estado`, `fecha_estado`
  y `roles`. La ampliación tiene que **agregar** una clave, nunca cambiar las existentes.
- `seg.auditoria` (`doc/v3/administracion/sql/REQ-004-base-y-atributos.sql:222-231`): `auditoria_id`,
  `fecha`, `quien`, `empr_id`, `accion`, `entidad`, `identificador`, `detalle jsonb`. Tiene un
  disparador que impide `UPDATE` y `DELETE` (`:281-293`) y **no tiene índices** además de la PK.
- `zona_horaria_cuotas` existe como variable en `core.tablas`
  (`REQ-004-base-y-atributos.sql:398`, valor `America/Argentina/San_Juan`).
- `seg.accesos` **no existe** todavía; la crea la Tarea 2.

### 2.6 Dónde se cambia de empresa

`application/views/layout/perfil.php:146-174`: el selector hace `POST` a
`index.php/Dash/cambiarDeEmpresa` y en el `success` ejecuta `location.reload()` (línea 167). Ese
reload vuelve a pasar por `Dash::index()`. Por eso el registro de accesos en `index()` cubre el
cambio de empresa sin tocar DNATO.

---

## 3. Qué cambia exactamente (propuesta)

### 3.1 `Dash::index()` — registrar el acceso

1. Después del control de sesión (línea 21) y antes de cargar la vista, si hay `email` y `empr_id`:
   - Leer de la sesión la lista de empresas ya registradas en esta sesión.
   - Si el `empr_id` actual **no** está en la lista, hacer **un** `POST /acceso` con `email` y
     `empr_id`. La fecha la pone la base (UTC), no el navegador.
   - Si el POST responde bien, agregar el `empr_id` a la lista de la sesión.
   - Si falla, no agregar nada, registrar el motivo en el log y seguir.
2. No se registra si no hay módulo montado (`is_dir`), para no depender de un servicio que puede
   no estar desplegado en ese ambiente. Es el mismo control que ya usa `adm_contexto()`.
3. La llamada va con **cURL directo**, no con `REST::callAPI`, por el mismo motivo que
   `Dashs::obtenerMenuResuelto()`: si el servicio no responde, la página no se puede cortar.
4. Tiempos máximos: **2 s de conexión y 3 s totales**, sin reintentos. Es el precedente de
   `obtenerMenuResuelto()` (líneas 59-60). Si se quiere afinar, se mide en DEMO.
5. **Clave de sesión:** `adm_accesos`, un array de `empr_id` ya registrados. Se elige un array (y
   no "última empresa") para cumplir "una fila por sesión y por empresa" y no volver a registrar
   si la persona vuelve a una empresa anterior dentro de la misma sesión.
6. **Caso borde aceptado:** dos pestañas abriéndose a la vez en la primera carga pueden ver la
   lista vacía y duplicar una fila. Es una carrera muy improbable, no se agrega bloqueo de sesión
   por esto; queda anotado.

**Pseudocódigo (para que la Tarea 10 no invente otra cosa):**

```php
// Dentro de index(), después de isset($data['empr_id'])
$email   = (string) $this->session->userdata('email');
$empr_id = (int) empresa();
if ($email !== '' && $empr_id > 0 && is_dir(APPPATH.'modules/traz-comp-adm')) {
    $registradas = $this->session->userdata('adm_accesos');
    $registradas = is_array($registradas) ? $registradas : array();
    if (!in_array($empr_id, $registradas, true)) {
        if ($this->registrar_acceso($email, $empr_id)) {   // cURL 2/3 s, nunca lanza
            $registradas[] = $empr_id;
            $this->session->set_userdata('adm_accesos', $registradas);
        }
    }
}
```

### 3.2 `Dash::dashboard()` — pedir el Contexto completo

1. `adm_contexto()` suma un parámetro opcional: `adm_contexto($completo = false)`. La barra sigue
   llamando sin argumentos (modo liviano).
2. `dashboard()` llama `adm_contexto(true)`. El `Contexto`:
   - Calcula primero lo de siempre (`empresa`, `es_admin`, `es_super`, URLs).
   - **Solo si `es_admin` es verdadero** pide `/resumen` y `/avisos` y arma `plan`, `lugares`,
     `pedido` y `avisos`. Un no administrador no genera esas lecturas.
   - Si una de las dos lecturas falla, devuelve lo que pudo y **sin** `plan` ni `avisos`; no lanza.
3. `dashboard()` arranca con los valores de hoy:
   ```php
   $data['tipo_suscripcion'] = 'Freemium';
   $data['modulos']          = $cfg['dashboard_modulos'];
   $data['actividad']        = $cfg['dashboard_actividad'];
   $data['adm_plan']         = null;
   $data['adm_lugares']      = null;
   $data['adm_pedido']       = null;
   $data['adm_avisos']       = array();
   $data['adm_actividad']    = array();
   ```
   y **solo** los reemplaza si `!empty($ctx['es_admin'])` **y** `!empty($ctx['plan'])`.
4. Si el módulo no está montado, `adm_contexto()` devuelve el contexto vacío y no se toca nada.
5. No se agregan llamadas nuevas a `Core` ni a Bonita: `plan`, `lugares`, `pedido` y `cuota` salen
   de `/resumen`; los avisos, de `/avisos`; las funcionalidades, del recurso que ya existe
   (`GET /empresa/{empr_id}/funcionalidades`); la actividad, de
   `GET /empresa/{empr_id}/actividad?limite=5`.

### 3.3 `admin_dashboard.php` — qué se dibuja

| Elemento | Dónde va | Condición |
|---|---|---|
| Tarjeta "Tu plan y uso" (`adm-tablero-plan`) | Entre `.tz-hero` (línea 126) y `.tz-metrics` (línea 128), a todo el ancho | Solo si `adm_plan` tiene datos |
| Plan (`adm-tablero-plan-nombre`) | Dentro de la tarjeta: ícono + nombre | — |
| Lugares (`adm-tablero-lugares`) | "Lugares <usados> de <tope>" | — |
| IA (`adm-tablero-ia`) | Consumidas de total, barra y renovación | Si no hay cuota (REQ-011), "—" |
| Pedido (`adm-tablero-pedido`) | "⏳ Pedido pendiente: <plan>" | Solo si hay pedido |
| Avisos críticos (`adm-tablero-aviso`) | Un renglón por aviso, `data-tipo` | Solo si hay avisos |
| "Ir a Mi empresa →" (`adm-tablero-ir-portal`) | Al pie de la tarjeta | — |
| Píldora y caja "Suscripción" (`adm-tablero-suscripcion`) | Líneas 123 y 136 | Plan real si hay; si no, "Freemium" como hoy |
| Módulos (`adm-tablero-modulos`) | Donde están hoy las tres cajas (139-152) | Módulos con funcionalidades activas; si no hay, los tres fijos |
| "Últimos movimientos" (`adm-tablero-actividad`) | Después de las tres cajas y antes de `#tz-kpis-wrap` | Lista nueva; la vista hoy no dibuja ninguna |

Reglas de la vista:

- **Sin datos, no hay HTML nuevo.** No se dejan contenedores vacíos ni textos "—" que hoy no
  existan. El HTML debe ser el de hoy.
- **Nada se refresca solo.** La tarjeta se dibuja una vez con el tablero; no hay `setInterval` ni
  llamadas AJAX nuevas. Esto es deliberado: `LoginPage.ts:107,125` espera `networkidle` después
  del ingreso y no queremos una pantalla que siga pidiendo datos.
- Los `data-testid` nuevos llevan prefijo `adm-`, aunque la vista viva en Tools, porque los datos
  los da el módulo (supuesto del requerimiento).

### 3.4 Lo que **no** cambia

- `application/config/dashboard.php` (queda como respaldo).
- `application/models/Dashs.php` (aterrizaje, KPI, conteo de usuarios).
- `application/views/layout/Admin.php` (el `linkTo` del aterrizaje; hoy en la línea 498, no 497).
- El JS de los KPI (`lib/props/dashboard_kpis.js`), `Dash::kpi`, `Dash::kpiMan`.
- `Dash::cambiarDeEmpresa` y el selector de empresa.
- Las cajas de KPI, su orden, su caché y `ToolsKPIDataService`.
- `seg.auditoria` no se modifica ni se borra desde REQ-013.
- El flujo de login/registro y a quién aterriza (`Dashs::esAdminEmpresa`).

---

## 4. Matriz de fallas y caída

| Escenario | Qué se ve | Qué queda en el log |
|---|---|---|
| El `ADMDataService` no responde en `Contexto` | **Hoy:** la página puede cortarse por `E_USER_ERROR`. **Con el arreglo de §5-F3:** tablero exactamente como hoy | El motivo de la falla de `Contexto` |
| `Contexto` responde sin `plan` (empresa sin plan) | Tablero como hoy, sin tarjeta nueva | Nada (es un caso válido) |
| `Contexto` responde con `es_admin = false` | Tablero como hoy, sin tarjeta nueva | Nada |
| El módulo no está montado | Tablero como hoy; no se llama al servicio | Nada |
| `POST /acceso` falla | La página carga igual; ese acceso no se registra; la próxima recarga lo reintenta | `#TRAZA | CORE | Dash | registrar_acceso()` + motivo |
| `POST /acceso` tarda más de 3 s | Se corta la llamada y sigue la página | Timeout |
| `GET /empresa/{id}/actividad` falla | La tarjeta se dibuja sin "Últimos movimientos" (o no se dibuja, según lo que definió `Contexto`) | El motivo |
| Un no administrador escribe la dirección `Dash/dashboard` | Tablero como hoy, sin tarjeta nueva | Nada |
| El JS de KPI falla | Igual que hoy; no se tocó | Igual que hoy |

---

## 5. Hallazgos que cambian el plan

### 🔴 F1 — El `Contexto` no cae de forma segura (bloquea ADM-UC-218)

`Contexto::pedir()` usa `REST->callAPI`. Ante un fallo de conexión, `REST.php:117-123` hace
`trigger_error(E_USER_ERROR)`, que CodeIgniter atiende con su manejador de errores y corta la
petición. No es una `Exception`: el `try/catch` actual no la atrapa.

**Qué hacer (Tarea 10):** reemplazar en `Contexto` la llamada a `REST` por un cliente HTTP propio
con timeout corto y que devuelva `null` ante cualquier fallo, igual que
`Dashs::obtenerMenuResuelto()` (cURL 2/3 s). Alternativa más invasiva: cambiar `REST::callAPI`
para que no aborte; **no se recomienda** porque afecta a todo Tools.

**Sin esto no se puede afirmar que el tablero "se ve exactamente como hoy".** Es el punto que más
importa de esta puerta.

### 🔴 F2 — `plan.editar` no permite saber si la edición fue restrictiva

La función `seg.plan_guardar` audita (`REQ-005-catalogo-y-planes.sql:153-155`):

```json
{"nombre": "...", "gratuito": ..., "base": ...}
```

**No guarda** `tope_usuarios` ni `cuota_mcp`, y tampoco los valores anteriores. Con esas filas no
se puede calcular el aviso "El plan <plan> ahora permite <M> usuarios" / "<M> consultas de IA por
<período>" que pide ADM-UC-216.

Opciones:

| Opción | Qué implica | Recomendación |
|---|---|---|
| A. Agregar al detalle de `plan.editar` los valores anteriores y nuevos de tope/cuota | Cambio **aditivo** en una función existente; las filas viejas no lo tienen; el aviso solo puede mostrarse desde el despliegue en adelante | **Recomendada** si el aviso es indispensable |
| B. Sacar el aviso "plan restringido" de REQ-013 | Se pierde una parte de ADM-UC-216; el resto del Inicio sigue | Válida si se prefiere no tocar la auditoría de REQ-005 |
| C. Tabla de historial de planes | Más trabajo y otro requerimiento | No para este |

Esto es **funcional**: cambia el contenido de la auditoría y lo que ve el administrador. Necesita
decisión de Rodolfo antes de la Tarea 6.

### 🔴 F3 — `plan.funcionalidad.quitar` no guarda cuántas empresas afectó

El detalle de la fila es solo `{"plan_id": ...}` (`REQ-005-catalogo-y-planes.sql:317-319`).
ADM-UC-210 espera que la fila diga "cuántas empresas afectó". Se puede calcular **hoy** contando
las empresas con ese `plan_id`, pero no es el número histórico: si después cambian de plan, el
dato deja de ser el de la acción. Opciones: (a) mostrar "empresas con el plan hoy" y ajustar el
texto, (b) agregar el conteo al detalle al momento de quitar, (c) aflojar la validación de la
prueba. Necesita decisión de Rodolfo (Tarea 3).

### 🟡 F4 — Falta la tarea de pantalla para "Último acceso" por empresa

El plan asigna a la Tarea 4 solo el DataService (`traz-tools`). Pero ADM-UC-213 también pide que
el Portal muestre el último acceso **a esa empresa**; hoy `views/portal_usuarios.php:183` usa
`$p->last_login` (el de toda la plataforma). La Tarea 4 tiene que incluir el cambio de esa vista
en `traz-comp-adm`, o el plan debe agregar una tarea explícita. Si no, la prueba de ADM-UC-213
va a fallar aunque el recurso esté bien.

### 🟡 F5 — La afirmación "ninguna prueba mira el tablero" es falsa

`MAN-UC-042.indicadores.spec.ts` abre `Dash/dashboard`, toca "Comenzar" si está visible y espera
`#tz-kpis-wrap` con las cuatro cajas de mantenimiento. La tarjeta nueva va **arriba** de los KPI
y no debe tapar ni cambiar ese comportamiento. Hay que corregir la fila "Pruebas DocTest a
actualizar" del requerimiento/plan y sumar MAN-UC-042 a la regresión de la Tarea 10.

### 🟡 F6 — Las líneas del plan están desactualizadas

El plan cita `dashboard()` 57-97, `index()` 18-48, `tipo_suscripcion` en 88-90 y
`Admin.php:497`; hoy son 157-198, 18-83, 188-191 y 498. No cambia el análisis, pero la Tarea 10
no puede guiarse por esos números. En este documento van los reales.

### 🟡 F7 — `plan.funcionalidad.quitar` y el plan actual

La Actividad del Portal tiene que mostrar las restricciones del **plan que la empresa tiene hoy**
(`plan.funcionalidad.quitar` y `plan.editar` restrictivo, filas con `empr_id` nulo). Es factible
unirlas por `detalle->>'plan_id'` contra el `plan_id` actual de la empresa, pero si la empresa
cambió de plan esas filas viejas dejan de mostrarse. Es coherente con el supuesto del
requerimiento ("las del plan que la empresa tiene hoy"); se deja escrito para que no se lea como
pérdida de datos.

### 🟡 F8 — `actividad` ya se pasa a la vista pero no se dibuja

`Dash::dashboard():191` arma `$data['actividad']` con `dashboard_actividad`, pero
`admin_dashboard.php` no lo usa. Reemplazarlo por datos reales no cambia nada visual: la lista de
"Últimos movimientos" es **una sección nueva**. No hay regresión que temer por ese lado, pero
tampoco sirve como base para la prueba.

### 🟡 F9 — `REST` y el registro de accesos

Mismo problema que F1: el POST de `/acceso` no puede usar `REST::callAPI` porque un timeout
cortaría el ingreso. Va con cURL directo y timeout corto (§3.1).

### 🟢 F10 — Índices de `seg.auditoria` y transacción

La Tarea 2 propone correr el script en una transacción. `CREATE INDEX CONCURRENTLY` **no puede**
ir dentro de una transacción. En DEV, con la tabla chica, alcanza con `CREATE INDEX` normal. Para
producción, si el volumen es alto, hay que decidir si se corre `CONCURRENTLY` fuera de transacción
o se acepta el bloqueo breve. Queda para la Tarea 2, no bloquea esta.

---

## 6. Supuestos de las dudas — cierre contra el código

Los 28 supuestos del plan, revisados uno por uno. "Confirmado" significa que el código real
permite hacerlo como está escrito; "Ajustado" significa que hay que corregir el supuesto.

| Caso | Duda / supuesto | Veredicto | Evidencia o ajuste |
|---|---|---|---|
| 210 | Filtro persona = `quien` o `identificador` = correo | Confirmado | `seg.auditoria` tiene las dos columnas; la consulta puede usar `lower()` en ambas |
| 210 | `empresa.suspender` (no `bloquear`) | Confirmado | `Consola.php:1299` audita `empresa.suspender` |
| 210 | Dos campos Desde/Hasta vacíos | Confirmado | No hay nada que cambie en la base; el filtro es del recurso nuevo |
| 210 | Exportación sin tope | Confirmado | Como REQ-008; anotar el riesgo de memoria en la Tarea 7 |
| 211 | Acciones de sistema con `quien = 'sistema'` | **Ajustado** | El proceso diario audita con `quien = 'proceso'` (`Procesos.php:94`), no `'sistema'`. La Actividad tiene que mostrar "Trazalog" para `proceso` (y para cualquier `quien` sin correo) |
| 211 | La prueba recorre solo lo construido y lista lo que falta | Confirmado | Se puede derivar del catálogo y de las acciones auditadas |
| 212 | "Más usado" = "—" | Confirmado | No hay registro por opción; no se inventa |
| 212 | Usuarios activos = los que entraron en el mes | Confirmado | Sale de `seg.accesos` (`email` distinto) |
| 212 | IA = consumido en el mes; cuota del período actual solo para el mes actual | Confirmado, depende de REQ-011 | Mientras REQ-011 no esté desplegado, "—" |
| 213 | Registrar en `Dash::index()` | Confirmado | Es el único punto común después del ingreso y del cambio de empresa (`perfil.php:167` recarga) |
| 213 | Último acceso por empresa, con `last_login` de respaldo | Confirmado | `getEmpresaPersonas` ya devuelve `last_login`; se agrega una clave nueva |
| 213 | Se guardan 5 años | Confirmado como política | No hay purga implementada; queda fuera de REQ-013 |
| 214 | Restricciones sin empresa = las del plan actual | Confirmado con F2/F7 | Se unen por `detalle->>'plan_id'`; el aviso "plan restringido" depende de F2 |
| 214 | No ve `perfil.password`, variables ni catálogo | Confirmado | Se filtra por prefijo de acción en el recurso |
| 214 | "Trazalog" en vez del correo | Confirmado con borde | Se resuelve por `seg.users.superusuario` actual; si un superusuario se desmarca, sus filas viejas podrían mostrar el correo. Aceptado |
| 215 | Pedido pendiente debajo de la tarjeta Plan | Confirmado | Es una línea más en la tarjeta; no cambia el layout de tres tarjetas |
| 215 | "Cargas masivas" solo con REQ-014 | Confirmado | No se dibuja ahora |
| 215 | "Sumar solo lo nuevo": no repetir usuarios ni KPI | Confirmado | El Inicio no muestra KPIs; "Usuarios generados" queda en el tablero |
| 216 | Vencimiento y plan vencido en el Inicio; tope no | Confirmado | El tope ya lo dice la tarjeta Lugares |
| 216 | Sin descartar avisos; se van a los 30 días o al resolverse | Confirmado | No hay tabla de descartes ni acción de usuario |
| 216 | Los tres avisos (restricción, cuota, tope) | **Parcial** | Tope: sí. Restricción: depende de F2. Cuota: depende de REQ-011 |
| 216 | Antelación de vencimiento 7 días | Confirmado | `aviso_vencimiento_dias = 7` (`REQ-008-consola-empresas.sql:20-22`) |
| 217 | Tarjeta a todo el ancho entre el saludo y las tres cajas | Confirmado | Maqueta `tools-barra-superior.html:71-78`; en la vista va entre `.tz-hero` y `.tz-metrics` |
| 217 | Aterrizaje vs Contexto: aceptar hasta ADM-UC-032 | Confirmado | No se toca `Dashs::esAdminEmpresa()` |
| 217 | "Usuarios generados" vs "Lugares": dejar como está | Confirmado | No se toca la caja 128-133 |
| 218 | Códigos de módulo del catálogo; config solo colores/nombres | Confirmado con detalle | Los módulos salen de `seg.planes_funcionalidades`; si el código no está en `dashboard_modulos`, se dibuja gris con su nombre |
| 218 | Empresa sin funcionalidades activas: los tres de siempre | Confirmado | Respaldo `$cfg['dashboard_modulos']` |
| 218 | Línea de tiempo: 5 últimas acciones, no por módulo | Confirmado | Recurso nuevo con `limite=5`; la vista no la dibuja hoy (F8) |

---

## 7. Decisiones técnicas tomadas en esta tarea (para revisión de Pablo)

Son menores: no cambian lo que ve el usuario ni el modelo de negocio. Quedan acá para que Pablo
las revise al final.

1. **Clave de sesión `adm_accesos` como array de `empr_id`.** Evita duplicados por recarga y
   respeta "una vez por sesión y empresa". No se guarda la fecha en sesión.
2. **Timeouts del POST de acceso: 2 s de conexión / 3 s totales, sin reintentos.** Es el mismo
   criterio que el menú resuelto. Si se prefiere no demorar el ingreso, se puede bajar a 1/2 s;
   se mide en DEMO.
3. **El registro de accesos no usa `REST`.** cURL directo para que un fallo no corte la página.
4. **El registro solo corre si el módulo está montado.** Mismo control que `adm_contexto()`.
5. **El `Contexto` completo solo se pide para administradores.** Un no administrador no dispara
   `/resumen` ni `/avisos`.
6. **La tarjeta va entre `.tz-hero` y `.tz-metrics`.** "Últimos movimientos", después de las tres
   cajas y antes de los KPI, para no mezclar control con indicadores.
7. **Sin refresco automático.** Se dibuja una vez, como hoy.
8. **La caída se decide por `es_admin` + `plan` no vacío.** Si falta cualquiera de los dos, se
   dibuja el HTML de hoy; no se muestran tarjetas a medias.
9. **No se reutiliza `GET /consola/empresa/{id}/auditoria`.** Es de REQ-008, limitado a 30 filas;
   el recurso nuevo es otro y no se toca el existente.
10. **No se toca `REST::callAPI`.** El arreglo va en `Contexto` y en el registro de accesos.

---

## 8. Prueba de esta tarea y regresión

Esta tarea **no tiene una prueba ejecutable propia**: es un documento de puerta y su verificación
es la aprobación de Rodolfo. Las pruebas E2E de ADM-UC-210 a 218 están planificadas en la
Tarea 11, y no se pueden escribir antes de que existan las pantallas y los recursos.

Lo que sí corresponde correr ahora y en la Tarea 10:

- **Ahora:** `npm run doctest -- --entorno local` (regresión). No hay pruebas nuevas en la rama;
  sirve para dejar registrado el estado del ambiente antes de tocar el núcleo.
- **Tarea 10:** la misma corrida, más `MAN-UC-042` (tablero) y las nuevas ADM-UC-217/218. La
  prueba de la caída (ADM-UC-218, "El Contexto no responde") necesita el arreglo F1; si no, va a
  fallar por la página de error, no por el tablero.
- **Prueba manual mínima al terminar la Tarea 10:** con el `ADMDataService` detenido, entrar a
  Tools como administrador y comprobar que se ve el tablero de hoy; después levantarlo y
  comprobar la tarjeta nueva.

### Corrida de referencia del 2026-12-09 (Tarea 1)

```
cd doctest
npm run doctest -- --entorno local
```

**Resultado: rojo en el arranque, sin llegar a ejecutar pruebas.** El `globalSetup` no pudo
iniciar sesión con la empresa 1:

```
Error: No se pudo iniciar sesión con la empresa1 (a.d.mind.o.ctest@gmail.com / DocTest Ciclo 2611111928):
Error de inicio de sesión en BPM.
   at ..\fixtures\auth.ts:102
   at globalSetup (C:\xampp\htdocs\traz-tools\doctest\tests\e2e\global-setup.ts:41:7)
❌ Set de regresión (55 s)
Informe 2026-12-09_0925_regresion_local
```

**Causa verificada:** la pila local está caída. El 2026-12-09, con Apache (puerto 80) arriba,
estaban cerrados:

| Servicio | Puerto | Estado |
|---|---|---|
| WSO2 MI / API (`HOST`) | localhost:8290 | cerrado |
| Bonita (BPM) | 10.142.0.13:8080 | inalcanzable |
| PostgreSQL de Tools | 5432 | cerrado |
| MySQL de AssetPlanner | 3306 | cerrado |

No es una falla del cambio (esta tarea solo agrega este documento). **La corrida queda pendiente
para cuando la pila local esté levantada** (WSO2 MI, Bonita y las bases). El informe de la corrida
quedó en `doctest/corridas/.locales/2026-12-09_0925_regresion_local/`.

---

## 9. Conclusión

- El cambio de vista es **aditivo y con caída clara**, siempre que se arregle el `Contexto`
  (F1). Sin ese arreglo, la caída prometida no existe.
- El registro de accesos es de bajo riesgo si se hace con cURL directo, timeout corto y
  deduplicación por sesión.
- Los dos avisos que dependen de la auditoría de planes (F2 y F3) **no se pueden implementar como
  están escritos** con los datos actuales. Necesitan una decisión funcional de Rodolfo.
- El plan tiene que corregir: las líneas de código, la afirmación sobre DocTest (MAN-UC-042) y la
  falta de la tarea de pantalla de "Último acceso" (F4).

**Con la aprobación de Rodolfo y la resolución de F1/F2/F3, quedan habilitadas las Tareas 3 y 10.**
