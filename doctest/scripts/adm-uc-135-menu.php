<?php
/**
 * Apoyo para ADM-UC-135: dibuja `menu_resuelto()` con filas sintéticas y devuelve
 * un JSON con los fragmentos que el spec comprueba (escape, sombreado y URLs).
 * No se conecta a la base ni al servicio.
 */

define('BASEPATH', dirname(dirname(__DIR__)) . '/system/');

if (!function_exists('html_escape')) {
    function html_escape($valor)
    {
        return htmlspecialchars((string) $valor, ENT_QUOTES, 'UTF-8');
    }
}

require dirname(dirname(__DIR__)) . '/application/helpers/menu_helper.php';

$visible = (object) array(
    'orden_grupo' => 1,
    'grupo' => 'Almacenes',
    'grupo_icono' => 'fa fa-cubes',
    'orden_opcion' => 1,
    'modulo' => 'ALM',
    'opcion' => 'stock',
    'etiqueta' => 'Stock',
    'icono' => 'fa fa-list',
    'url' => 'traz-comp-almacenes/Stock/index',
    'estado' => 'visible',
);

$otroPlan = (object) array(
    'orden_grupo' => 1,
    'grupo' => 'Almacenes',
    'grupo_icono' => 'fa fa-cubes',
    'orden_opcion' => 2,
    'modulo' => 'ALM',
    'opcion' => 'ajustes',
    'etiqueta' => '<b>Ajustes de stock</b>',
    'icono' => 'fa fa-sliders',
    'url' => 'traz-comp-almacenes/Ajustes/index',
    'estado' => 'otro_plan',
    'plan_codigo' => 'team',
    'plan_nombre' => 'Team',
    'plan_icono' => '🥈',
    'url_presentacion' => 'traz-comp-adm/presentacion/ALM/ajustes',
);

$sinUrl = (object) array(
    'orden_grupo' => 2,
    'grupo' => 'Mantenimiento',
    'grupo_icono' => '',
    'modulo' => 'MAN',
    'opcion' => 'ot',
    'etiqueta' => 'Órdenes de trabajo',
    'estado' => 'otro_plan',
    'plan_nombre' => 'Business',
    'plan_icono' => '🥇',
    'url_presentacion' => '',
);

$grupoVacio = (object) array(
    'orden_grupo' => 3,
    'grupo' => '',
    'etiqueta' => 'No va',
);

$html = menu_resuelto(array($visible, $otroPlan, $sinUrl, $grupoVacio));

echo json_encode(array(
    'html' => $html,
    'vacio' => menu_resuelto(array()),
    'solo_grupo_vacio' => menu_resuelto(array($grupoVacio)),
), JSON_UNESCAPED_UNICODE);
