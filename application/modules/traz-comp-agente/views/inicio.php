<?php defined('BASEPATH') or exit('No direct script access allowed'); ?>
<!--
  Menú "Agente Minero": ya no es un chat aparte.

  Antes había acá un chat de pantalla completa, igual a Quirqui pero sin la
  pantalla ni las propuestas. En la prueba del PM (2026-12-02, F01 y F13) se
  decidió sacarlo: el panel de la derecha se puede agrandar y lo reemplaza.
  Esta página solo explica dónde están los agentes y abre el panel agrandado.

  El menú y su ruta (traz-comp-agente/agente) se mantienen: layout/Admin.php
  decide mostrar el panel según que el usuario tenga esa ruta en su menú.

  Es un FRAGMENTO que se inyecta en el #content del layout Admin.
-->
<div class="box box-primary">
  <div class="box-header with-border">
    <h3 class="box-title"><i class="fa fa-comments-o"></i> Tus asistentes</h3>
  </div>
  <div class="box-body">
    <p><strong>Quirqui te acompaña en todas las pantallas</strong>, desde el botón redondo de abajo a la derecha.
       Ahí también está <strong>Kuntur</strong>, si administrás la empresa.</p>
    <p>El panel se puede agrandar con <strong>⤢</strong> o ensanchar arrastrando su borde izquierdo.</p>
    <p class="ag-ejemplos">Para probar:
      <a href="#" class="ag-ejemplo">¿Qué órdenes de trabajo tengo abiertas?</a> ·
      <a href="#" class="ag-ejemplo">¿Hay material próximo a vencer?</a> ·
      <a href="#" class="ag-ejemplo">¿Tengo stock de filtros de aceite?</a>
    </p>
  </div>
</div>
<script>
(function () {
    if (window.TZPanel) { window.TZPanel.abrir({ amplio: true }); }
    $('.ag-ejemplo').on('click', function (e) {
        e.preventDefault();
        if (window.TZPanel) { window.TZPanel.preguntar($(this).text()); }
    });
})();
</script>
