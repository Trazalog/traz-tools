<?php defined('BASEPATH') or exit('No direct script access allowed');

/**
 * Chat con los agentes de IA dentro de Trazalog Tools (hoy Quirqui, el Asistente).
 *
 * COMO SE INTEGRA (igual que el resto de los modulos)
 *
 *   Este controller devuelve SOLO FRAGMENTOS. Nunca carga 'layout/Admin'.
 *
 *   Dos motivos. El primero es la convencion: en Tools el menu inyecta el
 *   contenido de cada modulo en el #content del layout con linkTo(), que hace
 *   $("#content").load(url). El segundo es que el layout NO FUNCIONA fuera del
 *   Dash: referencia sus CSS con rutas relativas ('lib/bower_components/...'),
 *   asi que servido desde una URL de mas de un segmento el navegador los busca
 *   en el lugar equivocado y la pagina queda sin estilos.
 *
 * IDENTIDAD
 *
 *   El orquestador necesita el JWT del usuario con el claim empr_id (ADR-009):
 *   es el token que reenvia al MCP Gateway. Tools no lo tenia --se autentica
 *   con TOKEN_API_MANAGER, que es de aplicacion-- asi que se obtiene de Dnato
 *   por OAuth 2.1.
 *
 *   Y se obtiene DESDE EL SERVIDOR, no con redirects del navegador: Tools y
 *   Dnato comparten la sesion PHP, asi que el controller puede pedir el code
 *   reenviando la cookie del usuario. Sin eso, conectarse sacaria al usuario
 *   de la SPA cada vez que el token vence.
 *
 * @autor Claude Code (E3 del Agente Minero)
 */
class Agente extends CI_Controller
{
    /** Margen antes de que venza el token, para no usar uno a punto de expirar. */
    const MARGEN_VENCIMIENTO = 60;
    /** La planilla que se sube a Kuntur: el mismo límite que el orquestador. */
    const MAX_PLANILLA = 5242880;

    public function __construct()
    {
        parent::__construct();
        $this->load->model(AGE . 'Agentes');
        $this->load->helper('sesion');

        $data = $this->session->userdata();
        if (empty($data['email'])) {
            log_message('DEBUG', '#TRAZA | AGENTE | Agente | __construct() >> Sesion expirada');
            $this->_json(array('error' => 'sesion_expirada'), 401);
            exit;
        }
    }

    // ------------------------------------------------------------- fragmentos
    /** El chat. Es lo que apunta el menu. */
    /**
     * Ya no hay página de los agentes: el menú "Agente Minero" solo despliega sus
     * opciones (prueba del PM 2026-12-02, F01 y F13). Si alguien llega por un enlace
     * viejo, se abre el panel agrandado y nada más.
     */
    public function index()
    {
        log_message('DEBUG', '#TRAZA | AGENTE | Agente | index()');
        $this->output->set_output('<script>if (window.TZPanel) { window.TZPanel.abrir({ amplio: true }); }</script>');
    }

    // --------------------------------------------------------------- API AJAX
    public function consultar()
    {
        $pregunta = trim((string) $this->input->post('pregunta'));
        if ($pregunta === '') {
            $this->_json(array('error' => 'La pregunta no puede estar vacía'), 400);
            return;
        }

        if (!$this->_asegurarToken()) {
            $this->_json(array(
                'error'     => 'sin_autorizacion',
                'respuesta' => 'No se pudo obtener la autorización para hablar con el agente. '
                             . 'Probá recargando la página.',
            ));
            return;
        }

        // La pantalla de Tools donde está el usuario (AGENTE-AS-01). La manda
        // el panel; el chat de página no. El orquestador la valida.
        $pantalla = trim((string) $this->input->post('pantalla'));
        // El título de la ventana emergente abierta (ej. el alta de un artículo).
        // Va a un mensaje de sistema: solo texto simple; si no, no se manda.
        $ventana = trim((string) $this->input->post('ventana'));
        if (!preg_match('/^[0-9A-Za-zÁÉÍÓÚÜÑáéíóúüñ ,.:()\/\-]{1,80}$/u', $ventana)) {
            $ventana = '';
        }
        // A qué agente va (Quirqui o Kuntur). Si el usuario no puede usarlo, la
        // API responde como si no existiera (R1): acá solo se valida la forma.
        $agente = (string) $this->input->post('agente');
        if (!preg_match('/^[a-z][a-z0-9_]{1,30}$/', $agente)) {
            $agente = '';
        }

        // La planilla que el administrador subió a Kuntur (kuntur_planilla). Solo el id.
        $planilla = $this->_uuid($this->input->post('planilla_id'));
        // El mensaje que el usuario editó: este ocupa su lugar (H-92).
        $reemplaza = $this->_uuid($this->input->post('reemplaza'));

        log_message('DEBUG', '#TRAZA | AGENTE | Agente | consultar() >> ' . substr($pregunta, 0, 80)
            . ($pantalla !== '' ? ' | pantalla: ' . substr($pantalla, 0, 120) : ''));
        $jwt    = $this->_token();
        $pedido = $this->_pedidoId($this->input->post('pedido_id'));
        // La sesión de CI usa archivos: mientras el agente piensa, quedaba trabada y ni el
        // botón «Parar» ni otra pantalla de Tools contestaban (H-92). Acá ya no se escribe.
        session_write_close();
        $this->_json($this->Agentes->consultar($jwt, $pregunta, $pantalla, $agente, $planilla, $ventana,
            $pedido, $reemplaza));
    }

    /** «Parar»: corta la respuesta que se está armando (H-92). */
    public function consulta_parar()
    {
        $id = $this->_pedidoId($this->input->post('pedido_id'));
        if ($id === '') {
            $this->_json(array('error' => 'Falta la consulta'), 400);
            return;
        }
        $this->_proxyKuntur('POST', '/consulta/' . $id . '/parar', array());
    }

    private function _uuid($id)
    {
        return preg_match('/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/', (string) $id)
            ? (string) $id : '';
    }

    /** La respuesta de una consulta que tardó más que la espera de consultar() (H-90). */
    public function consulta_pendiente()
    {
        $id = $this->_pedidoId($this->input->get('pedido_id'));
        if ($id === '') {
            $this->_json(array('estado' => 'desconocida'));
            return;
        }
        $this->_proxyKuntur('GET', '/consulta/' . $id, null);
    }

    private function _pedidoId($id)
    {
        return preg_match('/^[0-9a-f]{32}$/', (string) $id) ? (string) $id : '';
    }

    /** Siguiente paso en la pantalla (AGENTE-AS-02). Lo pide el panel al abrirse. */
    public function sugerencias()
    {
        $pantalla = trim((string) $this->input->post('pantalla'));
        if ($pantalla === '') {
            $this->_json(array('propuestas' => array()));
            return;
        }
        if (!$this->_asegurarToken()) {
            // Sin autorización no es "no hay sugerencias": el panel avisa y reintenta (H-77).
            log_message('ERROR', '#TRAZA | AGENTE | Agente | sugerencias() >> sin token');
            $this->_json(array('propuestas' => array(), 'error' => 'sin_autorizacion'));
            return;
        }
        $this->_json($this->Agentes->sugerencias($this->_token(), $pantalla));
    }

    /** El usuario vio (aceptada) o descartó una propuesta. */
    public function sugerencia_respuesta()
    {
        $estado = (string) $this->input->post('estado');
        if (!in_array($estado, array('aceptada', 'descartada'), true) || !$this->_asegurarToken()) {
            $this->_json(array('error' => 'estado inválido'), 400);
            return;
        }
        $this->_json($this->Agentes->responderSugerencia(
            $this->_token(), (int) $this->input->post('propuesta_id'), $estado));
    }

    public function feedback()
    {
        $interaccion = (string) $this->input->post('interaccion_id');
        $util        = $this->input->post('util');

        if ($interaccion === '' || $util === null) {
            $this->_json(array('error' => 'Faltan datos del feedback'), 400);
            return;
        }
        if (!$this->_asegurarToken()) {
            $this->_json(array('error' => 'sin_autorizacion'));
            return;
        }

        $this->_json($this->Agentes->feedback(
            $this->_token(),
            $interaccion,
            filter_var($util, FILTER_VALIDATE_BOOLEAN),
            $this->input->post('comentario'),
            $this->input->post('motivo')
        ));
    }

    // Faustino (entrevistas) y el feedback de todos los clientes se usan desde la
    // consola de Trazalog en Dnato, no desde Tools (doc/agente/plan-faustino-consola-trazalog.md).

    /**
     * Los agentes que este usuario puede usar, con nombre y avatar (AGENTE-ID-05).
     * El panel pinta nombre y avatar con esto, no con textos fijos: se cambian
     * en la configuración de los agentes sin tocar la vista.
     */
    public function agentes()
    {
        if (!$this->_asegurarToken()) {
            $this->_json(array('agentes' => array()));
            return;
        }
        $this->_json($this->Agentes->agentes($this->_token()));
    }

    /**
     * Lo que el usuario habló en el panel, para que se vea siempre (pedido del PM
     * 2026-12-14). Sin "antes", las últimas vueltas; con "antes" (la fecha del
     * mensaje más viejo que ya se ve), la tanda anterior. Qué ve cada uno lo
     * decide el orquestador: su charla, de su empresa, con los agentes que usa.
     */
    public function historial()
    {
        $params = array();
        $antes = trim((string) $this->input->get('antes'));
        if ($antes !== '') {
            // Solo una fecha con hora (ISO 8601): nada de texto libre hacia el orquestador.
            if (!preg_match('/^\d{4}-\d{2}-\d{2}T[0-9:.]+(Z|[+-]\d{2}:?\d{2})?$/', $antes)) {
                $this->_json(array('error' => 'Fecha inválida'), 400);
                return;
            }
            $params['antes'] = $antes;
        }
        $limite = (int) $this->input->get('limite');
        if ($limite > 0) {
            $params['limite'] = min($limite, 50);
        }
        $this->_proxyKuntur('GET', '/historial' . ($params ? '?' . http_build_query($params) : ''), null);
    }

    // ------------------------------------------- Kuntur: configuracion y avisos
    // Proxy a /kuntur/* (AGENTE-CO-02). Quien decide si el usuario es
    // administrador es la API (R1): aca solo se valida la forma de lo que llega.

    public function kuntur_configuracion()
    {
        $this->_proxyKuntur('GET', '/kuntur/configuracion', null);
    }

    public function kuntur_iniciar()
    {
        $this->_proxyKuntur('POST', '/kuntur/configuracion/iniciar', array());
    }

    public function kuntur_responder()
    {
        $pregunta = (string) $this->input->post('pregunta');
        $valores  = $this->input->post('valores');
        $valores  = is_array($valores) ? array_values($valores) : array();
        $texto    = (string) $this->input->post('texto');
        $validos  = array_filter($valores, function ($v) {
            return is_string($v) && preg_match('/^[a-z_]{1,40}$/', $v);
        });
        if (!preg_match('/^[a-z_]{1,40}$/', $pregunta) || count($validos) !== count($valores)
            || count($valores) > 10 || mb_strlen($texto) > 1000) {
            $this->_json(array('error' => 'respuesta inválida'), 400);
            return;
        }
        $this->_proxyKuntur('POST', '/kuntur/configuracion/responder', array(
            'pregunta' => $pregunta, 'valores' => $valores, 'texto' => $texto,
        ));
    }

    /** A la pregunta anterior de la entrevista, con lo contestado ya marcado (pedido del PM 2026-12-14). */
    public function kuntur_volver()
    {
        $this->_proxyKuntur('POST', '/kuntur/configuracion/volver', array());
    }

    /**
     * Confirma la entrevista. Si salió bien, arma los indicadores del Tablero con los módulos que
     * la empresa dijo usar (KPI-DISP-01, parte E). Si el administrador ya los eligió a mano no se
     * tocan: la respuesta lleva tablero.aplicados = -1 y el panel se lo propone.
     */
    public function kuntur_confirmar()
    {
        if (!$this->_asegurarToken()) {
            $this->_json(array('error' => 'sin_autorizacion'), 401);
            return;
        }
        $rsp = $this->Agentes->kuntur($this->_token(), 'POST', '/kuntur/configuracion/confirmar', array());
        if ($rsp['status'] === 200 && is_array($rsp['data']) && isset($rsp['data']['configuracion']['modulos'])) {
            $this->load->model('Dashs');
            $aplicados = $this->Dashs->aplicarEntrevistaTablero((array) $rsp['data']['configuracion']['modulos']);
            $rsp['data']['tablero'] = array('aplicados' => $aplicados);
        }
        $this->_json($rsp['data'], $rsp['status']);
    }

    public function kuntur_avisos()
    {
        $this->_proxyKuntur('GET', '/kuntur/avisos', null);
    }

    /** Lo que Kuntur le pidió medir a Quirqui (R11, AGENTE-CO-06). */
    public function kuntur_mediciones()
    {
        $this->_proxyKuntur('GET', '/kuntur/mediciones', null);
    }

    /** El administrador cancela una medición. */
    public function kuntur_cancelar_medicion()
    {
        $id = (int) $this->input->post('medicion_id');
        if ($id <= 0) {
            $this->_json(array('error' => 'Falta la medición'), 400);
            return;
        }
        $this->_proxyKuntur('POST', '/kuntur/mediciones/' . $id . '/cancelar', array());
    }

    /** Lo que Quirqui y Kuntur aprendieron de cómo opera la empresa (D-106). */
    public function kuntur_aprendizajes()
    {
        $this->_proxyKuntur('GET', '/kuntur/aprendizajes', null);
    }

    /** El administrador desecha algo aprendido. No se borra: queda como evidencia. */
    public function kuntur_desechar_aprendizaje()
    {
        $id = (int) $this->input->post('memoria_id');
        if ($id <= 0) {
            $this->_json(array('error' => 'Falta qué desechar'), 400);
            return;
        }
        $motivo = trim((string) $this->input->post('motivo'));
        $this->_proxyKuntur('POST', '/kuntur/aprendizajes/' . $id . '/desechar',
            array('motivo' => $motivo === '' ? null : mb_substr($motivo, 0, 200)));
    }

    /** Funciones de Tools que la empresa no usa (AGENTE-CO-08). */
    public function kuntur_funciones()
    {
        $this->_proxyKuntur('GET', '/kuntur/funciones', null, 30);
    }

    /** "Ver como" o "No me interesa" sobre una funcion recomendada. */
    public function kuntur_funcion_respuesta()
    {
        $estado = $this->input->post('estado') === 'descartada' ? 'descartada' : 'aceptada';
        $this->_proxyKuntur('POST', '/kuntur/funciones/respuesta', array(
            'propuesta_id' => (int) $this->input->post('propuesta_id'),
            'estado'       => $estado,
        ));
    }

    public function kuntur_silenciar()
    {
        $this->_proxyKuntur('POST', '/kuntur/avisos/silenciar', array(
            'objetivo_id' => (int) $this->input->post('objetivo_id'),
            'silenciado'  => $this->input->post('silenciado') !== 'false',
        ));
    }

    /**
     * "Cargar" / "Ahora no" sobre una carga que propuso Kuntur (ADR-A12). Solo
     * viaja el id: se ejecuta lo que quedó guardado, con el token del usuario.
     */
    public function kuntur_cargar()
    {
        $this->_cargaKuntur('/kuntur/cargas/confirmar');
    }

    public function kuntur_descartar()
    {
        $this->_cargaKuntur('/kuntur/cargas/descartar');
    }

    /**
     * Plan de acción de Kuntur (ADR-A13): los que esperan respuesta, "Aceptar" y
     * "No lo quiero". Solo viaja el id (y el motivo): se crea lo que quedó guardado,
     * con el token de este administrador.
     */
    public function kuntur_planes()
    {
        $this->_proxyKuntur('GET', '/kuntur/planes', null);
    }

    public function kuntur_plan_aceptar()
    {
        $id = (string) $this->input->post('plan_id');
        if (!preg_match('/^[0-9a-f-]{36}$/', $id)) {
            $this->_json(array('error' => 'plan inválido'), 400);
            return;
        }
        // Crear pedido, hitos y tareas son varias llamadas: más margen que una consulta.
        $this->_proxyKuntur('POST', '/kuntur/planes/aceptar', array('plan_id' => $id), 120);
    }

    public function kuntur_plan_descartar()
    {
        $id     = (string) $this->input->post('plan_id');
        $motivo = (string) $this->input->post('motivo');
        $texto  = (string) $this->input->post('texto');
        if (!preg_match('/^[0-9a-f-]{36}$/', $id)
            || !in_array($motivo, array('no_es_prioridad', 'ya_lo_hacemos', 'no_aplica', 'otro'), true)
            || mb_strlen($texto) > 1000) {
            $this->_json(array('error' => 'respuesta inválida'), 400);
            return;
        }
        $this->_proxyKuntur('POST', '/kuntur/planes/descartar',
            array('plan_id' => $id, 'motivo' => $motivo, 'texto' => $texto !== '' ? $texto : null));
    }

    private function _cargaKuntur($ruta)
    {
        $id = (string) $this->input->post('carga_id');
        if (!preg_match('/^[0-9a-f-]{36}$/', $id)) {
            $this->_json(array('error' => 'carga inválida'), 400);
            return;
        }
        // Una carga masiva puede tardar: la corre la Carga Masiva de Dnato.
        $this->_proxyKuntur('POST', $ruta, array('carga_id' => $id), 150);
    }

    /**
     * El administrador sube su planilla como la tiene (CSV o Excel .xlsx), para
     * que Kuntur la pase a la Carga Masiva (ADR-A12). Acá solo se controla el
     * tamaño y la forma; la lee y la valida el orquestador.
     */
    public function kuntur_planilla()
    {
        $f = isset($_FILES['planilla']) ? $_FILES['planilla'] : null;
        if (!$f || $f['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) {
            $this->_json(array('error' => 'No llegó el archivo. Probá de nuevo.'), 400);
            return;
        }
        if ($f['size'] > self::MAX_PLANILLA) {
            $this->_json(array('error' => 'La planilla pasa de 5 MB.'), 400);
            return;
        }
        $nombre = basename((string) $f['name']);
        if (!preg_match('/\.(csv|xlsx|xls|txt)$/i', $nombre)) {
            $this->_json(array('error' => 'Subí la planilla como .xlsx o .csv.'), 400);
            return;
        }
        $contenido = file_get_contents($f['tmp_name']);
        log_message('DEBUG', '#TRAZA | AGENTE | Agente | kuntur_planilla() >> ' . substr($nombre, 0, 120)
            . ' (' . strlen($contenido) . ' bytes)');
        $this->_proxyKuntur('POST', '/kuntur/planillas', array(
            'nombre'           => substr($nombre, 0, 200),
            'contenido_base64' => base64_encode($contenido),
        ), 60);
    }

    /** Estado del orquestador, para diagnosticar desde la UI. */
    public function salud()
    {
        $this->_json($this->Agentes->salud());
    }

    // -------------------------------------------------------------- identidad
    /**
     * Deja un JWT vigente en la sesion. Devuelve false si no se pudo.
     *
     * Hace el flujo OAuth completo contra Dnato desde el servidor, reenviando
     * la cookie de sesion del usuario. Como Tools y Dnato comparten esa sesion,
     * Dnato lo reconoce y devuelve el code sin pedir credenciales.
     */
    private function _asegurarToken()
    {
        if ($this->_tieneTokenVigente()) {
            return true;
        }

        $verifier  = $this->_base64url(random_bytes(48));
        $challenge = $this->_base64url(hash('sha256', $verifier, true));

        // La sesion de CI usa archivos y queda bloqueada mientras dura el
        // request. Si no la cerramos, Dnato se queda esperando el mismo archivo
        // y el curl expira: hay que cerrarla antes y reabrirla despues.
        session_write_close();

        $rsp = $this->Agentes->obtenerToken($challenge, $verifier, $this->_cookieSesion());

        session_start();

        if (!$rsp['ok']) {
            log_message('ERROR', '#TRAZA | AGENTE | Agente | _asegurarToken() >> ' . $rsp['error']);
            return false;
        }

        $this->session->set_userdata(array(
            'agente_jwt'     => $rsp['access_token'],
            'agente_jwt_exp' => time() + (int) $rsp['expires_in'],
        ));
        log_message('DEBUG', '#TRAZA | AGENTE | Agente | _asegurarToken() >> token obtenido');
        return true;
    }

    /** Proxy a los endpoints de Kuntur, devolviendo el codigo HTTP del orquestador. */
    private function _proxyKuntur($metodo, $ruta, $cuerpo, $timeout = 15)
    {
        if (!$this->_asegurarToken()) {
            $this->_json(array('error' => 'sin_autorizacion'), 401);
            return;
        }
        $rsp = $this->Agentes->kuntur($this->_token(), $metodo, $ruta, $cuerpo, $timeout);
        $this->_json($rsp['data'], $rsp['status']);
    }

    /** La cookie de sesion del usuario, para reenviarsela a Dnato. */
    private function _cookieSesion()
    {
        $nombre = $this->config->item('sess_cookie_name') ? $this->config->item('sess_cookie_name') : 'ci_session';
        return isset($_COOKIE[$nombre]) ? $nombre . '=' . $_COOKIE[$nombre] : '';
    }

    private function _token()
    {
        return (string) $this->session->userdata('agente_jwt');
    }

    private function _tieneTokenVigente()
    {
        $exp = (int) $this->session->userdata('agente_jwt_exp');
        return $this->_token() !== '' && $exp > (time() + self::MARGEN_VENCIMIENTO);
    }

    // --------------------------------------------------------------- internos
    private function _base64url($bytes)
    {
        return rtrim(strtr(base64_encode($bytes), '+/', '-_'), '=');
    }

    private function _json($data, $code = 200)
    {
        $this->output
            ->set_status_header($code)
            ->set_content_type('application/json')
            ->set_output(json_encode($data, JSON_UNESCAPED_UNICODE));
    }
}
