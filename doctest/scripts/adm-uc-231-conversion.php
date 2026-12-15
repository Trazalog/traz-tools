<?php
/**
 * Apoyo de la prueba DocTest de ADM-UC-231 (Tarea 6 de REQ-014).
 *
 * Ejecuta de verdad la conversión de planilla del módulo Administración:
 * genera un .xlsx mínimo, lo pasa por Carga_masiva y compara el CSV con lo que
 * produce la lógica copiada de DNATO. También prueba el rechazo de formato y
 * la limpieza de los temporales.
 *
 * No usa CodeIgniter ni la base: stubea log_message() y define la carpeta de
 * paso en un directorio temporal. Devuelve un JSON por stdout; el spec de
 * Playwright lo lee. Si algo falla, sale con código 1 y el motivo en stderr.
 */

define('BASEPATH', __DIR__);

$carpeta = sys_get_temp_dir().DIRECTORY_SEPARATOR.'adm-uc-231-'.uniqid();
if ( ! mkdir($carpeta, 0755, TRUE))
{
    fwrite(STDERR, "No se pudo crear la carpeta temporal\n");
    exit(1);
}

define('ADM_BULKLOAD_STAGING_DIR', $carpeta);
define('REST_RESI', 'http://resi.local/services/semaresiduosDS');
define('REST_ADM', 'http://tools.local/services/ADMDataService');
define('API_CORE', 'http://tools.local/tools/core');

if ( ! function_exists('log_message'))
{
    function log_message($nivel, $mensaje)
    {
        // La prueba no necesita el log de CodeIgniter.
    }
}

require_once dirname(__DIR__, 2).'/application/modules/traz-comp-adm/libraries/Carga_masiva.php';

/**
 * Crea un XLSX mínimo y válido para SimpleXLSX.
 *
 * @param string $ruta
 * @param array  $filas filas de textos
 * @return void
 */
function adm_crear_xlsx($ruta, $filas)
{
    $shared = array();
    $indice = array();
    foreach ($filas as $fila)
    {
        foreach ($fila as $texto)
        {
            if ( ! isset($indice[$texto]))
            {
                $indice[$texto] = count($shared);
                $shared[] = $texto;
            }
        }
    }

    $sst = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        .'<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="'.count($shared).'" uniqueCount="'.count($shared).'">';
    foreach ($shared as $texto)
    {
        $sst .= '<si><t>'.htmlspecialchars($texto, ENT_XML1, 'UTF-8').'</t></si>';
    }
    $sst .= '</sst>';

    $sheet = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        .'<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>';
    $nro = 1;
    foreach ($filas as $fila)
    {
        $sheet .= '<row r="'.$nro.'">';
        $col = 0;
        foreach ($fila as $texto)
        {
            $letra = chr(ord('A') + $col);
            $sheet .= '<c r="'.$letra.$nro.'" t="s"><v>'.$indice[$texto].'</v></c>';
            $col++;
        }
        $sheet .= '</row>';
        $nro++;
    }
    $sheet .= '</sheetData></worksheet>';

    $zip = new ZipArchive();
    if ($zip->open($ruta, ZipArchive::CREATE | ZipArchive::OVERWRITE) !== TRUE)
    {
        throw new Exception('No se pudo crear el XLSX de prueba');
    }

    $zip->addFromString('[Content_Types].xml',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        .'<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        .'<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        .'<Default Extension="xml" ContentType="application/xml"/>'
        .'<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        .'<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        .'<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>'
        .'</Types>');
    $zip->addFromString('_rels/.rels',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        .'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        .'<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        .'</Relationships>');
    $zip->addFromString('xl/workbook.xml',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        .'<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        .'<sheets><sheet name="Planilla" sheetId="1" r:id="rId1"/></sheets></workbook>');
    $zip->addFromString('xl/_rels/workbook.xml.rels',
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        .'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        .'<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        .'<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>'
        .'</Relationships>');
    $zip->addFromString('xl/sharedStrings.xml', $sst);
    $zip->addFromString('xl/worksheets/sheet1.xml', $sheet);
    $zip->close();
}

/**
 * REST falso: responde lo mínimo que espera el paso de solicitantes y anota
 * las llamadas para que la prueba verifique el orden y las direcciones.
 */
class AdmRestFalso
{
    public $llamadas = array();

    public function callAPI($metodo, $url, $datos = NULL, $headers = NULL)
    {
        $this->llamadas[] = array(
            'metodo' => $metodo,
            'url'    => $url,
            'datos'  => $datos,
        );

        if (strpos($url, 'getSolicitanteTransporte') !== FALSE)
        {
            return array(
                'status' => TRUE,
                'code'   => 200,
                'data'   => json_encode(array(
                    'transportistas' => array(
                        'transportista' => array(array(
                            'razon_social' => 'ACME SA',
                            'cuit'         => '20111111112',
                        )),
                    ),
                )),
            );
        }

        if ($metodo === 'POST' && substr($url, -8) === '/empresa')
        {
            return array(
                'status' => TRUE,
                'code'   => 200,
                'data'   => json_encode(array('respuesta' => array('empr_id' => 55))),
            );
        }

        if ($metodo === 'PUT' && strpos($url, '/carga/solicitante/') !== FALSE)
        {
            return array(
                'status' => TRUE,
                'code'   => 200,
                'data'   => json_encode(array('solicitante' => array('sotr_id' => 41, 'empr_id' => 55))),
            );
        }

        return array('status' => FALSE, 'code' => 500, 'data' => '');
    }
}

try
{
    $carga = new Carga_masiva();
    $casos = array();

    // 1. Extensiones.
    $casos['extension_xlsx'] = $carga->validar_extension('planilla.XLSX');
    $casos['extension_xls'] = $carga->validar_extension('planilla.xls');
    $casos['extension_pdf'] = $carga->validar_extension('planilla.pdf');
    $casos['mensaje_formato'] = $carga->mensaje_formato();

    // 2. Conversión real de un XLSX.
    $origen = $carpeta.DIRECTORY_SEPARATOR.'planilla-prueba.xlsx';
    adm_crear_xlsx($origen, array(
        array('Codigo', 'Descripcion'),
        array('ART-1', 'Tuerca'),
        array('ART-2', 'Con "comillas"'),
    ));
    $resultado = $carga->preparar(array(
        'name'     => 'planilla-prueba.xlsx',
        'tmp_name' => $origen,
        'error'    => UPLOAD_ERR_OK,
    ));
    $casos['xlsx_ok'] = $resultado['ok'];
    $casos['xlsx_nombre'] = $resultado['nombre'];
    $casos['xlsx_csv'] = ($resultado['ok'] ? file_get_contents($resultado['csv']) : '');
    $casos['xlsx_existe'] = ($resultado['ok'] && is_file($resultado['csv']));
    if ($resultado['ok'])
    {
        $carga->limpiar($resultado['xlsx'], $resultado['csv']);
    }
    $casos['xlsx_limpiado'] = ($resultado['ok']
        && ! is_file($resultado['xlsx'])
        && ! is_file($resultado['csv']));

    // 3. Formato inválido: no se mueve nada.
    $pdf = $carga->preparar(array(
        'name'     => 'planilla.pdf',
        'tmp_name' => $origen,
        'error'    => UPLOAD_ERR_OK,
    ));
    $casos['pdf_error'] = $pdf['error'];
    $casos['pdf_mensaje'] = $pdf['mensaje'];

    // 4. Sin archivo.
    $sin = $carga->preparar(array('name' => '', 'tmp_name' => '', 'error' => UPLOAD_ERR_NO_FILE));
    $casos['sin_archivo_error'] = $sin['error'];

    // 5. .xls: DNATO acepta la extensión pero SimpleXLSX no lo puede convertir.
    $xls_origen = $carpeta.DIRECTORY_SEPARATOR.'planilla-prueba.xls';
    file_put_contents($xls_origen, 'binario de prueba');
    $xls = $carga->preparar(array(
        'name'     => 'planilla-prueba.xls',
        'tmp_name' => $xls_origen,
        'error'    => UPLOAD_ERR_OK,
    ));
    $casos['xls_error'] = $xls['error'];
    $casos['xls_quedo_limpio'] = (count(glob($carpeta.DIRECTORY_SEPARATOR.'adm_bulkload_*')) === 0);

    // 6. XLSX con solo encabezado: se rechaza como archivo vacío.
    $vacio_origen = $carpeta.DIRECTORY_SEPARATOR.'planilla-vacia.xlsx';
    adm_crear_xlsx($vacio_origen, array(array('Codigo', 'Descripcion')));
    $vacio = $carga->preparar(array(
        'name'     => 'planilla-vacia.xlsx',
        'tmp_name' => $vacio_origen,
        'error'    => UPLOAD_ERR_OK,
    ));
    $casos['vacio_error'] = $vacio['error'];
    $casos['vacio_quedo_limpio'] = (count(glob($carpeta.DIRECTORY_SEPARATOR.'adm_bulkload_*')) === 0);

    // 7. Solicitantes: por cada SOTR_ID pide el solicitante, crea la empresa y
    //    actualiza el vínculo por el DataService. Se usa un REST falso para no
    //    depender de la pila.
    $rest_falso = new AdmRestFalso();
    $carga_solicitantes = new Carga_masiva($rest_falso);
    $solicitantes = $carga_solicitantes->procesar_solicitantes(
        array('sotr_ids' => '41, 42', 'estado' => 'ok'),
        187
    );

    $casos['solicitantes'] = $solicitantes;
    $casos['solicitantes_llamadas'] = $rest_falso->llamadas;
    $casos['solicitantes_sin_base_directa'] = (strpos(file_get_contents(
        dirname(__DIR__, 2).'/application/modules/traz-comp-adm/libraries/Carga_masiva.php'
    ), '$this->db') === FALSE);

    echo json_encode(array('ok' => TRUE, 'casos' => $casos));
}
catch (Exception $e)
{
    fwrite(STDERR, $e->getMessage()."\n");
    exit(1);
}
finally
{
    foreach (glob($carpeta.DIRECTORY_SEPARATOR.'*') as $archivo)
    {
        @unlink($archivo);
    }
    @rmdir($carpeta);
}
