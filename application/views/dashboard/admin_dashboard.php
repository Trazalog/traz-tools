<?php defined('BASEPATH') OR exit('No direct script access allowed');
/**
 * Tablero / Landing del Administrador (v2.5).
 * Fragmento cargado dentro de #content via linkTo() (AJAX). CSS scopeado en .tzdash.
 * Ver doc/analisis/dashboard-administrador-landing.md
 * Datos que espera: nombre_usuario, fecha_hoy, welcome_msg, nombre_empresa, logo_empresa,
 * cantidad_usuarios, tipo_suscripcion, modulos[], actividad[], kpis[].
 */
?>
<style>
.tzdash{--tz-ink:#1a202c;--tz-slate:#4a5568;--tz-muted:#718096;--tz-ground:#f4f6f9;
  --tz-card:#ffffff;--tz-border:#e6eaf0;--tz-brand:#2b6cb0;--tz-brand-soft:#ebf2fb;
  color:var(--tz-slate);font-family:"Segoe UI",Roboto,Helvetica,Arial,sans-serif;padding:4px 2px 18px;}
.tzdash *{box-sizing:border-box;}
.tzdash [hidden]{display:none !important;}
.tzdash .tz-hero{display:grid;grid-template-columns:1.4fr .9fr;gap:16px;margin-bottom:16px;clear:both;} /* celular: el encabezado de Tools flota y corría esta fila (prueba 2026-12-04, F47) */
@media(max-width:900px){.tzdash .tz-hero{grid-template-columns:1fr;}}
.tzdash .tz-card{background:var(--tz-card);border:1px solid var(--tz-border);border-radius:14px;
  box-shadow:0 1px 2px rgba(16,24,40,.04),0 1px 3px rgba(16,24,40,.06);}
.tzdash .tz-welcome{padding:22px 24px;display:flex;flex-direction:column;justify-content:center;
  background:linear-gradient(135deg,#2b6cb0 0%,#1f4e8c 100%);color:#fff;border:none;}
.tzdash .tz-welcome .tz-date{font-size:12px;letter-spacing:.06em;text-transform:uppercase;opacity:.85;}
.tzdash .tz-welcome h2{margin:6px 0 4px;font-size:26px;font-weight:700;line-height:1.15;color:#fff;}
.tzdash .tz-welcome p{margin:0;font-size:14px;opacity:.92;max-width:46ch;}
.tzdash .tz-start{margin-top:16px;display:flex;flex-direction:column;align-items:flex-start;gap:12px;}
.tzdash .tz-start-q{font-size:23px;font-weight:800;color:#fff;line-height:1.15;text-shadow:0 1px 2px rgba(0,0,0,.18);}
.tzdash .tz-start-btn{display:inline-flex;align-items:center;gap:8px;background:#fff;color:var(--tz-brand);border:none;
  border-radius:12px;padding:11px 26px;font-size:15px;font-weight:800;cursor:pointer;box-shadow:0 3px 10px rgba(0,0,0,.18);
  transition:transform .12s ease,box-shadow .2s ease;animation:tzPulse 2.2s ease-in-out infinite;}
.tzdash .tz-start-btn:hover{transform:translateY(-2px);box-shadow:0 6px 20px rgba(0,0,0,.28);}
.tzdash .tz-start-arrow{transition:transform .15s ease;}
.tzdash .tz-start-btn:hover .tz-start-arrow{transform:translateX(4px);}
@keyframes tzPulse{0%,100%{box-shadow:0 3px 10px rgba(0,0,0,.18);}50%{box-shadow:0 0 0 6px rgba(255,255,255,.18),0 3px 14px rgba(0,0,0,.22);}}
#tz-kpis-wrap.tz-reveal{animation:tzReveal .85s ease both;}
@keyframes tzReveal{from{opacity:0;filter:blur(16px);transform:translateY(10px);}to{opacity:1;filter:blur(0);transform:none;}}
@media(prefers-reduced-motion:reduce){.tzdash .tz-start-btn{animation:none;}#tz-kpis-wrap.tz-reveal{animation:none;}}
.tzdash .tz-company{padding:18px 20px;display:flex;align-items:center;gap:16px;}
.tzdash .tz-company .tz-logo{width:56px;height:56px;border-radius:12px;object-fit:contain;
  background:var(--tz-brand-soft);padding:6px;flex:none;}
.tzdash .tz-company .tz-logo-ph{width:56px;height:56px;border-radius:12px;background:var(--tz-brand-soft);
  display:flex;align-items:center;justify-content:center;color:var(--tz-brand);font-size:22px;font-weight:800;flex:none;}
.tzdash .tz-company .tz-cname{font-size:19px;font-weight:700;color:var(--tz-ink);line-height:1.2;}
.tzdash .tz-pill{display:inline-flex;align-items:center;gap:6px;font-size:11px;font-weight:700;
  letter-spacing:.04em;text-transform:uppercase;padding:3px 10px;border-radius:999px;
  background:var(--tz-brand-soft);color:var(--tz-brand);margin-top:6px;}
.tzdash .tz-metrics{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin-bottom:16px;}
@media(max-width:700px){.tzdash .tz-metrics{grid-template-columns:1fr;}}
.tzdash .tz-metric{padding:16px 18px;}
.tzdash .tz-metric .tz-label{font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--tz-muted);font-weight:600;}
.tzdash .tz-metric .tz-value{font-size:30px;font-weight:800;color:var(--tz-ink);line-height:1;margin-top:8px;
  font-variant-numeric:tabular-nums;}
.tzdash .tz-metric .tz-sub{font-size:12px;color:var(--tz-muted);margin-top:4px;}
.tzdash .tz-mods{display:flex;gap:10px;flex-wrap:wrap;margin-top:10px;}
.tzdash .tz-mod{display:flex;align-items:center;gap:8px;padding:8px 12px;border-radius:10px;
  border:1px solid var(--tz-border);background:#fbfcfe;}
.tzdash .tz-mod .tz-chip{width:34px;height:34px;border-radius:8px;color:#fff;font-weight:800;font-size:12px;
  display:flex;align-items:center;justify-content:center;flex:none;}
.tzdash .tz-mod .tz-mname{font-size:13px;font-weight:700;color:var(--tz-ink);line-height:1.1;}
.tzdash .tz-mod .tz-mstate{font-size:11px;color:#2f855a;}
.tzdash .tz-timeline{list-style:none;margin:8px 0 0;padding:0;}
.tzdash .tz-timeline li{font-size:12px;color:var(--tz-slate);padding:4px 0 4px 16px;position:relative;}
.tzdash .tz-timeline li:before{content:"";position:absolute;left:0;top:9px;width:7px;height:7px;border-radius:50%;background:var(--tz-brand);}
.tzdash .tz-section-title{font-size:13px;font-weight:700;text-transform:uppercase;letter-spacing:.06em;
  color:var(--tz-muted);margin:6px 4px 12px;}
.tzdash .tz-kpis{display:grid;grid-template-columns:repeat(12,1fr);gap:16px;}
.tzdash .tz-kpi-col{grid-column:span 6;min-width:0;}
@media(max-width:900px){.tzdash .tz-kpi-col{grid-column:1 / -1 !important;}} /* gana al ancho elegido por el usuario (style en línea): en el celular quedaban dos por fila (prueba 2026-12-04, F47) */
.tzdash .tz-kpi{position:relative;overflow:hidden;}
.tzdash .tz-kpi .tz-kpi-head{display:flex;align-items:center;gap:8px;padding:14px 16px 10px;}
.tzdash .tz-kpi .tz-kpi-accent{width:4px;align-self:stretch;border-radius:3px;}
.tzdash .tz-kpi .tz-kpi-title{font-size:14px;font-weight:700;color:var(--tz-ink);}
.tzdash .tz-kpi .tz-kpi-tag{font-size:10px;font-weight:700;color:#fff;border-radius:6px;padding:2px 7px;margin-left:auto;}
.tzdash .tz-kpi-head{cursor:grab;}
.tzdash .tz-kpi-head:active{cursor:grabbing;}
.tzdash .tz-grip{color:#cbd2dc;font-size:14px;line-height:1;letter-spacing:-2px;user-select:none;}
.tzdash .tz-kpi-col.tz-dragging{opacity:.45;}
.tzdash .tz-kpi-col.tz-over-before .tz-kpi{box-shadow:inset 4px 0 0 var(--tz-brand);}
.tzdash .tz-kpi-col.tz-over-after .tz-kpi{box-shadow:inset -4px 0 0 var(--tz-brand);}
/* KPI-DISP-01: filtros de Mantenimiento (como el escritorio de AssetPlanner) y galería de indicadores */
.tzdash .tz-kpis-bar{display:flex;align-items:center;gap:10px;flex-wrap:wrap;}
.tzdash .tz-elegir{margin-left:auto;font-size:12px;font-weight:700;color:var(--tz-brand);background:var(--tz-brand-soft);
  border:0;border-radius:8px;padding:6px 12px;cursor:pointer;}
.tzdash .tz-man-filtros{display:flex;flex-wrap:wrap;gap:10px;align-items:flex-end;padding:12px 16px;margin:0 0 16px;}
.tzdash .tz-man-filtros label{display:flex;flex-direction:column;gap:4px;font-size:11px;font-weight:600;color:var(--tz-muted);
  text-transform:uppercase;letter-spacing:.04em;min-width:0;}
.tzdash .tz-man-filtros select,.tzdash .tz-man-filtros input{font-size:13px;padding:5px 8px;border:1px solid var(--tz-border);
  border-radius:8px;background:#fff;color:var(--tz-ink);min-width:130px;max-width:100%;}
.tzdash .tz-man-filtros .tz-man-acc{display:flex;gap:8px;flex-wrap:wrap;}
.tzdash .tz-man-filtros button{font-size:12px;font-weight:700;border-radius:8px;padding:7px 12px;cursor:pointer;
  border:1px solid var(--tz-border);background:#fff;color:var(--tz-slate);}
.tzdash .tz-man-filtros .tz-man-buscar{background:var(--tz-brand);border-color:var(--tz-brand);color:#fff;}
.tzdash .tz-man-msg{flex-basis:100%;font-size:12px;color:#c53030;}
.tz-galeria-fondo{position:fixed;inset:0;background:rgba(20,28,45,.45);z-index:2000;display:flex;align-items:center;justify-content:center;padding:16px;}
.tz-galeria{background:#fff;border-radius:14px;max-width:640px;width:100%;max-height:85vh;overflow:auto;padding:18px 20px;
  box-shadow:0 12px 40px rgba(0,0,0,.25);font-family:inherit;}
.tz-galeria h3{margin:0 0 4px;font-size:17px;}
.tz-galeria p.tz-gal-sub{margin:0 0 12px;font-size:12px;color:#5a6478;}
.tz-galeria h4{margin:14px 0 6px;font-size:12px;text-transform:uppercase;letter-spacing:.06em;color:#718096;}
.tz-galeria label.tz-gal-item{display:flex;gap:10px;align-items:flex-start;padding:8px 10px;border:1px solid #e2e8f0;border-radius:10px;margin-bottom:6px;cursor:pointer;}
.tz-galeria label.tz-gal-item b{display:block;font-size:13px;}
.tz-galeria label.tz-gal-item span{font-size:12px;color:#5a6478;}
.tz-galeria .tz-gal-rec{font-size:10px;font-weight:700;color:#2f855a;background:#e6fffa;border-radius:6px;padding:1px 6px;margin-left:6px;}
.tz-galeria .tz-gal-acc{display:flex;gap:8px;justify-content:flex-end;margin-top:14px;flex-wrap:wrap;}
.tz-galeria .tz-gal-acc button{font-size:13px;font-weight:700;border-radius:8px;padding:8px 14px;cursor:pointer;border:1px solid #cbd5e0;background:#fff;}
.tz-galeria .tz-gal-acc .tz-gal-guardar{background:#E63327;border-color:#E63327;color:#fff;}
.tz-galeria .tz-gal-msg{font-size:12px;color:#c53030;margin-top:8px;}
.tzdash .tz-reorder-hint{font-size:11px;color:var(--tz-muted);font-weight:500;text-transform:none;letter-spacing:0;margin-left:8px;}
.tzdash .tz-kpi .tz-kpi-body{padding:0 16px 8px;position:relative;}
.tzdash .tz-kpi .tz-kpi-body canvas{width:100%;height:100%;display:block;}
.tzdash .tz-kpi.tz-loading .tz-kpi-body:after{content:"Cargando…";position:absolute;inset:0;
  display:flex;align-items:center;justify-content:center;color:var(--tz-muted);font-size:12px;
  background:rgba(255,255,255,.6);}
.tzdash .tz-kpi.tz-error .tz-kpi-body:after{content:"No disponible";position:absolute;inset:0;
  display:flex;align-items:center;justify-content:center;color:#c05621;font-size:12px;}
.tzdash .tz-kpi-foot{display:flex;align-items:center;justify-content:space-between;gap:8px;
  padding:8px 16px 14px;font-size:12px;color:var(--tz-muted);}
.tzdash .tz-kpi-foot .tz-kpi-drill{color:var(--tz-brand);font-weight:600;cursor:pointer;white-space:nowrap;}
.tzdash .tz-kpi-updated{font-size:10px;color:#a0aec0;}
.tzdash .tz-kpi-detail{border-top:1px solid var(--tz-border);padding:8px 16px 14px;}
.tzdash .tz-kpi-detail table{width:100%;border-collapse:collapse;font-size:12px;}
.tzdash .tz-kpi-detail th{text-align:left;color:var(--tz-muted);font-weight:600;padding:4px 6px;border-bottom:1px solid var(--tz-border);}
.tzdash .tz-kpi-detail td{padding:4px 6px;color:var(--tz-ink);border-bottom:1px solid #f0f2f6;}
.tzdash .tz-kpi-na{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;
  height:100%;min-height:150px;color:var(--tz-muted);text-align:center;padding:0 12px;
  background:repeating-linear-gradient(115deg,#f6f7f9,#f6f7f9 12px,#eef1f6 12px,#eef1f6 24px);border-radius:10px;}
.tzdash .tz-kpi-na b{color:var(--tz-slate);font-size:13px;}
.tzdash .tz-kpi-na span{font-size:11px;}
/* REQ-013 · tarjeta "Tu plan y uso" y últimos movimientos */
.tzdash .tz-planuso{padding:18px 20px;margin-bottom:16px;border-left:4px solid var(--tz-brand);}
.tzdash .tz-planuso.tz-planuso-alerta{border-left-color:#c53030;}
.tzdash .tz-planuso-grid{display:grid;grid-template-columns:1fr 1fr 1.2fr auto;gap:18px;align-items:center;}
@media(max-width:900px){.tzdash .tz-planuso-grid{grid-template-columns:1fr 1fr;}}
@media(max-width:600px){.tzdash .tz-planuso-grid{grid-template-columns:1fr;}}
.tzdash .tz-planuso-label{font-size:11px;text-transform:uppercase;letter-spacing:.06em;color:var(--tz-muted);font-weight:600;}
.tzdash .tz-planuso-valor{font-size:17px;font-weight:800;color:var(--tz-ink);line-height:1.25;margin-top:4px;}
.tzdash .tz-planuso-sub{font-size:12px;color:var(--tz-muted);margin-top:3px;}
.tzdash .tz-planuso-pedido{font-size:12px;color:#b7791f;font-weight:600;margin-top:4px;}
.tzdash .tz-barra{height:7px;border-radius:999px;background:#edf0f5;overflow:hidden;margin-top:7px;}
.tzdash .tz-barra i{display:block;height:100%;border-radius:999px;background:var(--tz-brand);}
.tzdash .tz-barra.tz-barra-tope i{background:#c53030;}
.tzdash .tz-planuso-acciones{display:flex;flex-direction:column;align-items:flex-end;gap:8px;}
.tzdash .tz-planuso-acciones a{display:inline-flex;align-items:center;gap:6px;font-size:13px;font-weight:700;
  color:var(--tz-brand);text-decoration:none;white-space:nowrap;}
.tzdash .tz-planuso-acciones a:hover{text-decoration:underline;}
.tzdash .tz-planuso-avisos{grid-column:1 / -1;display:flex;flex-direction:column;gap:6px;margin-top:2px;}
.tzdash .tz-planuso-aviso{display:flex;align-items:flex-start;gap:8px;font-size:13px;color:#975a16;
  background:#fffaf0;border:1px solid #f6e05e;border-radius:9px;padding:8px 11px;}
.tzdash .tz-planuso-aviso.tz-aviso-plan-vencido,.tzdash .tz-planuso-aviso.tz-aviso-tope_alcanzado{
  color:#9b2c2c;background:#fff5f5;border-color:#feb2b2;}
.tzdash .tz-planuso-aviso .tz-aviso-fecha{color:var(--tz-muted);font-size:11px;margin-left:auto;white-space:nowrap;}
.tzdash .tz-movimientos{padding:16px 20px;margin-bottom:16px;}
.tzdash .tz-movimientos .tz-section-title{margin:0 0 10px;}
.tzdash .tz-movimientos .tz-timeline li{display:flex;gap:10px;align-items:baseline;padding:6px 0 6px 16px;}
.tzdash .tz-movimientos .tz-timeline .tz-mov-fecha{color:var(--tz-muted);font-size:11px;white-space:nowrap;}
.tzdash .tz-movimientos .tz-timeline .tz-mov-quien{font-weight:700;color:var(--tz-ink);}
.tzdash .tz-movimientos .tz-timeline .tz-mov-texto{color:var(--tz-slate);}
.tzdash .tz-movimientos .tz-vacio{font-size:13px;color:var(--tz-muted);padding:4px 0;}
.tzdash .tz-movimientos .tz-ver-mas{display:inline-block;margin-top:8px;font-size:12.5px;font-weight:700;
  color:var(--tz-brand);text-decoration:none;}
.tzdash .tz-movimientos .tz-ver-mas:hover{text-decoration:underline;}
</style>

<div class="tzdash">

  <!-- ===== SECTOR A: SUSCRIPCIÓN ===== -->
  <div class="tz-hero">
    <div class="tz-card tz-welcome">
      <div class="tz-date"><?php echo htmlspecialchars($fecha_hoy, ENT_QUOTES, 'UTF-8'); ?></div>
      <h2>Hola, <?php echo htmlspecialchars($nombre_usuario, ENT_QUOTES, 'UTF-8'); ?></h2>
      <p class="tz-welcome-msg"><?php echo htmlspecialchars($welcome_msg, ENT_QUOTES, 'UTF-8'); ?></p>
      <div class="tz-start" hidden>
        <div class="tz-start-q">¿Comenzamos el día?</div>
        <button type="button" class="tz-start-btn">Comenzar <span class="tz-start-arrow">→</span></button>
      </div>
    </div>
    <div class="tz-card tz-company">
      <?php if(!empty($logo_empresa)): ?>
        <img class="tz-logo" src="<?php echo base_url().$logo_empresa; ?>" alt="logo">
      <?php else: ?>
        <div class="tz-logo-ph"><?php echo strtoupper(mb_substr($nombre_empresa,0,1,'UTF-8')); ?></div>
      <?php endif; ?>
      <div>
        <div class="tz-cname"><?php echo htmlspecialchars($nombre_empresa, ENT_QUOTES, 'UTF-8'); ?></div>
        <span class="tz-pill" data-testid="adm-tablero-pildora"><i class="fa fa-star"></i> <?php echo htmlspecialchars($tipo_suscripcion, ENT_QUOTES, 'UTF-8'); ?></span>
      </div>
    </div>
  </div>

  <?php if(!empty($adm_tablero)): ?>
  <?php
    $plan = $adm_plan;
    $lugares = $adm_lugares;
    $pedido = $adm_pedido;
    $cuota = $adm_cuota;
    $hay_plan = !empty($plan['hay_plan']);
    $plan_icono = ($hay_plan && isset($plan['icono']) ? trim((string) $plan['icono']) : '');
    $plan_nombre = ($hay_plan && isset($plan['nombre']) ? trim((string) $plan['nombre']) : 'Sin plan asignado');
    $plan_periodo = ($hay_plan && !empty($plan['periodo']) ? (string) $plan['periodo'] : 'mes');
    $etiqueta_periodo = ($plan_periodo === 'semana' ? 'esta semana' : 'este mes');

    $usados = ($lugares !== null && isset($lugares['usados']) ? (int) $lugares['usados'] : 0);
    $tope = ($lugares !== null && isset($lugares['tope']) ? (int) $lugares['tope'] : 0);
    $lugares_ilimitado = ($lugares !== null && !empty($lugares['ilimitado']));
    $lugares_alcanzado = ($lugares !== null && !empty($lugares['alcanzado']));
    $porcentaje_lugares = ( ! $lugares_ilimitado && $tope > 0 ? min(100, (int) round($usados * 100 / $tope)) : 0);

    $ia_sin_ia = ($hay_plan && !empty($plan['ia_sin_ia']));
    $ia_ilimitado = ($hay_plan && !empty($plan['ia_ilimitado']));
    $hay_cuota = ($cuota !== null && !empty($cuota['hay_periodo']));
    $ia_consumidas = ($hay_cuota && isset($cuota['consumidas']) ? (int) $cuota['consumidas'] : 0);
    $ia_total = ($hay_cuota && isset($cuota['total']) ? (int) $cuota['total'] : 0);
    $ia_renueva = ($hay_cuota && !empty($cuota['renueva']) ? (string) $cuota['renueva'] : '');
    $porcentaje_ia = ($ia_total > 0 ? min(100, (int) round($ia_consumidas * 100 / $ia_total)) : 0);

    $aviso_grave = false;
    foreach((array) $adm_avisos as $a){
      if(isset($a['tipo']) && ($a['tipo'] === 'plan_vencido' || $a['tipo'] === 'tope_alcanzado')){
        $aviso_grave = true;
      }
    }
  ?>
  <div class="tz-card tz-planuso<?php echo ($aviso_grave ? ' tz-planuso-alerta' : ''); ?>" data-testid="adm-tablero-plan">
    <div class="tz-planuso-grid">
      <div>
        <div class="tz-planuso-label">Plan</div>
        <div class="tz-planuso-valor" data-testid="adm-tablero-plan-nombre"><?php
          echo ($plan_icono !== '' ? htmlspecialchars($plan_icono, ENT_QUOTES, 'UTF-8').' ' : '');
          echo htmlspecialchars($plan_nombre, ENT_QUOTES, 'UTF-8');
        ?></div>
        <div class="tz-planuso-sub"><?php
          if($hay_plan){
            echo (!empty($plan['gratuito']) ? 'gratuito' : 'plan pago');
            echo ($plan['estado_plan'] === 'vencido' ? ' · vencido' : '');
          }else{
            echo 'Elegí un plan para empezar';
          }
        ?></div>
        <?php if($pedido !== null && !empty($pedido['hay'])): ?>
        <div class="tz-planuso-pedido" data-testid="adm-tablero-pedido">&#8987; Pedido pendiente: <?php echo htmlspecialchars((string) $pedido['plan'], ENT_QUOTES, 'UTF-8'); ?></div>
        <?php endif; ?>
      </div>

      <div data-testid="adm-tablero-lugares">
        <div class="tz-planuso-label">Lugares</div>
        <div class="tz-planuso-valor"><?php
          echo ($lugares_ilimitado
            ? (int) $usados.' &middot; sin tope'
            : (int) $usados.' de '.(int) $tope);
        ?></div>
        <?php if( ! $lugares_ilimitado && $tope > 0): ?>
        <div class="tz-barra<?php echo ($lugares_alcanzado ? ' tz-barra-tope' : ''); ?>"><i style="width:<?php echo $porcentaje_lugares; ?>%"></i></div>
        <?php endif; ?>
        <div class="tz-planuso-sub"><?php echo ($lugares_alcanzado ? 'Tope alcanzado' : 'Lugares ocupados por tu gente'); ?></div>
      </div>

      <div data-testid="adm-tablero-ia">
        <div class="tz-planuso-label">Consultas de IA &middot; <?php echo htmlspecialchars($etiqueta_periodo, ENT_QUOTES, 'UTF-8'); ?></div>
        <div class="tz-planuso-valor"><?php
          if($ia_sin_ia){
            echo 'Tu plan no incluye IA';
          }elseif($hay_cuota){
            echo (int) $ia_consumidas.' de '.(int) $ia_total;
          }elseif($ia_ilimitado){
            echo 'Sin tope';
          }else{
            echo '&mdash;';
          }
        ?></div>
        <?php if($hay_cuota && $ia_total > 0): ?>
        <div class="tz-barra"><i style="width:<?php echo $porcentaje_ia; ?>%"></i></div>
        <?php endif; ?>
        <div class="tz-planuso-sub"><?php
          if($hay_cuota && $ia_renueva !== ''){
            echo 'Se renueva el '.htmlspecialchars($ia_renueva, ENT_QUOTES, 'UTF-8');
          }elseif($ia_sin_ia){
            echo 'Sin consultas incluidas';
          }elseif($ia_ilimitado){
            echo 'Sin tope de consultas';
          }else{
            echo 'Todavía no hay un período de IA abierto';
          }
        ?></div>
      </div>

      <div class="tz-planuso-acciones">
        <a data-testid="adm-tablero-ir-portal" href="<?php echo htmlspecialchars($adm_ir_portal, ENT_QUOTES, 'UTF-8'); ?>">&#127970; Ir a Mi empresa &rarr;</a>
      </div>

      <?php if( ! empty($adm_avisos)): ?>
      <div class="tz-planuso-avisos">
        <?php foreach((array) $adm_avisos as $a): ?>
        <div class="tz-planuso-aviso tz-aviso-<?php echo htmlspecialchars((string) $a['tipo'], ENT_QUOTES, 'UTF-8'); ?>"
             data-testid="adm-tablero-aviso" data-tipo="<?php echo htmlspecialchars((string) $a['tipo'], ENT_QUOTES, 'UTF-8'); ?>">
          <span>&#9888;&#65039;</span>
          <div><?php echo htmlspecialchars((string) $a['texto'], ENT_QUOTES, 'UTF-8'); ?></div>
        </div>
        <?php endforeach; ?>
      </div>
      <?php endif; ?>
    </div>
  </div>
  <?php endif; ?>

  <div class="tz-metrics">
    <div class="tz-card tz-metric">
      <div class="tz-label">Usuarios generados</div>
      <div class="tz-value"><?php echo ($cantidad_usuarios === null) ? '&mdash;' : (int) $cantidad_usuarios; ?></div>
      <div class="tz-sub"><?php echo ($cantidad_usuarios === null) ? 'No disponible' : 'en tu empresa'; ?></div>
    </div>
    <div class="tz-card tz-metric">
      <div class="tz-label">Suscripción</div>
      <div class="tz-value" style="font-size:22px;" data-testid="adm-tablero-suscripcion"><?php echo htmlspecialchars($tipo_suscripcion, ENT_QUOTES, 'UTF-8'); ?></div>
      <div class="tz-sub">Plan actual de tu cuenta</div>
    </div>
    <div class="tz-card tz-metric">
      <div class="tz-label">Módulos habilitados</div>
      <div class="tz-mods" data-testid="adm-tablero-modulos">
        <?php foreach($modulos as $m): ?>
          <div class="tz-mod" title="<?php echo htmlspecialchars($m['nombre'], ENT_QUOTES, 'UTF-8'); ?>"
               data-testid="adm-tablero-modulo-<?php echo strtolower(htmlspecialchars($m['cod'], ENT_QUOTES, 'UTF-8')); ?>">
            <div class="tz-chip" style="background:<?php echo htmlspecialchars($m['color'], ENT_QUOTES, 'UTF-8'); ?>"><?php echo htmlspecialchars($m['cod'], ENT_QUOTES, 'UTF-8'); ?></div>
            <div>
              <div class="tz-mname"><?php echo htmlspecialchars($m['nombre'], ENT_QUOTES, 'UTF-8'); ?></div>
              <div class="tz-mstate"><?php echo htmlspecialchars($m['estado'], ENT_QUOTES, 'UTF-8'); ?></div>
            </div>
          </div>
        <?php endforeach; ?>
      </div>
    </div>
  </div>

  <?php if(!empty($adm_tablero) && !empty($adm_actividad_ok)): ?>
  <div class="tz-card tz-movimientos" data-testid="adm-tablero-actividad">
    <div class="tz-section-title">Últimos movimientos de tu cuenta</div>
    <?php if(empty($adm_actividad)): ?>
      <div class="tz-vacio">Todavía no hay actividad registrada.</div>
    <?php else: ?>
      <ul class="tz-timeline">
        <?php foreach((array) $adm_actividad as $mov): ?>
        <li>
          <span class="tz-mov-fecha"><?php echo htmlspecialchars((string) $mov['fecha'], ENT_QUOTES, 'UTF-8'); ?></span>
          <span class="tz-mov-quien"><?php echo htmlspecialchars((string) $mov['quien'], ENT_QUOTES, 'UTF-8'); ?></span>
          <span class="tz-mov-texto"><?php echo htmlspecialchars((string) $mov['texto'], ENT_QUOTES, 'UTF-8'); ?></span>
        </li>
        <?php endforeach; ?>
      </ul>
    <?php endif; ?>
    <a class="tz-ver-mas" data-testid="adm-tablero-ver-actividad"
       href="<?php echo htmlspecialchars($adm_ver_actividad, ENT_QUOTES, 'UTF-8'); ?>">Ver toda la actividad &rarr;</a>
  </div>
  <?php endif; ?>

  <!-- ===== SECTOR B: KPIs ===== -->
  <div id="tz-kpis-wrap">
  <?php $this->load->view('dashboard/objetivos'); ?>
  <?php
    $hay_man_serie = false;
    foreach($kpis as $k){ if(isset($k['fuente']) && $k['fuente'] === 'man_serie'){ $hay_man_serie = true; } }
  ?>
  <div class="tz-kpis-bar">
    <div class="tz-section-title">Indicadores de tu operación <span class="tz-reorder-hint">— arrastrá las cajas para reordenarlas</span></div>
    <?php if(!empty($puede_elegir_kpis)): ?>
      <button type="button" class="tz-elegir" data-testid="tablero-elegir-kpis">Elegir indicadores</button>
    <?php endif; ?>
  </div>
  <?php if($hay_man_serie): ?>
  <!-- Filtros del escritorio de AssetPlanner: grupo, sector, equipo y fechas (vacías = últimos 12 meses). -->
  <div class="tz-card tz-man-filtros" data-testid="tablero-man-filtros">
    <label>Grupo <select data-man-filtro="grupo"><option value="">Todos</option></select></label>
    <label>Sector <select data-man-filtro="sector"><option value="">Todos</option></select></label>
    <label>Equipo <select data-man-filtro="equipo"><option value="all">Todos</option></select></label>
    <label>Desde <input type="date" data-man-filtro="desde"></label>
    <label>Hasta <input type="date" data-man-filtro="hasta"></label>
    <div class="tz-man-acc">
      <button type="button" class="tz-man-30">Últimos 30 días</button>
      <button type="button" class="tz-man-buscar" data-testid="tablero-man-buscar">Buscar</button>
      <button type="button" class="tz-man-limpiar">Últimos 12 meses</button>
    </div>
    <div class="tz-man-msg" hidden></div>
  </div>
  <?php endif; ?>
  <div class="tz-kpis">
    <?php foreach($kpis as $k): $fuente = isset($k['fuente']) ? $k['fuente'] : 'tools'; ?>
      <div class="tz-kpi-col" style="grid-column:span <?php echo (int) $k['ancho']; ?>;">
        <?php $kpi_clave = isset($k['kpi_id']) ? $k['kpi_id'] : $k['kpi_nombre']; ?>
        <div class="tz-card tz-kpi" data-kpi="<?php echo htmlspecialchars($kpi_clave, ENT_QUOTES, 'UTF-8'); ?>"
             data-kpi-id="<?php echo htmlspecialchars($kpi_clave, ENT_QUOTES, 'UTF-8'); ?>"
             data-serie="<?php echo htmlspecialchars(isset($k['serie']) ? $k['serie'] : '', ENT_QUOTES, 'UTF-8'); ?>"
             data-testid="tablero-kpi-<?php echo htmlspecialchars($kpi_clave, ENT_QUOTES, 'UTF-8'); ?>"
             data-fuente="<?php echo htmlspecialchars($fuente, ENT_QUOTES, 'UTF-8'); ?>"
             data-refresh="<?php echo (int) $k['refresh_seg']; ?>"
             data-chart="<?php echo htmlspecialchars($k['chart'], ENT_QUOTES, 'UTF-8'); ?>"
             data-color="<?php echo htmlspecialchars($k['color'], ENT_QUOTES, 'UTF-8'); ?>">
          <div class="tz-kpi-head">
            <span class="tz-grip" title="Arrastrá para reordenar">⠿</span>
            <div class="tz-kpi-accent" style="background:<?php echo $k['color']; ?>"></div>
            <div class="tz-kpi-title"><?php echo htmlspecialchars($k['titulo'], ENT_QUOTES, 'UTF-8'); ?></div>
            <div class="tz-kpi-tag" style="background:<?php echo $k['color']; ?>"><?php echo htmlspecialchars($k['modulo'], ENT_QUOTES, 'UTF-8'); ?></div>
          </div>
          <div class="tz-kpi-body" style="height:<?php echo (int) $k['alto']; ?>px;">
            <?php if($fuente === 'tools' || $fuente === 'man' || $fuente === 'man_serie'): ?>
              <canvas></canvas>
            <?php else: ?>
              <div class="tz-kpi-na">
                <b>Disponible próximamente</b>
                <span>Indicador aún no configurado.</span>
              </div>
            <?php endif; ?>
          </div>
          <?php if($fuente === 'tools' || $fuente === 'man' || $fuente === 'man_serie'): ?>
          <div class="tz-kpi-foot">
            <span class="tz-foot-info">&mdash;</span>
            <span>
              <span class="tz-kpi-updated"></span>
              <a class="tz-kpi-drill">Ver detalle &rarr;</a>
            </span>
          </div>
          <div class="tz-kpi-detail" hidden></div>
          <?php endif; ?>
        </div>
      </div>
    <?php endforeach; ?>
  </div>

  </div><!-- /#tz-kpis-wrap -->

</div>

<script>
(function(){
  var base = '<?php echo base_url(); ?>';
  var empr = '<?php echo isset($empr_id_dash) ? $empr_id_dash : ""; ?>';
  var hoy  = '<?php echo date('Y-m-d'); ?>';
  function go(){ if(window.TZDash){ TZDash.init(base, empr, hoy); } }
  // KPI-DISP-01: dashboard_man.js dibuja los gráficos de Mantenimiento iguales a AssetPlanner.
  function cargarKpis(){
    if(window.TZDash){ go(); }
    else{ $.getScript(base + 'lib/props/dashboard_kpis.js').done(go); }
  }
  if(window.TZMan){ cargarKpis(); }
  else{ $.getScript(base + 'lib/props/dashboard_man.js').always(cargarKpis); }

  // Galería de indicadores: el administrador elige cuáles ve su empresa y en qué orden.
  var boton = document.querySelector('.tzdash .tz-elegir');
  if(!boton){ return; }
  function esc(t){ return String(t == null ? '' : t).replace(/[&<>"']/g, function(c){ return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]; }); }
  var MODULOS = {MAN: 'Mantenimiento', ALM: 'Almacenes', HER: 'Herramientas', TAR: 'Tareas'};
  boton.addEventListener('click', function(){
    var actuales = [];
    document.querySelectorAll('.tzdash .tz-kpi[data-kpi-id]').forEach(function(b){ actuales.push(b.getAttribute('data-kpi-id')); });
    $.getJSON(base + 'Dash/tableroCatalogo').done(function(r){
      var cat = (r && r.catalogo) || [];
      var html = '<div class="tz-galeria" role="dialog" aria-modal="true" data-testid="tablero-galeria">' +
        '<h3>Elegí los indicadores de tu Tablero</h3>' +
        '<p class="tz-gal-sub">Los marcados como «recomendado» son los que arma Kuntur para cada parte del sistema. ' +
        'Los de Mantenimiento son los mismos gráficos que el escritorio de AssetPlanner.</p>';
      var porModulo = {};
      cat.forEach(function(k){ (porModulo[k.modulo] = porModulo[k.modulo] || []).push(k); });
      Object.keys(porModulo).forEach(function(m){
        html += '<h4>' + esc(MODULOS[m] || m) + '</h4>';
        porModulo[m].forEach(function(k){
          html += '<label class="tz-gal-item"><input type="checkbox" value="' + esc(k.kpi_id) + '"' +
            (actuales.indexOf(k.kpi_id) >= 0 ? ' checked' : '') + '>' +
            '<div><b>' + esc(k.titulo) + (k.por_defecto ? '<span class="tz-gal-rec">recomendado</span>' : '') + '</b>' +
            '<span>' + esc(k.descripcion) + '</span></div></label>';
        });
      });
      html += '<div class="tz-gal-msg" hidden></div><div class="tz-gal-acc">' +
        '<button type="button" class="tz-gal-rec-btn">Marcar los recomendados</button>' +
        '<button type="button" class="tz-gal-cancelar">Cancelar</button>' +
        '<button type="button" class="tz-gal-guardar" data-testid="tablero-galeria-guardar">Guardar</button></div></div>';
      var fondo = document.createElement('div');
      fondo.className = 'tz-galeria-fondo';
      fondo.innerHTML = html;
      document.body.appendChild(fondo);
      function cerrar(){ fondo.parentNode && fondo.parentNode.removeChild(fondo); }
      fondo.addEventListener('click', function(e){ if(e.target === fondo){ cerrar(); } });
      fondo.querySelector('.tz-gal-cancelar').addEventListener('click', cerrar);
      fondo.querySelector('.tz-gal-rec-btn').addEventListener('click', function(){
        var rec = {}; cat.forEach(function(k){ rec[k.kpi_id] = k.por_defecto; });
        fondo.querySelectorAll('input[type=checkbox]').forEach(function(c){ c.checked = !!rec[c.value]; });
      });
      fondo.querySelector('.tz-gal-guardar').addEventListener('click', function(){
        var elegidos = [];
        // Primero los que ya estaban, en su orden; después los nuevos, en el orden de la galería.
        actuales.forEach(function(id){ var c = fondo.querySelector('input[value="' + id + '"]'); if(c && c.checked){ elegidos.push(id); } });
        fondo.querySelectorAll('input[type=checkbox]').forEach(function(c){ if(c.checked && elegidos.indexOf(c.value) < 0){ elegidos.push(c.value); } });
        var msg = fondo.querySelector('.tz-gal-msg');
        if(!elegidos.length){ msg.hidden = false; msg.textContent = 'Elegí al menos un indicador.'; return; }
        $.post(base + 'Dash/tableroGuardar', {kpis: elegidos}).done(function(){
          try { localStorage.removeItem('tzdash_kpi_order_' + (empr || 'x')); } catch(e) {}
          cerrar();
          if(typeof linkTo === 'function'){ linkTo('Dash/dashboard'); } else { window.location.reload(); }
        }).fail(function(x){
          msg.hidden = false;
          msg.textContent = (x.responseJSON && x.responseJSON.error === 'solo_administrador')
            ? 'Solo un administrador de la empresa puede elegir los indicadores.'
            : ((x.responseJSON && x.responseJSON.error) || 'No se pudo guardar. Probá de nuevo en un momento.');
        });
      });
    }).fail(function(){ boton.textContent = 'No se pudo abrir la galería: probá de nuevo'; });
  });
})();
</script>
