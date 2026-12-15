<?php defined('BASEPATH') OR exit('No direct script access allowed');
/**
* helper que arma el menu general en funcion de permisos y niveles
*
* @autor Hugo Gallardo
*/

if(!function_exists('menu')){

    function menu($json, $aux = null)
    {
      $item =  $json->menu_items->menu_item;
      //var_dump($item);
      $nivel1 = "";
      $nivel1_habilitado = 0;
      $subniv_habilitado = 0;
      $nivel2_Hab = "";
      $nivel2_No_Hab = "";
      $band_niv2_habilitado = 0;

      // apertura de menu en sidebar
      $ul_apertura_menu = '<ul class="sidebar-menu" data-widget="tree" data-testid="adm-tools-menu" data-origen="respaldo">';
			$ul_cierre_menu = '</ul>';

      // padres con al menos un hijo habilitado (se calcula antes de recorrer)
      $padres_con_hijos_hab = array();
      foreach ($item as $value) {
        if ($value->nivel == '2' && $value->habilitado == "true") {
          $padres_con_hijos_hab[$value->opcion_padre] = true;
        }
      }

      foreach ($item as $value) {

        $habilitado = $value->habilitado;

        // si el item es NIVEL 1
        if($value->nivel == '1'){

            $nivel1_Opcion =$value->opcion;

            if($habilitado == "true"){
              // seteo a 1 para saber si hay un nivel 1 vigente
              $nivel1_habilitado = 1;

              // si $subniv_habilitado = 1 => cierro nivel 2 y nivel 1
              if ($subniv_habilitado == 1) {
                $nivel1 .= '</ul>';
                $nivel1 .= 	'</li>';
                //seteo para nueva iteracion de nivel 2
                $band_niv2_habilitado = 0;
              }

              // seteo en 0 los subniveles para saber si debo cerrar nivel 1
              $subniv_habilitado = 0;

              $nivel1 .= '<li class="treeview">';
              if ($value->url == "") {
                  $nivel1 .= '<a href="#" title="'.$value->texto_onmouseover.'">
                                  <i class="'.$value->url_icono.'"></i> <span>'.$value->texto.'</span>
                                  <span class="pull-right-container">
                                    <i class="fa fa-angle-left pull-right"></i>
                                  </span>
                                </a>';
              } else {
                  $nivel1 .= "<a href='#' title='$value->texto_onmouseover' onclick='linkTo(\"$value->url\")'><i class='$value->url_icono'></i><span>".$value->texto."</span></a>";
              }
            }else{ // nivel 1 no habilitado
              //seteo a 0 para volever a entrar a nivel 1
              $nivel1_habilitado = 0;
            }
        }

        // si el item es NIVEL 2
        if ($value->nivel == '2'){

            // SI ES SUBNIVEL 2 Y PERTENECE A OPCION PADRE VIGENTE
            $nivel2_OPadre = $value->opcion_padre;
            if( $nivel1_Opcion == $nivel2_OPadre ){

                if($nivel1_habilitado == 1){

                    $band_niv2_habilitado = isset($padres_con_hijos_hab[$nivel2_OPadre]) ? 1 : 0;
                    // si el padre tiene hijos habilitados, los no habilitados no se muestran
                    if ($band_niv2_habilitado == 1 && $habilitado != "true") { continue; }

                    //entra la primera vez
                    if ($subniv_habilitado == 0) {

                        // seteo a 1 para saber q hay opciones hab de nivel 2
                        $subniv_habilitado = 1;
                        //si el item esta habilitado
                        if($habilitado == "true") {

                            // seteo si hay por lo menos 1 item habilitado
                            $band_niv2_habilitado = 1;

                            $nivel2_Hab .= '<ul class="treeview-menu">
                            <li class="treeview">';
                            $nivel2_Hab .= "<a href='#' title='$value->texto_onmouseover' onclick='linkTo(\"$value->url\")'><i class='$value->url_icono'></i><span>$value->texto</span></a>";
                            $nivel2_Hab .= '</li>';

                            $menu_nivel2_Hab .= $nivel2_Hab;

                        } else {

                            $nivel2_No_Hab .= '<ul class="treeview-menu">
                            <li class="treeview">';
                            $nivel2_No_Hab .= "<a href='#' title='$value->texto_onmouseover' onclick='linkTo(\"$value->url\")'><i class='$value->url_icono'></i><span>$value->texto</span></a>";
                            $nivel2_No_Hab .= '</li>';

                            $menu_nivel2_No_Hab .= $nivel2_No_Hab;
                        }

                    } else {  // agrega las opc hijas a partir de 2º entrada

                        if($habilitado == "true") {

                            $nivel2_Hab .= '<li class="treeview">';
                            $nivel2_Hab .= "<a href='#' title='$value->texto_onmouseover' onclick='linkTo(\"$value->url\")'><i class='$value->url_icono'></i><span>$value->texto</span></a>";
                            $nivel2_Hab .= '</li>';

                            $menu_nivel2_Hab .= $nivel2_Hab;
                        }else{

                            $nivel2_No_Hab .= '<li class="treeview">';
                            $nivel2_No_Hab .= "<a href='#' title='$value->texto_onmouseover' onclick='linkTo(\"$value->url\")'><i class='$value->url_icono'></i><span>$value->texto</span></a>";
                            $nivel2_No_Hab .= '</li>';

                            $menu_nivel2_No_Hab .= $nivel2_No_Hab;
                        }
                    }
                    // si al menos un item nivel 2 esta habilitado guarda habilitados
                    if ($band_niv2_habilitado == 1) {
                      $nivel1 .= $nivel2_Hab;
                    } else {
                      $nivel1 .= $menu_nivel2_No_Hab;
                    }

                    //limpio  variables para no repetir el subnivel
                    $nivel2_Hab = "";

                    $menu_nivel2_No_Hab = "";
                    $nivel2_No_Hab = "";

                }

            }

        }

      }

      return $ul_apertura_menu .$nivel1. $ul_cierre_menu;

    }
}


if(!function_exists('menu_resuelto')){

    /**
     * Dibuja el menú lateral con las filas planas de R3 (REQ-009, ADM-UC-135).
     *
     * La estructura HTML es la misma de menu(): ul.sidebar-menu + li.treeview +
     * treeview-menu. Las opciones de otro plan se muestran sombreadas, en cursiva
     * y sin navegar. Si no hay opciones devuelve una cadena vacía para que el
     * llamador use el menú de hoy.
     *
     * @param array $filas filas del recurso /menu-resuelto
     * @return string
     */
    function menu_resuelto($filas)
    {
        if (!is_array($filas) OR empty($filas)) {
            return '';
        }

        $grupos = array();
        $indice = array();

        foreach ($filas as $f) {
            if (!is_object($f)) {
                continue;
            }

            $orden = isset($f->orden_grupo) ? (int) $f->orden_grupo : 0;
            $etiqueta = isset($f->grupo) ? trim((string) $f->grupo) : '';
            if ($etiqueta === '') {
                continue;
            }

            $clave = $orden.'|'.$etiqueta;
            if (!isset($indice[$clave])) {
                $indice[$clave] = count($grupos);
                $grupos[] = array(
                    'etiqueta' => $etiqueta,
                    'icono'    => isset($f->grupo_icono) ? (string) $f->grupo_icono : '',
                    'opciones' => array(),
                );
            }
            $grupos[$indice[$clave]]['opciones'][] = $f;
        }

        if (empty($grupos)) {
            return '';
        }

        $html = '<ul class="sidebar-menu" data-widget="tree" data-testid="adm-tools-menu" data-origen="resuelto">';

        foreach ($grupos as $g) {
            $html .= '<li class="treeview">';
            $html .= '<a href="#" title="'.html_escape($g['etiqueta']).'">';
            $html .= menu_resuelto_icono($g['icono']);
            $html .= '<span>'.html_escape($g['etiqueta']).'</span>';
            $html .= '<span class="pull-right-container">'
                .'<i class="fa fa-angle-left pull-right"></i></span>';
            $html .= '</a>';
            $html .= '<ul class="treeview-menu">';

            foreach ($g['opciones'] as $o) {
                $etiqueta = isset($o->etiqueta) ? trim((string) $o->etiqueta) : '';
                $url = isset($o->url) ? (string) $o->url : '';
                $estado = isset($o->estado) ? (string) $o->estado : '';

                if ($etiqueta === '' OR $estado === '') {
                    continue;
                }

                if ($estado === 'otro_plan') {
                    $html .= menu_resuelto_otro_plan($o, $etiqueta);
                    continue;
                }

                $html .= '<li class="treeview">';
                if ($url === '') {
                    $html .= '<a href="#" title="'.html_escape($etiqueta).'">'
                        .menu_resuelto_icono(isset($o->icono) ? (string) $o->icono : '')
                        .'<span>'.html_escape($etiqueta).'</span></a>';
                } else {
                    $url_js = str_replace(array('\\', "'", "\r", "\n"), array('\\\\', "\\'", '', ''), $url);
                    $html .= '<a href="#" title="'.html_escape($etiqueta).'"'
                        .' onclick="linkTo(\''.html_escape($url_js).'\')">'
                        .menu_resuelto_icono(isset($o->icono) ? (string) $o->icono : '')
                        .'<span>'.html_escape($etiqueta).'</span></a>';
                }
                $html .= '</li>';
            }

            $html .= '</ul></li>';
        }

        $html .= '</ul>';

        return menu_resuelto_estilo().$html;
    }
}

if(!function_exists('menu_resuelto_icono')){

    /**
     * Ícono del menú: clase (Font Awesome/Glyphicon) o texto (emoji).
     *
     * @param string $icono
     * @return string
     */
    function menu_resuelto_icono($icono)
    {
        $icono = trim((string) $icono);
        if ($icono === '') {
            return '<i class="fa fa-circle-o"></i>';
        }
        if (strpos($icono, 'fa') === 0 OR strpos($icono, 'glyphicon') === 0) {
            return '<i class="'.html_escape($icono).'"></i>';
        }

        return '<span class="menu-icono-texto">'.html_escape($icono).'</span>';
    }
}

if(!function_exists('menu_resuelto_otro_plan')){

    /**
     * Opción incluida en otro plan: visible, sombreada, en cursiva y sin navegar.
     *
     * @param object $o
     * @param string $etiqueta
     * @return string
     */
    function menu_resuelto_otro_plan($o, $etiqueta)
    {
        $plan_nombre = isset($o->plan_nombre) ? trim((string) $o->plan_nombre) : '';
        if ($plan_nombre === '' AND isset($o->plan_codigo)) {
            $plan_nombre = (string) $o->plan_codigo;
        }
        if ($plan_nombre === '') {
            $plan_nombre = 'otro plan';
        }

        $plan_icono = isset($o->plan_icono) ? (string) $o->plan_icono : '';
        $titulo = 'Incluido en el plan '.$plan_nombre;

        // REQ-012: la opción sombreada abre la vista de presentación. Mismo escape
        // que menu_resuelto() usa para las opciones normales; si el servicio no
        // trae la dirección, se mantiene el comportamiento de REQ-009 (no navega).
        $url_presentacion = isset($o->url_presentacion) ? (string) $o->url_presentacion : '';
        if (trim($url_presentacion) !== '')
        {
            $url_js = str_replace(array('\\', "'", "\r", "\n"), array('\\\\', "\\'", '', ''), $url_presentacion);
            $onclick = 'linkTo(\''.html_escape($url_js).'\')';
        }
        else
        {
            $onclick = 'return false;';
        }

        $html = '<li class="treeview menu-otro-plan" title="'.html_escape($titulo).'">';
        $html .= '<a href="#" onclick="'.$onclick.'" data-testid="adm-tools-menu-otro-plan" class="menu-otro-plan-link">';
        $html .= menu_resuelto_icono(isset($o->icono) ? (string) $o->icono : '');
        $html .= '<span class="menu-otro-plan-texto">'.html_escape($etiqueta).'</span>';
        $html .= '<span class="menu-otro-plan-plan">'.menu_resuelto_icono($plan_icono)
            .' '.html_escape($plan_nombre).'</span>';
        $html .= '</a></li>';

        return $html;
    }
}

if(!function_exists('menu_resuelto_estilo')){

    /**
     * Estilo propio del menú resuelto, sin tocar layout/Admin.php.
     *
     * @return string
     */
    function menu_resuelto_estilo()
    {
        return '<style>'
            .'.sidebar-menu .menu-icono-texto{margin-right:6px;}'
            .'.sidebar-menu .menu-otro-plan>a{opacity:.55;font-style:italic;cursor:default;}'
            .'.sidebar-menu .menu-otro-plan .menu-otro-plan-plan{'
            .'margin-left:6px;font-size:10px;font-style:normal;opacity:.85;}'
            .'</style>';
    }
}


