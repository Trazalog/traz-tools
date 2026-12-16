<?php
/**
 * Apoyo de la prueba DocTest de la Tarea 8 del REQ-014 (ADM-UC-230 a 233).
 *
 * No usa CodeIgniter ni la pila: define lo mínimo que necesita la vista y
 * ejecuta de verdad:
 *   - el render de `portal_cargas.php` con catálogo, historial y resultado;
 *   - la generación del .xlsx de la plantilla de Usuarios;
 *   - el mapeo y el armado del lote de AssetPlanner con un DataService falso.
 *
 * Devuelve un JSON con el HTML y los datos que comprueba el spec.
 */

define('BASEPATH', __DIR__);
define('ADM', 'traz-comp-adm/');

function log_message($nivel, $mensaje)
{
    // La prueba no necesita el log real.
}

function site_url($ruta = '')
{
    return 'http://local.test/'.ltrim((string) $ruta, '/');
}

function base_url($ruta = '')
{
    return 'http://local.test/'.ltrim((string) $ruta, '/');
}

function html_escape($texto)
{
    return htmlspecialchars((string) $texto, ENT_QUOTES, 'UTF-8');
}

require_once dirname(__DIR__, 2).'/application/modules/traz-comp-adm/libraries/Carga_masiva.php';
require_once dirname(__DIR__, 2).'/application/modules/traz-comp-adm/libraries/Carga_asset.php';

// Dependencias que usa `views/portal_cargas.php`.
$empresa = 'MinTest_SJ';
$inicial = 'M';
$usuario = 'Ana Pérez';
$adm_token = 'token-de-prueba';
$es_superusuario = FALSE;
$entidades = array(
    (object) array('nombre' => 'Artículos', 'plantilla' => 'https://example.test/articulos.xlsx', 'motor' => 'postgresql'),
    (object) array('nombre' => 'Mantenimiento · Equipos', 'plantilla' => 'https://example.test/equipos.xlsx', 'motor' => 'mariadb'),
    // Entidad que no estaba cuando se escribió la pantalla: tiene que aparecer
    // sola porque sale del catálogo (ADM-UC-230, flujo "entidad nueva").
    (object) array('nombre' => 'Etapas de Artículos', 'plantilla' => 'https://example.test/etapas.xlsx', 'motor' => 'postgresql'),
    (object) array('nombre' => 'Usuarios', 'plantilla' => '', 'motor' => 'modulo'),
);
$error_entidades = '';
$historial = array(
    (object) array(
        'carga_id' => 12,
        'fecha' => '2026-12-12 10:30',
        'fecha_legible' => '12/12 10:30',
        'usuario' => 'ana@doctest.invalid',
        'entidad' => 'Usuarios',
        'filas_bien' => 2,
        'filas_error' => 2,
        'filas_tope' => 2,
        'tope' => TRUE,
    ),
);
$error_historial = '';
$resultado = (object) array(
    'carga_id' => 12,
    'empr_id' => 187,
    'fecha' => '2026-12-12 10:30',
    'fecha_legible' => '12/12 10:30',
    'usuario' => 'ana@doctest.invalid',
    'entidad' => 'Usuarios',
    'filas_bien' => 2,
    'filas_error' => 2,
    'detalle' => '[]',
    'detalle_vista' => array(
        array('fila' => 4, 'nivel' => 'ERROR', 'mensaje' => 'Tope del plan: no hay lugar para carga3@doctest.invalid.'),
        array('fila' => 5, 'nivel' => 'ERROR', 'mensaje' => 'Tope del plan: no hay lugar para carga4@doctest.invalid.'),
    ),
    'tipo' => 'error',
);
$error_resultado = '';
$lugares = (object) array('tope' => 5, 'usados' => 3);
$entidad_seleccionada = 'Usuarios';
$mensaje = 'No se cargó ninguna fila: 2 con error. Corregí la planilla y volvé a cargarla.';
$mensaje_tipo = 'error';

// Emula lo mínimo de CodeIgniter para que la vista pueda hacer
// `$this->load->view(ADM.'_portal_sidebar', ...)`: en CI las variables de la
// vista padre quedan cacheadas y disponibles en las vistas hijas.
class AdmCargasVistaFakeCargador
{
    public $vars = array();
    public $load;

    public function __construct()
    {
        // Como en CodeIgniter, dentro de una vista `$this->load` es el cargador.
        $this->load = $this;
    }

    public function set_vars($datos)
    {
        $this->vars = array_merge($this->vars, $datos);
    }

    public function view($vista, $datos = array())
    {
        $this->vars = array_merge($this->vars, (is_array($datos) ? $datos : array()));
        $vista = ltrim((string) $vista, '/');
        // En CI las vistas de un módulo viven en <modulo>/views/.
        $partes = explode('/', $vista, 2);
        $archivo = dirname(__DIR__, 2).'/application/modules/'.$partes[0].'/views/'
            .(isset($partes[1]) ? $partes[1] : '').(substr($vista, -4) === '.php' ? '' : '.php');
        extract($this->vars);
        include $archivo;
    }
}

class AdmCargasVistaFakeCI
{
    public $load;

    public function __construct()
    {
        $this->load = new AdmCargasVistaFakeCargador();
    }
}

$vista_ci = new AdmCargasVistaFakeCI();
$vista_ci->load->set_vars(compact(
    'empresa', 'inicial', 'usuario', 'adm_token', 'es_superusuario',
    'entidades', 'error_entidades', 'historial', 'error_historial',
    'resultado', 'error_resultado', 'lugares', 'entidad_seleccionada',
    'mensaje', 'mensaje_tipo'
));
ob_start();
$vista_ci->load->view('traz-comp-adm/portal_cargas', array());
$html = ob_get_clean();

// ───────────────────────── Plantilla de Usuarios (.xlsx) ─────────────────
$carga_masiva = new Carga_masiva();
$xlsx = $carga_masiva->generar_xlsx(array(explode(',', 'Correo,Nombre,Apellido,Rol')), 'Usuarios');
$xlsx_ok = ($xlsx !== FALSE);
$xlsx_encabezado = array();

if ($xlsx_ok) {
    $ruta_xlsx = tempnam(sys_get_temp_dir(), 'adm_uc_230_').'.xlsx';
    file_put_contents($ruta_xlsx, $xlsx);

    require_once dirname(__DIR__, 2).'/application/modules/traz-comp-adm/third_party/simplexlsx/SimpleXLSX.php';
    $libro = SimpleXLSX::parse($ruta_xlsx);
    if ($libro) {
        $filas = $libro->rows();
        $xlsx_encabezado = (isset($filas[0]) ? $filas[0] : array());
    }
    @unlink($ruta_xlsx);
}

// ─────────────────────── AssetPlanner: mapeo y lote ──────────────────────
class AdmCargasFake
{
    public $lote = '';
    public $empr_id_mysql = 0;

    public function vinculo_asset($empr_id)
    {
        return (object) array('empr_id' => $empr_id, 'empr_id_mysql' => '17', 'vinculada' => 'si');
    }

    public function pendientes_asset($entidad)
    {
        return 0;
    }

    public function columnas_asset($entidad)
    {
        return array(
            (object) array('nombre' => 'codigo', 'tipo' => 'varchar', 'orden' => 1),
            (object) array('nombre' => 'u_medida', 'tipo' => 'varchar', 'orden' => 2),
            (object) array('nombre' => 'descripcion', 'tipo' => 'varchar', 'orden' => 3),
        );
    }

    public function cargar_asset($entidad, $filas, $empr_id_mysql)
    {
        $this->lote = $filas;
        $this->empr_id_mysql = $empr_id_mysql;

        return TRUE;
    }

    public function guardar_resultado($empr_id, $email, $entidad, $bien, $error, $detalle)
    {
        return 99;
    }
}

$ruta_csv = tempnam(sys_get_temp_dir(), 'adm_uc_232_');
file_put_contents($ruta_csv, "Código,U. Medida,Descripción\nART-1,UN,Tuerca\nART-2,L,Caño\n");

$fake = new AdmCargasFake();
$asset = new Carga_asset(array('cargas' => $fake));
$resultado_asset = $asset->cargar(187, 'ana@doctest.invalid', 'Mantenimiento Articulos', $ruta_csv);
@unlink($ruta_csv);

echo json_encode(array(
    'html' => $html,
    'xlsx_ok' => $xlsx_ok,
    'xlsx_encabezado' => $xlsx_encabezado,
    'asset' => array(
        'ok' => (isset($resultado_asset['ok']) ? $resultado_asset['ok'] : NULL),
        'filas_bien' => (isset($resultado_asset['filas_bien']) ? $resultado_asset['filas_bien'] : NULL),
        'carga_id' => (isset($resultado_asset['carga_id']) ? $resultado_asset['carga_id'] : NULL),
        'empr_id_mysql' => $fake->empr_id_mysql,
        'lote' => $fake->lote,
    ),
), JSON_UNESCAPED_UNICODE);
