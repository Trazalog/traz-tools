<?php if (!defined('BASEPATH')) exit('No direct script access allowed');
/**
* Representa la entidad
*
* @autor Hugo Gallardo
*/
class Dashs extends CI_Model {
  /**
  *
  * @param
  * @return
  */
  function __construct(){
    parent::__construct();
  }

  /**
  * Devuelve items menu
  * @param
  * @return array items de menu y permisos de distintos tipos de usuarios
  */
  function obtenerMenu(){
    log_message("DEBUG","#TRAZA | CORE | Dashs | obtenerMenu()");
    $email = $this->session->userdata('email');
    $grupo = $this->session->userdata('groupBpm');;
    $aux = $this->rest->callAPI("GET",REST_CORE."/menuitems/porEmail/$email/porGrupo/".urlencode($grupo));
    $aux =json_decode($aux["data"]);
    return $aux;
  }

  /**
  * Devuelve el menú resuelto (R3, REQ-009) de la persona y empresa de la sesión.
  *
  * Va directo al recurso del ADMDataService con un tiempo máximo corto. No usa
  * REST::callAPI porque esa librería aborta la página cuando falla la conexión
  * (trigger_error E_USER_ERROR) y acá hace falta caer al menú de hoy.
  *
  * @return array ok, filas, menu_nombre, ms, motivo
  */
  function obtenerMenuResuelto(){
    log_message('DEBUG','#TRAZA | CORE | Dashs | obtenerMenuResuelto()');

    $email = $this->session->userdata('email');
    $empr_id = empresa();
    $inicio = microtime(true);

    if(empty($email) || empty($empr_id)){
      return array('ok' => false, 'filas' => array(), 'motivo' => 'sin_sesion', 'ms' => 0);
    }

    if(!defined('REST_ADM')){
      define('REST_ADM', HOST.'/services/ADMDataService');
    }
    $url = REST_ADM.'/menu-resuelto/'.rawurlencode($email).'/empresa/'.(int) $empr_id;

    $ch = curl_init();
    curl_setopt($ch, CURLOPT_URL, $url);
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

    $ms = round((microtime(true) - $inicio) * 1000, 2);

    if($body === false || $codigo >= 300){
      log_message('ERROR', '#TRAZA | CORE | Dashs | obtenerMenuResuelto() >> fallo | '
        .$codigo.' | '.$error.' | '.$ms.' ms');
      return array('ok' => false, 'filas' => array(), 'motivo' => 'servicio', 'ms' => $ms);
    }

    $data = json_decode($body);
    if(!isset($data->menu_resuelto) || !isset($data->menu_resuelto->opcion)){
      log_message('ERROR', '#TRAZA | CORE | Dashs | obtenerMenuResuelto() >> respuesta invalida | '.$ms.' ms');
      return array('ok' => false, 'filas' => array(), 'motivo' => 'respuesta', 'ms' => $ms);
    }

    $opciones = $data->menu_resuelto->opcion;
    if(!is_array($opciones)){
      $opciones = array($opciones);
    }
    if(empty($opciones)){
      log_message('ERROR', '#TRAZA | CORE | Dashs | obtenerMenuResuelto() >> sin opciones | '.$ms.' ms');
      return array('ok' => false, 'filas' => array(), 'motivo' => 'vacio', 'ms' => $ms);
    }

    $menu_nombre = isset($opciones[0]->menu_nombre) ? (string) $opciones[0]->menu_nombre : '';
    $origen = isset($opciones[0]->origen) ? (string) $opciones[0]->origen : '';

    return array(
      'ok' => true,
      'filas' => $opciones,
      'menu_nombre' => $menu_nombre,
      'origen' => $origen,
      'ms' => $ms,
    );
  }

  /**
  * Obtiene las memberships por id de user en BPM para perfil
  * @param
  * @return
  */
  function obtenerMemberships(){
    $userIdBpm = userIdBpm();
    $aux = $this->rest->callAPI("GET",REST_BPM."/memberships/xUserid/".$userIdBpm."/session/dd");
    $aux = json_decode($aux["data"]);
    $memb = $aux->payload;
    return $memb;
  }
  /**
  * Devuelve array con memberships y empr_id
  * @param array devuelto con info de BPM
  * @return array ordenado con membrerhips
  */
  function armarMembership($data){

    $roleBPM = "";
    $groupBPM = "";

    foreach ($data as $value) {

      $roleBPM = $value->role_id->name;
      $groupBPM = $value->group_id->displayName;

      $nom = explode("-", $value->group_id->name);
      $empr_id = $nom[0];
      $key = $empr_id;
      $opciones[$key] = $groupBPM . " - " . $roleBPM;
    }

    return $opciones;

  }

  /**
  * Cuenta los usuarios generados para la empresa actual.
  * Usa el endpoint existente GET /users/{empr_id} (getUsersXGroup) y cuenta del lado del cliente
  * — supuesto A4: no requiere query nueva ni deploy de API.
  * @return int|null cantidad, o null si no se pudo obtener
  */
  function contarUsuariosEmpresa(){
    $empr_id = empresa();
    if(empty($empr_id)){
      return null;
    }
    try {
      $resp = $this->rest->callAPI("GET", REST_CORE."/users/".$empr_id);
      if(!isset($resp["data"])){
        return null;
      }
      $data = json_decode($resp["data"]);
      if(!isset($data->usuarios) || !isset($data->usuarios->usuario)){
        return 0;
      }
      $usuarios = $data->usuarios->usuario;
      // el DataService devuelve objeto suelto si hay un solo usuario, array si hay varios
      return is_array($usuarios) ? count($usuarios) : 1;
    } catch (Exception $e) {
      log_message('ERROR', '#TRAZA | CORE | Dashs | contarUsuariosEmpresa() >> '.$e->getMessage());
      return null;
    }
  }

  /**
  * ¿El usuario logueado es Administrador de la empresa activa?
  * Se resuelve contra Postgres (seg.memberships_users), que es la fuente autoritativa del rol
  * — NO contra las memberships de Bonita, que guardan el rol funcional activo (Almacen, Mantenedor,
  * etc.), nunca 'Administrador'. Ver doc/analisis/dashboard-administrador-landing.md (A1).
  * @return bool
  */
  function esAdminEmpresa(){
    $email = $this->session->userdata('email');
    $empr_id = empresa();
    if(empty($email) || empty($empr_id)){
      return false;
    }
    try {
      $resp = $this->rest->callAPI("GET", REST_CORE."/usuario/esadmin/porEmail/".rawurlencode($email)."/empresa/".$empr_id);
      if(!isset($resp["data"])){
        return false;
      }
      $data = json_decode($resp["data"]);
      return isset($data->respuesta->es_admin)
          && ($data->respuesta->es_admin === 'true' || $data->respuesta->es_admin === true);
    } catch (Exception $e) {
      log_message('ERROR', '#TRAZA | CORE | Dashs | esAdminEmpresa() >> '.$e->getMessage());
      return false;
    }
  }

  /**
  * Lee un KPI de la caché (kpi.cache) via ToolsKPIDataService para la empresa actual.
  * El tablero SIEMPRE lee de acá, nunca del DataService de negocio (ver Fase 2 del doc de análisis).
  * @param string $nombre nombre del KPI en la caché
  * @return array ['valor'=>..,'valor_json'=>mixed,'calculado_en'=>..] o [] si no hay dato
  */
  function obtenerKPI($nombre){
    $empr_id = empresa();
    if(empty($empr_id) || empty($nombre)){
      return array();
    }
    try {
      $resp = $this->rest->callAPI("GET", REST_KPI."/kpi/".rawurlencode($nombre)."/emprid/".$empr_id);
      if(!isset($resp["data"])){
        return array();
      }
      $data = json_decode($resp["data"]);
      if(!isset($data->kpi)){
        return array();
      }
      $kpi = $data->kpi;
      $valor_json = null;
      if(isset($kpi->valor_json) && $kpi->valor_json !== '' && $kpi->valor_json !== null){
        $valor_json = json_decode($kpi->valor_json); // valor_json viene como texto (jsonb::text)
      }
      return array(
        'nombre'       => isset($kpi->nombre) ? $kpi->nombre : $nombre,
        'valor'        => isset($kpi->valor) ? $kpi->valor : null,
        'valor_json'   => $valor_json,
        'calculado_en' => isset($kpi->calculado_en) ? $kpi->calculado_en : null,
      );
    } catch (Exception $e) {
      log_message('ERROR', '#TRAZA | CORE | Dashs | obtenerKPI() >> '.$e->getMessage());
      return array();
    }
  }

  /**
  * Lee un KPI de Mantenimiento desde la caché de AssetPlanner (kpi_cache, MariaDB) via
  * ToolsKPIDataService. Mapea el empr_id de Tools (Postgres) al id de AssetPlanner
  * (core.empresas.empr_id_mysql). Devuelve el promedio de los meses cacheados.
  * @param string $nombre nombre del KPI en assetv2.kpi_queries_a_cachear (ej. 'getDisponibilidad')
  * @return array ['nombre','valor','valor_json'] o [] si la empresa no está vinculada a AssetPlanner
  */
  function obtenerKpiMan($nombre){
    $empr_id = empresa();
    if(empty($empr_id) || empty($nombre)){
      return array();
    }
    try {
      // Tools empr_id -> AssetPlanner id_empresa (empr_id_mysql)
      $mysqlId = null;
      $emp = $this->rest->callAPI("GET", REST_CORE."/empresa/".$empr_id);
      if(isset($emp["data"])){
        $d = json_decode($emp["data"]);
        if(isset($d->empresa->empr_id_mysql) && $d->empresa->empr_id_mysql !== '' && $d->empresa->empr_id_mysql !== null){
          $mysqlId = $d->empresa->empr_id_mysql;
        }
      }
      if($mysqlId === null){
        return array(); // empresa sin vínculo a AssetPlanner: sin datos de MAN
      }
      $resp = $this->rest->callAPI("GET", REST_KPI."/man/".rawurlencode($nombre)."/emprid/".$mysqlId);
      if(!isset($resp["data"])){
        return array();
      }
      $data = json_decode($resp["data"]);
      if(!isset($data->kpi)){
        return array();
      }
      $valor = isset($data->kpi->valor) ? $data->kpi->valor : null;
      $meses = isset($data->kpi->meses) ? (int) $data->kpi->meses : 0;
      return array(
        'nombre'       => $nombre,
        'valor'        => $valor,
        'valor_json'   => array(
          'disponibilidad' => ($valor !== null ? (float) $valor : 0),
          'valor'          => ($valor !== null ? (float) $valor : 0),
          'periodo'        => ($meses > 0 ? 'Prom. '.$meses.' meses' : 'Sin datos'),
        ),
        'calculado_en' => null,
      );
    } catch (Exception $e) {
      log_message('ERROR', '#TRAZA | CORE | Dashs | obtenerKpiMan() >> '.$e->getMessage());
      return array();
    }
  }

  // ===================== Tablero igual a AssetPlanner (KPI-DISP-01) =====================
  // Análisis: doc/historial/agente/analisis-impacto-disponibilidad-unica.md (partes D y E).

  /**
  * Base del servicio de indicadores. KPI_OBJETIVOS_URL solo para la prueba local de los agentes
  * (integrador de prueba con los servicios nuevos); sin la variable, REST_KPI como siempre.
  */
  private function baseKpi(){
    $b = getenv('KPI_OBJETIVOS_URL');
    return $b ? $b : REST_KPI;
  }

  private function llamarKpi($metodo, $ruta, $cuerpo = null){
    // REST::callAPI corta la página (E_USER_ERROR) si el integrador no responde: acá se convierte en
    // excepción para que el Tablero siga con la lista de respaldo en vez de dar error 500.
    set_error_handler(function($nro, $texto){ throw new ErrorException($texto, 0, $nro); }, E_USER_ERROR);
    try {
      $resp = $cuerpo === null
        ? $this->rest->callAPI($metodo, $this->baseKpi().$ruta)
        : $this->rest->callAPI($metodo, $this->baseKpi().$ruta, $cuerpo);
      return isset($resp['data']) ? json_decode($resp['data']) : null;
    } catch (Exception $e) {
      log_message('ERROR', '#TRAZA | CORE | Dashs | llamarKpi() '.$ruta.' >> '.$e->getMessage());
      return null;
    } finally {
      restore_error_handler();
    }
  }

  /** Lista que devuelve el integrador: un elemento solo llega como objeto, varios como arreglo. */
  private function lista($x){
    if($x === null || $x === ''){
      return array();
    }
    return is_array($x) ? $x : array($x);
  }

  /**
  * Id de AssetPlanner de la empresa de la sesión (core.empresas.empr_id_mysql), o null.
  */
  function empresaAsset(){
    $empr_id = empresa();
    if(empty($empr_id)){
      return null;
    }
    $cache = $this->session->userdata('tz_empr_asset');
    if(is_array($cache) && isset($cache[$empr_id])){
      return $cache[$empr_id] === '' ? null : $cache[$empr_id];
    }
    $mysqlId = '';
    set_error_handler(function($nro, $texto){ throw new ErrorException($texto, 0, $nro); }, E_USER_ERROR);
    try {
      $emp = $this->rest->callAPI("GET", REST_CORE."/empresa/".$empr_id);
      if(isset($emp["data"])){
        $d = json_decode($emp["data"]);
        if(isset($d->empresa->empr_id_mysql) && $d->empresa->empr_id_mysql !== null && $d->empresa->empr_id_mysql !== ''){
          $mysqlId = (string) $d->empresa->empr_id_mysql;
        }
      }
    } catch (Exception $e) {
      log_message('ERROR', '#TRAZA | CORE | Dashs | empresaAsset() >> '.$e->getMessage());
      return null;
    } finally {
      restore_error_handler();
    }
    $this->session->set_userdata('tz_empr_asset', array($empr_id => $mysqlId));
    return $mysqlId === '' ? null : $mysqlId;
  }

  /**
  * Indicadores que ve la empresa, en orden (kpi.tablero_de_empresa). null si el servicio no responde
  * (el controlador usa entonces la lista fija de config/dashboard.php).
  * @param array $modulos códigos de los módulos activos ('MAN','ALM',...), para el conjunto por defecto
  */
  function obtenerTablero($modulos){
    $r = $this->llamarKpi("GET", "/tablero/emprid/".rawurlencode(empresa())."?modulos=".rawurlencode(implode(',', $modulos)));
    if(!is_object($r) || !isset($r->tablero)){
      return null;
    }
    $salida = array();
    foreach($this->lista(isset($r->tablero->kpi) ? $r->tablero->kpi : null) as $k){
      $salida[] = array(
        'id' => (string) $k->kpi_id, 'kpi_id' => (string) $k->kpi_id, 'sector' => 'kpi',
        'modulo' => (string) $k->modulo, 'titulo' => (string) $k->titulo,
        'descripcion' => (string) $k->descripcion, 'fuente' => (string) $k->fuente,
        'kpi_nombre' => (string) $k->kpi_nombre, 'serie' => (string) $k->serie,
        'chart' => (string) $k->grafico, 'color' => (string) $k->color,
        'ancho' => (int) $k->ancho, 'alto' => (int) $k->alto, 'refresh_seg' => (int) $k->refresh_seg,
        'orden' => (int) $k->orden, 'origen' => (string) $k->origen,
      );
    }
    return $salida;
  }

  /** La galería completa (para que el administrador elija). */
  function obtenerCatalogo(){
    $r = $this->llamarKpi("GET", "/tablero/catalogo");
    $salida = array();
    if(is_object($r) && isset($r->catalogo)){
      foreach($this->lista(isset($r->catalogo->kpi) ? $r->catalogo->kpi : null) as $k){
        $salida[] = array(
          'kpi_id' => (string) $k->kpi_id, 'modulo' => (string) $k->modulo, 'titulo' => (string) $k->titulo,
          'descripcion' => (string) $k->descripcion, 'color' => (string) $k->color,
          'por_defecto' => ((string) $k->por_defecto === 'true' || (string) $k->por_defecto === 't'),
        );
      }
    }
    return $salida;
  }

  /**
  * El administrador guarda su elección. $kpis: ids en orden. Devuelve la cantidad guardada o null.
  */
  function guardarTablero($kpis){
    $ids = array();
    foreach((array) $kpis as $k){
      if(is_string($k) && preg_match('/^[a-z0-9_]{1,64}$/', $k)){
        $ids[] = $k;
      }
    }
    $r = $this->llamarKpi("POST", "/tablero", array('_post_tablero' => array(
      'empr_id' => (string) empresa(), 'kpis' => implode(',', $ids), 'usuario' => (string) userNick(),
    )));
    return (is_object($r) && isset($r->respuesta->guardados)) ? (int) $r->respuesta->guardados : null;
  }

  /**
  * La entrevista de Kuntur arma el conjunto. $modulos: claves de la entrevista ('mantenimiento',...).
  * Devuelve la cantidad aplicada, -1 si el administrador ya había elegido a mano, o null si falló.
  */
  function aplicarEntrevistaTablero($modulos){
    $claves = array();
    foreach((array) $modulos as $m){
      if(is_string($m) && preg_match('/^[a-z_]{1,40}$/', $m)){
        $claves[] = $m;
      }
    }
    $r = $this->llamarKpi("POST", "/tablero/entrevista", array('_post_tablero_entrevista' => array(
      'empr_id' => (string) empresa(), 'modulos' => implode(',', $claves), 'usuario' => (string) userNick(),
    )));
    return (is_object($r) && isset($r->respuesta->aplicados)) ? (int) $r->respuesta->aplicados : null;
  }

  /**
  * Los gráficos del escritorio de AssetPlanner, mes a mes (man_kpi_serie). Filtros como allá.
  * @return array|null ['meses' => [...], 'meta' => float] o null si la empresa no está en AssetPlanner
  */
  function serieMan($sector, $grupo, $equipo, $desde, $hasta){
    $asset = $this->empresaAsset();
    if($asset === null){
      return null;
    }
    $q = http_build_query(array('sector' => $sector, 'grupo' => $grupo, 'equipo' => $equipo,
      'desde' => $desde, 'hasta' => $hasta, 'hoy' => date('Y-m-d')));
    $r = $this->llamarKpi("GET", "/man-serie/emprid/".rawurlencode($asset)."?".$q);
    if(!is_object($r) || !isset($r->serie)){
      return array('error' => 'sin_respuesta');
    }
    $num = function($v){ return ($v === null || $v === '') ? null : (float) $v; };
    $meses = array();
    $meta = 0;
    foreach($this->lista(isset($r->serie->mes) ? $r->serie->mes : null) as $m){
      $meses[] = array('mes' => (string) $m->mes, 'desde' => (string) $m->desde, 'hasta' => (string) $m->hasta,
        'disponibilidad' => $num($m->disponibilidad), 'mttr' => $num($m->mttr), 'mttf' => $num($m->mttf),
        'mtbf' => $num($m->mtbf), 'confiabilidad' => $num($m->confiabilidad));
      $meta = (float) $m->meta;
    }
    return array('meses' => $meses, 'meta' => $meta);
  }

  /** Datos de las cajas de Mantenimiento que no son serie: 'man_ot_tipo' | 'man_equipos_operativos'. */
  function datoMan($nombre){
    $asset = $this->empresaAsset();
    if($asset === null){
      return null;
    }
    if($nombre === 'man_ot_tipo'){
      $r = $this->llamarKpi("GET", "/man-ot-tipo/emprid/".rawurlencode($asset));
      $tipos = array();
      if(is_object($r) && isset($r->tipos)){
        foreach($this->lista(isset($r->tipos->tipo) ? $r->tipos->tipo : null) as $t){
          $tipos[] = array('descripcion' => (string) $t->descripcion, 'cantidad' => (int) $t->cantidad);
        }
        return array('tipos' => $tipos);
      }
      return array('error' => 'sin_respuesta');
    }
    if($nombre === 'man_equipos_operativos'){
      $r = $this->llamarKpi("GET", "/man-equipos-operativos/emprid/".rawurlencode($asset));
      if(is_object($r) && isset($r->equipos)){
        return array('activos' => (int) $r->equipos->activos, 'reparacion' => (int) $r->equipos->reparacion);
      }
      return array('error' => 'sin_respuesta');
    }
    return array('error' => 'desconocido');
  }

  /** Grupos, sectores y equipos de la empresa, para los filtros (como el escritorio de AssetPlanner). */
  function filtrosMan(){
    $asset = $this->empresaAsset();
    if($asset === null){
      return null;
    }
    $r = $this->llamarKpi("GET", "/man-filtros/emprid/".rawurlencode($asset));
    $salida = array('grupos' => array(), 'sectores' => array(), 'equipos' => array());
    if(is_object($r) && isset($r->filtros)){
      foreach($this->lista(isset($r->filtros->filtro) ? $r->filtros->filtro : null) as $f){
        $item = array('id' => (string) $f->id, 'descripcion' => (string) $f->descripcion);
        if((string) $f->tipo === 'grupo'){ $salida['grupos'][] = $item; }
        elseif((string) $f->tipo === 'sector'){ $salida['sectores'][] = $item; }
        else{
          $item['codigo'] = (string) $f->codigo;
          $item['id_grupo'] = (string) $f->id_grupo;
          $item['id_sector'] = (string) $f->id_sector;
          $salida['equipos'][] = $item;
        }
      }
    }
    return $salida;
  }

  /**
  * Devuelve el nombre visible de la empresa actual a partir de las memberships.
  * @param array $memberships payload de obtenerMemberships()
  * @return string
  */
  function nombreEmpresaActual($memberships){
    $empr_id = (string) empresa();
    if(!empty($memberships) && is_array($memberships)){
      foreach($memberships as $m){
        if(is_object($m) && isset($m->group_id)){
          $nom = isset($m->group_id->name) ? explode("-", $m->group_id->name) : array();
          $id_grupo = isset($nom[0]) ? (string) $nom[0] : '';
          if($id_grupo === $empr_id && isset($m->group_id->displayName)){
            return (string) $m->group_id->displayName;
          }
        }
      }
      // fallback: primer displayName disponible
      foreach($memberships as $m){
        if(is_object($m) && isset($m->group_id) && isset($m->group_id->displayName)){
          return (string) $m->group_id->displayName;
        }
      }
    }
    // Fallback confiable: nombre real desde core.empresas (las memberships de BPM pueden venir vacías).
    if(!empty($empr_id)){
      try {
        $resp = $this->rest->callAPI("GET", REST_CORE."/empresa/".$empr_id);
        if(isset($resp["data"])){
          $d = json_decode($resp["data"]);
          if(isset($d->empresa->descripcion) && trim((string) $d->empresa->descripcion) !== ''){
            return (string) $d->empresa->descripcion;
          }
        }
      } catch (Exception $e) {
        log_message('ERROR', '#TRAZA | CORE | Dashs | nombreEmpresaActual() >> '.$e->getMessage());
      }
    }
    return 'Tu empresa';
  }

}