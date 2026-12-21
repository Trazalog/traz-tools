<?php defined('BASEPATH') OR exit('No direct script access allowed');

class Dash extends CI_Controller {
	function __construct(){

		parent::__construct();
		$this->load->helper('menu_helper');
		$this->load->helper('file');
		$this->load->model('Dashs');
		$this->load->helper('sesion_helper');
		$this->load->model(PRD.'Tablas');
		
		//verifica si esta inactivo
		//40minutos de inactividad y redirecciona a login
		validarInactividad();
	}

	function index(){
		log_message("DEBUG","#TRAZA | CORE | Dash | index()");
		$data = $this->session->userdata();
		if(isset($data['empr_id'])){

			// REQ-013 (ADM-UC-213): un acceso por sesión y empresa. Se registra acá
			// porque es el único punto por donde pasa toda persona después del
			// ingreso y del cambio de empresa (el selector recarga la página).
			// Si falla, no se corta la página: se reintenta en la próxima carga.
			$this->registrar_acceso_si_corresponde();

			log_message('DEBUG','#TRAZA | CORE | Dash | index() $data: >> '.json_encode($data));
				
			$data['memberships'] = $this->Dashs->obtenerMemberships();

			// REQ-009 (ADM-UC-135): con la variable encendida el menú lateral sale
			// del servicio de menú resuelto. Si el servicio falla, tarda o no trae
			// opciones, se dibuja el menú de hoy y se registra el motivo.
			if($this->menuResueltoActivo()){
				$inicio = microtime(true);
				$resuelto = $this->Dashs->obtenerMenuResuelto();
				$ms = round((microtime(true) - $inicio) * 1000, 2);

				if(!empty($resuelto['ok']) AND !empty($resuelto['filas'])){
					$html = menu_resuelto($resuelto['filas']);
					if($html !== ''){
						$data['menu'] = $html;
						log_message('DEBUG', '#TRAZA | CORE | Dash | index() >> menu resuelto | '
							.$ms.' ms | origen: '.(isset($resuelto['origen']) ? $resuelto['origen'] : ''));
					}else{
						$data['menu'] = menu($this->Dashs->obtenerMenu());
						log_message('ERROR', '#TRAZA | CORE | Dash | index() >> menu resuelto vacio, se usa el respaldo | '.$ms.' ms');
					}
				}else{
					$data['menu'] = menu($this->Dashs->obtenerMenu());
					$motivo = isset($resuelto['motivo']) ? $resuelto['motivo'] : 'desconocido';
					log_message('ERROR', '#TRAZA | CORE | Dash | index() >> respaldo del menu | '
						.$motivo.' | '.$ms.' ms');
				}
			}else{
				$aux = $this->Dashs->obtenerMenu();
				$data['menu'] = menu($aux);
			}

			//Aterrizaje: el Administrador entra al tablero; el resto, a la vista por defecto (intacto).
			//El rol admin se resuelve contra Postgres (no Bonita) — ver Dashs::esAdminEmpresa().
			$data['landing'] = $this->Dashs->esAdminEmpresa() ? 'Dash/dashboard' : DEF_VIEW;

			//copyright de footer configurado en core.tablas 
			$footer = $this->Tablas->obtenerTabla('configuraciones_uitoolsfotterCopyright');
			$data['copyright'] = $footer['data'][0]->valor;

			//logo de navbar configurado en core.tablas 
			$footer = $this->Tablas->obtenerTabla('configuraciones_uitoolsLogoNavbar');
			$data['logo_navbar'] = $footer['data'][0]->valor;
			$data['estilo_logo_navbar'] = $footer['data'][0]->valor2;
			$data['texto_logo_navbar'] = $footer['data'][0]->valor3;

			//Marca por dominio (REQ-019): con el dominio de Trazalog quedan los valores de core.tablas
			$data['logo_navbar'] = marca('logo_navbar', $data['logo_navbar']);
			$data['estilo_logo_navbar'] = marca('estilo_logo_navbar', $data['estilo_logo_navbar']);
			$data['texto_logo_navbar'] = marca('texto_logo_navbar', $data['texto_logo_navbar']);


			$data['adm_contexto'] = $this->adm_contexto();

			$this->load->view('layout/Admin',$data);
		}else{
			log_message("DEBUG","#TRAZA | CORE | Dash | index() >> Sesion vencida");
			redirect(DNATO."main/login");
		}
	}


	/**
	 * ¿Está encendido el menú resuelto en este ambiente? (REQ-009)
	 *
	 * Lee la variable de sistema menu_resuelto_en_tools. Ante cualquier duda
	 * (variable ausente, error del servicio) devuelve false: el menú de hoy.
	 *
	 * @return bool
	 */
	private function menuResueltoActivo()
	{
		try
		{
			$fila = $this->Tablas->obtenerTabla('menu_resuelto_en_tools');
			if ( ! isset($fila['data'][0]->valor))
			{
				return false;
			}

			return strtolower(trim((string) $fila['data'][0]->valor)) === 'si';
		}
		catch (Exception $e)
		{
			log_message('ERROR', '#TRAZA | CORE | Dash | menuResueltoActivo() >> '.$e->getMessage());

			return false;
		}
	}

	/**
	 * Contexto del usuario para los botones de la barra (REQ-004, ADM-UC-030).
	 *
	 * Si el módulo Administración no está montado, o el servicio no responde,
	 * devuelve un contexto vacío: los botones no aparecen y Tools sigue igual.
	 *
	 * @param string $modo "liviano" para la barra, "tablero" para el tablero
	 * @return array
	 */
	private function adm_contexto($modo = 'liviano')
	{
		$vacio = array(
			'es_admin' => false,
			'es_super' => false,
			'empresa' => '',
			'url_portal' => '',
			'url_consola' => '',
		);

		if ( ! is_dir(APPPATH.'modules/traz-comp-adm'))
		{
			return $vacio;
		}

		try
		{
			$this->load->model(ADM.'Contexto', 'contexto');
			$ctx = $this->contexto->obtener($modo);

			return is_array($ctx) ? $ctx : $vacio;
		}
		catch (Exception $e)
		{
			log_message('ERROR', '#TRAZA | CORE | Dash | adm_contexto() >> '.$e->getMessage());

			return $vacio;
		}
	}

	/**
	 * Tablero / Landing del Administrador. Se carga como fragmento dentro de #content
	 * (via linkTo AJAX), por eso NO monta layout/Admin, sólo la vista dashboard/admin_dashboard.
	 * Ver doc/analisis/dashboard-administrador-landing.md
	 */
	function dashboard(){
		log_message("DEBUG","#TRAZA | CORE | Dash | dashboard()");
		if(!$this->session->userdata('empr_id')){
			redirect(DNATO."main/login");
			return;
		}

		$this->config->load('dashboard', TRUE);
		$cfg = $this->config->item('dashboard');

		$memberships = $this->Dashs->obtenerMemberships();

		// --- Sector Suscripción ---
		$nombre = trim((string) $this->session->userdata('first_name').' '.(string) $this->session->userdata('last_name'));
		if($nombre === ''){
			$nombre = (string) $this->session->userdata('usernick');
		}
		if($nombre === ''){
			$nombre = (string) $this->session->userdata('email');
		}

		// Logo del navbar reutilizado como logo de empresa (supuesto A3)
		$logo = $this->Tablas->obtenerTabla('configuraciones_uitoolsLogoNavbar');
		$data['logo_empresa'] = isset($logo['data'][0]->valor) ? $logo['data'][0]->valor : '';
		$data['logo_empresa'] = marca('logo_impresos', $data['logo_empresa']); //REQ-019 (logo para fondo claro)

		$data['nombre_usuario']    = $nombre;
		$data['fecha_hoy']         = $this->fechaLarga();
		$data['welcome_msg']       = $cfg['dashboard_welcome_msg'];
		$data['nombre_empresa']    = $this->Dashs->nombreEmpresaActual($memberships);
		$data['cantidad_usuarios'] = $this->Dashs->contarUsuariosEmpresa();
		// Valores de hoy (respaldo): si el Contexto falla o no es administrador,
		// el tablero se ve exactamente como antes de REQ-013 (ADM-UC-218).
		$data['tipo_suscripcion']  = 'Freemium';
		$data['modulos']           = $cfg['dashboard_modulos'];
		$data['actividad']         = $cfg['dashboard_actividad'];
		$data['adm_tablero']       = false;
		$data['adm_plan']          = null;
		$data['adm_lugares']       = null;
		$data['adm_pedido']        = null;
		$data['adm_cuota']         = null;
		$data['adm_avisos']        = array();
		$data['adm_actividad']     = array();
		$data['adm_actividad_ok']  = false;
		$data['adm_ir_portal']     = '';
		$data['adm_ver_actividad'] = '';

		// Contexto ampliado (REQ-013): plan, lugares, pedido, cuota, avisos,
		// módulos y últimos movimientos. Solo si el módulo responde y la persona
		// es administradora; si no, quedan los valores de arriba.
		$ctx = $this->adm_contexto('tablero');

		if(!empty($ctx['es_admin']) AND isset($ctx['plan']) AND is_array($ctx['plan'])){
			$data['adm_tablero']    = true;
			$data['adm_plan']       = $ctx['plan'];
			$data['adm_lugares']    = (isset($ctx['lugares']) ? $ctx['lugares'] : null);
			$data['adm_pedido']     = (isset($ctx['pedido']) ? $ctx['pedido'] : null);
			$data['adm_cuota']      = (isset($ctx['cuota']) ? $ctx['cuota'] : null);
			$data['adm_ir_portal']  = (isset($ctx['url_portal']) ? $ctx['url_portal'] : '');
			$data['adm_ver_actividad'] = $data['adm_ir_portal'].'/actividad';

			$data['tipo_suscripcion'] = $this->texto_plan($ctx['plan']);
			$data['modulos'] = $this->modulos_del_tablero(
				(isset($ctx['modulos']) ? $ctx['modulos'] : array()),
				$cfg['dashboard_modulos']
			);

			foreach ((array) (isset($ctx['avisos']) ? $ctx['avisos'] : array()) as $aviso) {
				$tipo = (isset($aviso['tipo']) ? (string) $aviso['tipo'] : '');
				if(in_array($tipo, array('plan_vencido', 'vence_pronto', 'tope_alcanzado'), true)){
					$data['adm_avisos'][] = $aviso;
				}
			}

			$data['adm_actividad']    = (isset($ctx['actividad']) ? $ctx['actividad'] : array());
			$data['adm_actividad_ok'] = !empty($ctx['actividad_ok']);
		}

		// --- Sector KPI ---
		// KPI-DISP-01: los indicadores salen de la galería y de lo que eligió la empresa (o del conjunto
		// por defecto de sus módulos). Si el servicio no responde, la lista fija de siempre.
		$codigos = array();
		foreach ((array) $data['modulos'] as $m) {
			if (isset($m['cod'])) { $codigos[] = (string) $m['cod']; }
		}
		$tablero = $this->Dashs->obtenerTablero($codigos);
		$data['kpis'] = ($tablero !== null) ? $tablero : $cfg['dashboard_kpis'];
		$data['tablero_dinamico'] = ($tablero !== null);
		$data['puede_elegir_kpis'] = ($tablero !== null) && (!empty($ctx['es_admin']) || !empty($ctx['es_super']));
		$data['empr_id_dash'] = empresa(); // para persistir el orden de las cajas por empresa (localStorage)

		$this->load->view('dashboard/admin_dashboard', $data);
	}

	/**
	 * Texto del plan para la píldora y la caja "Suscripción" (ADM-UC-218).
	 *
	 * Con plan: "<ícono> <nombre>"; sin plan: "Sin plan asignado".
	 *
	 * @param array $plan
	 * @return string
	 */
	private function texto_plan($plan)
	{
		if(empty($plan['hay_plan'])){
			return 'Sin plan asignado';
		}

		$icono = (isset($plan['icono']) ? trim((string) $plan['icono']) : '');
		$nombre = (isset($plan['nombre']) ? trim((string) $plan['nombre']) : '');
		$texto = trim($icono.' '.$nombre);

		return ($texto !== '' ? $texto : 'Sin plan asignado');
	}

	/**
	 * Módulos habilitados = los que tienen al menos una funcionalidad activa
	 * (ADM-UC-218). Los nombres y colores salen de la configuración; un módulo
	 * que no está ahí se dibuja gris con su código. Sin datos, los tres de
	 * siempre, como hoy.
	 *
	 * @param array $modulos_ctx [ ['cod' => 'MAN', 'activas' => 3], ... ]
	 * @param array $config      dashboard_modulos
	 * @return array
	 */
	private function modulos_del_tablero($modulos_ctx, $config)
	{
		if(empty($modulos_ctx)){
			return $config;
		}

		$activas = array();
		foreach ((array) $modulos_ctx as $m){
			if(isset($m['cod'])){
				$activas[(string) $m['cod']] = (isset($m['activas']) ? (int) $m['activas'] : 0);
			}
		}

		$salida = array();
		$usados = array();

		// Primero los de la configuración, en su orden y con sus colores.
		foreach ((array) $config as $m){
			$cod = (isset($m['cod']) ? (string) $m['cod'] : '');
			if($cod === '' || !isset($activas[$cod])){
				continue;
			}
			$m['estado'] = $activas[$cod].' activas';
			$salida[] = $m;
			$usados[$cod] = true;
		}

		// Después los que no están en la configuración: gris y con su código.
		foreach ($activas as $cod => $cantidad){
			if(isset($usados[$cod])){
				continue;
			}
			$salida[] = array(
				'cod'    => $cod,
				'nombre' => $cod,
				'color'  => '#a0aec0',
				'estado' => $cantidad.' activas',
			);
		}

		return $salida;
	}

	/**
	 * Registra el acceso de la persona a la empresa activa (ADM-UC-213).
	 *
	 * Se hace una sola vez por sesión y por empresa: la lista `adm_accesos` de
	 * la sesión guarda los empr_id ya registrados, así recargar no suma filas y
	 * volver a una empresa anterior tampoco. Si el POST falla, no se anota y la
	 * próxima carga lo reintenta; la página nunca se corta por esto.
	 *
	 * @return void
	 */
	private function registrar_acceso_si_corresponde()
	{
		$email = trim((string) $this->session->userdata('email'));
		$empr_id = (int) empresa();

		if($email === '' OR $empr_id <= 0 OR !is_dir(APPPATH.'modules/traz-comp-adm')){
			return;
		}

		$registradas = $this->session->userdata('adm_accesos');
		$registradas = (is_array($registradas) ? $registradas : array());

		if(in_array($empr_id, $registradas, true)){
			return;
		}

		if($this->registrar_acceso($email, $empr_id)){
			$registradas[] = $empr_id;
			$this->session->set_userdata('adm_accesos', $registradas);
		}
	}

	/**
	 * POST /acceso con cURL directo y tiempo máximo corto (2 s de conexión,
	 * 3 s totales), sin reintentos. No usa REST::callAPI porque un fallo de
	 * conexión ahí corta la página (F1/F9 del análisis de impacto de REQ-013).
	 *
	 * @param string $email
	 * @param int    $empr_id
	 * @return bool
	 */
	private function registrar_acceso($email, $empr_id)
	{
		if(!defined('REST_ADM')){
			define('REST_ADM', HOST.'/services/ADMDataService');
		}

		$url = REST_ADM.'/acceso?'.http_build_query(array(
			'email'   => (string) $email,
			'empr_id' => (int) $empr_id,
		));

		$ch = curl_init();
		curl_setopt($ch, CURLOPT_URL, $url);
		curl_setopt($ch, CURLOPT_POST, true);
		curl_setopt($ch, CURLOPT_POSTFIELDS, '');
		curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
		curl_setopt($ch, CURLOPT_CONNECTTIMEOUT, 2);
		curl_setopt($ch, CURLOPT_TIMEOUT, 3);
		curl_setopt($ch, CURLOPT_SSL_VERIFYHOST, 0);
		curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, 0);
		curl_setopt($ch, CURLOPT_HTTPHEADER, array('Accept: application/json'));

		$body = curl_exec($ch);
		$codigo = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
		$error = curl_error($ch);
		curl_close($ch);

		if($body === false || $codigo < 200 || $codigo >= 300){
			log_message('ERROR', '#TRAZA | CORE | Dash | registrar_acceso() >> fallo | '
				.$codigo.' | '.$error.' | empr '.$empr_id);
			return false;
		}

		$data = json_decode($body);
		$ok = (isset($data->respuesta->resultado) && (string) $data->respuesta->resultado === 'ok');

		if(!$ok){
			log_message('ERROR', '#TRAZA | CORE | Dash | registrar_acceso() >> respuesta invalida | empr '.$empr_id);
		}

		return $ok;
	}

	/**
	 * Endpoint AJAX que devuelve un KPI cacheado (JSON) para las cajas del tablero.
	 * Lo consume dashboard_kpis.js. Ruta: Dash/kpi/<nombre>
	 */
	function kpi($nombre = null){
		if(!$this->session->userdata('empr_id')){
			$this->output->set_status_header(401);
			echo json_encode(array('error' => 'sin_sesion'));
			return;
		}
		$kpi = $this->Dashs->obtenerKPI($nombre);
		$this->output
			->set_content_type('application/json')
			->set_output(json_encode($kpi));
	}

	/**
	 * Endpoint AJAX para KPIs de Mantenimiento (leen de la caché de AssetPlanner).
	 * Lo consume dashboard_kpis.js para las cajas con fuente='man'. Ruta: Dash/kpiMan/<nombre>
	 */
	function kpiMan($nombre = null){
		if(!$this->session->userdata('empr_id')){
			$this->output->set_status_header(401);
			echo json_encode(array('error' => 'sin_sesion'));
			return;
		}
		$kpi = $this->Dashs->obtenerKpiMan($nombre);
		$this->output
			->set_content_type('application/json')
			->set_output(json_encode($kpi));
	}

	// ============== Tablero igual a AssetPlanner (KPI-DISP-01, partes D y E) ==============

	private function salidaJson($dato, $codigo = 200){
		$this->output->set_status_header($codigo)
			->set_content_type('application/json')
			->set_output(json_encode($dato, JSON_UNESCAPED_UNICODE));
	}

	private function haySesion(){
		if(!$this->session->userdata('empr_id')){
			$this->salidaJson(array('error' => 'sin_sesion'), 401);
			return false;
		}
		return true;
	}

	/** Filtro de AssetPlanner: un id numérico o 'all'. */
	private function filtroId($v){
		$v = trim((string) $v);
		return preg_match('/^-?\d{1,10}$/', $v) ? $v : 'all';
	}

	private function filtroFecha($v){
		$v = trim((string) $v);
		return preg_match('/^\d{4}-\d{2}-\d{2}$/', $v) ? $v : '';
	}

	/**
	 * Serie mes a mes de los gráficos de AssetPlanner. Ruta: Dash/kpiManSerie
	 * GET sector, grupo, equipo (id o 'all'), desde y hasta (AAAA-MM-DD; vacíos = últimos 12 meses).
	 */
	function kpiManSerie(){
		if(!$this->haySesion()){ return; }
		$desde = $this->filtroFecha($this->input->get('desde'));
		$hasta = $this->filtroFecha($this->input->get('hasta'));
		if($desde === '' || $hasta === ''){
			$desde = ''; $hasta = '';
		}elseif($hasta > date('Y-m-d')){
			$hasta = date('Y-m-d'); // como el escritorio: no deja elegir un "hasta" posterior a hoy
		}
		$r = $this->Dashs->serieMan($this->filtroId($this->input->get('sector')), $this->filtroId($this->input->get('grupo')),
			$this->filtroId($this->input->get('equipo')), $desde, $hasta);
		if($r === null){
			$this->salidaJson(array('error' => 'sin_assetplanner'));
			return;
		}
		$this->salidaJson($r);
	}

	/** Cajas de Mantenimiento que no son serie. Ruta: Dash/kpiManDato/<man_ot_tipo|man_equipos_operativos> */
	function kpiManDato($nombre = null){
		if(!$this->haySesion()){ return; }
		if(!in_array($nombre, array('man_ot_tipo', 'man_equipos_operativos'), true)){
			$this->salidaJson(array('error' => 'desconocido'), 404);
			return;
		}
		$r = $this->Dashs->datoMan($nombre);
		$this->salidaJson($r === null ? array('error' => 'sin_assetplanner') : $r);
	}

	/** Grupos, sectores y equipos para los filtros. Ruta: Dash/kpiManFiltros */
	function kpiManFiltros(){
		if(!$this->haySesion()){ return; }
		$r = $this->Dashs->filtrosMan();
		$this->salidaJson($r === null ? array('error' => 'sin_assetplanner') : $r);
	}

	/** La galería, con lo que ve hoy la empresa marcado. Ruta: Dash/tableroCatalogo */
	function tableroCatalogo(){
		if(!$this->haySesion()){ return; }
		$this->salidaJson(array('catalogo' => $this->Dashs->obtenerCatalogo()));
	}

	/**
	 * El administrador guarda qué indicadores ve y en qué orden. Ruta: Dash/tableroGuardar (POST kpis[]).
	 * Solo administradores de la empresa o súper usuarios (lo decide el Contexto de Administración).
	 */
	function tableroGuardar(){
		if(!$this->haySesion()){ return; }
		$ctx = $this->adm_contexto('liviano');
		if(empty($ctx['es_admin']) && empty($ctx['es_super'])){
			$this->salidaJson(array('error' => 'solo_administrador'), 403);
			return;
		}
		$kpis = $this->input->post('kpis');
		$kpis = is_array($kpis) ? array_values($kpis) : array();
		if(count($kpis) > 40){
			$this->salidaJson(array('error' => 'demasiados'), 400);
			return;
		}
		$n = $this->Dashs->guardarTablero($kpis);
		if($n === null){
			$this->salidaJson(array('error' => 'No se pudo guardar. Probá de nuevo en un momento.'), 502);
			return;
		}
		$this->salidaJson(array('ok' => true, 'guardados' => $n));
	}

	/** Fecha larga en español (server-side). */
	private function fechaLarga(){
		$dias = array('domingo','lunes','martes','miércoles','jueves','viernes','sábado');
		$meses = array('','enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre');
		$d = (int) date('w'); $dia = (int) date('j'); $mes = (int) date('n'); $anio = date('Y');
		return ucfirst($dias[$d]).' '.$dia.' de '.$meses[$mes].' de '.$anio;
	}


	function cambiarDeEmpresa(){

		$empr_id = $this->input->post('empr_id');
		$group = $this->input->post('group');
		$this->session->set_userdata('empr_id', $empr_id);
		$this->session->set_userdata('groupBpm', $group);
		$empresa_nueva = empresa();
		echo json_encode($empresa_nueva);
	}

}

?>