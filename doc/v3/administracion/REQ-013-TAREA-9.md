# REQ-013 · Tarea 9 — Portal: Inicio + avisos

> **Estado:** implementada el 2026-12-09, **sin commit** (lo decide Pablo). Corresponde a la
> Tarea 9 del plan (`requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md`).
>
> Este documento deja escritas las **decisiones menores** que tomó el agente al programar la
> pantalla, para que Pablo y Rodolfo las revisen. No reemplaza al plan ni al requerimiento.

## Qué se agregó

Todo en el submódulo **`traz-comp-adm`**; los recursos de datos ya estaban en la Tarea 6.

| Archivo | Qué |
|---|---|
| `models/Contexto.php` | `obtener('completo')`: suma `plan`, `lugares`, `pedido`, `cuota` y `avisos` solo para administradores. `obtener()` sin argumentos sigue siendo el modo liviano de la barra de Tools. |
| `controllers/Portal.php` | `inicio()` arma la pantalla con el Contexto completo y esconde el aviso "tope alcanzado"; `reenviar()` reenvía la invitación de un aviso. |
| `views/portal.php` | Encabezado, tres tarjetas, pedido pendiente, "Requiere tu atención" y accesos, con todos los `data-testid`. |
| `views/portal_usuarios.php` | `id="adm-invitar-form"` para que "👥 Invitar usuario" caiga en el formulario. |
| `doctest/tests/e2e/pages/adm/InicioPortalPage.ts` | Page object nuevo. |
| `doctest/tests/e2e/specs/adm/ADM-UC-215-216.inicio-avisos.spec.ts` | 6 pruebas de contrato nuevas (corren sin pila) y 7 funcionales (necesitan la pila). |

## La pantalla

- **"Hola, <nombre>"** y la explicación "Lo que tenés que controlar de <empresa>. Los indicadores
  de operación (KPIs) siguen en el tablero de Tools." (`adm-inicio`).
- **Botones** "📊 Tablero de Tools" (vuelve a Tools con la misma sesión) y "👥 Invitar usuario"
  (abre Usuarios en el formulario de invitar de REQ-007).
- **Tarjeta Plan**: `<ícono> <plan>`, "<tope> usuarios · <cuota> consultas de IA por <período>",
  "Ver planes →" y, si hay, "⏳ Pediste pasar al plan <plan>" debajo.
- **Tarjeta Lugares**: "<usados> de <tope>" con barra, "Tope alcanzado" o "Te quedan K", y
  "· N invitación(es) sin aceptar".
- **Tarjeta IA**: "<consumidas> de <total>" y "Se renueva el <día> <fecha> 00:00"; ilimitado
  muestra "· sin tope"; un plan sin IA muestra "Tu plan no incluye IA".
- **Requiere tu atención**: un renglón por aviso con su acción; al pie "Nada más por ahora. Los
  avisos salen de la actividad de los últimos 30 días."; sin avisos, "No hay nada que requiera tu
  atención."
- **Accesos**: Usuarios y accesos, Menús por rol o persona, Funcionalidades activas y Actividad de
  la empresa.
- **No hay KPIs de operación** en ninguna parte del Inicio.

## Decisiones menores tomadas (para revisar)

1. **El Contexto ampliado se implementó en esta tarea**, como dice el encabezado de la Tarea 9.
   La Tarea 10 lo reutiliza para el tablero de Tools y solo agrega la tarjeta y el registro de
   accesos. El modo liviano (`obtener()`) no cambia: la barra de Tools se ve igual.
2. **Los avisos de estado se arman en el Contexto con el resumen** (plan vencido, vencimiento
   próximo, cuota agotada y tope alcanzado); el recurso `/avisos` trae solo los que salen de la
   actividad (funcionalidad quitada, plan editado e invitación). Así el requerimiento cumple "un
   solo cálculo en el módulo".
3. **"Tope alcanzado" se arma pero no se muestra en el Inicio**: ya lo dice la tarjeta Lugares. El
   tablero de Tools sí lo va a mostrar como aviso crítico (Tarea 10).
4. **El aviso de plan restringido no puede afirmar que fue una baja (F2 del impacto).** La
   auditoría de REQ-005 no guarda los valores anteriores ni si la edición fue restrictiva. Se
   muestra lo que el plan permite **hoy**: "El plan X ahora permite N usuarios y M consultas de IA
   por <período>". Sigue pendiente la decisión funcional de Rodolfo.
5. **Cuatro accesos, no cinco.** "Cargas masivas" de la maqueta es REQ-014 y todavía no existe; no
   se inventa el enlace. Cuando llegue, se suma con `adm-inicio-acceso-cargas`.
6. **La tarjeta de IA muestra "—" mientras REQ-011 no esté desplegado.** Sin período de cuota en
   curso no hay consumidas que mostrar; mostrar 0 de 30 inventaría un consumo. La consulta ya está
   lista para cuando REQ-011 escriba períodos y consumos.
7. **"Ver uso de IA" apunta a Plan** (`portal/plan`): este requerimiento no agrega una pantalla de
   Uso de IA. Es el lugar más cercano donde se ve el plan y su cuota.
8. **Reenviar usa la misma alta de Usuarios (REQ-007).** El botón es un POST a
   `portal/reenviar` con el `adm_token` de la sesión; llama a `Membresias::reenviar()` y vuelve al
   Inicio con el mensaje. Si falla, lo registra y avisa en pantalla.
9. **"👥 Invitar usuario" lleva a Usuarios con el formulario enfocado** (`#adm-invitar-form`). Si
   la empresa llegó al tope, el formulario no se dibuja (REQ-007) y el enlace cae igual en la
   pantalla de Usuarios.
10. **Si el resumen no responde**, las tres tarjetas dicen "—" y aparece "No pudimos cargar los
    datos de tu plan. Probá de nuevo en un rato."; los accesos siguen funcionando (ADM-UC-215).
11. **Si fallan los avisos de actividad pero el resumen responde**, se muestran igual los avisos de
    estado (vencimiento, cuota) y queda una línea en el log. Es preferible avisar de lo urgente a
    vaciar la pantalla. *Supuesto mío, de sentido común.*
12. **Empresa sin plan**: la tarjeta Plan dice "Tu empresa todavía no tiene un plan asignado" con
    "Ver planes →"; Lugares muestra los usados "· sin tope" y la IA como ilimitada.
13. **El reenvío reinicia la fecha de vencimiento del aviso**, porque el recurso toma la última
    invitación sin usar; al volver al Inicio la fecha nueva se ve sola.

## Pruebas DocTest

**Contrato (corren sin pila, 6/6 en verde):**

- publica todos los `data-testid` del requerimiento;
- muestra los textos de la maqueta y no KPIs de operación;
- los accesos son los cuatro existentes (Cargas masivas queda para REQ-014);
- el Contexto completo usa la empresa de la sesión y los recursos de resumen y avisos;
- el Contexto arma los siete avisos y no inventa la cuota sin REQ-011;
- "Reenviar" usa la misma alta de Usuarios y viaja con el código de la sesión.

**Funcionales (escritas, necesitan Apache + MI + BPM):**

- el administrador ve el Inicio de su empresa, sin KPIs;
- la tarjeta Plan muestra plan, tope y "Ver planes";
- la tarjeta Lugares dice el tope o cuántos quedan;
- la tarjeta de IA distingue cuota, sin tope, sin IA y sin período;
- "Requiere tu atención" muestra los avisos con su tipo y el pie, y no repite "tope alcanzado";
- "Invitar usuario" abre Usuarios con el formulario;
- un usuario que no es administrador no entra.

Las 12 pruebas de contrato de la Tarea 6 también se corrieron: **12/12 en verde**.

## Cómo se verificó

- `php -l` de los cuatro archivos PHP tocados: **sin errores**.
- Revisión manual de PHP 5.6 (sin `??`, `<=>`, tipos de retorno ni tipos escalares): **limpia**.
  `phpcs` no está instalado en esta máquina (mismo límite que la Tarea 8).
- Render de `views/portal.php` con datos de ejemplo (arnés PHP fuera del repo): **sin errores**,
  con los `data-testid` y los textos esperados (tarjetas, tope alcanzado, invitación y reenvío,
  pedido pendiente y pie).
- Pruebas de contrato: **6/6** nuevas y **12/12** de la Tarea 6.
- `npm run typecheck`: **sin errores**.
- `npm run validate:catalog`: **213 casos, 0 problemas**.
- **`npm run doctest -- --entorno local`: ROJO antes de los tests**, en el ingreso:
  `No se pudo iniciar sesión con la empresa1 ...: Error de inicio de sesión en BPM.` Es la pila
  local caída (MI en `localhost:8290` no responde y BPM tampoco), el riesgo ya anotado en el plan.

## Pendiente / límites

- **No se pudieron correr las pruebas funcionales de la pantalla ni los `curl` por HTTP**: el MI
  local y BPM no están levantados. Quedan escritas y listas para cuando la pila esté arriba.
- **`phpcs` no está instalado**: la revisión de PHP 5.6 fue manual y con `php -l`.
- La comparación visual fina contra `inicio-admin.html` (anchos, tipografías) queda para cuando se
  levante la pila; la estructura, los textos y los `data-testid` se validaron con el render.
- La pieza de cuota queda con "—" hasta REQ-011 "Hecho"; el resto de los avisos funciona con lo
  que ya existe en DEV.
- El aviso de plan restringido sigue limitado por F2 (la auditoría no distingue una baja de tope).
