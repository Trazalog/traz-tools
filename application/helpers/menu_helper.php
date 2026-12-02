<?php defined('BASEPATH') OR exit('No direct script access allowed');
/**
* helper que arma el menu general en funcion de permisos y niveles
*
* @autor Hugo Gallardo
*
* Reglas (las mismas que tenía la versión anterior):
*  - un ítem de nivel 1 se muestra solo si está habilitado para el usuario;
*  - de sus hijos (nivel 2): si hay al menos uno habilitado, se muestran SOLO los
*    habilitados; si no hay ninguno, se muestran todos (asignar el padre da los hijos).
*
* H-16 (2026-12-02): la versión anterior decidía hijo por hijo, a medida que los
* recorría. Si el primer hijo no estaba habilitado, ya lo escribía, y los
* habilitados que venían después se perdían. Por ejemplo, el experto de la prueba
* de los agentes no veía "Capturar conocimiento" porque "Feedback del agente"
* venía antes. Ahora se juntan los hijos de cada padre y se decide al final.
* Análisis de impacto: doc/agente/analisis-impacto-menu-H16.md.
*/

if(!function_exists('menu')){

    function menu($json, $aux = null)
    {
      $item = $json->menu_items->menu_item;
      $html = '';
      $padre = null;      // opción del nivel 1 vigente (habilitado), o null
      $hijos = array();   // hijos del padre vigente: [habilitado, html]

      foreach ($item as $value) {

        if ($value->nivel == '1') {
          $html .= menu_cerrar_padre($padre, $hijos);
          $padre = null;
          $hijos = array();

          if ($value->habilitado == "true") {
            $padre = $value->opcion;
            $html .= '<li class="treeview">';
            if ($value->url == "") {
                $html .= '<a href="#" title="'.$value->texto_onmouseover.'">
                                <i class="'.$value->url_icono.'"></i> <span>'.$value->texto.'</span>
                                <span class="pull-right-container">
                                  <i class="fa fa-angle-left pull-right"></i>
                                </span>
                              </a>';
            } else {
                $html .= "<a href='#' title='$value->texto_onmouseover' onclick='linkTo(\"$value->url\")'><i class='$value->url_icono'></i><span>".$value->texto."</span></a>";
            }
          }
        }

        // nivel 2 de un padre vigente
        if ($value->nivel == '2' && $padre !== null && $padre == $value->opcion_padre) {
          $hijos[] = array(
            $value->habilitado == "true",
            '<li class="treeview">'
              ."<a href='#' title='$value->texto_onmouseover' onclick='linkTo(\"$value->url\")'><i class='$value->url_icono'></i><span>$value->texto</span></a>"
              .'</li>'
          );
        }
      }
      $html .= menu_cerrar_padre($padre, $hijos);

      return '<ul class="sidebar-menu" data-widget="tree">' . $html . '</ul>';
    }

    /** Escribe los hijos que corresponden y cierra el ítem del padre. */
    function menu_cerrar_padre($padre, $hijos)
    {
      if ($padre === null) {
        return '';
      }
      $habilitados = array_filter($hijos, function ($h) { return $h[0]; });
      $mostrar = $habilitados ? $habilitados : $hijos;
      $html = '';
      if ($mostrar) {
        $html .= '<ul class="treeview-menu">';
        foreach ($mostrar as $h) {
          $html .= $h[1];
        }
        $html .= '</ul>';
      }
      return $html . '</li>';
    }
}
