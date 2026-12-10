<?php
/**
 * Apoyo de la prueba DocTest de la Tarea 10 del REQ-014 (ADM-UC-230 a 234).
 *
 * Arma un .xlsx real con las filas que le pasa el spec por la entrada estándar
 * y lo guarda en la ruta del primer argumento. Usa el mismo generador que la
 * plantilla de Usuarios del módulo, así la conversión de la carga se prueba con
 * un archivo que el propio módulo sabe leer.
 *
 * Uso: php adm-uc-230-234-xlsx.php <ruta-destino> < filas.json
 *      filas.json = {"filas": [["Codigo", "..."], ...], "hoja": "Hoja1"}
 */

define('BASEPATH', __DIR__);

function log_message($nivel, $mensaje)
{
    // La prueba no necesita el log real.
}

require_once dirname(__DIR__, 2).'/application/modules/traz-comp-adm/libraries/Carga_masiva.php';

$destino = (isset($argv[1]) ? (string) $argv[1] : '');
if ($destino === '')
{
    fwrite(STDERR, "Falta la ruta de destino.\n");
    exit(2);
}

$entrada = json_decode((string) stream_get_contents(STDIN), TRUE);
$filas = (is_array($entrada) && isset($entrada['filas']) && is_array($entrada['filas']))
    ? $entrada['filas']
    : array();
$hoja = (is_array($entrada) && isset($entrada['hoja']) ? (string) $entrada['hoja'] : 'Hoja1');

$carga_masiva = new Carga_masiva();
$binario = $carga_masiva->generar_xlsx($filas, $hoja);

if ($binario === FALSE)
{
    fwrite(STDERR, "No se pudo generar el .xlsx.\n");
    exit(1);
}

if (file_put_contents($destino, $binario) === FALSE)
{
    fwrite(STDERR, "No se pudo escribir $destino.\n");
    exit(1);
}

echo json_encode(array('ok' => TRUE, 'bytes' => strlen($binario)), JSON_UNESCAPED_UNICODE);
