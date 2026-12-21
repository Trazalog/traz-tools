<?php defined('BASEPATH') or exit('No direct script access allowed'); ?>
<!--
  Panel de Quirqui, el Asistente (AGENTE-AS-01), y de Kuntur, el Coach.

  Va en el layout (layout/Admin.php), no en el #content: acompaña al usuario
  en TODAS las pantallas de Tools. Con cada pregunta manda la ruta de la
  pantalla actual (la variable global `site` de lib/props/navegacion.js), y
  el orquestador le da al modelo lo que se hace ahí, sacado de los casos de uso
  de DocTest.

  Quién lo ve: el layout lo incluye solo si el usuario tiene en su menú el ítem
  del agente (seg.menues). Mostrarlo a todos es una decisión comercial — los
  agentes son una suscripción — y no se toma acá.

  KUNTUR (AGENTE-CO-01, CO-03): si la lista de agentes (que filtra la API por
  rol, R1) trae al Coach, aparecen dos pestañas. Kuntur propone metas como
  tarjetas; "Cargar meta" la graba el administrador con su sesión en
  index.php/Objetivos/guardar, que vuelve a verificar que es administrador.

  CARGAS (ADR-A12): Kuntur puede proponer grabar datos de configuración
  (depósitos, unidades, menús...). Llegan como tarjeta en propuestas_carga;
  "Cargar" manda SOLO el id y el orquestador ejecuta lo que quedó guardado,
  con el token del administrador.

  CONFIGURACIÓN (AGENTE-CO-02): la primera vez, Kuntur ofrece una entrevista
  corta (#agp-kuntur). Las preguntas y la tarjeta final vienen de la API
  (/kuntur/configuracion): acá solo se pintan. Nada queda guardado hasta
  "Confirmar". Debajo, lo que Kuntur está siguiendo, con "No insistas".

  AVISO DE MEDICIÓN: el texto de #agp-aviso es el que pidió el PM (D9 del plan)
  y está PENDIENTE DE REVISIÓN LEGAL (AGENTE-LEGAL-01). No cambiarlo sin esa
  revisión.
-->
<?php $this->load->view(AGE . 'avatar'); ?>

<div id="agp-boton" title="Preguntale a tu asistente"><span id="agp-boton-avatar"></span><span id="agp-contador"></span></div>
<div id="agp-globito" role="button" tabindex="0" hidden>¿Te ayudo con esta pantalla?</div>

<div id="agp-panel" aria-hidden="true">
  <div class="agp-borde" title="Arrastrá para cambiar el ancho"></div>
  <div class="agp-cabecera">
    <span id="agp-cab-avatar"></span>
    <div class="agp-titulo">
      <strong id="agp-nombre">Quirqui</strong>
      <small id="agp-rol">tu asistente</small>
    </div>
    <button type="button" class="agp-btn agp-letra" data-paso="-1" title="Letra más chica">A−</button>
    <button type="button" class="agp-btn agp-letra" data-paso="1" title="Letra más grande">A+</button>
    <button type="button" class="agp-btn agp-copiar-todo" title="Copiar la conversación (lo que se ve) como texto">📋</button>
    <button type="button" class="agp-btn agp-sonido" title="Sonidos">🔊</button>
    <button type="button" class="agp-btn agp-agrandar" title="Agrandar">⤢</button>
    <button type="button" class="agp-cerrar" title="Cerrar">&times;</button>
  </div>
  <div id="agp-sonido-cfg" hidden>
    <strong>Sonidos</strong>
    <label><input type="checkbox" data-sonido="abrir"> Al abrir y cerrar</label>
    <label><input type="checkbox" data-sonido="pensar"> Mientras piensa</label>
    <label><input type="checkbox" data-sonido="responder"> Al responder</label>
    <label><input type="checkbox" data-sonido="sugerencias"> Cuando llegan sugerencias</label>
  </div>
  <div id="agp-pestanias" hidden></div>

  <div id="agp-aviso-coach" hidden>
    Kuntur te acompaña como administrador: solo lo ves vos. Te propone metas; las cargás vos.
  </div>
  <div id="agp-aviso">
    Lo que hables con Quirqui se usa para medir indicadores de tu empresa.
    <a href="#" id="agp-que-se-mide">¿Qué se mide?</a>
    <div id="agp-detalle-medicion">
      Se registran tus consultas y las respuestas para mejorar el asistente. El administrador de
      tu empresa puede pedir indicadores de cumplimiento sobre el trabajo que cargás en Trazalog
      —por ejemplo, tareas cerradas en plazo—. Lo que conversás con Quirqui no se le muestra.
    </div>
  </div>

  <div id="agp-avisos"></div>
  <div id="agp-kuntur-caja" class="agp-plegable" hidden>
  <div class="agp-pleg-tit" role="button" tabindex="0">🦅 Lo que te propone Kuntur <span class="agp-pleg-n"></span> <span class="agp-pleg-flecha">▸</span></div>
  <div id="agp-kuntur" class="agp-pleg-cuerpo">
    <!-- El plan de acción va primero: es lo único que espera una decisión del administrador. -->
    <div id="agp-planes"></div>
    <div id="agp-config"></div>
    <div id="agp-seguimiento"></div>
    <div id="agp-mediciones"></div>
    <div id="agp-aprendizajes"></div>
    <div id="agp-funciones"></div>
  </div>
  </div>
  <div id="agp-sug" class="agp-plegable" hidden>
    <div class="agp-pleg-tit" role="button" tabindex="0">💡 Sugerencias <span class="agp-pleg-n"></span> <span class="agp-pleg-flecha">▸</span></div>
    <div id="agp-propuestas" class="agp-pleg-cuerpo"></div>
  </div>
  <!-- Qué pasó con las sugerencias: nunca queda en silencio (H-77). -->
  <div id="agp-sug-estado" role="status" aria-live="polite" hidden></div>

  <div id="agp-conversacion">
    <!-- Lo hablado antes se ve siempre, también al recargar o cambiar de pantalla
         (pedido del PM 2026-12-14). Viene de /historial, de a tandas. -->
    <div id="agp-hist-barra" hidden>
      <a href="#" class="agp-hist-mas" role="button">⬆ Cargar mensajes anteriores</a>
      <span class="agp-hist-estado" role="status" aria-live="polite"></span>
    </div>
    <div id="agp-historial"></div>
    <div class="agp-bienvenida" data-agente="asistente">
      Preguntame qué se hace en esta pantalla, o lo que necesites de mantenimiento y almacenes.
    </div>
    <div class="agp-bienvenida" data-agente="coach" hidden>
      Contame qué querés mejorar. Miro tus indicadores y te propongo metas: las cargás vos.
    </div>
  </div>

  <!-- El archivo adjunto, arriba de la caja: se suma con el + o arrastrándolo al chat (PM, 2026-12-16). -->
  <div id="agp-adjunto" role="status" aria-live="polite" hidden></div>
  <form id="agp-form" autocomplete="off">
    <button type="button" id="agp-adjuntar" title="Agregar un archivo" aria-label="Agregar un archivo" hidden>+</button>
    <input type="file" id="agp-archivo" accept=".xlsx,.csv" hidden>
    <input type="text" id="agp-pregunta" maxlength="4000" placeholder="Escribí tu pregunta...">
    <button type="submit" id="agp-enviar" title="Enviar">&#10148;</button>
  </form>
</div>

<!-- Va fuera de la caja del chat para no moverla al arrastrar. -->
<div id="agp-soltar" aria-hidden="true" hidden><span>📎 Soltá el archivo acá</span></div>

<!-- La ayuda se abre acá, al lado del panel, sin perder la pantalla (prueba del PM 2026-12-02). -->
<div id="agp-ayuda-ventana" hidden>
  <div class="agp-ayuda-cab">
    <strong>Ayuda</strong>
    <a class="agp-ayuda-afuera" target="_blank" title="Abrir en otra pestaña">Abrir aparte ↗</a>
    <button type="button" class="agp-cerrar agp-ayuda-cerrar" title="Cerrar la ayuda">&times;</button>
  </div>
  <iframe title="Ayuda de Tools"></iframe>
</div>

<style>
/* Por encima de las ventanas emergentes de Tools (Bootstrap usa 1040/1050): prueba del PM 2026-12-02, F09. */
#agp-boton { position: fixed; right: 22px; bottom: 22px; z-index: 1060; cursor: pointer; }
#agp-boton .tzag { box-shadow: 0 3px 10px rgba(0,0,0,.25); border-radius: 50%; }
/* Franja a la derecha, de alto completo, con ancho ajustable y "Agrandar" (prueba del PM 2026-12-02, F05/F13). */
/* Arranca debajo de la barra de Tools: nunca tapa el nombre del usuario ni su menú (PM, 2026-12-16). */
#agp-panel { position: fixed; top: var(--agp-arriba, 50px); right: 0; bottom: 0; width: 520px; max-width: 100%;
             z-index: 1061; background: #fff; box-shadow: -4px 0 18px rgba(0,0,0,.2); display: none;
             flex-direction: column; overflow: hidden; }
/* Con un menú de la barra abierto (usuario, avisos), la barra va por encima del chat. */
.main-header.agp-menu-abierto { z-index: 1063; }
#agp-panel.amplio { width: min(960px, 100%) !important; }
/* Entrevista inicial obligatoria (D-107): una empresa nueva no usa Tools hasta
   contestarla. Tools queda de fondo, en gris y borroso, y Kuntur aparece en una
   ventana al centro que no se cierra (prueba del PM 2026-12-08: con el panel a
   pantalla completa «se pierde que estamos en Tools»). */
#agp-bloqueo { position: fixed; inset: 0; z-index: 1060; background: rgba(30,40,50,.35);
               -webkit-backdrop-filter: blur(5px) grayscale(.7); backdrop-filter: blur(5px) grayscale(.7); }
body.agp-obligatoria { overflow: hidden; }
body.agp-obligatoria #agp-panel { top: 50%; left: 50%; right: auto; bottom: auto; transform: translate(-50%, -50%);
    width: min(720px, 94vw) !important; height: auto; max-height: 90vh; border-radius: 12px;
    min-height: min(440px, 90vh); box-shadow: 0 24px 70px rgba(0,0,0,.4); }
body.agp-obligatoria #agp-aviso, body.agp-obligatoria #agp-aviso-coach,
body.agp-obligatoria #agp-conversacion, body.agp-obligatoria #agp-avisos { display: none !important; }
body.agp-obligatoria #agp-kuntur-caja { flex: 1 1 auto; overflow-y: auto; border: 0; }
body.agp-obligatoria #agp-kuntur { padding: 4px 22px 18px; }
.agp-hola { display: flex; gap: 16px; align-items: flex-start; margin: 10px 0 14px; }
.agp-hola .tzag { width: 84px; height: 84px; flex: 0 0 auto; }
.agp-hola h3 { margin: 4px 0 8px; font-size: 1.35em; font-weight: 600; }
.agp-hola p { margin: 0 0 8px; line-height: 1.45; }
.agp-hola ul { margin: 0 0 8px; padding-left: 18px; line-height: 1.5; }
.agp-hola-pie { color: #666; font-size: .92em; }
.agp-hola-empezar { margin-top: 6px; padding: 8px 22px; border: 0; border-radius: 6px; background: #3c8dbc;
                    color: #fff; font-size: 1.05em; font-weight: 600; cursor: pointer; }
.agp-hola-empezar:hover { background: #357ca5; }
.agp-hola-empezar[disabled] { opacity: .6; cursor: default; }
body.agp-obligatoria.agp-presentando #agp-config, body.agp-presentando .agp-obligatoria-tit { display: none !important; }
.agp-hola ~ .agp-obligatoria-tit { display: none !important; } /* el saludo ya lo dice */
body.agp-obligatoria #agp-panel .agp-cerrar, body.agp-obligatoria #agp-panel .agp-agrandar,
body.agp-obligatoria #agp-panel .agp-borde, body.agp-obligatoria #agp-pestanias,
body.agp-obligatoria #agp-form, body.agp-obligatoria #agp-boton, body.agp-obligatoria #agp-globito,
body.agp-obligatoria .agp-cfg-luego, body.agp-obligatoria #agp-sug,
body.agp-obligatoria #agp-kuntur-caja .agp-pleg-tit,
body.agp-obligatoria #agp-kuntur > :not(#agp-config):not(.agp-obligatoria-tit):not(.agp-hola) { display: none !important; }
body.agp-obligatoria #agp-kuntur-caja .agp-pleg-cuerpo { display: block !important; max-height: none !important; }
.agp-obligatoria-tit { margin: 8px 0 12px; padding: 10px 12px; border-radius: 6px; background: #fff8e1;
                       border: 1px solid #f0d58a; font-size: 1.05em; }
.agp-cfg-otras { margin: 4px 0 8px; }
/* La entrevista obligatoria tiene diseño propio, no el del chat (pedido del PM 2026-12-14):
   sin la cabecera ni los botones del chat, una banda «Conozcamos tu empresa» con avance,
   la pregunta grande y las opciones como botones. */
body.agp-obligatoria #agp-panel .agp-cabecera { display: none !important; }
body.agp-obligatoria .agp-obligatoria-tit { display: flex; gap: 14px; align-items: center; margin: -4px -22px 22px;
    padding: 16px 22px; border: 0; border-radius: 0; background: linear-gradient(135deg, #1f3b57, #3c8dbc);
    color: #fff; font-size: 1em; }
.agp-onb-av .tzag { width: 52px; height: 52px; }
.agp-onb-txt { flex: 1; min-width: 0; }
.agp-onb-txt strong { display: block; font-size: 1.25em; }
.agp-onb-txt span { opacity: .88; font-size: .92em; }
.agp-onb-barra { height: 6px; margin-top: 9px; border-radius: 3px; background: rgba(255,255,255,.25); overflow: hidden; }
.agp-onb-barra i { display: block; height: 100%; width: 0; background: #ffd54f; transition: width .3s; }
body.agp-obligatoria .agp-cfg { border: 0; background: none; padding: 0 2px; font-size: 14px; }
body.agp-obligatoria .agp-cfg .agp-cfg-paso { font-size: 12px; font-weight: 600; letter-spacing: .05em;
    text-transform: uppercase; color: #3c8dbc; }
body.agp-obligatoria .agp-cfg > strong { font-size: 1.3em; line-height: 1.3; margin: 4px 0 6px; }
body.agp-obligatoria .agp-cfg .agp-cfg-para { font-size: 13px; margin: 0 0 14px; }
body.agp-obligatoria .agp-cfg .agp-opc { margin: 0 8px 8px 0; padding: 9px 16px; border-width: 2px; border-radius: 8px;
    font-size: 14px; }
body.agp-obligatoria .agp-cfg .agp-opc:hover { border-color: #3c8dbc; }
body.agp-obligatoria .agp-cfg input[type=text] { padding: 8px 10px; font-size: 14px; border-radius: 6px; }
body.agp-obligatoria .agp-cfg .agp-cfg-acciones { display: flex; justify-content: flex-end; gap: 10px; margin-top: 18px; }
body.agp-obligatoria .agp-cfg .agp-cfg-acciones a { margin: 0; padding: 9px 24px; border: 1px solid #3c8dbc; border-radius: 6px;
    background: #3c8dbc; color: #fff; font-weight: 600; text-decoration: none; }
body.agp-obligatoria .agp-cfg .agp-cfg-acciones a.agp-cfg-iniciar,
body.agp-obligatoria .agp-cfg .agp-cfg-acciones a.agp-cfg-atras { background: #fff; color: #3c8dbc; }
body.agp-obligatoria .agp-cfg .agp-cfg-acciones a.agp-cfg-atras { margin-right: auto; }
.agp-borde { position: absolute; left: 0; top: 0; bottom: 0; width: 6px; cursor: col-resize; z-index: 2; }
.agp-borde:hover { background: rgba(60,141,188,.25); }
.agp-btn { border: 0; background: none; font-size: 16px; color: #888; cursor: pointer; padding: 0 4px; }
.agp-btn:hover, .agp-cerrar:hover { color: #333; }
.agp-letra { font-size: 13px; font-weight: 600; }
/* Tamaño de letra elegido por la persona (A− / A+): agranda todo lo de adentro del panel. */
#agp-panel > *:not(.agp-borde):not(.agp-cabecera) { zoom: var(--agp-escala, 1); }
.agp-cabecera .tzag { width: 76px; height: 76px; }
#agp-ayuda-ventana { position: fixed; top: 60px; bottom: 16px; left: 16px; z-index: 1062; background: #fff;
                     border-radius: 4px; box-shadow: 0 6px 24px rgba(0,0,0,.3); display: flex; flex-direction: column; }
#agp-ayuda-ventana[hidden] { display: none; }
.agp-ayuda-cab { display: flex; align-items: center; gap: 12px; padding: 6px 12px; background: #f7f9fa;
                 border-bottom: 1px solid #e5e5e5; }
.agp-ayuda-cab strong { flex: 1; }
#agp-ayuda-ventana iframe { flex: 1; border: 0; width: 100%; }
#agp-sonido-cfg { padding: 6px 12px; font-size: 12px; background: #f7f9fa; border-bottom: 1px solid #e5e5e5; }
#agp-sonido-cfg[hidden] { display: none; }
#agp-sonido-cfg label { display: block; font-weight: normal; margin: 2px 0; }
/* Con iCheck la casilla destildada era un gris casi igual al fondo (prueba 2026-12-04, F49). */
#agp-sonido-cfg .icheckbox_flat:not(.checked) { box-shadow: inset 0 0 0 2px #8a959c; border-radius: 3px; }
/* Bloques plegables: sugerencias de Quirqui y lo de Kuntur. Pasando el mouse se abren;
   con un clic quedan fijos; otro clic los vuelve a plegar. */
.agp-plegable { border-bottom: 1px solid #e5e5e5; }
#agp-sug-estado { padding: 4px 14px; font-size: 12px; color: #777; border-bottom: 1px solid #f0f0f0; }
#agp-sug-estado.error { color: #8a5a00; background: #fff8e5; }
#agp-sug-estado a { cursor: pointer; margin-left: 6px; }
body.agp-obligatoria #agp-sug-estado { display: none; }
.agp-plegable[hidden] { display: none; }
.agp-pleg-tit { padding: 6px 12px; font-size: 12px; font-weight: 600; color: #555; cursor: pointer;
                background: #fbfbfb; user-select: none; }
.agp-pleg-n { color: #999; font-weight: normal; }
.agp-pleg-flecha { float: right; color: #999; transition: transform .15s; }
.agp-plegable.abierta .agp-pleg-flecha { transform: rotate(90deg); }
.agp-plegable.fijada .agp-pleg-tit { color: #3c8dbc; }
.agp-plegable .agp-pleg-cuerpo { display: none; }
/* El tope se divide por la escala de letra: con zoom, 45vh se agrandaba igual y con A+ el recuadro
   dejaba 54 px a la conversación (prueba en navegador 2026-12-04, F39). */
.agp-plegable.abierta .agp-pleg-cuerpo { display: block; max-height: calc(45vh / var(--agp-escala, 1)); overflow-y: auto; }
.agp-pleg-tit.titila { animation: agp-titilar .7s ease-in-out 5; }
@keyframes agp-titilar { 50% { background: #fff3cd; color: #8a6d3b; } }
@media (prefers-reduced-motion: reduce) { .agp-pleg-tit.titila { animation: none; background: #fff3cd; } }
/* Celular: los botones de las tarjetas, del tamaño de un dedo (prueba en navegador 2026-12-04, F47: 22 px de alto). */
@media (max-width: 600px) {
  .agp-plan-acciones, .agp-carga-acciones, .agp-fun-acciones { display: flex; flex-wrap: wrap; gap: 6px; }
  .agp-plan-acciones a, .agp-carga a, .agp-fun a, .agp-meta a { display: inline-block; min-height: 40px; line-height: 40px; padding: 0 8px; }
}
/* Tablas de las respuestas: se desplazan solas si no entran. */
.agp-tabla-env { overflow-x: auto; margin: 4px 0; }
.agp-tabla { border-collapse: collapse; font-size: 12px; min-width: 100%; }
.agp-tabla th, .agp-tabla td { border: 1px solid #e3e3e3; padding: 3px 6px; text-align: left; vertical-align: top; }
.agp-tabla th { background: #f4f7fb; white-space: nowrap; }
#agp-panel.abierto { display: flex; }
.agp-cabecera { display: flex; align-items: center; gap: 10px; padding: 10px 12px;
                background: #f7f9fa; border-bottom: 1px solid #e5e5e5; }
.agp-titulo { flex: 1; line-height: 1.2; }
.agp-titulo small { display: block; color: #888; }
.agp-cerrar { border: 0; background: none; font-size: 22px; color: #888; cursor: pointer; }
#agp-aviso { font-size: 11px; color: #777; padding: 6px 12px; background: #fffbe6;
             border-bottom: 1px solid #f0e6b8; }
#agp-detalle-medicion { display: none; margin-top: 4px; }
#agp-conversacion { flex: 1; overflow-y: auto; padding: 10px 12px; font-size: 13px; }
.agp-bienvenida { color: #888; }
.agp-msg { margin: 8px 0; }
.agp-usuario .agp-texto { white-space: pre-wrap; overflow-wrap: anywhere; background: #eaf3f9; padding: 7px 10px; border-radius: 4px; }
.agp-quien { font-size: 11px; color: #999; margin-bottom: 2px; display: flex; align-items: center; gap: 6px; }
.agp-hora { color: #bbb; }
.agp-copiar.copiado { color: #00a65a; }
#agp-hist-barra { text-align: center; font-size: 12px; margin: 2px 0 8px; }
#agp-hist-barra .agp-hist-estado { display: block; color: #aaa; font-size: 11px; }
#agp-conversacion.agp-con-historial .agp-bienvenida { display: none; }
.agp-hist-fin { text-align: center; color: #aaa; font-size: 11px; margin: 4px 0 10px; }
.agp-error .agp-texto { color: #dd4b39; }
.agp-pensando { color: #aaa; font-style: italic; }
.agp-lista { margin: 4px 0 4px 18px; padding: 0; }
.agp-lista li { margin: 2px 0; }
.agp-subtitulo { display: block; margin: 6px 0 2px; }
.agp-parrafo { display: block; height: 6px; }
#agp-contador { position: absolute; top: -4px; right: -4px; z-index: 1; min-width: 18px; height: 18px;
                padding: 0 5px; border-radius: 9px; background: #dd4b39; color: #fff; font-size: 11px;
                line-height: 18px; text-align: center; display: none; }
#agp-avisos { padding: 6px 12px 0; }
.agp-aviso-item { border: 1px solid #e5e5e5; border-left: 3px solid #3c8dbc; border-radius: 3px;
                  padding: 6px 8px; margin-bottom: 6px; font-size: 12px; cursor: pointer; }
.agp-aviso-item.critica { border-left-color: #dd4b39; }
.agp-aviso-item.leido { opacity: .55; }
.agp-aviso-item strong { display: block; }
#agp-propuestas { padding: 6px 12px 0; }
.agp-prop { border: 1px solid #e5e5e5; border-left: 3px solid #f39c12; border-radius: 3px;
            padding: 6px 8px; margin-bottom: 6px; font-size: 12px; }
.agp-prop.lote_vencido { border-left-color: #dd4b39; }
.agp-prop strong { display: block; }
.agp-prop .agp-prop-acciones { margin-top: 4px; }
.agp-prop .agp-prop-acciones a { margin-right: 10px; cursor: pointer; }
.agp-prop .agp-como { display: none; margin-top: 4px; color: #555; }
#agp-pestanias { display: flex; border-bottom: 1px solid #e5e5e5; }
#agp-pestanias[hidden] { display: none; }
#agp-pestanias button { flex: 1; border: 0; background: #fff; padding: 6px; font-size: 12px; cursor: pointer;
                        border-bottom: 2px solid transparent; color: #777; }
#agp-pestanias button.activa { border-bottom-color: #3c8dbc; color: #333; font-weight: 600; }
#agp-aviso-coach { font-size: 11px; color: #777; padding: 6px 12px; background: #f4f7fb;
                   border-bottom: 1px solid #dde6f0; }
.agp-cambio { text-align: center; color: #aaa; font-size: 11px; margin: 10px 0; }
.agp-meta { border: 1px solid #d6e4f0; border-left: 3px solid #3c8dbc; border-radius: 3px;
            padding: 6px 8px; margin-top: 6px; font-size: 12px; background: #fafcfe; }
.agp-meta strong { display: block; }
.agp-meta .agp-meta-motivo { color: #555; margin-top: 2px; }
.agp-meta .agp-meta-acciones { margin-top: 5px; }
.agp-meta .agp-meta-acciones a { margin-right: 10px; cursor: pointer; }
.agp-meta .agp-meta-msg { margin-top: 4px; }
.agp-carga { border: 1px solid #f0e0c0; border-left: 3px solid #f39c12; border-radius: 3px;
             padding: 6px 8px; margin-top: 6px; font-size: 12px; background: #fffdf8; }
#agp-adjunto { display: flex; align-items: center; gap: 8px; margin: 0; padding: 6px 12px; font-size: 12px;
               background: #f4f7fb; border-top: 1px solid #dde6f0; }
#agp-adjunto[hidden] { display: none; }
#agp-adjunto.error { background: #fdf1ef; color: #b03a2a; }
#agp-adjunto span { flex: 1; min-width: 0; overflow-wrap: anywhere; }
#agp-adjunto button { border: 0; background: none; font-size: 18px; line-height: 1; color: #777; cursor: pointer; }
#agp-adjuntar { border: 0; background: none; color: #3c8dbc; font-size: 24px; line-height: 1; width: 44px; cursor: pointer; }
#agp-adjuntar:hover { background: #eaf3f9; }
#agp-adjuntar[hidden], #agp-archivo { display: none !important; }
#agp-soltar { position: fixed; z-index: 1062; display: flex; align-items: center; justify-content: center;
              background: rgba(234,243,249,.94); border: 3px dashed #3c8dbc; color: #2a6f97; font-size: 18px;
              font-weight: 600; pointer-events: none; }
#agp-soltar[hidden] { display: none; }
/* Parar y editar, en cada mensaje propio (PM, 2026-12-16). */
.agp-acciones { margin-top: 4px; text-align: right; }
.agp-acciones button, .agp-edicion button { border: 1px solid #ddd; background: #fff; border-radius: 3px; padding: 1px 8px;
    font-size: 12px; color: #555; cursor: pointer; }
.agp-acciones button:hover { border-color: #3c8dbc; color: #3c8dbc; }
.agp-acciones .agp-parar { display: none; }
.agp-en-curso .agp-acciones .agp-parar { display: inline-block; color: #b03a2a; border-color: #e0b4ad; }
.agp-detenido { margin-right: 8px; color: #999; font-size: 11px; }
.agp-edicion textarea { width: 100%; min-height: 70px; padding: 7px 10px; border: 1px solid #3c8dbc; border-radius: 4px;
    font-size: 13px; resize: vertical; }
.agp-edicion div { margin-top: 4px; text-align: right; }
.agp-edicion .agp-editar-enviar { background: #3c8dbc; border-color: #3c8dbc; color: #fff; }
.agp-editando > .agp-texto, .agp-editando > .agp-acciones { display: none; }
@media (max-width: 600px) { .agp-acciones button, .agp-edicion button { min-height: 40px; padding: 0 12px; } }
.agp-carga strong { display: block; }
.agp-carga table { width: 100%; border-collapse: collapse; margin: 4px 0; font-size: 11px; }
.agp-carga th, .agp-carga td { border: 1px solid #eee; padding: 2px 4px; text-align: left; }
.agp-carga .agp-carga-acciones a { margin-right: 10px; cursor: pointer; }
.agp-feedback { margin-top: 4px; }
.agp-feedback button { border: 1px solid #ddd; background: #fff; border-radius: 3px;
                       padding: 0 7px; cursor: pointer; }
.agp-feedback .elegido { background: #eaf3f9; border-color: #3c8dbc; }
.agp-plan { border: 1px solid #d9d2e9; border-left: 3px solid #605ca8; border-radius: 3px;
            padding: 6px 8px; margin: 6px 0; font-size: 12px; background: #fff; }
.agp-plan .agp-plan-tit { font-weight: 600; display: block; margin-bottom: 2px; }
.agp-plan .agp-plan-resumen { color: #555; margin: 3px 0; }
.agp-plan ol { padding-left: 18px; margin: 4px 0; }
.agp-plan ul { padding-left: 14px; margin: 2px 0 4px; list-style: none; }
.agp-plan ul li:before { content: '▫ '; color: #888; }
.agp-plan .agp-plan-sug { color: #999; }
.agp-plan .agp-plan-semanas { color: #777; font-size: 11px; }
.agp-plan .agp-plan-acciones a { margin-right: 10px; cursor: pointer; }
.agp-plan .agp-plan-motivos[hidden] { display: none; }
.agp-plan .agp-plan-motivos button { margin: 2px 4px 2px 0; }
.agp-plan .agp-plan-motivos textarea { width: 100%; height: 38px; font-size: 11px; margin-top: 3px; }
.agp-motivos { margin-top: 4px; font-size: 11px; }
.agp-motivos[hidden] { display: none; }
.agp-motivos button { margin: 2px 4px 2px 0; }
.agp-motivos textarea { width: 100%; height: 40px; font-size: 11px; margin-top: 3px; }
#agp-globito { position: fixed; right: 92px; bottom: 34px; z-index: 1040; background: #fff;
               border: 1px solid #ddd; border-radius: 12px; padding: 6px 10px; font-size: 12px;
               box-shadow: 0 2px 8px rgba(0,0,0,.15); cursor: pointer; max-width: 220px; }
#agp-globito[hidden] { display: none; }
/* Sin barra horizontal: un plan largo la mostraba por 5 px (prueba en navegador 2026-12-04, F35). */
#agp-kuntur { padding: 6px 12px 0; font-size: 12px; overflow-x: hidden; }
.agp-plan { overflow-wrap: anywhere; }
#agp-mediciones .agp-med-tit { font-weight: bold; margin: 6px 0 2px; }
#agp-mediciones .agp-med { border-top: 1px solid #eee; padding: 3px 0; }
#agp-mediciones .agp-med a { margin-left: 6px; cursor: pointer; }
#agp-mediciones .agp-med-dato { color: #555; }
/* Lo aprendido de la empresa (D-106): el administrador lo ve y lo desecha. */
#agp-aprendizajes .agp-apr-tit { font-weight: bold; margin: 6px 0 2px; cursor: pointer; }
#agp-aprendizajes .agp-apr { border-top: 1px solid #eee; padding: 3px 0; }
#agp-aprendizajes .agp-apr a { margin-left: 6px; cursor: pointer; }
#agp-aprendizajes .agp-apr-dato { color: #555; font-size: 0.92em; }
#agp-aprendizajes .agp-apr-baja { color: #888; }
#agp-aprendizajes .agp-apr-baja .agp-apr-texto { text-decoration: line-through; }
#agp-aprendizajes .agp-apr-motivo { display: flex; gap: 4px; margin-top: 3px; }
#agp-aprendizajes .agp-apr-motivo input { flex: 1; min-width: 0; }
.agp-anotado { color: #2e6b3a; font-size: 0.92em; margin-top: 4px; }
.agp-plan-tuvo { background: #f3f7f1; border-left: 3px solid #6a9a5b; padding: 3px 6px; margin: 4px 0; }
.agp-plan-imp { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 4px 8px; background: #f4f2fa;
                border-radius: 4px; padding: 6px 8px; margin: 6px 0; }
.agp-plan-imp > div span { display: block; color: #777; font-size: 11px; }
.agp-plan-imp > div { font-weight: 600; }
.agp-plan-imp .agp-plan-imp-preg { grid-column: 1 / -1; font-weight: normal; color: #555; font-size: 12px; }
.agp-plan-just { margin: 4px 0; }
.agp-plan-just summary { cursor: pointer; color: #605ca8; font-size: 12px; }
.agp-plan-just p, .agp-plan-just ul { font-family: Georgia, "Times New Roman", serif; font-size: 12px; color: #555;
                                      margin: 3px 0; }
.agp-plan-just ul li:before { content: '· '; }
@media (max-width: 480px) { .agp-plan-imp { grid-template-columns: 1fr; } }
.agp-fun { border: 1px solid #e5e5e5; border-left: 3px solid #00a65a; border-radius: 3px;
           padding: 6px 8px; margin-bottom: 6px; }
.agp-fun strong { display: block; }
.agp-fun .agp-fun-porque { color: #555; margin-top: 2px; }
.agp-fun .agp-prop-acciones a { margin-right: 10px; cursor: pointer; }
.agp-fun .agp-como { display: none; margin-top: 4px; color: #555; }
.agp-cfg { border: 1px solid #d6e4f0; border-left: 3px solid #3c8dbc; border-radius: 3px;
           padding: 8px; margin-bottom: 6px; background: #fafcfe; }
.agp-cfg strong { display: block; margin-bottom: 4px; }
.agp-cfg .agp-cfg-paso { color: #999; font-size: 11px; }
.agp-cfg .agp-cfg-para { color: #666; font-size: 11px; margin: -2px 0 4px; }
.agp-cfg .agp-opc { display: inline-block; margin: 3px 4px 0 0; padding: 3px 8px; border: 1px solid #c9d8e6;
                    border-radius: 12px; background: #fff; cursor: pointer; font-size: 12px; }
.agp-cfg .agp-opc.elegida { background: #3c8dbc; border-color: #3c8dbc; color: #fff; }
.agp-cfg input[type=text] { width: 100%; margin-top: 6px; padding: 4px 6px; border: 1px solid #ccc; border-radius: 3px; }
.agp-cfg .agp-cfg-acciones { margin-top: 6px; }
.agp-cfg .agp-cfg-acciones a { margin-right: 12px; cursor: pointer; }
.agp-cfg ul { margin: 2px 0 4px 16px; padding: 0; }
.agp-cfg .agp-cfg-msg { margin-top: 4px; color: #dd4b39; }
.agp-cfg-resumen { color: #777; margin-bottom: 6px; }
.agp-cfg-resumen a { cursor: pointer; }
.agp-seg { border: 1px solid #e5e5e5; border-left: 3px solid #f39c12; border-radius: 3px; padding: 6px 8px; margin-bottom: 6px; }
.agp-seg.no_cumple { border-left-color: #dd4b39; }
.agp-seg.silenciado { opacity: .6; }
.agp-seg strong { display: block; }
.agp-seg a { cursor: pointer; }
#agp-form { display: flex; border-top: 1px solid #e5e5e5; }
#agp-pregunta { flex: 1; border: 0; padding: 10px 12px; font-size: 13px; outline: none; }
#agp-enviar { border: 0; background: #3c8dbc; color: #fff; padding: 0 14px; cursor: pointer; }
#agp-enviar:disabled { opacity: .5; }
</style>

<script>
(function () {
    var BASE = '<?= base_url() . AGE ?>agente/';
    var $panel = $('#agp-panel'), $conv = $('#agp-conversacion');

    function escapar(t) { return $('<div>').text(t == null ? '' : t).html(); }
    function alFinal()  { $conv.scrollTop($conv[0].scrollHeight); }
    // La pantalla donde está el usuario: la última que cargó linkTo().
    function pantallaActual() { return (typeof site === 'string' && site) ? site : ''; }
    // La ventana emergente abierta encima (ej. "Nuevo Artículo"): sin esto Quirqui explicaba
    // el listado de atrás (prueba del PM 2026-12-02, F09). Solo texto simple: lo valida el motor.
    function ventanaActual() {
        var $m = $('.modal:visible').last();
        if (!$m.length) { return ''; }
        return $.trim($.trim($m.find('.modal-title').first().text()).replace(/\s+/g, ' ')
                       .replace(/[^0-9A-Za-zÁÉÍÓÚÜÑáéíóúüñ ,.:()\/\-]/g, '')).slice(0, 80);
    }

    // --- bloques plegables (prueba del PM 2026-12-02, F05) ----------------------
    // Pasando el mouse se abren y al salir se pliegan; un clic los deja fijos y
    // otro los vuelve a plegar. Así las propuestas no tapan la conversación.
    $panel.on('mouseenter', '.agp-plegable', function () { $(this).addClass('abierta'); })
          .on('mouseleave', '.agp-plegable', function () {
              if (!$(this).hasClass('fijada')) { $(this).removeClass('abierta'); } })
          .on('click keydown', '.agp-pleg-tit', function (e) {
              if (e.type === 'keydown' && e.key !== 'Enter' && e.key !== ' ') { return; }
              e.preventDefault();
              var $c = $(this).closest('.agp-plegable'), fija = !$c.hasClass('fijada');
              $c.toggleClass('fijada', fija).toggleClass('abierta', fija);
          });
    function titilar($c) {
        var $t = $c.find('.agp-pleg-tit').removeClass('titila');
        void $t[0].offsetWidth;  // reinicia la animación
        $t.addClass('titila');
    }
    function contarSugerencias() {
        var n = $('#agp-propuestas .agp-prop').length;
        $('#agp-sug .agp-pleg-n').text(n ? '(' + n + ')' : '');
        $('#agp-sug').prop('hidden', !n || agente.rol === 'coach');
    }
    // Lo de Kuntur: se cuenta solo. Si hay algo que espera una decisión (la
    // entrevista o un plan), queda abierto y fijo la primera vez.
    var kunturFijado = false, TRAS_ENTREVISTA = 'tzag-tras-entrevista';
    function contarKuntur() {
        var $k = $('#agp-kuntur'), n = $k.find('.agp-plan, .agp-cfg, .agp-seg, .agp-fun, .agp-med, .agp-apr:not(.agp-apr-baja)').length;
        $('#agp-kuntur-caja .agp-pleg-n').text(n ? '(' + n + ')' : '');
        if (!kunturFijado && $k.find('.agp-plan, .agp-cfg').length) {
            kunturFijado = true;
            $('#agp-kuntur-caja').addClass('fijada abierta');
        }
        // Recién terminada la entrevista obligatoria: una vez, el bloque abierto para que
        // el administrador vea lo que Kuntur anotó de su empresa (prueba del PM 2026-12-14, F73).
        var tras = false;
        try { tras = !!sessionStorage.getItem(TRAS_ENTREVISTA); } catch (e) {}
        if (tras && $k.find('.agp-apr:not(.agp-apr-baja)').length) {
            try { sessionStorage.removeItem(TRAS_ENTREVISTA); } catch (e) {}
            kunturFijado = true;
            $('#agp-kuntur-caja').addClass('fijada abierta');
            $('#agp-aprendizajes')[0].scrollIntoView({ block: 'nearest' });
        }
    }
    if (window.MutationObserver) {
        new MutationObserver(contarKuntur).observe(document.getElementById('agp-kuntur'), { childList: true, subtree: true });
    }

    // --- sonidos (prueba del PM 2026-12-02): muestran actividad ------------------
    // Tonos cortos generados en el navegador (sin archivos). Cada persona elige
    // cuáles quiere con el 🔊 de la cabecera; queda guardado en su navegador.
    var SONIDOS = 'tzag-sonidos', sonidos = { abrir: true, pensar: true, responder: true, sugerencias: true }, audio = null;
    try { $.extend(sonidos, JSON.parse(localStorage.getItem(SONIDOS) || '{}')); } catch (e) {}
    function tono(notas) {
        try {
            audio = audio || new (window.AudioContext || window.webkitAudioContext)();
            if (audio.state === 'suspended') { audio.resume(); }
            var t0 = audio.currentTime;
            notas.forEach(function (n) {
                var o = audio.createOscillator(), g = audio.createGain();
                o.type = 'sine'; o.frequency.value = n[0];
                g.gain.setValueAtTime(0.0001, t0 + n[1]);
                g.gain.exponentialRampToValueAtTime(n[3] || 0.08, t0 + n[1] + 0.02);
                g.gain.exponentialRampToValueAtTime(0.0001, t0 + n[1] + n[2]);
                o.connect(g); g.connect(audio.destination);
                o.start(t0 + n[1]); o.stop(t0 + n[1] + n[2] + 0.05);
            });
        } catch (e) { /* sin sonido: no pasa nada */ }
    }
    var SONIDO = {
        abrir:     function () { if (sonidos.abrir) { tono([[523, 0, .12], [784, .1, .18]]); } },
        cerrar:    function () { if (sonidos.abrir) { tono([[784, 0, .12], [523, .1, .18]]); } },
        pensar:    function () { if (sonidos.pensar) { tono([[440, 0, .08, .03]]); } },
        responder: function () { if (sonidos.responder) { tono([[659, 0, .14], [880, .12, .14], [1047, .24, .25]]); } },
        // Llegaron sugerencias (prueba del PM 2026-12-02, F02: «que haga un ruidito»).
        sugerencias: function () { if (sonidos.sugerencias) { tono([[988, 0, .1, .05], [988, .16, .1, .05]]); } }
    };
    $('#agp-sonido-cfg input').each(function () { this.checked = !!sonidos[$(this).data('sonido')]; });
    // Tools le aplica iCheck a todas las casillas: el clic cambia la casilla pero
    // avisa con «ifChanged», no con «change» (prueba en navegador 2026-12-04, F49:
    // destildar no se guardaba ni pasaba a 🔇). Se escuchan los dos.
    if ($.fn.iCheck) { setTimeout(function () { $('#agp-sonido-cfg input').iCheck('update'); }, 0); }
    $('#agp-sonido-cfg').on('change ifChanged', 'input', function () {
        sonidos[$(this).data('sonido')] = this.checked;
        try { localStorage.setItem(SONIDOS, JSON.stringify(sonidos)); } catch (e) {}
        $panel.find('.agp-sonido').text(sonidos.abrir || sonidos.pensar || sonidos.responder || sonidos.sugerencias ? '🔊' : '🔇');
    }).find('input').first().trigger('change');
    $panel.on('click', '.agp-sonido', function () {
        $('#agp-sonido-cfg').prop('hidden', !$('#agp-sonido-cfg').prop('hidden'));
    });

    // --- tamaño de letra (pedido del PM 2026-12-02): A− / A+, guardado en el navegador ---
    var LETRA = 'tzag-letra', escala = 1;
    try { escala = parseFloat(localStorage.getItem(LETRA)) || 1; } catch (e) {}
    function aplicarLetra() {
        escala = Math.max(0.9, Math.min(1.6, Math.round(escala * 10) / 10));
        $panel[0].style.setProperty('--agp-escala', escala);
        try { localStorage.setItem(LETRA, escala); } catch (e) {}
    }
    aplicarLetra();
    $panel.on('click', '.agp-letra', function () { escala += 0.1 * $(this).data('paso'); aplicarLetra(); });

    // --- ancho del panel ------------------------------------------------------
    // Agrandado, el menú de la izquierda se achica solo para no tapar tanto la
    // pantalla, y vuelve a como estaba al achicar o cerrar (prueba del PM 2026-12-02, F48).
    // Clave nueva: el ancho guardado antes era el del chat angosto (PM, 2026-12-16).
    var ANCHO = 'tzag-ancho-2', menuYaAchicado = null;
    function menuChico(si) {
        var $b = $('body');
        // Se anota cómo estaba solo la primera vez: abrir agrandado desde el menú pasaba dos
        // veces por acá y la segunda lo veía ya achicado (prueba en navegador 2026-12-04, F48).
        if (si) { if (menuYaAchicado === null) { menuYaAchicado = $b.hasClass('sidebar-collapse'); } $b.addClass('sidebar-collapse'); }
        else if (menuYaAchicado === false) { $b.removeClass('sidebar-collapse'); menuYaAchicado = null; }
    }
    try { var w = parseInt(localStorage.getItem(ANCHO), 10); if (w >= 320) { $panel.css('width', w + 'px'); } } catch (e) {}
    $panel.on('click', '.agp-agrandar', function () {
        var amplio = !$panel.hasClass('amplio');
        $panel.toggleClass('amplio', amplio);
        $(this).text(amplio ? '⤡' : '⤢').attr('title', amplio ? 'Achicar' : 'Agrandar');
        menuChico(amplio);
    });
    // El chat empieza donde termina la barra de Tools, también en el celular (ahí mide el
    // doble) y cuando la barra se va al bajar la página.
    var $barraTools = $('.main-header');
    function ubicar() {
        var abajo = $barraTools.length ? Math.max(0, Math.round($barraTools[0].getBoundingClientRect().bottom)) : 0;
        $panel[0].style.setProperty('--agp-arriba', abajo + 'px');
    }
    ubicar();
    $(window).on('resize.agp scroll.agp load.agp', ubicar);
    $barraTools.on('shown.bs.dropdown hidden.bs.dropdown', function () {
        $barraTools.toggleClass('agp-menu-abierto', $barraTools.find('.dropdown.open').length > 0);
    });
    $panel.on('mousedown', '.agp-borde', function (e) {
        e.preventDefault();
        if ($panel.hasClass('amplio')) { menuChico(false); }
        $panel.removeClass('amplio'); $panel.find('.agp-agrandar').text('⤢').attr('title', 'Agrandar');
        function mover(ev) {
            var ancho = Math.max(320, Math.min(window.innerWidth - 40, window.innerWidth - ev.clientX));
            $panel.css('width', ancho + 'px');
        }
        $(document).on('mousemove.agpborde', mover).one('mouseup', function () {
            $(document).off('mousemove.agpborde');
            try { localStorage.setItem(ANCHO, parseInt($panel.css('width'), 10)); } catch (e2) {}
        });
    });
    // Con una ventana emergente abierta, Bootstrap le devuelve el foco a la ventana
    // y no deja escribir en el panel: mientras se usa el panel, se le saca esa traba.
    $panel.on('mousedown focusin', function () { $(document).off('focusin.bs.modal'); });

    // --- siguiente paso (AGENTE-AS-02) -----------------------------------
    // Se piden al abrir el panel, y otra vez si el usuario cambió de pantalla.
    // Salvaguardas (H-77): si el motor no contesta o tarda, se avisa en una línea
    // y se reintenta solo (a los 5 y a los 15 segundos), sin quedar en silencio.
    var pantallaPropuestas = null, intentoSug = 0, reintentoSug = null;
    var REINTENTOS_SUG = [5000, 15000];
    function estadoSug(clase, html) {
        var $e = $('#agp-sug-estado');
        if (!html || agente.rol === 'coach') { $e.prop('hidden', true).empty(); return; }
        $e.removeClass('error').addClass(clase || '').html(html).prop('hidden', false);
    }
    function falloSugerencias(p) {
        if (p !== pantallaActual()) { return; }
        if (intentoSug < REINTENTOS_SUG.length) {
            estadoSug('', '💡 Buscando sugerencias… (reintento)');
            clearTimeout(reintentoSug);
            reintentoSug = setTimeout(function () {
                // Panel cerrado: se olvida la pantalla, así al abrirlo se pide de nuevo.
                if ($panel.hasClass('abierto')) { intentoSug++; cargarPropuestas(true); } else { pantallaPropuestas = null; }
            }, REINTENTOS_SUG[intentoSug]);
        } else {
            estadoSug('error', '⚠️ No pude traer las sugerencias: el asistente no está respondiendo.<a class="agp-sug-reintentar">Reintentar</a>');
        }
    }
    $(document).on('click', '.agp-sug-reintentar', function () { intentoSug = 0; cargarPropuestas(true); });
    // reintento=true vuelve a pedir aunque sea la misma pantalla. Sin eso, una
    // pantalla ya pedida no se repite (ajaxComplete llama a esta función seguido).
    function cargarPropuestas(reintento) {
        var p = pantallaActual();
        if (!p || (p === pantallaPropuestas && !reintento)) { return; }
        if (!reintento) { intentoSug = 0; clearTimeout(reintentoSug); }
        pantallaPropuestas = p;
        $('#agp-propuestas').empty(); contarSugerencias();
        estadoSug('', '💡 Buscando sugerencias…');
        $.ajax({ url: BASE + 'sugerencias', method: 'POST', data: { pantalla: p }, dataType: 'json', timeout: 40000 })
        .fail(function () { falloSugerencias(p); })
        .done(function (r) {
            if (p !== pantallaActual()) { return; }
            if (!r || r.error) { falloSugerencias(p); return; }
            intentoSug = 0;
            estadoSug('', (r.propuestas || []).length ? '' : '💡 No hay sugerencias para esta pantalla.');
            // Una propuesta urgente (lote vencido) llama la atención: el avatar pasa a "alerta".
            if ((r.propuestas || []).some(function (x) { return x.tipo === 'lote_vencido'; })) { estado('alerta'); }
            (r.propuestas || []).forEach(function (x) {
                var accion = x.accion || {};
                $('#agp-propuestas').append(
                    '<div class="agp-prop ' + escapar(x.tipo) + '" data-id="' + escapar(x.propuesta_id) + '">' +
                      '<strong>' + escapar(x.titulo) + '</strong>' + escapar(x.detalle) +
                      '<div class="agp-prop-acciones"><a class="agp-ver">Ver cómo</a><a class="agp-descartar">Descartar</a></div>' +
                      '<div class="agp-como">' + escapar(accion.texto) +
                        (accion.ayuda ? ' <a href="<?= base_url() ?>' + escapar(accion.ayuda) + '" target="_blank">Ayuda</a>' : '') +
                      '</div>' +
                    '</div>');
            });
            contarSugerencias();
            if ((r.propuestas || []).length && agente.rol !== 'coach') { titilar($('#agp-sug')); SONIDO.sugerencias(); }
        });
    }
    // Con el panel abierto, al cambiar de pantalla (linkTo carga el #content por
    // AJAX) se buscan las sugerencias de la nueva. Antes solo se buscaban al abrir
    // el panel (prueba del PM 2026-12-02, F02).
    $(document).ajaxComplete(function () { if ($panel.hasClass('abierto')) { cargarPropuestas(); } });
    function responderPropuesta($p, estado) {
        $.post(BASE + 'sugerencia_respuesta', { propuesta_id: $p.data('id'), estado: estado });
    }
    $('#agp-propuestas').on('click', '.agp-ver', function () {
        var $p = $(this).closest('.agp-prop');
        $p.find('.agp-como').show(); $(this).remove();
        responderPropuesta($p, 'aceptada');
    });
    $('#agp-propuestas').on('click', '.agp-descartar', function () {
        var $p = $(this).closest('.agp-prop');
        responderPropuesta($p, 'descartada');
        $p.slideUp(150, function () { $p.remove(); contarSugerencias(); });
    });

    // --- avisos firmados por los agentes (ADR-015) -----------------------------
    // Salen de la campanita de Tools (index.php/Avisos, misma sesion): aca se
    // muestran solo los que firma un agente, con su contador sobre el boton.
    var AVISOS = '<?= base_url() ?>index.php/Avisos/';
    var FIRMAN = { quirqui: 1, kuntur: 1, faustino: 1 };
    function cargarAvisos() {
        $.getJSON(AVISOS + 'mios').done(function (r) {
            var propios = (r.avisos || []).filter(function (x) {
                return !x.leido && FIRMAN[String(x.emisor || '').toLowerCase()];
            });
            var n = propios.length;
            $('#agp-contador').text(n > 9 ? '9+' : n).toggle(n > 0);
            if (n > 0 && !$panel.hasClass('abierto')) { estado('alerta'); }
            var $l = $('#agp-avisos').empty();
            propios.slice(0, 5).forEach(function (x) {
                var enlace = String(x.enlace || '');
                var ok = /^[A-Za-z0-9_\-\/.]+$/.test(enlace);
                $l.append('<div class="agp-aviso-item ' + escapar(x.severidad) + '" data-id="' + escapar(x.aviso_id) + '">' +
                          '<strong>' + escapar(x.titulo) + '</strong>' + escapar(x.cuerpo) +
                          (ok ? ' <a href="<?= base_url() ?>' + escapar(enlace) + '" target="_blank">Ayuda</a>' : '') +
                          '</div>');
            });
        });
    }
    $('#agp-avisos').on('click', '.agp-aviso-item', function () {
        var $a = $(this);
        if ($a.hasClass('leido')) { return; }
        $a.addClass('leido');
        $.post(AVISOS + 'leido/' + parseInt($a.data('id'), 10)).always(function () {
            cargarAvisos();
            if (window.TZAvisos) { window.TZAvisos.refrescar(); }
        });
    });
    cargarAvisos();
    setInterval(cargarAvisos, 5 * 60 * 1000);

    // --- ayuda en una ventana al lado del panel (pedido del PM 2026-12-02) -------
    // Los enlaces a ayuda/ (de Tools, mismo sitio) se abren acá en vez de otra
    // pestaña: no se pierde la pantalla ni la conversación.
    var AYUDA_BASE = '<?= base_url() ?>';
    function abrirAyuda(url) {
        var anchoPanel = $panel.hasClass('abierto') ? $panel.outerWidth() : 0;
        var ancho = Math.max(320, Math.min(900, window.innerWidth - anchoPanel - 40));
        $('#agp-ayuda-ventana').css({ width: ancho + 'px' }).prop('hidden', false)
            .find('iframe').attr('src', url).end()
            .find('.agp-ayuda-afuera').attr('href', url);
    }
    function cerrarAyuda() { $('#agp-ayuda-ventana').prop('hidden', true).find('iframe').attr('src', 'about:blank'); }
    $('#agp-ayuda-ventana').on('click', '.agp-ayuda-cerrar', cerrarAyuda);
    $panel.on('click', 'a[href]', function (e) {
        var href = String($(this).attr('href') || '');
        if (href.indexOf(AYUDA_BASE + 'ayuda/') !== 0) { return; }
        e.preventDefault();
        abrirAyuda(href);
    });

    function abrir(opc)  {
        if (opc && opc.amplio && !$panel.hasClass('amplio')) { $panel.find('.agp-agrandar').trigger('click'); }
        if ($panel.hasClass('abierto')) { return; }
        ubicar();
        if ($panel.hasClass('amplio')) { menuChico(true); }
        $panel.addClass('abierto').attr('aria-hidden', 'false'); $('#agp-boton').hide(); $('#agp-pregunta').focus();
        estado('saludo'); SONIDO.abrir(); cargarPropuestas(); cargarAvisos();
        // Con el panel cerrado no se puede bajar al final: se hace al abrirlo la primera vez.
        if (!hist.vistoAlAbrir) { hist.vistoAlAbrir = true; alFinal(); }
    }
    function cerrar() {
        if ($('body').hasClass('agp-obligatoria')) { return; }
        $panel.removeClass('abierto').attr('aria-hidden', 'true'); $('#agp-boton').show();
        $('#agp-sonido-cfg').prop('hidden', true); estado('despedida'); SONIDO.cerrar();
        menuChico(false); cerrarAyuda();
    }
    // Para abrirlo desde otra pantalla (la del menú Agente Minero lo abre agrandado).
    window.TZPanel = { abrir: abrir, cerrar: cerrar,
                       preguntar: function (texto) { abrir(); enviar(String(texto || '')); } };

    // El ítem "Agente Minero" del menú (seg.menues) sigue siendo el permiso para ver
    // a Quirqui (ver arriba: el layout incluye este panel solo si está en el menú),
    // pero ya no tiene opciones y al PM no le dice nada (ronda 4): se oculta del
    // menú lateral. Se llega a Quirqui por el botón redondo.
    $('a[onclick*=\'linkTo("traz-comp-agente/agente")\']').closest('li').hide();

    // Respaldo, si algún menú lo muestra igual: tocarlo abre el panel agrandado SIN
    // vaciar la pantalla actual. Se ataja en la fase de captura, antes de que corra
    // el onclick='linkTo(...)' del enlace. Agente::index() queda como respaldo.
    document.addEventListener('click', function (e) {
        var a = e.target && e.target.closest ? e.target.closest('a[onclick]') : null;
        if (!a || a.getAttribute('onclick').indexOf('linkTo("traz-comp-agente/agente")') === -1) { return; }
        e.preventDefault(); e.stopPropagation();
        abrir({ amplio: true });
    }, true);

    $('#agp-boton').on('click', function () { $panel.hasClass('abierto') ? cerrar() : abrir(); });

    // El panel lo abre el usuario. La primera vez que entra a Tools, un globito chico
    // ofrece ayuda sin abrir el panel (AGE-UC-001, decisión del PM del 2026-11-22).
    var GLOBITO = 'tzag-globito-visto';
    function globitoVisto() { try { localStorage.setItem(GLOBITO, '1'); } catch (e) {} $('#agp-globito').prop('hidden', true); }
    try { if (!localStorage.getItem(GLOBITO)) { $('#agp-globito').prop('hidden', false); setTimeout(globitoVisto, 15000); } } catch (e) {}
    $('#agp-globito').on('click keydown', function (e) {
        if (e.type === 'keydown' && e.key !== 'Enter' && e.key !== ' ') { return; }
        globitoVisto(); abrir();
    });
    $('#agp-boton').on('click', globitoVisto);
    $panel.on('click', '.agp-cerrar', cerrar);
    $('#agp-que-se-mide').on('click', function (e) { e.preventDefault(); $('#agp-detalle-medicion').toggle(); });

    // --- identidad (AGENTE-ID-05): nombre y avatar vienen de la configuración -----
    // Hasta que llega la respuesta (o si falla) se usa Quirqui, el agente por defecto.
    var agente = { clave: 'quirqui', nombre: 'Quirqui', avatar: 'quirqui' };
    function pintarIdentidad(estado) {
        // En su propio contenedor: el botón también tiene el contador de avisos.
        $('#agp-boton-avatar').html(TZAgente.avatar(agente, estado, true));
        $('#agp-boton').attr('title', 'Preguntale a ' + agente.nombre);
        $('#agp-cab-avatar').html(TZAgente.avatar(agente, estado));
        $('#agp-nombre').text(agente.nombre);
        $('#agp-rol').text(agente.rol === 'coach' ? 'tu coach como administrador' : 'tu asistente');
    }
    function estado(e) { TZAgente.estado($('#agp-boton .tzag, #agp-cab-avatar .tzag'), e); }
    pintarIdentidad('saludo');

    // Con Kuntur en la lista (solo administradores, R1), dos pestañas.
    var disponibles = [];
    function elegir(clave) {
        var a = disponibles.filter(function (x) { return x.clave === clave; })[0];
        if (!a || a.clave === agente.clave) { return; }
        agente = a;
        pintarIdentidad('saludo');
        var coach = agente.rol === 'coach';
        $('#agp-pestanias button').removeClass('activa').filter('[data-clave="' + agente.clave + '"]').addClass('activa');
        $('#agp-aviso').toggle(!coach);
        $('#agp-aviso-coach').prop('hidden', !coach);
        $('.agp-bienvenida').each(function () { $(this).prop('hidden', $(this).data('agente') !== agente.rol); });
        contarSugerencias();
        $('#agp-kuntur-caja').prop('hidden', !coach);
        $('#agp-adjuntar').prop('hidden', !coach);
        pintarAdjunto();
        if (coach) { cargarKuntur(); }
        if ($conv.find('.agp-msg').length) {
            $conv.append('<div class="agp-cambio">Ahora hablás con ' + escapar(agente.nombre) + '</div>'); alFinal();
        }
    }
    $.get(BASE + 'agentes').done(function (r) {
        disponibles = r.agentes || [];
        var q = disponibles.filter(function (a) { return a.rol === 'asistente'; })[0];
        var k = disponibles.filter(function (a) { return a.rol === 'coach'; })[0];
        if (q) { agente = q; pintarIdentidad('saludo'); }
        if (q && k) {
            $('#agp-pestanias').prop('hidden', false).html(
                '<button type="button" class="activa" data-clave="' + escapar(q.clave) + '">' + escapar(q.nombre) + '</button>' +
                '<button type="button" data-clave="' + escapar(k.clave) + '">' + escapar(k.nombre) + '</button>');
            kunturSolo(k);
        }
    }).always(cargarHistorial);
    $('#agp-pestanias').on('click', 'button', function () { elegir(String($(this).data('clave'))); });

    // Mientras la empresa no esté configurada, Kuntur se abre solo una vez por
    // sesión al entrar el administrador (prueba del PM 2026-12-02, F14).
    var KUNTUR_SOLO = 'tzag-kuntur-solo';
    // Empresa nueva sin la entrevista (D-107): no se usa Tools hasta contestarla.
    // A las que ya existían solo se les propone (lo de abajo, una vez por sesión).
    // Es el primer contacto con el cliente: Kuntur se presenta antes de preguntar.
    var NOMBRE_USUARIO = <?php echo json_encode((string) $this->session->userdata('first_name'), JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT); ?>;
    function bloquear(k, r) {
        $('body').addClass('agp-obligatoria');
        if (!$('#agp-bloqueo').length) { $('<div id="agp-bloqueo"></div>').insertBefore($panel); }
        abrir(); elegir(k.clave);
        if (!$('#agp-kuntur .agp-obligatoria-tit').length) {
            $('#agp-kuntur').prepend('<div class="agp-obligatoria-tit"><span class="agp-onb-av"></span>' +
                '<div class="agp-onb-txt"><strong>Conozcamos tu empresa</strong>' +
                '<span>Unas preguntas, una sola vez. Cuando terminemos, Tools queda libre.</span>' +
                '<div class="agp-onb-barra"><i></i></div></div></div>');
            $('#agp-kuntur .agp-onb-av').html(TZAgente.avatar(k, 'saludo'));
        }
        if ($('#agp-kuntur .agp-hola').length) { return; }
        var hola = NOMBRE_USUARIO ? '¡Hola, ' + escapar(NOMBRE_USUARIO) + '!' : '¡Hola!';
        if (r && r.en_curso) {
            // Volvió a entrar con la entrevista a medias: un saludo corto y sigue donde quedó.
            $('#agp-kuntur').prepend('<div class="agp-hola"><span class="agp-hola-av"></span><div>' +
                '<h3>' + hola + ' Sigamos donde quedamos</h3>' +
                '<p>Te faltan unas preguntas para terminar de conocer tu empresa. Después de eso, Tools queda libre.</p></div></div>');
            $('#agp-kuntur .agp-hola-av').html(TZAgente.avatar(k, 'saludo', true));
            return;
        }
        $('body').addClass('agp-presentando');
        $('#agp-kuntur').prepend('<div class="agp-hola"><span class="agp-hola-av"></span><div>' +
            '<h3>' + hola + ' Soy Kuntur 🦅</h3>' +
            '<p>Bienvenido a <strong>Trazalog Tools</strong>. Soy tu coach como administrador: solo me ves vos.</p>' +
            '<ul><li>Miro cómo vienen los indicadores de tu empresa y te aviso si algo se desvía.</li>' +
            '<li>Te propongo metas y planes de acción. Las decisiones son tuyas: nada se carga sin que lo confirmes.</li>' +
            '<li>Y te presento a <strong>Quirqui</strong> 🐾, que ayuda a todos tus usuarios en el día a día.</li></ul>' +
            '<p>Para recomendarte cosas que encajen con cómo trabajan, primero necesito conocerlos. ' +
            'Son <strong>unas preguntas cortas</strong>, casi todas con opciones, y se hacen <strong>una sola vez</strong> para toda la empresa. ' +
            'Cuando terminemos, Tools queda libre.</p>' +
            '<button type="button" class="agp-hola-empezar">Empecemos</button>' +
            '<p class="agp-hola-pie">Tarda unos 3 minutos.</p></div></div>');
        $('#agp-kuntur .agp-hola-av').html(TZAgente.avatar(k, 'saludo', true));
    }
    $(document).on('click', '.agp-hola-empezar', function () {
        var $b = $(this).prop('disabled', true).text('Un momento…');
        kunturPost('kuntur_iniciar').done(function (r) {
            $('body').removeClass('agp-presentando');
            $('#agp-kuntur .agp-hola').remove();
            pintarConfig(r);
        }).fail(function () { $b.prop('disabled', false).text('Empecemos'); });
    });
    function kunturSolo(k) {
        $.getJSON(BASE + 'kuntur_configuracion').done(function (r) {
            if (r && r.obligatoria) { return bloquear(k, r); }
            // Recién terminó la entrevista: se abre Kuntur para que vea lo que anotó (F73).
            try { if (sessionStorage.getItem(TRAS_ENTREVISTA)) { abrir(); elegir(k.clave); return; } } catch (e) {}
            try { if (sessionStorage.getItem(KUNTUR_SOLO)) { return; } } catch (e) { return; }
            if (!r || r.confirmado) { return; }
            try { sessionStorage.setItem(KUNTUR_SOLO, '1'); } catch (e) {}
            abrir(); elegir(k.clave);
        });
    }

    // --- configuración de la empresa (AGENTE-CO-02) y seguimiento (CO-07) -----
    // La pregunta que sigue, la tarjeta y el texto los arma la API. Acá no se
    // decide nada: solo se pinta y se manda lo que eligió el administrador.
    var cfg = null, elegidas = [];
    function kunturPost(ruta, datos) { return $.post(BASE + ruta, datos || {}); }
    function cargarKuntur() {
        $.getJSON(BASE + 'kuntur_configuracion').done(pintarConfig).fail(function () { $('#agp-config').empty(); });
        cargarSeguimiento();
        cargarPlanes();
        cargarMediciones();
        cargarAprendizajes();
        cargarFunciones();
    }
    // Lo que Quirqui y Kuntur anotaron de cómo opera la empresa (D-106).
    // Lo desechado no se borra: queda tachado, con quién y por qué.
    var CURADURIA = { pendiente: 'esperando la revisión de un experto', aprobado: 'un experto lo sumó al conocimiento general',
                      rechazado: 'queda solo para tu empresa' };
    function cargarAprendizajes() {
        $.getJSON(BASE + 'kuntur_aprendizajes').done(function (r) {
            var $a = $('#agp-aprendizajes').empty(), vig = r.vigentes || [], baja = r.desechados || [];
            if (!vig.length && !baja.length) { return; }
            $a.append('<div class="agp-apr-tit">🏢 Lo que aprendimos de tu empresa (' + vig.length + ')</div>');
            vig.forEach(function (x) {
                $a.append('<div class="agp-apr" data-id="' + parseInt(x.memoria_id, 10) + '"><span class="agp-apr-texto">' + escapar(x.contenido) + '</span>' +
                          '<br><span class="agp-apr-dato">Lo contó ' + escapar(x.registrado_por || 'un usuario') + ' el ' + fecha(String(x.fec_alta).slice(0, 10)) +
                          (CURADURIA[x.curaduria] ? ' · ' + CURADURIA[x.curaduria] : '') + '</span>' +
                          '<a class="agp-apr-desechar">Desechar</a></div>');
            });
            if (baja.length) {
                $a.append('<div class="agp-apr-tit agp-apr-ver-bajas">🗂️ Desechados (' + baja.length + ') ▸</div>');
                var $b = $('<div class="agp-apr-bajas" hidden></div>').appendTo($a);
                baja.forEach(function (x) {
                    var por = x.motivo_baja === 'contradicho' ? 'lo corrigió ' + escapar(x.baja_por || '') + ' (lo reemplaza lo que contó después)'
                                                              : 'lo desechó ' + escapar(x.baja_por || '') + ': ' + escapar(x.motivo_baja || '');
                    $b.append('<div class="agp-apr agp-apr-baja"><span class="agp-apr-texto">' + escapar(x.contenido) + '</span>' +
                              '<br><span class="agp-apr-dato">' + por + ' el ' + fecha(String(x.fec_baja).slice(0, 10)) + '</span></div>');
                });
            }
        }).fail(function () { $('#agp-aprendizajes').empty(); });
    }
    $('#agp-aprendizajes').on('click', '.agp-apr-ver-bajas', function () {
        var $b = $('#agp-aprendizajes .agp-apr-bajas');
        $b.prop('hidden', !$b.prop('hidden'));
    });
    $('#agp-aprendizajes').on('click', '.agp-apr-desechar', function () {
        var $i = $(this).closest('.agp-apr');
        if ($i.find('.agp-apr-motivo').length) { return; }
        $(this).hide();
        $i.append('<div class="agp-apr-motivo"><input type="text" maxlength="200" placeholder="¿Por qué? (opcional)">' +
                  '<button type="button" class="agp-apr-si">Desechar</button><button type="button" class="agp-apr-no">Cancelar</button></div>');
        $i.find('input').focus();
    });
    $('#agp-aprendizajes').on('click', '.agp-apr-no', function () {
        var $i = $(this).closest('.agp-apr');
        $i.find('.agp-apr-motivo').remove();
        $i.find('.agp-apr-desechar').show();
    });
    $('#agp-aprendizajes').on('click', '.agp-apr-si', function () {
        var $i = $(this).closest('.agp-apr');
        $i.find('button').prop('disabled', true);
        kunturPost('kuntur_desechar_aprendizaje', { memoria_id: $i.data('id'), motivo: $.trim($i.find('input').val()) })
            .always(cargarAprendizajes);
    });
    // Funciones de Tools que la empresa no usa (AGENTE-CO-08): hasta 3, con la
    // evidencia que sale de las tools. "No me interesa" vale para toda la empresa.
    function cargarFunciones() {
        $.getJSON(BASE + 'kuntur_funciones').done(function (r) {
            var $f = $('#agp-funciones').empty();
            (r.funciones || []).forEach(function (x) {
                var a = x.accion || {};
                var ayuda = /^[A-Za-z0-9_\-\/.]+$/.test(String(a.ayuda || ''));
                $f.append('<div class="agp-fun" data-id="' + escapar(x.propuesta_id) + '">' +
                          '<strong>' + escapar(x.titulo) + '</strong>' + escapar(x.detalle) +
                          '<div class="agp-fun-porque">' + escapar(a.porque) + '</div>' +
                          (a.insiste
                            ? '<div class="agp-prop-acciones"><a class="agp-fun-cargar">Cargar uno ahora</a><a class="agp-fun-ver">Ver cómo</a><a class="agp-fun-luego">Más tarde</a></div>'
                            : '<div class="agp-prop-acciones"><a class="agp-fun-ver">Ver cómo</a><a class="agp-fun-no">No me interesa</a></div>') +
                          '<div class="agp-como">' + escapar(a.texto) +
                            (ayuda ? ' <a href="<?= base_url() ?>' + escapar(a.ayuda) + '" target="_blank">Ayuda</a>' : '') +
                          '</div></div>');
            });
        }).fail(function () { $('#agp-funciones').empty(); });
    }
    $('#agp-funciones').on('click', '.agp-fun-ver', function () {
        var $p = $(this).closest('.agp-fun');
        $p.find('.agp-como').show(); $(this).remove();
        kunturPost('kuntur_funcion_respuesta', { propuesta_id: $p.data('id'), estado: 'aceptada' });
    });
    // Lo que insiste (los depósitos, F18): «Cargar uno ahora» se lo pide a Kuntur,
    // que propone la carga como tarjeta para confirmar; «Más tarde» vuelve mañana.
    $('#agp-funciones').on('click', '.agp-fun-cargar', function () {
        var $p = $(this).closest('.agp-fun');
        kunturPost('kuntur_funcion_respuesta', { propuesta_id: $p.data('id'), estado: 'aceptada' });
        $p.remove();
        enviar('Quiero dar de alta un depósito llamado Depósito principal');
    });
    $('#agp-funciones').on('click', '.agp-fun-luego', function () {
        var $p = $(this).closest('.agp-fun');
        kunturPost('kuntur_funcion_respuesta', { propuesta_id: $p.data('id'), estado: 'descartada' });
        $p.html('<strong>Te lo vuelvo a pedir mañana.</strong>Sin depósitos no se puede cargar ni mover stock.');
        setTimeout(function () { $p.slideUp(150, function () { $p.remove(); }); }, 4000);
    });
    $('#agp-funciones').on('click', '.agp-fun-no', function () {
        var $p = $(this).closest('.agp-fun');
        kunturPost('kuntur_funcion_respuesta', { propuesta_id: $p.data('id'), estado: 'descartada' });
        $p.slideUp(150, function () { $p.remove(); });
    });
    function listaModulos(c) {
        var n = { almacenes: 'Almacenes', mantenimiento: 'Mantenimiento', herramientas: 'Herramientas', tareas: 'Tareas' };
        return (c || []).map(function (m) { return n[m] || m; }).join(', ');
    }
    function pintarConfig(r) {
        cfg = r; var $c = $('#agp-config').empty();
        if (r.pregunta) { return pintarPregunta(r); }
        if (r.propuesta) { return pintarPropuesta(r.propuesta); }
        if (!r.confirmado) {
            $c.html('<div class="agp-cfg"><strong>Antes de arrancar, ¿me contás un poco de tu empresa?</strong>' +
                    'Son unas pocas preguntas, con opciones para tocar. Con tus respuestas configuro:' +
                    '<ul><li>el rubro: Quirqui y Kuntur usan el conocimiento de tu industria;</li>' +
                    '<li>qué partes de Tools usás: te recomiendo solo de esas;</li>' +
                    '<li>qué mirar primero: lo que te exige la operadora y lo que te preocupa, para ponerle metas.</li></ul>' +
                    'No se guarda nada hasta que lo confirmes.' +
                    '<div class="agp-cfg-acciones"><a class="agp-cfg-iniciar">Dale</a><a class="agp-cfg-luego">Ahora no</a></div></div>');
            return;
        }
        var p = r.perfil || {};
        $c.html('<div class="agp-cfg-resumen">Tu empresa: ' + escapar(listaModulos(p.modulos)) +
                (p.operadora ? ' · trabaja para una operadora' : '') +
                ' — <a class="agp-cfg-iniciar">Revisar configuración</a></div>');
    }
    function pintarPregunta(r) {
        var q = r.pregunta, pre = (q.preseleccion || {});
        elegidas = (pre.valores || []).slice();
        var html = '<div class="agp-cfg"><span class="agp-cfg-paso">Pregunta ' + escapar(r.paso) + ' de ' + escapar(r.pasos) + '</span>' +
                   '<strong>' + escapar(q.texto) + '</strong>' +
                   (q.para_que ? '<div class="agp-cfg-para">' + escapar(q.para_que) + '</div>' : '');
        (q.opciones || []).forEach(function (o, i) {
            html += '<span class="agp-opc' + (elegidas.indexOf(o.valor) >= 0 ? ' elegida' : '') + '" data-i="' + i + '">' +
                    escapar(o.etiqueta) + '</span>';
        });
        if (q.texto_libre) {
            html += '<input type="text" class="agp-cfg-texto" maxlength="300" placeholder="' + escapar(q.texto_libre) + '">';
        }
        var seguir = q.tipo !== 'una' || pre.valores;
        // Atrás y adelante si se equivocó (pedido del PM 2026-12-14): «Atrás» vuelve con lo
        // contestado marcado y «Seguir» lo manda tal cual.
        html += '<div class="agp-cfg-acciones">' + (Number(r.paso) > 1 ? '<a class="agp-cfg-atras">◀ Atrás</a>' : '') +
                (seguir ? '<a class="agp-cfg-seguir">Seguir ▶</a>' : '') +
                '<a class="agp-cfg-luego">Seguimos otro día</a></div><div class="agp-cfg-msg" hidden></div></div>';
        $('#agp-config').html(html);
        if (pre.texto) { $('#agp-config .agp-cfg-texto').val(pre.texto); }
        $('.agp-onb-barra i').css('width', Math.round(100 * (Number(r.paso) - 1) / Math.max(1, Number(r.pasos))) + '%');
    }
    function responderPregunta() {
        var q = cfg.pregunta, $t = $('#agp-config .agp-cfg-texto');
        kunturPost('kuntur_responder', { pregunta: q.id, valores: elegidas, texto: $t.length ? $t.val() : '' })
            .done(pintarConfig)
            .fail(function (xhr) {
                var r = xhr && xhr.responseJSON;
                $('#agp-config .agp-cfg-msg').prop('hidden', false).text((r && r.error) || 'No se pudo guardar la respuesta.');
            });
    }
    function pintarPropuesta(c) {
        var html = '<div class="agp-cfg"><strong>Así voy a trabajar con tu empresa</strong><ul>' +
                   '<li>Industria: ' + escapar(c.industria_nombre) + '</li>' +
                   '<li>Usan o usarían: ' + escapar(listaModulos(c.modulos) || 'nada todavía') + '</li>' +
                   '<li>' + (c.operadora ? 'Trabajan para una operadora' + (c.operadora_nombre ? ' (' + escapar(c.operadora_nombre) + ')' : '')
                                         : 'No trabajan para una operadora') + '</li></ul>';
        if ((c.prioridades || []).length) {
            html += 'Voy a mirar primero:<ul>' + c.prioridades.map(function (x) {
                return '<li>' + escapar(x.titulo) + (x.origen === 'operadora' ? ' (lo pide la operadora)' : '') + '</li>';
            }).join('') + '</ul>';
        }
        if ((c.otras || []).length) {
            html += 'Y también tengo en cuenta:<ul class="agp-cfg-otras">' + c.otras.map(function (x) {
                return '<li>' + escapar(x.pregunta) + ' <strong>' + escapar(x.respuesta) + '</strong></li>';
            }).join('') + '</ul>';
        }
        (c.observaciones || []).forEach(function (o) { html += '<div>' + escapar(o) + '</div>'; });
        html += '<div class="agp-cfg-acciones"><a class="agp-cfg-atras">◀ Atrás</a><a class="agp-cfg-confirmar">Confirmar</a>' +
                '<a class="agp-cfg-iniciar">Empezar de nuevo</a></div>' +
                '<div class="agp-cfg-msg" hidden></div></div>';
        $('#agp-config').html(html);
        $('.agp-onb-barra i').css('width', '100%');
    }
    $('#agp-config').on('click', '.agp-opc', function () {
        var q = cfg.pregunta, o = q.opciones[$(this).data('i')], i = elegidas.indexOf(o.valor);
        if (q.tipo === 'una') { elegidas = [o.valor]; return responderPregunta(); }
        if (i >= 0) { elegidas.splice(i, 1); } else if (!q.maximo || elegidas.length < q.maximo) { elegidas.push(o.valor); }
        $(this).toggleClass('elegida', elegidas.indexOf(o.valor) >= 0);
    });
    $('#agp-config').on('click', '.agp-cfg-seguir', responderPregunta);
    $('#agp-config').on('click', '.agp-cfg-iniciar', function () { kunturPost('kuntur_iniciar').done(pintarConfig); });
    $('#agp-config').on('click', '.agp-cfg-atras', function () {
        var $a = $(this);
        if ($a.data('yendo')) { return; }
        $a.data('yendo', 1).text('◀ …');
        kunturPost('kuntur_volver').done(pintarConfig).fail(function (xhr) {
            var r = xhr && xhr.responseJSON;
            $a.data('yendo', 0).text('◀ Atrás');
            $('#agp-config .agp-cfg-msg').prop('hidden', false).text((r && r.error) || 'No se pudo volver.');
        });
    });
    $('#agp-config').on('click', '.agp-cfg-luego', function () { $('#agp-config').empty(); });
    $('#agp-config').on('click', '.agp-cfg-confirmar', function () {
        // Puede tardar unos segundos (anota lo de «algo más»): que se vea que está guardando.
        var $acc = $(this).closest('.agp-cfg-acciones');
        if ($acc.hasClass('guardando')) { return; }
        $acc.addClass('guardando').html('<span class="agp-cfg-paso">Guardando…</span>');
        kunturPost('kuntur_confirmar').always(function () { $acc.removeClass('guardando'); }).done(function (r) {
            if ($('body').hasClass('agp-obligatoria')) {
                // Listo: se recarga Tools, que ya entra libre.
                $('#agp-config').html('<div class="agp-cfg"><strong>¡Listo, gracias!</strong> Ya podés usar Tools.</div>');
                try { sessionStorage.setItem(TRAS_ENTREVISTA, '1'); } catch (e) {}
                setTimeout(function () { window.location.reload(); }, 1500);
                return;
            }
            pintarConfig(r);
            var prio = ((r.configuracion || {}).prioridades || [])[0];
            // KPI-DISP-01: la entrevista arma los indicadores del Tablero (o los propone, si ya los elegiste a mano).
            var tab = (r.tablero || {}).aplicados, txtTab = '';
            if (tab > 0) { txtTab = ' Armé tu Tablero con ' + tab + ' indicador' + (tab === 1 ? '' : 'es') + ' de las partes que usás; podés cambiarlos con «Elegir indicadores».'; }
            else if (tab === -1) { txtTab = ' No toqué tu Tablero porque elegiste los indicadores a mano. Si querés, en «Elegir indicadores» te marco los recomendados.'; }
            pintar(agente.nombre, 'agp-agente', '<div class="agp-texto">Listo, ya sé cómo es tu empresa.' + escapar(txtTab) +
                   (prio ? ' ¿Querés que miremos cómo viene «' + escapar(prio.titulo) + '» y pongamos una meta? Preguntame.' : '') +
                   '</div>');
        }).fail(function (xhr) {
            var r = xhr && xhr.responseJSON;
            $acc.html('<a class="agp-cfg-confirmar">Confirmar</a><a class="agp-cfg-iniciar">Corregir</a>');
            $('#agp-config .agp-cfg-msg').prop('hidden', false).text((r && r.error) || 'No se pudo guardar.');
        });
    });

    // Lo que Kuntur ya avisó y sigue mirando. "No insistas" deja de avisar
    // de esa meta hasta que vuelva a cumplirse.
    var seguimiento = [];
    function cargarSeguimiento() {
        $.getJSON(BASE + 'kuntur_avisos').done(function (r) {
            seguimiento = r.avisos || [];
            var $s = $('#agp-seguimiento').empty();
            seguimiento.forEach(function (x, i) {
                $s.append('<div class="agp-seg ' + escapar(x.estado) + (x.silenciado ? ' silenciado' : '') + '" data-i="' + i + '">' +
                          '<strong>' + escapar(x.titulo) + '</strong>' + escapar(x.cuerpo) + ' ' +
                          '<a class="agp-seg-silenciar">' + (x.silenciado ? 'Volver a avisarme' : 'No insistas') + '</a></div>');
            });
        });
    }
    $('#agp-seguimiento').on('click', '.agp-seg-silenciar', function () {
        var x = seguimiento[$(this).closest('.agp-seg').data('i')];
        kunturPost('kuntur_silenciar', { objetivo_id: x.objetivo_id, silenciado: x.silenciado ? 'false' : 'true' })
            .always(cargarSeguimiento);
    });

    // Lo que Kuntur le pidió medir a Quirqui (AGENTE-CO-06, R11): el
    // administrador lo ve y lo cancela.
    var NOMBRE_INDICADOR = {
        kpi_get_valor: 'Indicador', tar_get_atrasadas: 'Tareas atrasadas', tar_get_tareas: 'Tareas',
        tar_get_pedidos: 'Pedidos de trabajo', man_get_kpi_disponibilidad: 'Disponibilidad',
        man_get_kpi_mttr: 'Tiempo medio de reparación', man_get_kpi_mttf: 'Tiempo medio entre fallas',
        man_get_kpi_fallas: 'Fallas'
    };
    function cargarMediciones() {
        $.getJSON(BASE + 'kuntur_mediciones').done(function (r) {
            var activas = (r.mediciones || []).filter(function (m) { return m.estado === 'activa'; });
            var evaluadas = (r.mediciones || []).filter(function (m) { return m.evaluacion; });
            var $m = $('#agp-mediciones').empty();
            pintarEvaluadas($m, evaluadas);
            if (!activas.length) { return; }
            $m.append('<div class="agp-med-tit">Lo que estoy midiendo</div>');
            activas.forEach(function (m) {
                var nombre = NOMBRE_INDICADOR[m.indicador] || m.indicador;
                if (m.parametros && m.parametros.kpi) { nombre += ' ' + m.parametros.kpi; }
                var ultimo = (m.resultados || [])[0];
                var dato = ultimo ? 'último: ' + (ultimo.valor === null ? 'sin dato' : numero(ultimo.valor)) + ' (' + fecha(ultimo.fecha) + ')'
                                  : 'todavía sin medir';
                var plan = m.avance_plan ? ' · plan: ' + m.avance_plan.finalizadas + ' de ' + m.avance_plan.tareas +
                                           ' tareas terminadas' + (m.avance_plan.atrasadas ? ', ' + m.avance_plan.atrasadas + ' atrasadas' : '') : '';
                $m.append('<div class="agp-med" data-id="' + parseInt(m.medicion_id, 10) + '">' + escapar(nombre) +
                          ' <span class="agp-med-dato">' + m.frecuencia + ', hasta el ' + fecha(m.hasta) + ' · ' + dato + escapar(plan) + '</span>' +
                          '<a class="agp-med-cancelar">Cancelar</a></div>');
            });
        });
    }
    // Planes cuya medicion termino (AGENTE-CO-05): funcionó / no funcionó / sin datos.
    var RESULTADO_PLAN = { funciono: '✅ funcionó', no_funciono: '⚠️ no movió el indicador', sin_datos: '❔ sin datos suficientes' };
    function pintarEvaluadas($m, evaluadas) {
        if (!evaluadas.length) { return; }
        $m.append('<div class="agp-med-tit">Planes que terminaron</div>');
        evaluadas.slice(0, 5).forEach(function (m) {
            var e = m.evaluacion, nombre = NOMBRE_INDICADOR[m.indicador] || m.indicador;
            if (m.parametros && m.parametros.kpi) { nombre += ' ' + m.parametros.kpi; }
            var dato = e.resultado === 'sin_datos' ? '' :
                ' · de ' + numero(e.valor_inicial) + ' (' + fecha(e.fecha_inicial) + ') a ' + numero(e.valor_final) + ' (' + fecha(e.fecha_final) + ')';
            $m.append('<div class="agp-med">' + escapar(nombre) + ' — pedido ' + parseInt(m.petr_id, 10) +
                      ' <span class="agp-med-dato">' + (RESULTADO_PLAN[e.resultado] || '') + dato + '</span></div>');
        });
    }
    $('#agp-mediciones').on('click', '.agp-med-cancelar', function () {
        kunturPost('kuntur_cancelar_medicion', { medicion_id: $(this).closest('.agp-med').data('id') })
            .always(cargarMediciones);
    });

    // Cada mensaje dice quién y a qué hora, y se puede copiar como texto (pedido del PM 2026-12-14).
    function hora(d) {
        d = d || new Date();
        var hoy = new Date(), dos = function (n) { return (n < 10 ? '0' : '') + n; };
        var hm = dos(d.getHours()) + ':' + dos(d.getMinutes());
        return d.toDateString() === hoy.toDateString() ? hm : dos(d.getDate()) + '/' + dos(d.getMonth() + 1) + ' ' + hm;
    }
    // Cada mensaje propio lleva «Editar», y «Parar» mientras se arma la respuesta (PM, 2026-12-16).
    function htmlUsuario(texto, agenteClave, fecha) {
        return htmlMsg('Vos', 'agp-usuario', '<div class="agp-texto">' + escapar(texto) + '</div>' +
            '<div class="agp-acciones" data-agente="' + escapar(agenteClave) + '"><span class="agp-detenido" hidden>Detenido</span>' +
            '<button type="button" class="agp-parar" title="Parar la respuesta">⏹ Parar</button> ' +
            '<button type="button" class="agp-editar" title="Cambiar este mensaje y volver a enviarlo">✏️ Editar</button></div>', fecha);
    }
    function htmlMsg(quien, clase, html, fecha) {
        return '<div class="agp-msg ' + clase + '"><div class="agp-quien"><span>' + escapar(quien) + '</span>' +
               '<span class="agp-hora">' + hora(fecha) + '</span></div>' +
               html + '</div>';
    }
    function pintar(quien, clase, html) {
        $conv.append(htmlMsg(quien, clase, html));
        alFinal();
    }

    // --- metas que propone Kuntur (AGENTE-CO-03) --------------------------------
    // No están grabadas: "Cargar meta" la graba el administrador, con su sesión.
    var OBJETIVOS = '<?= base_url() ?>index.php/Objetivos/';
    function numero(v) { var n = parseFloat(v); return isNaN(n) ? escapar(v) : n.toLocaleString('es-AR', { maximumFractionDigits: 2 }); }
    function fecha(iso) { var p = String(iso || '').split('-'); return p.length === 3 ? p[2] + '/' + p[1] + '/' + p[0] : escapar(iso); }
    // Las propuestas quedan acá, no en un atributo: escapar() no escapa comillas.
    var metasPropuestas = [];
    function tarjetaMeta(m) {
        metasPropuestas.push(m);
        return '<div class="agp-meta" data-i="' + (metasPropuestas.length - 1) + '">' +
               '<strong>Meta propuesta: ' + escapar(m.titulo) + ' ' + (m.operador === '>=' ? '≥' : '≤') + ' ' +
               numero(m.meta) + ' para el ' + fecha(m.hasta) + '</strong>' +
               (m.responsable ? 'Responsable: ' + escapar(m.responsable) : '') +
               '<div class="agp-meta-motivo">' + escapar(m.motivo) + '</div>' +
               '<div class="agp-meta-acciones"><a class="agp-meta-cargar">Cargar meta</a><a class="agp-meta-no">Ahora no</a></div>' +
               '<div class="agp-meta-msg" hidden></div></div>';
    }
    $conv.on('click', '.agp-meta-cargar', function () {
        var $t = $(this).closest('.agp-meta'), m = metasPropuestas[$t.data('i')], $msg = $t.find('.agp-meta-msg');
        $t.find('.agp-meta-acciones').hide();
        $.post(OBJETIVOS + 'guardar', { kpi: m.kpi, operador: m.operador, meta: m.meta, hasta: m.hasta,
                                        responsable: m.responsable || '', propuesto_por: 'kuntur' })
            .done(function () {
                $msg.prop('hidden', false).attr('class', 'agp-meta-msg text-success').text('Meta cargada. La ves en el Tablero, en Metas.');
                if (window.TZMetas) { window.TZMetas.recargar(); }
            })
            .fail(function (xhr) {
                var r = xhr && xhr.responseJSON;
                $msg.prop('hidden', false).attr('class', 'agp-meta-msg text-danger')
                    .text(r && r.error === 'solo_administrador' ? 'Solo el administrador de la empresa carga metas.'
                          : (r && r.error) || 'No se pudo cargar la meta.');
                $t.find('.agp-meta-acciones').show();
            });
    });
    $conv.on('click', '.agp-meta-no', function () {
        var $t = $(this).closest('.agp-meta');
        $t.slideUp(150, function () { $t.remove(); });
    });

    // --- cargas que propone Kuntur (ADR-A12) -----------------------------------
    // Se muestra lo que se va a grabar; "Cargar" manda solo el id.
    function tablaFilas(filas) {
        var cols = [];
        filas.forEach(function (f) { Object.keys(f || {}).forEach(function (k) { if (cols.indexOf(k) < 0) { cols.push(k); } }); });
        return '<table><tr>' + cols.map(function (k) { return '<th>' + escapar(k) + '</th>'; }).join('') + '</tr>' +
               filas.map(function (f) {
                   return '<tr>' + cols.map(function (k) { return '<td>' + escapar(f[k]) + '</td>'; }).join('') + '</tr>';
               }).join('') + '</table>';
    }
    function tarjetaCarga(c) {
        var html = '<div class="agp-carga" data-carga="' + escapar(c.carga_id) + '"><strong>Para cargar: ' + escapar(c.titulo) + '</strong>' +
                   (c.simulado ? '<em>Simulación: todavía no se graba en el sistema real.</em><br>' : '');
        Object.keys(c.datos || {}).forEach(function (k) { html += escapar(k) + ': ' + escapar(c.datos[k]) + '<br>'; });
        if ((c.filas || []).length) {
            html += tablaFilas(c.filas);
            if (c.total_filas > c.filas.length) { html += 'Y ' + (c.total_filas - c.filas.length) + ' más (' + c.total_filas + ' en total).'; }
        }
        return html + '<div class="agp-carga-acciones"><a class="agp-carga-si">Cargar</a><a class="agp-carga-no">Ahora no</a></div>' +
               '<div class="agp-carga-msg" hidden></div></div>';
    }
    function responderCarga($t, ruta) {
        var $msg = $t.find('.agp-carga-msg');
        $t.find('.agp-carga-acciones').hide();
        return $.post(BASE + ruta, { carga_id: String($t.data('carga')) })
            .fail(function (xhr) {
                var r = xhr && xhr.responseJSON;
                $msg.prop('hidden', false).attr('class', 'agp-carga-msg text-danger').text((r && r.error) || 'No se pudo.');
                $t.find('.agp-carga-acciones').show();
            });
    }
    $conv.on('click', '.agp-carga-si', function () {
        var $t = $(this).closest('.agp-carga');
        responderCarga($t, 'kuntur_cargar').done(function (r) {
            var bien = r.estado === 'ejecutada';
            // La planilla ya está cargada: no hace falta seguir mandándosela a Kuntur.
            if (bien && planilla && $t.find('table').length) { usarPlanilla(null); pintarAdjunto(); }
            $t.find('.agp-carga-msg').prop('hidden', false)
              .attr('class', 'agp-carga-msg ' + (bien ? 'text-success' : 'text-danger'))
              .text(bien ? 'Cargado.' : 'No se cargó nada: ' + (r.error || 'hubo un error.') +
                    ' Contale a Kuntur qué pasó y la arma de nuevo.');
        });
    });
    $conv.on('click', '.agp-carga-no', function () {
        var $t = $(this).closest('.agp-carga');
        responderCarga($t, 'kuntur_descartar').done(function () { $t.slideUp(150, function () { $t.remove(); }); });
    });

    // --- plan de acción de Kuntur (ADR-A13, opción B) ---------------------------
    // Nada se crea en Tareas hasta "Aceptar"; ahí se crea con la sesión de este
    // administrador. La tarjeta solo manda el id: se crea lo que quedó guardado.
    function semanas(h) {
        return h.semana_desde === h.semana_hasta ? 'semana ' + h.semana_desde
             : 'semanas ' + h.semana_desde + '-' + h.semana_hasta;
    }
    function tarjetaPlan(p) {
        var html = '<div class="agp-plan" data-plan="' + escapar(p.plan_id) + '">' +
            '<span class="agp-plan-tit">🦅 Kuntur te propone un plan</span>' +
            (p.simulado ? '<em>Simulación: al aceptar todavía no se crea en Tareas.</em><br>' : '') +
            '<strong>Por qué:</strong> ' + escapar(p.porque) + '<br>' +
            '<strong>Qué espero lograr:</strong> ' + escapar(p.objetivo) + '<br>' +
            /* Indicador, meta y plazo los propone siempre Kuntur y el administrador los convalida
               (pedido del PM, 2026-12-08). El porqué y lo de la entrevista van plegados. */
            (p.meta ? '<div class="agp-plan-imp">' +
                '<div><span>📈 Indicador</span>' + escapar(p.meta.titulo) + '</div>' +
                '<div><span>🎯 Meta</span>' + (p.meta.operador === '>=' ? '≥' : '≤') + ' ' + numero(p.meta.meta) + '</div>' +
                '<div><span>📅 Plazo</span>' + fecha(p.meta.hasta) + ' <small>(plan de ' + parseInt(p.semanas, 10) + ' semanas)</small></div>' +
                '<div class="agp-plan-imp-preg">¿Te parecen bien? Si querés otros, tocá ✏️ Pedir cambios.</div></div>' : '') +
            (function () {
                var j = p.justificacion || {}, tuvo = p.tuvo_en_cuenta || [], filas = '';
                [['indicador', 'Por qué este indicador'], ['meta', 'Por qué esta meta'], ['plazo', 'Por qué este plazo']]
                    .forEach(function (c) { if (j[c[0]]) { filas += '<p><b>' + c[1] + ':</b> ' + escapar(j[c[0]]) + '</p>'; } });
                if (tuvo.length) {
                    filas += '<p><b>🏢 Tuve en cuenta de tu empresa:</b></p><ul>' +
                        tuvo.map(function (t) { return '<li>' + escapar(t.texto) + '</li>'; }).join('') + '</ul>';
                }
                return filas ? '<details class="agp-plan-just"><summary>Ver por qué te lo propongo</summary>' + filas + '</details>' : '';
            })() +
            '<div class="agp-plan-resumen">📁 Pedido: «' + escapar(p.pedido.nombre) + '» · ' + escapar(p.proceso) + ' · ' +
            p.hitos.length + ' hitos · ' + parseInt(p.total_tareas, 10) + ' tareas · ' + parseInt(p.semanas, 10) + ' semanas</div>' +
            '<ol>';
        (p.hitos || []).forEach(function (h) {
            html += '<li>' + escapar(h.nombre) + ' <span class="agp-plan-semanas">(' + semanas(h) + ')</span><ul>';
            (h.tareas || []).forEach(function (t) {
                html += '<li>' + escapar(t.nombre) +
                        (t.responsable_sugerido ? ' <span class="agp-plan-sug">→ sugerido: ' + escapar(t.responsable_sugerido) + '</span>' : '') + '</li>';
            });
            html += '</ul></li>';
        });
        return html + '</ol><div class="agp-plan-acciones"><a class="agp-plan-si">✅ Aceptar</a>' +
            '<a class="agp-plan-cambios">✏️ Pedir cambios</a><a class="agp-plan-no">❌ No lo quiero</a></div>' +
            '<div class="agp-plan-motivos" hidden>¿Por qué no? ' +
            '<button type="button" data-motivo="no_es_prioridad">No es prioridad</button>' +
            '<button type="button" data-motivo="ya_lo_hacemos">Ya lo estamos haciendo</button>' +
            '<button type="button" data-motivo="no_aplica">No aplica</button>' +
            '<button type="button" data-motivo="otro">Otro</button>' +
            '<textarea maxlength="1000" placeholder="Contale a Kuntur más, si querés (opcional)"></textarea></div>' +
            '<div class="agp-plan-msg" hidden></div></div>';
    }
    function cargarPlanes() {
        $.getJSON(BASE + 'kuntur_planes').done(function (r) {
            var $p = $('#agp-planes').empty();
            (r.planes || []).forEach(function (p) { $p.append(tarjetaPlan(p)); });
        }).fail(function () { $('#agp-planes').empty(); });
    }
    // El mismo plan puede estar en la charla y arriba: se responde una sola vez.
    function otrasCopias($t) {
        $('#agp-panel .agp-plan').filter(function () { return $(this).data('plan') === $t.data('plan'); }).not($t).remove();
    }
    function mensajePlan($t, clase, texto) {
        $t.find('.agp-plan-msg').prop('hidden', false).attr('class', 'agp-plan-msg ' + clase).text(texto);
    }
    $('#agp-panel').on('click', '.agp-plan-si', function () {
        var $t = $(this).closest('.agp-plan');
        $t.find('.agp-plan-acciones, .agp-plan-motivos').hide();
        mensajePlan($t, 'text-muted', 'Creando el pedido...');
        $.post(BASE + 'kuntur_plan_aceptar', { plan_id: String($t.data('plan')) })
            .done(function (r) {
                otrasCopias($t);
                if (r.estado !== 'aceptada') {
                    mensajePlan($t, 'text-danger', 'No se creó nada: ' + (r.error || 'hubo un error.') +
                                ' Contale a Kuntur qué pasó y lo arma de nuevo.');
                    return;
                }
                if (r.simulado) {
                    mensajePlan($t, 'text-success', 'Aceptado (simulación): quedó registrado, todavía no en Tareas.');
                    return;
                }
                mensajePlan($t, 'text-success', 'Listo: el pedido quedó en Tareas, sin responsables. Asignalos desde Planificación.');
                // La meta del pedido (TAR-METAS) se carga con la sesión de este administrador.
                if (r.meta && r.petr_id) {
                    $.post('<?= base_url() ?>traz-comp-bpm/Pedidotrabajo/guardarMeta/' + encodeURIComponent(r.petr_id),
                           { kpi: r.meta.kpi, operador: r.meta.operador, meta: r.meta.meta, hasta: r.meta.hasta })
                        .done(function (m) {
                            try { m = typeof m === 'string' ? JSON.parse(m) : m; } catch (e) { m = {}; }
                            if (!m || !m.ok) { mensajePlan($t, 'text-warning', 'El pedido quedó creado, pero la meta no: ' +
                                                ((m && m.error) || 'cargala desde Planificación.')); }
                        })
                        /* Sin esto decía «Listo» aunque la meta no se hubiera cargado (PM, 2026-12-16, H-91). */
                        .fail(function () { mensajePlan($t, 'text-warning',
                            'El pedido quedó creado, pero la meta no se pudo cargar. Cargala desde Planificación Tareas.'); });
                }
            })
            .fail(function (xhr) {
                var r = xhr && xhr.responseJSON;
                mensajePlan($t, 'text-danger', (r && (r.error || r.detail)) || 'No se pudo.');
                $t.find('.agp-plan-acciones').show();
            });
    });
    $('#agp-panel').on('click', '.agp-plan-cambios', function () {
        var $t = $(this).closest('.agp-plan');
        var nombre = $t.find('.agp-plan-resumen').text().replace(/^.*«|».*$/g, '');
        if (agente.rol !== 'coach') { elegir('kuntur'); }
        $('#agp-pregunta').val('Quiero cambios en el plan «' + nombre + '»: ').focus();
    });
    $('#agp-panel').on('click', '.agp-plan-no', function () {
        var $m = $(this).closest('.agp-plan').find('.agp-plan-motivos').prop('hidden', false);
        $m[0].scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    });
    $('#agp-panel').on('click', '.agp-plan-motivos button', function () {
        var $t = $(this).closest('.agp-plan');
        $.post(BASE + 'kuntur_plan_descartar', { plan_id: String($t.data('plan')), motivo: $(this).data('motivo'),
                                                 texto: $.trim($t.find('.agp-plan-motivos textarea').val()) })
            .done(function () { otrasCopias($t); $t.slideUp(150, function () { $t.remove(); }); })
            .fail(function () { mensajePlan($t, 'text-danger', 'No se pudo. Probá de nuevo.'); });
    });

    function htmlFeedback(id, util) {
        var el = function (u) { return util === u ? ' class="elegido"' : ''; };
        return '<div class="agp-feedback" data-interaccion="' + escapar(id) + '">' +
               '<button type="button" data-util="1" title="Me sirvió"' + el(true) + '>👍</button> ' +
               '<button type="button" data-util="0" title="No me sirvió"' + el(false) + '>👎</button> ' +
               // Al lado de los pulgares, copia solo esta respuesta (pedido del PM 2026-12-14).
               '<button type="button" class="agp-copiar" title="Copiar esta respuesta">📋</button>' +
               '<div class="agp-motivos" hidden>¿Qué pasó? (opcional)<br>' +
               '<button type="button" data-motivo="no_entendio">No era eso</button>' +
               '<button type="button" data-motivo="incompleta">Incompleta</button>' +
               '<button type="button" data-motivo="respuesta_incorrecta">Dato equivocado</button>' +
               '<button type="button" data-motivo="otro" data-texto="No se entiende">No se entiende</button>' +
               '<textarea maxlength="2000" placeholder="Contanos más, si querés"></textarea>' +
               '<button type="button" class="agp-motivo-enviar">Enviar</button></div></div>';
    }
    function htmlTexto(r) {
        return '<div class="agp-texto">' + conEnlaces(r.error ? escapar(r.respuesta) : formato(escapar(r.respuesta))) + '</div>';
    }
    function pintarRespuesta(r) {
        var html = htmlTexto(r);
        (r.propuestas_meta || []).forEach(function (m) { html += tarjetaMeta(m); });
        (r.propuestas_carga || []).forEach(function (c) { html += tarjetaCarga(c); });
        (r.propuestas_plan || []).forEach(function (p) { html += tarjetaPlan(p); });
        // Lo que anotó de la empresa en esta respuesta (D-106).
        if ((r.aprendizajes || []).some(function (a) { return a.anotado; })) {
            html += '<div class="agp-anotado">📝 Lo anoté para tu empresa.</div>';
            if (typeof cargarAprendizajes === 'function' && !$('#agp-kuntur-caja').prop('hidden')) { cargarAprendizajes(); }
        }
        if (!r.error && r.interaccion_id) { html += htmlFeedback(r.interaccion_id); }
        // Mientras espere respuesta, el plan está también arriba (PM, 2026-12-16). El bloque no se
        // abre solo: la tarjeta ya se está viendo en la charla.
        if ((r.propuestas_plan || []).length) { kunturFijado = true; cargarPlanes(); }
        pintar(agente.nombre, r.error ? 'agp-agente agp-error' : 'agp-agente', html);
    }

    // --- historial (pedido del PM 2026-12-14) -----------------------------------
    // Al cargar la página se traen las últimas vueltas; «Cargar mensajes anteriores»
    // trae la tanda anterior sin mover lo que se está leyendo. Las tarjetas no se
    // repiten: las que esperan una decisión están en «Lo que te propone Kuntur».
    var hist = { masViejo: null, cargando: false, vistoAlAbrir: false };
    function nombreDe(clave) {
        var a = disponibles.filter(function (x) { return x.clave === clave; })[0];
        return a ? a.nombre : (clave ? clave.charAt(0).toUpperCase() + clave.slice(1) : 'Asistente');
    }
    function cargarHistorial() {
        if (hist.cargando) { return; }
        hist.cargando = true;
        var primera = !hist.masViejo, $barra = $('#agp-hist-barra');
        $barra.find('.agp-hist-estado').text(primera ? '' : 'Cargando…');
        $.getJSON(BASE + 'historial', primera ? {} : { antes: hist.masViejo })
            .done(function (r) {
                var ya = {};
                $conv.find('.agp-feedback[data-interaccion]').each(function () { ya[$(this).data('interaccion')] = 1; });
                var html = '';
                (r.mensajes || []).forEach(function (m) {
                    if (ya[m.interaccion_id]) { return; }
                    var f = new Date(m.fecha);
                    html += htmlUsuario(m.pregunta, m.agente, f);
                    html += htmlMsg(nombreDe(m.agente), m.error ? 'agp-agente agp-error' : 'agp-agente',
                                    htmlTexto(m) + (m.error ? '' : htmlFeedback(m.interaccion_id, m.util)), f);
                });
                if ((r.mensajes || []).length) { hist.masViejo = r.mensajes[0].fecha; }
                var c = $conv[0], alto = c.scrollHeight, arriba = c.scrollTop;
                $('#agp-historial').prepend(html);
                if (html) { $conv.addClass('agp-con-historial'); }
                $barra.prop('hidden', !html && primera);
                $barra.find('.agp-hist-mas').prop('hidden', !r.hay_mas);
                $barra.find('.agp-hist-estado').text(r.hay_mas ? '' : (primera ? '' : 'No hay mensajes más viejos.'));
                // La primera tanda deja ver lo último; las siguientes no mueven lo que se está leyendo.
                if (primera) { alFinal(); } else { c.scrollTop = arriba + (c.scrollHeight - alto); }
            })
            .fail(function () {
                $barra.prop('hidden', false).find('.agp-hist-estado')
                      .html('No pude traer los mensajes anteriores. <a href="#" class="agp-hist-mas">Reintentar</a>');
            })
            .always(function () { hist.cargando = false; });
    }
    $conv.on('click', '.agp-hist-mas', function (e) { e.preventDefault(); cargarHistorial(); });

    // --- copiar como texto (pedido del PM 2026-12-14) -----------------------------
    // Tools corre por http en varios ambientes y ahí el navegador no deja usar el
    // portapapeles moderno: se copia con un cuadro de texto oculto.
    function copiar(texto, $b) {
        function listo(ok) {
            if (!$b) { return; }
            var antes = $b.data('texto') || $b.html();
            // En la cabecera el botón es chico: solo la marca (prueba en navegador 2026-12-14).
            var chico = $b.hasClass('agp-copiar-todo');
            $b.data('texto', antes).html(ok ? (chico ? '✔' : '✔ Copiado') : (chico ? '✖' : 'No se pudo copiar'))
              .toggleClass('copiado', ok);
            setTimeout(function () { $b.html(antes).removeClass('copiado'); }, 1800);
        }
        function aMano() {
            var $t = $('<textarea readonly>').val(texto)
                .css({ position: 'fixed', top: 0, left: 0, opacity: 0, width: '1px', height: '1px' }).appendTo($panel);
            $t[0].select();
            var ok = false;
            try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
            $t.remove();
            listo(ok);
        }
        if (window.isSecureContext && navigator.clipboard && navigator.clipboard.writeText) {
            navigator.clipboard.writeText(texto).then(function () { listo(true); }, aMano);
        } else {
            aMano();
        }
    }
    function textoDe($m) {
        var t = $m.find('.agp-texto').first()[0];
        return t ? $.trim(t.innerText || t.textContent || '') : '';
    }
    $conv.on('click', '.agp-copiar', function () {
        copiar(textoDe($(this).closest('.agp-msg')), $(this));
    });
    $panel.on('click', '.agp-copiar-todo', function () {
        var partes = [];
        $conv.find('.agp-msg').not('.agp-pensando-wrap').each(function () {
            var $m = $(this), q = $m.find('.agp-quien');
            partes.push(q.children('span').first().text() + ' (' + q.find('.agp-hora').text() + '):\n' + textoDe($m));
        });
        copiar(partes.length ? partes.join('\n\n') : '', $(this));
    });

    /* Enter y el botón mandan sin pasar por el submit del formulario: algunas pantallas de Tools
       (Pedidos Trabajo) le aplican su validador a todos los formularios de la página y el envío
       quedaba trabado (prueba en navegador 2026-12-04, F38). */
    function enviarDesdeCaja(e) {
        if (e) { e.preventDefault(); e.stopImmediatePropagation(); }
        if ($('#agp-enviar').prop('disabled') || subiendo) { return; }
        var texto = $.trim($('#agp-pregunta').val());
        // Con un archivo recién agregado alcanza con tocar enviar.
        var nueva = planilla && !planilla.usada && esCoach();
        if (nueva) {
            texto = texto ? texto + '\n📎 ' + planilla.nombre : 'Te subí la planilla «' + planilla.nombre + '». ¿Cómo la cargamos?';
        }
        if (!texto) { return; }
        $('#agp-pregunta').val('').attr('placeholder', CAJA);
        enviar(texto);
    }
    $('#agp-form').on('submit', enviarDesdeCaja);
    $('#agp-pregunta').on('keydown', function (e) { if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) { enviarDesdeCaja(e); } });
    $('#agp-enviar').on('click', enviarDesdeCaja);

    // --- archivos en el chat (ADR-A12, lote 2; rehecho por pedido del PM, 2026-12-16) ---
    // Se suman con el + o arrastrándolos sobre el chat. Por ahora solo los usa Kuntur, y solo
    // planillas. Mientras esté, cada pregunta a Kuntur lleva su id: ve los encabezados y 20
    // filas, y propone la carga como tarjeta.
    // Se recuerda en esta pestaña: al recargar la página, Kuntur la perdía a mitad de la carga.
    var PLANILLA = 'tzag-planilla', planilla = null, subiendo = false;
    try { planilla = JSON.parse(sessionStorage.getItem(PLANILLA)); } catch (e) {}
    function usarPlanilla(p) {
        planilla = p;
        try { if (p) { sessionStorage.setItem(PLANILLA, JSON.stringify(p)); } else { sessionStorage.removeItem(PLANILLA); } } catch (e) {}
    }
    function esCoach() { return agente.rol === 'coach'; }
    function pintarAdjunto(msg, error) {
        var $a = $('#agp-adjunto').toggleClass('error', !!error);
        if (!msg && planilla && esCoach()) {
            msg = '📎 ' + planilla.nombre + ' · ' + planilla.total_filas + ' filas' + (planilla.usada ? ' · Kuntur la está usando' : '');
        }
        if (!msg) { $a.prop('hidden', true).empty(); return; }
        $a.prop('hidden', false).html('<span>' + escapar(msg) + '</span>' +
            (subiendo ? '' : '<button type="button" class="agp-adjunto-quitar" title="Quitar" aria-label="Quitar">&times;</button>'));
    }
    function adjuntar(archivos) {
        var archivo = archivos && archivos[0];
        if (!archivo || subiendo) { return; }
        if (!esCoach()) {
            return pintarAdjunto(disponibles.some(function (a) { return a.rol === 'coach'; })
                ? 'Los archivos los recibe Kuntur: elegí su pestaña, arriba, y volvé a soltarlo.'
                : agente.nombre + ' todavía no recibe archivos.', true);
        }
        if (archivos.length > 1) { return pintarAdjunto('Agregá de a un archivo por vez.', true); }
        if (!/\.(xlsx|csv)$/i.test(archivo.name)) {
            return pintarAdjunto('No puedo leer «' + archivo.name + '». Por ahora solo planillas de Excel (.xlsx) o .csv.', true);
        }
        var datos = new FormData();
        datos.append('planilla', archivo);
        subiendo = true;
        pintarAdjunto('Subiendo ' + archivo.name + '…');
        $.ajax({ url: BASE + 'kuntur_planilla', type: 'POST', data: datos, processData: false, contentType: false })
            .done(function (r) {
                subiendo = false; usarPlanilla(r); pintarAdjunto();
                $('#agp-pregunta').attr('placeholder', 'Contale qué hacer, o tocá enviar').focus();
            })
            .fail(function (xhr) {
                var r = xhr && xhr.responseJSON;
                subiendo = false;
                pintarAdjunto((r && r.error) || 'No se pudo subir el archivo. Probá de nuevo.', true);
            });
    }
    $('#agp-adjuntar').on('click', function () { $('#agp-archivo').trigger('click'); });
    $('#agp-archivo').on('change', function () { adjuntar(this.files); $(this).val(''); });
    $('#agp-adjunto').on('click', '.agp-adjunto-quitar', function () {
        // Con un aviso de error a la vista, la cruz saca el aviso y no el archivo que ya estaba.
        if (!$('#agp-adjunto').hasClass('error')) { usarPlanilla(null); }
        pintarAdjunto(); $('#agp-pregunta').attr('placeholder', CAJA);
    });
    var CAJA = $('#agp-pregunta').attr('placeholder'), arrastre = null;
    function traeArchivos(e) {
        var t = e.originalEvent.dataTransfer;
        return !!t && Array.prototype.indexOf.call(t.types || [], 'Files') >= 0;
    }
    function soltar(ver) {
        var r = $panel[0].getBoundingClientRect();
        $('#agp-soltar').prop('hidden', !ver).css({ left: r.left, top: r.top, width: r.width, height: r.height });
    }
    $panel.on('dragenter dragover', function (e) {
        if (!traeArchivos(e) || $('body').hasClass('agp-obligatoria')) { return; }
        e.preventDefault(); soltar(true);
        // «dragleave» salta con cada cosa de adentro: se apaga cuando deja de llegar «dragover».
        clearTimeout(arrastre); arrastre = setTimeout(function () { soltar(false); }, 250);
    }).on('drop', function (e) {
        if (!traeArchivos(e)) { return; }
        e.preventDefault(); clearTimeout(arrastre); soltar(false);
        if (!$('body').hasClass('agp-obligatoria')) { adjuntar(e.originalEvent.dataTransfer.files); }
    });

    // La consulta sigue en el motor aunque Tools haya dejado de esperar: se pregunta cada
    // 4 s, hasta 5 minutos más, y se muestra con sus tarjetas (PM, 2026-12-16).
    function seguirEsperando(id, envio, error, xhr) {
        var hasta = Date.now() + 5 * 60000, fallos = 0;
        function rendirse() { if (error) { envio.resolve(error); } else { envio.reject(xhr); } }
        function otraVez() { if (Date.now() > hasta) { rendirse(); } else { setTimeout(preguntar, 4000); } }
        function preguntar() {
            $.getJSON(BASE + 'consulta_pendiente', { pedido_id: id }).done(function (r) {
                fallos = 0;
                if (r.estado === 'lista') { envio.resolve(r.respuesta); }
                else if (envio.state() !== 'pending') { return; }
                else if (r.estado === 'en_curso') { $('.agp-pensando').text('Está llevando más de lo normal, pero sigo trabajando en eso…'); otraVez(); }
                else { rendirse(); }
            }).fail(function () { if (++fallos >= 3) { rendirse(); } else { otraVez(); } });
        }
        preguntar();
    }
    var enCurso = null;
    // «Parar»: se deja de esperar ya, y se avisa al agente para que corte el trabajo.
    function parar() {
        if (!enCurso) { return; }
        var c = enCurso;
        $.post(BASE + 'consulta_parar', { pedido_id: c.id });
        c.envio.reject({ parado: true });
        c.xhr.abort();
    }
    $conv.on('click', '.agp-parar', parar);

    // --- editar un mensaje propio -------------------------------------------------
    // El último se reemplaza: su respuesta se va y llega la nueva. Uno más viejo se manda
    // como mensaje nuevo, al final, para no perder lo que se habló después.
    $conv.on('click', '.agp-editar', function () {
        var $m = $(this).closest('.agp-msg');
        if ($m.hasClass('agp-en-curso')) { parar(); }
        $conv.find('.agp-edicion').remove(); $conv.find('.agp-editando').removeClass('agp-editando');
        $m.addClass('agp-editando').append('<div class="agp-edicion"><textarea maxlength="4000" aria-label="Tu mensaje"></textarea>' +
            '<div><button type="button" class="agp-editar-no">Cancelar</button> ' +
            '<button type="button" class="agp-editar-enviar">Enviar</button></div></div>');
        $m.find('textarea').val($m.children('.agp-texto').text()).focus();
    });
    function cerrarEdicion($m) { $m.removeClass('agp-editando').find('.agp-edicion').remove(); }
    $conv.on('click', '.agp-editar-no', function () { cerrarEdicion($(this).closest('.agp-msg')); });
    $conv.on('keydown', '.agp-edicion textarea', function (e) {
        if (e.key === 'Escape') { e.stopPropagation(); cerrarEdicion($(this).closest('.agp-msg')); }
        if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) {
            e.preventDefault(); $(this).closest('.agp-msg').find('.agp-editar-enviar').trigger('click');
        }
    });
    $conv.on('click', '.agp-editar-enviar', function () {
        var $m = $(this).closest('.agp-msg'), texto = $.trim($m.find('textarea').val());
        if (!texto || $('#agp-enviar').prop('disabled')) { return; }
        var clave = String($m.find('.agp-acciones').data('agente') || agente.clave), reemplaza = '';
        cerrarEdicion($m);
        if ($m.is($conv.find('.agp-usuario').last())) {
            var $sigue = $m.nextAll('.agp-msg');
            reemplaza = String($sigue.find('.agp-feedback[data-interaccion]').last().data('interaccion') || $m.data('reemplaza') || '');
            $sigue.remove(); $m.remove();
        }
        elegir(clave);
        enviar(texto, reemplaza);
    });

    function enviar(texto, reemplaza) {
        $('#agp-enviar').prop('disabled', true);
        $conv.append(htmlUsuario(texto, agente.clave));
        var $mio = $conv.children('.agp-usuario').last().addClass('agp-en-curso').data('reemplaza', reemplaza || '');
        pintar(agente.nombre, 'agp-agente agp-pensando-wrap', '<div class="agp-texto agp-pensando">Pensando...</div>');
        estado('pensando');
        setTimeout(function () { $('.agp-pensando').text('Buscando y revisando los datos…'); }, 12000);
        SONIDO.pensar();
        var latido = setInterval(SONIDO.pensar, 3000);

        var pedido = { pregunta: texto, pantalla: pantallaActual(), agente: agente.clave };
        var ventana = ventanaActual();
        if (ventana && pedido.pantalla) { pedido.ventana = ventana; }
        if (planilla && esCoach()) { pedido.planilla_id = planilla.planilla_id; planilla.usada = true; usarPlanilla(planilla); pintarAdjunto(); }
        if (reemplaza) { pedido.reemplaza = reemplaza; }
        // Con este número se pide la respuesta si tarda más que la espera de Tools (H-90).
        pedido.pedido_id = '';
        while (pedido.pedido_id.length < 32) { pedido.pedido_id += Math.floor(Math.random() * 16).toString(16); }
        var envio = $.Deferred();
        var xhr = $.post(BASE + 'consultar', pedido);
        enCurso = { id: pedido.pedido_id, envio: envio, xhr: xhr };
        xhr.done(function (r) { if (r && r.error === 'tarda') { seguirEsperando(pedido.pedido_id, envio, r); } else { envio.resolve(r); } })
            .fail(function (xhr) {
                if (envio.state() !== 'pending') { return; }  // la paró la persona
                // 502/503/504 o corte: puede haberse cansado un intermediario, no el agente.
                if ([0, 502, 503, 504].indexOf(xhr.status) >= 0) { seguirEsperando(pedido.pedido_id, envio, null, xhr); }
                else { envio.reject(xhr); }
            });
        envio
            .done(function (r) { $('.agp-pensando-wrap').remove(); pintarRespuesta(r); SONIDO.responder();
                                 if (reemplaza && esCoach()) { cargarPlanes(); }
                                 estado('hablando'); setTimeout(function () { estado('saludo'); }, 2500); })
            .fail(function (xhr) {
                $('.agp-pensando-wrap').remove(); estado('saludo');
                if (xhr.parado) { $mio.find('.agp-detenido').prop('hidden', false); return; }
                pintarRespuesta({ error: true, respuesta: xhr.status === 401
                    ? 'Tu sesión venció. Recargá la página para seguir.'
                    : 'No se pudo enviar la consulta. Revisá tu conexión y probá de nuevo.' });
            })
            .always(function () {
                clearInterval(latido); enCurso = null; $mio.removeClass('agp-en-curso');
                $('#agp-enviar').prop('disabled', false);
                if (!$conv.find('.agp-edicion').length) { $('#agp-pregunta').focus(); }
            });
    }

    // Enlace directo a una pantalla de Tools (AGE-UC-004): el agente escribe [texto](tools:ruta)
    // y acá se convierte en un enlace que navega con linkTo. Solo rutas con forma de controlador.
    // Formato mínimo del texto del agente (AGENTE-UX-01): negritas, títulos cortos y listas.
    // Recibe texto YA ESCAPADO, así que solo agrega etiquetas propias; nunca HTML del modelo.
    // Tablas con barras (| a | b |): se arman como tabla de verdad (prueba del PM 2026-12-02, F05).
    function celdas(l) { return l.replace(/^\s*\|/, '').replace(/\|\s*$/, '').split('|').map($.trim); }
    function tabla(filas) {
        var cab = celdas(filas[0]), cuerpo = filas.slice(1).filter(function (f) { return !/^\s*\|?\s*:?-{2,}/.test(f); });
        return '<div class="agp-tabla-env"><table class="agp-tabla"><tr>' +
               cab.map(function (c) { return '<th>' + c + '</th>'; }).join('') + '</tr>' +
               cuerpo.map(function (f) {
                   return '<tr>' + celdas(f).map(function (c) { return '<td>' + c + '</td>'; }).join('') + '</tr>';
               }).join('') + '</table></div>';
    }
    function formato(html) {
        var lineas = String(html).replace(/\r/g, '').split('\n'), out = [], lista = null, filas = [];
        function cerrarLista() { if (lista) { out.push('</' + lista + '>'); lista = null; } }
        function cerrarTabla() { if (filas.length) { out.push(filas.length > 1 ? tabla(filas) : filas[0] + '<br>'); filas = []; } }
        lineas.forEach(function (l) {
            if (/^\s*\|.*\|\s*$/.test(l)) { cerrarLista(); filas.push(l); return; }
            cerrarTabla();
            var vi = /^\s*[-*•]\s+(.*)$/.exec(l), nu = /^\s*\d{1,2}[.)]\s+(.*)$/.exec(l),
                ti = /^\s*#{1,4}\s+(.*)$/.exec(l), tipo = vi ? 'ul' : (nu ? 'ol' : null);
            if (tipo) {
                if (lista !== tipo) { cerrarLista(); out.push('<' + tipo + ' class="agp-lista">'); lista = tipo; }
                out.push('<li>' + (vi || nu)[1] + '</li>');
                return;
            }
            cerrarLista();
            if (ti) { out.push('<strong class="agp-subtitulo">' + ti[1] + '</strong>'); }
            else if ($.trim(l) === '') { out.push('<span class="agp-parrafo"></span>'); }
            else { out.push(l + '<br>'); }
        });
        cerrarTabla();
        cerrarLista();
        return out.join('')
            .replace(/\*\*([^*<>\n]{1,200}?)\*\*/g, '<strong>$1</strong>')
            .replace(/(^|[\s(>])\*([^*<>\n\s][^*<>\n]{0,200}?)\*(?=[\s.,;:)!?<]|$)/g, '$1<em>$2</em>')
            .replace(/(<br>)+(<\/?(?:ul|ol)|<strong class="agp-subtitulo">|<span class="agp-parrafo">|<div class="agp-tabla-env">)/g, '$2')
            .replace(/<br>$/, '');
    }
    // Las citas de la ayuda (ayuda/manual_x.html#s03), sueltas o como [texto](ayuda/...),
    // pasan a ser enlaces que se abren en la ventana de ayuda.
    var RE_AYUDA_MD = /\[([^\]\n]{1,80})\]\((ayuda\/[A-Za-z0-9_\-\/]+\.html(?:#[A-Za-z0-9_\-]+)?)\)/g;
    var RE_AYUDA = /(^|[\s(>«"])(ayuda\/[A-Za-z0-9_\-\/]+\.html(?:#[A-Za-z0-9_\-]+)?)/g;
    function conEnlaces(html) {
        html = html.replace(RE_AYUDA_MD, '<a href="' + AYUDA_BASE + '$2">$1</a>')
                   .replace(RE_AYUDA, '$1<a href="' + AYUDA_BASE + '$2">$2</a>');
        return html.replace(/\[([^\]\n]{1,80})\]\(tools:([a-z0-9-]+(?:\/[A-Za-z0-9_]+){1,2}|[A-Za-z0-9_]+)\)/g,
            '<a href="#" class="agp-ir" data-ruta="$2">$1</a>');
    }
    $conv.on('click', '.agp-ir', function (e) {
        e.preventDefault();
        if (typeof linkTo === 'function') { linkTo($(this).data('ruta')); }
    });

    // Calificación: 👍/👎. Con 👎 se ofrecen motivos rápidos y un campo libre, opcionales (AGE-UC-007).
    $conv.on('click', '.agp-feedback > button[data-util]', function () {
        var $b = $(this), $caja = $b.closest('.agp-feedback');
        $caja.children('button[data-util]').removeClass('elegido');
        $b.addClass('elegido');
        var util = $b.data('util') === 1;
        $caja.find('.agp-motivos').prop('hidden', util);
        // Que se vean los motivos: al final de la conversación quedaban debajo
        // del borde y había que bajar a mano (prueba en navegador 2026-12-03).
        if (!util) { $caja.find('.agp-motivos')[0].scrollIntoView({ block: 'nearest', behavior: 'smooth' }); }
        $.post(BASE + 'feedback', { interaccion_id: $caja.data('interaccion'), util: util ? 'true' : 'false' });
    });
    $conv.on('click', '.agp-motivos button[data-motivo]', function () {
        $(this).siblings('button[data-motivo]').removeClass('elegido');
        $(this).addClass('elegido');
    });
    $conv.on('click', '.agp-motivo-enviar', function () {
        var $m = $(this).closest('.agp-motivos'), $caja = $m.closest('.agp-feedback');
        var $elegido = $m.find('button[data-motivo].elegido');
        var texto = $.trim($m.find('textarea').val()) || ($elegido.data('texto') || '');
        $.post(BASE + 'feedback', { interaccion_id: $caja.data('interaccion'), util: 'false',
                                    motivo: $elegido.data('motivo') || '', comentario: texto });
        $m.html('Gracias, lo vamos a revisar.');
    });
})();
</script>
