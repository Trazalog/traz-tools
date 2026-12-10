<?php
/**
 * Apoyo de la prueba DocTest de ADM-UC-233 (Tarea 7 de REQ-014).
 *
 * Ejecuta de verdad la clase Carga_usuarios del módulo Administración con
 * dobles de Membresias, Roles, correo y ADMDataService. No usa CodeIgniter ni
 * la base: comprueba las reglas de validación, el tope, el todo o nada, la
 * compensación de la invitación a mitad de camino y el orden de los correos.
 *
 * Devuelve un JSON por stdout; el spec de Playwright lo lee. Si algo falla,
 * sale con código 1 y el motivo en stderr.
 */

define('BASEPATH', __DIR__);
define('ADM', 'traz-comp-adm/');
define('DE', 'http://tools.local/');
define('REST_ADM', 'http://tools.local/services/ADMDataService');

if ( ! function_exists('log_message'))
{
    function log_message($nivel, $mensaje)
    {
        // La prueba no necesita el log de CodeIgniter.
    }
}

require_once dirname(__DIR__, 2).'/application/modules/traz-comp-adm/libraries/Carga_usuarios.php';

/** Orden en que los dobles registran lo que pasó. */
class AdmTimeline
{
    public $eventos = array();

    public function sumar($evento)
    {
        $this->eventos[] = $evento;
    }
}

/** Doble de Membresias (REQ-007): lugares, personas, invitar y compensar. */
class AdmMembresiasFake
{
    public $lugares;
    public $personas;
    public $fallar_en;
    public $timeline;
    public $invitaciones = array();
    public $compensaciones = array();

    public function __construct($lugares, $personas, $fallar_en, $timeline)
    {
        $this->lugares = $lugares;
        $this->personas = $personas;
        $this->fallar_en = (int) $fallar_en;
        $this->timeline = $timeline;
    }

    public function lugares($empr_id)
    {
        return $this->lugares;
    }

    public function persona($empr_id, $email)
    {
        $clave = strtolower($email);
        return (isset($this->personas[$clave]) ? $this->personas[$clave] : NULL);
    }

    public function nombre_empresa($empr_id)
    {
        return 'MinTest_SJ';
    }

    public function invitar($empr_id, $email, $nombre, $apellido, $rol, $rol_base, $quien)
    {
        $this->timeline->sumar('invitar:'.$email);
        $this->invitaciones[] = array($empr_id, $email, $nombre, $apellido, $rol, $rol_base, $quien);

        if ($this->fallar_en > 0 && count($this->invitaciones) === $this->fallar_en)
        {
            return array('ok' => FALSE, 'detalle' => 'alta');
        }

        return array(
            'ok'        => TRUE,
            'usuario_id' => count($this->invitaciones),
            'enlace'    => 'inv-'.count($this->invitaciones).'-'.$email,
        );
    }

    public function compensar_invitacion($empr_id, $email, $rol, $enlace, $anterior, $quien)
    {
        $this->timeline->sumar('compensar:'.$email);
        $this->compensaciones[] = array($empr_id, $email, $rol, $enlace, $anterior, $quien);

        return TRUE;
    }
}

/** Doble de Roles: los roles de Bonita de la empresa. */
class AdmRolesFake
{
    public function getBpmRoles()
    {
        return array(
            (object) array('displayName' => 'Mantenedor MinTest_SJ'),
            (object) array('displayName' => 'Administrador MinTest_SJ'),
            (object) array('displayName' => 'Solicitante MinTest_SJ'),
        );
    }
}

/** Doble del correo: registra el orden y permite simular una casilla caída. */
class AdmMailerFake
{
    public $fallar;
    public $timeline;
    public $correos = array();

    public function __construct($fallar, $timeline)
    {
        $this->fallar = $fallar;
        $this->timeline = $timeline;
    }

    public function enviar($destino, $nombre, $empresa, $url)
    {
        $this->timeline->sumar('correo:'.$destino);
        $this->correos[] = array(
            'destino' => $destino,
            'nombre'  => $nombre,
            'empresa' => $empresa,
            'url'     => $url,
        );

        return ! in_array($destino, $this->fallar, TRUE);
    }
}

/** Doble del ADMDataService: captura el guardado del resultado. */
class AdmRestFake
{
    public $timeline;
    public $guardados = array();

    public function __construct($timeline)
    {
        $this->timeline = $timeline;
    }

    public function callAPI($metodo, $url, $datos = NULL, $headers = NULL)
    {
        $this->timeline->sumar('guardar');
        $params = array();
        parse_str((string) parse_url($url, PHP_URL_QUERY), $params);
        $this->guardados[] = array(
            'metodo' => $metodo,
            'url'    => $url,
            'params' => $params,
            'datos'  => $datos,
        );

        return array(
            'status' => TRUE,
            'code'   => 200,
            'data'   => json_encode(array('carga_id' => 9)),
        );
    }
}

/**
 * Arma un caso con sus dobles.
 *
 * @param object $lugares
 * @param array  $personas
 * @param int    $fallar_en
 * @param array  $correos_fallidos
 * @return array carga, timeline, membresias, mailer, rest
 */
function adm_caso($lugares, $personas = array(), $fallar_en = 0, $correos_fallidos = array())
{
    $timeline = new AdmTimeline();
    $membresias = new AdmMembresiasFake($lugares, $personas, $fallar_en, $timeline);
    $mailer = new AdmMailerFake($correos_fallidos, $timeline);
    $rest = new AdmRestFake($timeline);
    $carga = new Carga_usuarios(array(
        'membresias' => $membresias,
        'roles'      => new AdmRolesFake(),
        'mailer'     => $mailer,
        'rest'       => $rest,
    ));

    return array(
        'carga'      => $carga,
        'timeline'   => $timeline,
        'membresias' => $membresias,
        'mailer'     => $mailer,
        'rest'       => $rest,
    );
}

/**
 * Fila de planilla para procesar().
 *
 * @param int    $numero
 * @param string $correo
 * @param string $rol
 * @return array
 */
function adm_fila($numero, $correo, $rol = 'Mantenedor')
{
    return array(
        'fila'     => $numero,
        'correo'   => $correo,
        'nombre'   => 'Nombre '.$numero,
        'apellido' => 'Apellido '.$numero,
        'rol'      => $rol,
    );
}

try
{
    $casos = array();

    // 1. La planilla vacía o con el encabezado mal no se procesa.
    $vacia = tempnam(sys_get_temp_dir(), 'adm233');
    file_put_contents($vacia, "\"Nombre\",\"Apellido\",\"Rol\"\n\"Ana\",\"Pérez\",\"Mantenedor\"\n");
    $caso = adm_caso((object) array('tope' => 5, 'usados' => 3));
    $casos['encabezado'] = $caso['carga']->cargar(187, 'ana@doctest.invalid', $vacia);
    @unlink($vacia);

    // 2. Más de 100 filas: se rechaza la planilla entera.
    $muchas = array();
    for ($i = 1; $i <= 101; $i++)
    {
        $muchas[] = adm_fila($i + 1, 'carga'.$i.'@doctest.invalid');
    }
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 0));
    $casos['maximo'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $muchas);
    $casos['maximo_invitaciones'] = count($caso['membresias']->invitaciones);
    $casos['maximo_guardados'] = count($caso['rest']->guardados);

    // 3. Fila inválida, repetida, rol inexistente y ya miembro: no se invita a nadie.
    $personas = array('miembro@doctest.invalid' => (object) array('estado' => 'activo'));
    $filas = array(
        adm_fila(2, 'carga1@doctest.invalid'),
        adm_fila(3, 'sin-arroba'),
        adm_fila(4, 'carga1@doctest.invalid'),
        adm_fila(5, 'carga2@doctest.invalid', 'NoExiste'),
        adm_fila(6, 'miembro@doctest.invalid'),
    );
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 0), $personas);
    $casos['invalidas'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);
    $casos['invalidas_invitaciones'] = count($caso['membresias']->invitaciones);
    $casos['invalidas_guardados'] = count($caso['rest']->guardados);

    // 4. Con 3 de 5 lugares y 4 filas, las dos últimas no entran.
    $filas = array(
        adm_fila(2, 'carga1@doctest.invalid'),
        adm_fila(3, 'carga2@doctest.invalid'),
        adm_fila(4, 'carga3@doctest.invalid'),
        adm_fila(5, 'carga4@doctest.invalid'),
    );
    $caso = adm_caso((object) array('tope' => 5, 'usados' => 3));
    $casos['tope'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);
    $casos['tope_invitaciones'] = count($caso['membresias']->invitaciones);

    // 5. Tope ya alcanzado (5 de 5): todas las filas quedan por tope.
    $filas = array(
        adm_fila(2, 'carga1@doctest.invalid'),
        adm_fila(3, 'carga2@doctest.invalid'),
    );
    $caso = adm_caso((object) array('tope' => 5, 'usados' => 5));
    $casos['tope_alcanzado'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);

    // 6. Empresa sin tope: se invitan todos y los correos salen al final.
    $filas = array(
        adm_fila(2, 'carga1@doctest.invalid'),
        adm_fila(3, 'carga2@doctest.invalid'),
        adm_fila(4, 'carga3@doctest.invalid'),
        adm_fila(5, 'carga4@doctest.invalid'),
    );
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 3));
    $casos['sin_tope'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);
    $casos['sin_tope_timeline'] = $caso['timeline']->eventos;
    $casos['sin_tope_guardado'] = $caso['rest']->guardados;
    $casos['sin_tope_correos'] = $caso['mailer']->correos;

    // 7. Falla la segunda invitación: se deshace la primera y no sale correo.
    $filas = array(
        adm_fila(2, 'carga1@doctest.invalid'),
        adm_fila(3, 'carga2@doctest.invalid'),
        adm_fila(4, 'carga3@doctest.invalid'),
    );
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 0), array(), 2);
    $casos['mitad'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);
    $casos['mitad_timeline'] = $caso['timeline']->eventos;
    $casos['mitad_compensaciones'] = $caso['membresias']->compensaciones;
    $casos['mitad_guardado'] = $caso['rest']->guardados;
    $casos['mitad_correos'] = count($caso['mailer']->correos);

    // 8. Los correos salen después de TODAS las invitaciones; si uno falla,
    //    la fila queda ok con el aviso de reenviar.
    $filas = array(
        adm_fila(2, 'carga1@doctest.invalid'),
        adm_fila(3, 'carga2@doctest.invalid'),
    );
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 0), array(), 0, array('carga2@doctest.invalid'));
    $casos['correo_falla'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);
    $casos['correo_falla_timeline'] = $caso['timeline']->eventos;
    $casos['correo_falla_correos'] = $caso['mailer']->correos;

    // 9. El rol de la planilla es el nombre base ("Mantenedor") y Membresias
    //    recibe el nombre completo de Bonita y el base por separado.
    $filas = array(adm_fila(2, 'carga1@doctest.invalid', 'Mantenedor'));
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 0));
    $casos['rol_base'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);
    $casos['rol_base_invitacion'] = $caso['membresias']->invitaciones;

    // 10. Una persona de baja se puede volver a invitar y, si algo falla, se
    //     restaura su estado anterior.
    $personas = array('vuelve@doctest.invalid' => (object) array('estado' => 'baja'));
    $filas = array(
        adm_fila(2, 'vuelve@doctest.invalid'),
        adm_fila(3, 'carga2@doctest.invalid'),
    );
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 0), $personas, 2);
    $casos['baja'] = $caso['carga']->procesar(187, 'ana@doctest.invalid', $filas);
    $casos['baja_compensaciones'] = $caso['membresias']->compensaciones;

    // 11. Lectura real del CSV que deja Carga_masiva (con BOM y comillas).
    $csv = tempnam(sys_get_temp_dir(), 'adm233');
    file_put_contents($csv,
        "\xEF\xBB\xBF\"Correo\",\"Nombre\",\"Apellido\",\"Rol\"\n"
        ."\"carga1@doctest.invalid\",\"Ana\",\"Pérez\",\"Mantenedor\"\n");
    $caso = adm_caso((object) array('tope' => 0, 'usados' => 0));
    $casos['csv'] = $caso['carga']->cargar(187, 'ana@doctest.invalid', $csv);
    @unlink($csv);

    // 12. La clase no consulta la base directo (RNF-03).
    $codigo = file_get_contents(dirname(__DIR__, 2).'/application/modules/traz-comp-adm/libraries/Carga_usuarios.php');
    $casos['sin_base_directa'] = (strpos($codigo, '$this->db') === FALSE && strpos($codigo, 'load->database') === FALSE);

    echo json_encode(array('ok' => TRUE, 'casos' => $casos), JSON_UNESCAPED_UNICODE);
}
catch (Exception $e)
{
    fwrite(STDERR, $e->getMessage()."\n");
    exit(1);
}
