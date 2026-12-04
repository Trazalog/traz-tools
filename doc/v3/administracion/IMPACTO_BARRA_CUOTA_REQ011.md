# Análisis de impacto — indicador de cuota en la barra de Tools (REQ-011)

| Campo | Valor |
|---|---|
| Tarea | REQ-011 · Tarea 1 (análisis de impacto, núcleo) + contrato con el frente del agente |
| Fecha | 2026-12-04 |
| Aprueba | Rodolfo (puerta 🔴 antes de tocar `perfil.php`); el contrato se cierra con el frente del agente |
| Pide | Agregar "🤖 <consumidas>/<total>" al lado de "🏢 Mi empresa" en la barra superior de Tools, solo administradores |

Este documento responde lo que pide la Tarea 1 del plan: qué cambia en la barra, qué se rompe si el
Contexto no responde, cuánto suma al tiempo de carga y qué pruebas aplican. Además deja redactado el
**contrato con el frente del agente** (sección 6), que Rodolfo cierra con el frente antes de construir el
servicio `POST /cuota/consumir`.

> El inventario completo de la barra (dónde vive `perfil.php`, las 4 copias de submódulos que **no** se
> dibujan) ya está en [`doc/v3/administracion/IMPACTO_BARRA_TOOLS.md`](IMPACTO_BARRA_TOOLS.md) (REQ-004).
> Este documento lo reusa y no lo repite.

---

## 1. Qué cambia

| Lugar | Cambio |
|---|---|
| `application/views/layout/perfil.php` (compartido) | Dentro del `if (es_admin)` (hoy línea 82), un `<li class="nav-item">` nuevo con "🤖 <N>/<M>" (o "🤖 <N>" si ilimitado), `data-testid="adm-tools-cuota"`, que lleva a Uso de IA del Portal. No se toca el resto de la barra |
| `traz-comp-adm/models/Contexto.php` | `obtener()` suma una clave `cuota` (consumidas, cuota + bonificación o ilimitado / sin IA, período "esta semana"/"este mes" y estado). Solo se pide si `es_admin` |
| `application/controllers/Dash.php` | **No cambia**: ya pide el Contexto desde REQ-004 y lo pasa como `$adm_contexto` |
| Las 4 copias de `perfil.php` en submódulos (`traz-comp-pan`, `traz-prod-trazasoft`, `traz-tools-resi`, `traz-comp-tareasestandar`) | **No cambian**: no se dibujan (ver `IMPACTO_BARRA_TOOLS.md` §2) y no muestran el indicador |

## 2. Cómo está hoy (verificado contra el código real)

1. `Contexto::obtener()` (`models/Contexto.php` líneas 40-47) devuelve hoy
   `empr_id, empresa, es_admin, es_super, url_portal, url_consola`. Le falta `cuota`. Todo lo que pide lo
   resuelve con `try/catch` + fallback "no admin / no super" (nunca un error visible).
2. `Dash.php::index()` (global) ya pide el Contexto y lo pasa a la vista como `$adm_contexto` (REQ-004).
3. `perfil.php` (líneas 82-91) muestra "🏢 Mi empresa" si `es_admin` y "🔑 Consola" si `es_super`. El
   indicador se agrega **dentro del mismo bloque `es_admin`**, como un `<li>` más.
4. La cuota del período se lee de un recurso **nuevo** de `ADMDataService`:
   `GET /empresa/{empr_id}/cuota` (Tarea 4 del plan). Hoy no existe; el Contexto lo pedirá igual que pide
   `es_admin` y `es_super`.

## 3. Quién lo consume

- La barra superior de **todas** las pantallas de Tools (la compartida, la única que se dibuja).
- **Solo administradores** de la empresa activa: el indicador va dentro del `if (es_admin)` y además el
  Contexto no trae `cuota` para otros perfiles.
- Las pantallas de módulo abiertas por AJAX usan la barra que trajo la página principal; no hay un punto
  nuevo de carga.

## 4. Qué se rompe si falla, y cómo se protege

| Si pasa esto | Efecto | Protección |
|---|---|---|
| El Contexto tarda o el DataService no responde al pedir `cuota` | La barra tarda o se ve mal en **todas** las pantallas | El pedido de `cuota` va dentro de `obtener()` con `try/catch`: si falla o no trae `cuota`, el indicador **no aparece** y el resto de la barra queda igual (regla 11 del requerimiento). Nunca un fatal |
| El Contexto deja de responder del todo | Botones "Mi empresa"/"Consola" tampoco aparecen | Es el fallback que ya tiene REQ-004 (`es_admin=false`, `es_super=false`): el tablero carga igual |
| El indicador suma latencia al tablero | Carga más lenta en todas las pantallas | Se mide en la copia de DEMO (Tarea 8). Si el pedido de cuota suma más de ½ s al total, se cachea el `cuota` en sesión hasta 60 s (mismo criterio que `IMPACTO_BARRA_TOOLS.md` §4) |
| Se muestra la cuota a quien no debe | Exposición de datos de la empresa | Solo dentro del `if (es_admin)`; la empresa sale de la sesión |

## 5. Pruebas

- **ADM-UC-175**: administrador ve "🤖 21/30"; usuario común no ve el indicador ni "Mi empresa"; con el
  Contexto caído la barra queda como hoy; ilimitado muestra solo lo consumido; mensual muestra "este mes".
- **DocTest `regresion`** en verde (las pantallas de Tools siguen cargando con la misma barra).

## 6. Contrato con el frente del agente (para cerrar antes de construir)

El módulo entrega el servicio `ADMDataService POST /cuota/consumir` construido y probado; el frente del
agente lo engancha en WSO2 (Gateway / secuencia común del MI). Contrato propuesto (del requerimiento,
sección "Derivación al frente del agente", con las dos dudas ya resueltas):

| # | Qué | Detalle |
|---|---|---|
| 1 | Recurso | `ADMDataService POST /cuota/consumir` en el MI (red interna) |
| 2 | Entrada | `{"empr_id": "...", "email": "...", "herramienta": "man_get_equipos"}`, cuerpo envuelto como piden los DataServices de MI para POST (`_post_cuota_consumir`) |
| 3 | De dónde sale cada dato | `empr_id`: del JWT validado por el APIM (ADR-008; en el MI, de `X-JWT-Assertion` por `EmprIdFromHeader`, ADR-009). **Correo**: el frente agrega el mapeo del claim de la persona (sub o email del JWT de DNATO) en `X-JWT-Assertion`, igual que `empr_id`; sin correo, el servicio responde `sin_acceso`. Herramienta: el nombre de la `tools/call`. **Nunca** de parámetros de la herramienta (TAD-IDENT-01) |
| 4 | Salida | `{"resultado", "codigo_http", "mensaje", "accion", "restantes", "fin_periodo"}`; `resultado` ∈ `ok`, `sin_acceso`, `plan_vencido`, `fuera_plan`, `sin_ia`, `sin_cuota`. El DataService responde siempre 200; el Gateway usa `codigo_http` para la respuesta al cliente |
| 5 | Cuándo | Antes de **cada** `tools/call`; si `resultado` no es `ok`, la herramienta **no** se ejecuta y el cliente recibe `mensaje` como error MCP |
| 6 | Tiempo | Objetivo menos de 50 ms (RNF-10), medido en la copia de DEMO |
| 7 | Freno técnico | El límite por minuto lo configura el frente en WSO2 como protección (D-03); no es la cuota de negocio |
| 8 | Si el servicio no responde | El portero de WSO2 **frena** la consulta con "No pudimos verificar tu cuota de IA. Probá de nuevo en un rato." (no deja pasar) |
| 9 | Prueba | El módulo entrega las pruebas del servicio (ADM-UC-170, ADM-UC-171) con pedidos directos al recurso; el frente prueba punta a punta con un cliente MCP (CP-80 a 83, 88 desde Claude) |
| 10 | Herramientas | Cada herramienta del facade tiene que estar en el catálogo (módulo `MCP`, REQ-005, M-2); una que no esté se rechaza como `fuera_plan` |

## 7. Conclusión

El cambio es **acotado y aditivo**: un `<li>` nuevo en el bloque `es_admin` de la barra compartida y una
clave nueva (`cuota`) en el Contexto, con el fallback que ya existe. No se toca `Dash.php`, ni las copias
de submódulos, ni la identidad del agente (el JWT lo sigue emitiendo DNATO y lo valida el APIM). El riesgo
real es **de latencia/falla en la barra de todas las pantallas**, y se cubre con el fallback "sin `cuota` =
sin indicador" (regla 11). El freno en WSO2 queda fuera de este requerimiento: lo hace el frente del agente
con el contrato de la sección 6.
