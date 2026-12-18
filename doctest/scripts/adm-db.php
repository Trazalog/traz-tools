<?php
/**
 * Apoyo de base de datos para las pruebas ADM (solo entorno local/DEV).
 *
 * Recibe por argumento un JSON en base64 y devuelve JSON por salida estándar.
 * La conexión sale de `application/config/database.php` (grupo default), así
 * que no se agregan secretos nuevos al repositorio.
 *
 * Operaciones:
 *   { "op": "query", "sql": "select ..." }
 *   { "op": "exec", "sql": "update ..." }
 *   { "op": "exec_error", "sql": "update seg.auditoria ..." }
 *   { "op": "script", "file": "doc/v3/administracion/sql/..." }
 *   { "op": "m4_check", "file": ".../REQ-009-M4-hijas.sql",
 *     "rollback_file": ".../REQ-009-M4-hijas-vuelta-atras.sql" }
 */

error_reporting(E_ALL & ~E_NOTICE & ~E_DEPRECATED);
ini_set('display_errors', 'stderr');

function fallar($mensaje)
{
    fwrite(STDERR, $mensaje . PHP_EOL);
    fwrite(STDOUT, json_encode(array('ok' => false, 'error' => $mensaje), JSON_UNESCAPED_UNICODE));
    exit(1);
}

function conexion()
{
    $raiz = dirname(dirname(__DIR__));
    $config = $raiz . '/application/config/database.php';
    if (!is_file($config)) {
        fallar('No existe application/config/database.php');
    }

    if (!defined('BASEPATH')) define('BASEPATH', $raiz . '/system/');
    if (!defined('ENVIRONMENT')) define('ENVIRONMENT', 'development');

    $db = array();
    ob_start();
    include $config;
    ob_end_clean();

    if (empty($db['default'])) {
        fallar('database.php no definió $db[default]');
    }
    $c = $db['default'];
    $host = isset($c['hostname']) ? $c['hostname'] : '127.0.0.1';
    $port = isset($c['port']) && $c['port'] !== '' ? $c['port'] : '5432';
    $base = isset($c['database']) ? $c['database'] : '';
    $user = isset($c['username']) ? $c['username'] : '';
    $pass = isset($c['password']) ? $c['password'] : '';

    $pdo = new PDO(
        'pgsql:host=' . $host . ';port=' . $port . ';dbname=' . $base,
        $user,
        $pass,
        array(PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_TIMEOUT => 15)
    );

    return $pdo;
}

if ($argc < 2) {
    fallar('Falta el argumento JSON en base64.');
}

$entrada = json_decode(base64_decode($argv[1]), true);
if (!is_array($entrada) || empty($entrada['op'])) {
    fallar('Argumento inválido: se esperaba JSON con op.');
}

try {
    $pdo = conexion();
    $op = $entrada['op'];

    if ($op === 'query') {
        $filas = $pdo->query($entrada['sql'])->fetchAll(PDO::FETCH_ASSOC);
        echo json_encode(array('ok' => true, 'filas' => $filas), JSON_UNESCAPED_UNICODE);
        exit(0);
    }

    if ($op === 'exec') {
        $n = $pdo->exec($entrada['sql']);
        echo json_encode(array('ok' => true, 'filas_afectadas' => $n), JSON_UNESCAPED_UNICODE);
        exit(0);
    }

    if ($op === 'exec_error') {
        try {
            $pdo->exec($entrada['sql']);
            echo json_encode(array('ok' => true, 'rechazado' => false, 'error' => ''), JSON_UNESCAPED_UNICODE);
        } catch (Exception $e) {
            echo json_encode(array('ok' => true, 'rechazado' => true, 'error' => $e->getMessage()), JSON_UNESCAPED_UNICODE);
        }
        exit(0);
    }

    if ($op === 'script') {
        $sql = file_get_contents($entrada['file']);
        if ($sql === false) {
            fallar('No se pudo leer ' . $entrada['file']);
        }
        $n = $pdo->exec($sql);
        if ($n === false) {
            $info = $pdo->errorInfo();
            fallar('Error ejecutando script: ' . (isset($info[2]) ? $info[2] : 'desconocido'));
        }
        echo json_encode(array('ok' => true, 'filas_afectadas' => $n), JSON_UNESCAPED_UNICODE);
        exit(0);
    }

    if ($op === 'm4_check') {
        $sql = file_get_contents($entrada['file']);
        $rollback = file_get_contents($entrada['rollback_file']);
        if ($sql === false || $rollback === false) {
            fallar('No se pudieron leer los scripts de M-4');
        }

        // El script trae su propio BEGIN/COMMIT y un SELECT final para Rodolfo.
        // Para probarlo dentro de una transacción descartable se quitan eso y se
        // ejecutan solo las dos inserciones.
        $sql = preg_replace('/^\s*BEGIN;\s*$/mi', '', $sql);
        $sql = preg_replace('/^\s*COMMIT;\s*$/mi', '', $sql);
        $sql = preg_replace('/-- Listado para Rodolfo:.*$/s', '', $sql);
        $rollback = preg_replace('/^\s*BEGIN;\s*$/mi', '', $rollback);
        $rollback = preg_replace('/^\s*COMMIT;\s*$/mi', '', $rollback);

        $contar = function () use ($pdo) {
            return (int) $pdo->query("select count(*) from seg.empresas_funcionalidades where origen = 'M4-REQ009'")->fetchColumn();
        };
        $duplicados = function () use ($pdo) {
            return (int) $pdo->query("select count(*) from (select empr_id, modulo, opcion from seg.empresas_funcionalidades group by 1,2,3 having count(*) > 1) d")->fetchColumn();
        };
        $miembrosAntes = (int) $pdo->query('select count(*) from seg.memberships_menues')->fetchColumn();
        $faltanHijas = function () use ($pdo) {
            return (int) $pdo->query("
                select count(*)
                  from core.empresas e
                  join seg.empresas_funcionalidades ef
                    on ef.empr_id = e.empr_id and ef.activa = true
                  join seg.menues root
                    on root.modulo = ef.modulo and root.opcion = ef.opcion
                   and root.eliminado = 0 and root.publicacion = 'publicada'
                   and (root.opcion_padre is null or root.opcion_padre = '')
                  join seg.menues hija
                    on hija.modulo = root.modulo and hija.opcion_padre = root.opcion
                   and hija.eliminado = 0 and hija.publicacion = 'publicada'
                 where e.eliminado = false
                   and not exists (
                     select 1 from seg.empresas_funcionalidades ef2
                      where ef2.empr_id = e.empr_id
                        and ef2.modulo = hija.modulo
                        and ef2.opcion = hija.opcion
                   )")->fetchColumn();
        };

        $pdo->beginTransaction();
        $inicial = $contar();
        $dupInicial = $duplicados();

        $pdo->exec($sql);
        $despues1 = $contar();
        $dup1 = $duplicados();
        $faltan1 = $faltanHijas();
        $miembros1 = (int) $pdo->query('select count(*) from seg.memberships_menues')->fetchColumn();

        $pdo->exec($sql);
        $despues2 = $contar();
        $dup2 = $duplicados();

        $pdo->exec($rollback);
        $trasVueltaAtras = $contar();
        $dupHastaAtras = $duplicados();

        $pdo->rollBack();

        $final = $contar();
        $miembrosFinal = (int) $pdo->query('select count(*) from seg.memberships_menues')->fetchColumn();

        echo json_encode(array(
            'ok' => true,
            'inicial' => $inicial,
            'despues_1' => $despues1,
            'despues_2' => $despues2,
            'tras_vuelta_atras' => $trasVueltaAtras,
            'final' => $final,
            'duplicados' => array($dupInicial, $dup1, $dup2, $dupHastaAtras),
            'faltan_hijas' => $faltan1,
            'memberships_menues' => array($miembrosAntes, $miembros1, $miembrosFinal),
        ), JSON_UNESCAPED_UNICODE);
        exit(0);
    }

    fallar('Operación desconocida: ' . $op);
} catch (Exception $e) {
    fallar($e->getMessage());
}
