/*
 * Tablero — indicadores de Mantenimiento iguales al escritorio de AssetPlanner (KPI-DISP-01, parte D).
 *
 * Cada gráfico copia las opciones de su par en AssetPlanner (application/views/otrabajos/dashOriginal.php:
 * graficarParametro, graficarParametroMttr, ...Mttf, ...Mtbf, ...Confiabilidad, graficarMantenimiento y
 * graficarEquiposOperativos), con la misma librería: Chart.js 2.5.0 (lib/props/vendor/chartjs-2.5.0).
 * Única diferencia buscada: maintainAspectRatio = false, para que el gráfico llene su caja.
 *
 * Los datos salen de Dash/kpiManSerie (procedimiento man_kpi_serie, la misma cuenta que el escritorio),
 * Dash/kpiManDato/<nombre> y Dash/kpiManFiltros. Una sola consulta de la serie alimenta todas las cajas.
 */
var TZMan = (function () {
  'use strict';

  var base = '';
  var serie = null;          // promesa de la serie con los filtros actuales
  var serieClave = '';
  var serieHora = 0;
  var graficos = {};         // kpi_id -> instancia de Chart
  var filtros = { sector: '', grupo: '', equipo: 'all', desde: '', hasta: '' };
  var equipos = [];
  var listo = null;          // promesa de la librería de gráficos

  var COLOR = { disponibilidad: '#81B5D4', mttr: '#ffa031', mttf: '#4682B4', mtbf: '#008d4c' };

  function esMan(box) {
    var f = box.getAttribute('data-fuente');
    var n = box.getAttribute('data-kpi');
    return f === 'man_serie' || (f === 'man' && (n === 'man_ot_tipo' || n === 'man_equipos_operativos'));
  }

  function libreria() {
    if (listo) return listo;
    if (window.Chart && window.Chart.pluginService) {
      listo = $.Deferred().resolve().promise();
    } else {
      listo = $.ajax({ url: base + 'lib/props/vendor/chartjs-2.5.0/Chart.min.js', dataType: 'script', cache: true });
    }
    listo.done(registrarLineaMeta);
    return listo;
  }

  // Plugin de la línea de meta: copia de horizonalLinePlugin del escritorio.
  var lineaRegistrada = false;
  function registrarLineaMeta() {
    if (lineaRegistrada || !window.Chart) return;
    lineaRegistrada = true;
    Chart.pluginService.register({
      afterDraw: function (chartInstance) {
        var yScale = chartInstance.scales['y-axis-0'];
        var canvas = chartInstance.chart;
        var ctx = canvas.ctx;
        var index, line, style, yValue;
        if (chartInstance.options.horizontalLine) {
          for (index = 0; index < chartInstance.options.horizontalLine.length; index++) {
            line = chartInstance.options.horizontalLine[index];
            style = line.style ? line.style : '#86888e';
            yValue = line.y ? yScale.getPixelForValue(line.y) : 0;
            ctx.lineWidth = 2;
            if (yValue) {
              ctx.beginPath();
              ctx.moveTo(0, yValue);
              ctx.lineTo(canvas.width, yValue);
              ctx.strokeStyle = style;
              ctx.stroke();
            }
            if (line.text) {
              ctx.fillStyle = style;
              ctx.fillText(line.text, 0, yValue + ctx.lineWidth);
            }
          }
        }
      }
    });
  }

  function claveFiltros() {
    return [filtros.sector, filtros.grupo, filtros.equipo, filtros.desde, filtros.hasta].join('|');
  }

  function traerSerie(forzar) {
    var clave = claveFiltros();
    var fresca = (Date.now() - serieHora) < 60000;
    if (!forzar && serie && clave === serieClave && fresca) return serie;
    serieClave = clave;
    serieHora = Date.now();
    serie = $.getJSON(base + 'Dash/kpiManSerie', {
      sector: filtros.sector || 'all', grupo: filtros.grupo || 'all', equipo: filtros.equipo || 'all',
      desde: filtros.desde, hasta: filtros.hasta
    });
    return serie;
  }

  function canvasNuevo(box) {
    var cuerpo = box.querySelector('.tz-kpi-body');
    var id = box.getAttribute('data-kpi-id') || box.getAttribute('data-kpi');
    if (graficos[id]) { graficos[id].destroy(); delete graficos[id]; }
    cuerpo.innerHTML = '<canvas></canvas>';
    return { cv: cuerpo.querySelector('canvas'), id: id };
  }

  function pie(box, texto) {
    var f = box.querySelector('.tz-kpi-foot .tz-foot-info');
    if (f) f.textContent = texto;
  }

  function valor(v) { return (v === null || v === undefined) ? null : v; }

  function textoPeriodo(meses) {
    if (!meses.length) return 'Sin datos';
    var a = meses[0], z = meses[meses.length - 1];
    var f = function (d) { var p = String(d).split('-'); return p.length === 3 ? p[2] + '/' + p[1] + '/' + p[0] : d; };
    return 'Del ' + f(a.desde) + ' al ' + f(z.hasta) + ' · ' + meses.length + ' mes' + (meses.length === 1 ? '' : 'es');
  }

  function tooltipValor(sufijo) {
    return {
      callbacks: {
        label: function (tooltipItem, data) {
          var dataset = data.datasets[tooltipItem.datasetIndex];
          var currentValue = dataset.data[tooltipItem.index];
          return currentValue + (sufijo || '');
        }
      }
    };
  }

  function tooltipTorta() {
    return {
      callbacks: {
        label: function (tooltipItem, data) {
          var dataset = data.datasets[tooltipItem.datasetIndex];
          var total = dataset.data.reduce(function (previousValue, currentValue) { return previousValue + currentValue; });
          var currentValue = dataset.data[tooltipItem.index];
          var precentage = Math.floor(((currentValue / total) * 100) + 0.5);
          return currentValue + ' (' + precentage + '%)';
        }
      }
    };
  }

  function colores(n, c) { var a = []; for (var i = 0; i < n; i++) a.push(c); return a; }

  // ---------------------------------------------------------------- series
  function dibujarSerie(box, d) {
    var cual = box.getAttribute('data-serie');
    var meses = d.meses || [];
    var tiempo = meses.map(function (m) { return m.mes; });
    var datos = meses.map(function (m) { return valor(m[cual]); });
    var c = canvasNuevo(box);
    var opciones, config;

    if (cual === 'disponibilidad') {
      // graficarParametro: primera barra «meta» con el promedio de metas, y la línea naranja.
      var promedioMetas = d.meta;
      var etiquetas = ['meta'].concat(tiempo);
      config = {
        type: 'bar',
        data: { labels: etiquetas, datasets: [{ backgroundColor: colores(etiquetas.length, COLOR.disponibilidad),
          data: [promedioMetas].concat(datos), lineTension: 0.2, pointRadius: 2, pointHitRadius: 10, spanGaps: false }] },
        options: {
          legend: { position: 'bottom' },
          horizontalLine: [{ y: promedioMetas, style: '#ffa031', text: promedioMetas }],
          responsive: true, maintainAspectRatio: false,
          scales: { yAxes: [{ display: true, ticks: { max: 100, min: 0, beginAtZero: true } }] },
          tooltips: tooltipValor('%')
        }
      };
      pie(box, (promedioMetas == 0 ? 'En este periodo no existen metas' : 'Meta: ' + promedioMetas + '%') + ' · ' + textoPeriodo(meses));
    } else if (cual === 'confiabilidad') {
      // graficarParametroConfiabilidad: línea.
      config = {
        type: 'line',
        data: { labels: tiempo, datasets: [{ data: datos, label: '', fill: false, borderColor: 'rgb(75, 192, 192)', tension: 0.1 }] },
        options: {
          legend: { position: 'bottom' }, responsive: true, maintainAspectRatio: false,
          scales: { yAxes: [{ ticks: { max: 100, min: 0, beginAtZero: true } }] },
          tooltips: tooltipValor('')
        }
      };
      pie(box, textoPeriodo(meses));
    } else {
      // graficarParametroMttr / Mttf / Mtbf: barras; MTBF con tope 1000 en el eje, como allá.
      var ticks = cual === 'mtbf' ? { max: 1000, beginAtZero: true } : { min: 0, beginAtZero: true };
      config = {
        type: 'bar',
        data: { labels: tiempo, datasets: [{ backgroundColor: colores(tiempo.length, COLOR[cual] || '#4682B4'), data: datos,
          label: '', lineTension: 0.2, pointRadius: 2, pointHitRadius: cual === 'mtbf' ? 1 : 10, spanGaps: false }] },
        options: {
          legend: { position: 'bottom', backgroundColor: 'blue' }, responsive: true, maintainAspectRatio: false,
          scales: { yAxes: [{ ticks: ticks }] },
          tooltips: tooltipValor('')
        }
      };
      pie(box, 'Horas · ' + textoPeriodo(meses));
    }
    graficos[c.id] = new Chart(c.cv, config);

    // «Ver detalle»: la tabla mes a mes, para comparar número por número con AssetPlanner.
    box._detailCols = ['Mes', 'Desde', 'Hasta', box.querySelector('.tz-kpi-title') ? box.querySelector('.tz-kpi-title').textContent : cual];
    box._detail = meses.map(function (m) { var v = valor(m[cual]); return [m.mes, m.desde, m.hasta, v === null ? '—' : v]; });
  }

  // -------------------------------------------------------- datos sueltos
  function dibujarDato(box, nombre, d) {
    var c = canvasNuevo(box);
    if (nombre === 'man_ot_tipo') {
      // graficarMantenimiento: torta con los tipos de orden cerrados.
      var tipos = d.tipos || [];
      graficos[c.id] = new Chart(c.cv, {
        type: 'doughnut',
        data: { labels: tipos.map(function (t) { return t.descripcion; }),
          datasets: [{ data: tipos.map(function (t) { return t.cantidad; }),
            backgroundColor: ['#dd1100', '#00CC00', '#006612', '#009933', '#fad61d'] }] },
        options: { legend: { position: 'bottom' }, animation: { animateScale: true, animateRotate: true },
          responsive: true, maintainAspectRatio: false, tooltips: tooltipTorta() }
      });
      var total = tipos.reduce(function (s, t) { return s + t.cantidad; }, 0);
      pie(box, total + ' orden(es) cerrada(s) · desde el comienzo');
      box._detailCols = ['Tipo', 'Cerradas'];
      box._detail = tipos.map(function (t) { return [t.descripcion, t.cantidad]; });
    } else {
      // graficarEquiposOperativos: activos contra en reparación.
      graficos[c.id] = new Chart(c.cv, {
        type: 'doughnut',
        data: { labels: ['Activos', 'En Reparación'],
          datasets: [{ data: [d.activos, d.reparacion], backgroundColor: ['#008d4c', '#FF9600'], hoverBackgroundColor: ['#00a65a', '#ffa711'] }] },
        options: { cutoutPercentage: 40, legend: { position: 'bottom' }, animation: { animateScale: true, animateRotate: true },
          responsive: true, maintainAspectRatio: false, tooltips: tooltipTorta() }
      });
      pie(box, 'Hoy');
      box._detailCols = ['Estado', 'Equipos'];
      box._detail = [['Activos', d.activos], ['En reparación', d.reparacion]];
    }
  }

  function error(box, texto) {
    box.classList.remove('tz-loading');
    box.classList.add('tz-error');
    pie(box, texto || 'No disponible');
  }

  /** Lo llama dashboard_kpis.js (fetchOne) para las cajas de Mantenimiento. */
  function cargar(box, b) {
    base = b || base;
    box.classList.add('tz-loading');
    libreria().done(function () {
      if (box.getAttribute('data-fuente') === 'man_serie') {
        traerSerie(false).done(function (d) {
          box.classList.remove('tz-loading');
          if (!d || d.error) { error(box, d && d.error === 'sin_assetplanner' ? 'La empresa no está vinculada a AssetPlanner' : 'No disponible'); return; }
          box.classList.remove('tz-error');
          dibujarSerie(box, d);
        }).fail(function () { error(box); });
      } else {
        var nombre = box.getAttribute('data-kpi');
        $.getJSON(base + 'Dash/kpiManDato/' + encodeURIComponent(nombre)).done(function (d) {
          box.classList.remove('tz-loading');
          if (!d || d.error) { error(box, d && d.error === 'sin_assetplanner' ? 'La empresa no está vinculada a AssetPlanner' : 'No disponible'); return; }
          box.classList.remove('tz-error');
          dibujarDato(box, nombre, d);
        }).fail(function () { error(box); });
      }
    }).fail(function () { error(box, 'No se pudo cargar la librería de gráficos'); });
  }

  // ---------------------------------------------------------------- filtros
  function opciones(sel, items, todos, valorTodos, texto) {
    sel.innerHTML = '';
    var o = document.createElement('option'); o.value = valorTodos; o.textContent = todos; sel.appendChild(o);
    items.forEach(function (it) {
      var op = document.createElement('option'); op.value = it.id; op.textContent = texto(it); sel.appendChild(op);
    });
  }

  function equiposFiltrados(barra) {
    var g = barra.querySelector('[data-man-filtro="grupo"]').value;
    var s = barra.querySelector('[data-man-filtro="sector"]').value;
    // Como getEquiposxGrupoSector: por grupo y/o sector; se muestran por código.
    opciones(barra.querySelector('[data-man-filtro="equipo"]'), equipos.filter(function (e) {
      return (!g || e.id_grupo === g) && (!s || e.id_sector === s);
    }), 'Todos', 'all', function (e) { return e.codigo || e.descripcion; });
  }

  function aviso(barra, texto) {
    var m = barra.querySelector('.tz-man-msg');
    if (m) { m.textContent = texto || ''; m.hidden = !texto; }
  }

  function iso(d) { return d.getFullYear() + '-' + ('0' + (d.getMonth() + 1)).slice(-2) + '-' + ('0' + d.getDate()).slice(-2); }

  function recargarCajas() {
    traerSerie(true);
    document.querySelectorAll('.tzdash .tz-kpi[data-fuente="man_serie"]').forEach(function (b) { cargar(b, base); });
  }

  function iniciarFiltros(b) {
    base = b || base;
    var barra = document.querySelector('.tzdash .tz-man-filtros');
    if (!barra) return;
    var hoy = new Date();
    barra.querySelector('[data-man-filtro="hasta"]').setAttribute('max', iso(hoy));
    $.getJSON(base + 'Dash/kpiManFiltros').done(function (d) {
      if (!d || d.error) { barra.hidden = true; return; }
      equipos = d.equipos || [];
      opciones(barra.querySelector('[data-man-filtro="grupo"]'), d.grupos || [], 'Todos', '', function (x) { return x.descripcion; });
      opciones(barra.querySelector('[data-man-filtro="sector"]'), d.sectores || [], 'Todos', '', function (x) { return x.descripcion; });
      equiposFiltrados(barra);
    });
    barra.querySelector('[data-man-filtro="grupo"]').addEventListener('change', function () { equiposFiltrados(barra); });
    barra.querySelector('[data-man-filtro="sector"]').addEventListener('change', function () { equiposFiltrados(barra); });
    barra.querySelector('.tz-man-30').addEventListener('click', function (e) {
      e.preventDefault();
      var desde = new Date(hoy.getTime()); desde.setDate(desde.getDate() - 29);   // «Últimos 30 días», como allá
      barra.querySelector('[data-man-filtro="desde"]').value = iso(desde);
      barra.querySelector('[data-man-filtro="hasta"]').value = iso(hoy);
    });
    barra.querySelector('.tz-man-limpiar').addEventListener('click', function (e) {
      e.preventDefault();
      ['grupo', 'sector', 'desde', 'hasta'].forEach(function (k) { barra.querySelector('[data-man-filtro="' + k + '"]').value = ''; });
      equiposFiltrados(barra);
      filtros = { sector: '', grupo: '', equipo: 'all', desde: '', hasta: '' };
      aviso(barra, '');
      recargarCajas();
    });
    barra.querySelector('.tz-man-buscar').addEventListener('click', function (e) {
      e.preventDefault();
      var v = function (k) { return barra.querySelector('[data-man-filtro="' + k + '"]').value; };
      var desde = v('desde'), hasta = v('hasta'), equipo = v('equipo') || 'all';
      if ((desde && !hasta) || (!desde && hasta)) { aviso(barra, 'Elegí las dos fechas, o ninguna para ver los últimos 12 meses.'); return; }
      if (desde && hasta && desde > hasta) { aviso(barra, 'La fecha «desde» es posterior a «hasta».'); return; }
      if (equipo !== 'all' && !desde) { aviso(barra, 'Para un equipo elegí las fechas, como en AssetPlanner.'); return; }
      aviso(barra, '');
      filtros = { sector: v('sector'), grupo: v('grupo'), equipo: equipo, desde: desde, hasta: hasta };
      recargarCajas();
    });
  }

  return { esMan: esMan, cargar: cargar, iniciarFiltros: iniciarFiltros };
})();
