<?php defined('BASEPATH') OR exit('No direct script access allowed');
/**
 * Metas sobre los KPIs (KPI-OBJ, ADR-A9). Panel compacto arriba de los indicadores (pedido del PM, 2026-12-03); se incluye dentro del Tablero del Administrador
 * (dashboard/admin_dashboard), así que hereda el CSS scopeado en .tzdash. Datos y acciones:
 * controllers/Objetivos.php, por lib/props/objetivos.js.
 */
?>
<style>
.tzdash .tz-metas{padding:10px 14px;margin-bottom:16px;}
.tzdash .tz-metas-head{display:flex;align-items:center;gap:10px;flex-wrap:wrap;}
.tzdash .tz-metas-head .tz-metas-titulo{font-size:12px;font-weight:700;text-transform:uppercase;letter-spacing:.06em;color:var(--tz-muted);}
.tzdash .tz-metas-head .tz-reorder-hint{flex:1;min-width:0;}
.tzdash .tz-metas-mas{width:28px;height:28px;border-radius:50%;border:1px solid var(--tz-border);background:#fff;
  font-size:18px;line-height:24px;padding:0;color:#2b6cb0;font-weight:700;cursor:pointer;}
.tzdash .tz-metas-mas[aria-expanded="true"]{background:#2b6cb0;color:#fff;border-color:#2b6cb0;}
.tzdash .tz-metas-lista{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px;}
.tzdash .tz-meta-item{display:flex;align-items:center;gap:8px;flex-wrap:wrap;font-size:13px;
  border:1px solid var(--tz-border);border-left:4px solid #a0aec0;border-radius:8px;padding:5px 10px;max-width:100%;}
.tzdash .tz-meta-item.tz-cumple{border-left-color:#2f855a;}
.tzdash .tz-meta-item.tz-no-cumple{border-left-color:#c53030;}
.tzdash .tz-meta-item .tz-meta-nombre{font-weight:600;}
.tzdash .tz-meta-item .tz-meta-dato{color:var(--tz-muted);}
.tzdash .tz-meta-item .tz-meta-cancelar{color:var(--tz-muted);font-size:12px;}
.tzdash .tz-metas .tz-ok{color:#2f855a;font-weight:700;}
.tzdash .tz-metas .tz-no{color:#c53030;font-weight:700;}
.tzdash .tz-metas .tz-sd{color:var(--tz-muted);}
.tzdash .tz-metas .tz-meta-form{display:grid;grid-template-columns:2fr 1.3fr 1fr 1.2fr 1.6fr auto;gap:8px;margin-top:10px;align-items:end;}
@media(max-width:900px){.tzdash .tz-metas .tz-meta-form{grid-template-columns:1fr 1fr;}}
.tzdash .tz-metas label{font-size:11px;color:var(--tz-muted);font-weight:600;display:block;margin-bottom:3px;}
.tzdash .tz-metas .form-control{height:32px;font-size:13px;}
.tzdash .tz-metas .tz-meta-msg{margin-top:6px;font-size:13px;}
.tzdash .tz-metas .tz-vacio{color:var(--tz-muted);font-size:13px;}
.tzdash .tz-metas .tz-kuntur{font-size:10px;font-weight:700;background:#edf2f7;color:#4a5568;border-radius:6px;padding:1px 6px;}
</style>

<div class="tz-card tz-metas" id="tz-metas">
  <div class="tz-metas-head">
    <span class="tz-metas-titulo">Metas</span>
    <span class="tz-reorder-hint">Qué valor tiene que alcanzar cada indicador y para cuándo</span>
    <button type="button" class="tz-metas-mas" id="tz-metas-mas" title="Agregar una meta"
            aria-label="Agregar una meta" aria-expanded="false" aria-controls="tz-meta-form">+</button>
  </div>
  <div id="tz-metas-cuerpo" class="tz-metas-lista"><span class="tz-vacio">Cargando…</span></div>

  <form id="tz-meta-form" class="tz-meta-form" autocomplete="off" hidden>
    <div>
      <label for="tz-meta-kpi">Indicador</label>
      <select id="tz-meta-kpi" name="kpi" class="form-control" required></select>
    </div>
    <div>
      <label for="tz-meta-op">Tiene que quedar</label>
      <select id="tz-meta-op" name="operador" class="form-control">
        <option value=">=">igual o por encima de</option>
        <option value="<=">igual o por debajo de</option>
      </select>
    </div>
    <div>
      <label for="tz-meta-valor">Meta</label>
      <input id="tz-meta-valor" name="meta" class="form-control" inputmode="decimal" required>
    </div>
    <div>
      <label for="tz-meta-hasta">Para el</label>
      <input id="tz-meta-hasta" name="hasta" type="date" class="form-control" required>
    </div>
    <div>
      <label for="tz-meta-resp">Responsable</label>
      <input id="tz-meta-resp" name="responsable" class="form-control" maxlength="255" placeholder="Opcional">
    </div>
    <div>
      <button type="submit" class="btn btn-primary btn-sm">Agregar meta</button>
    </div>
  </form>
  <div class="tz-meta-msg" id="tz-meta-msg" hidden></div>
</div>

<script>
(function(){
  var base = '<?php echo base_url(); ?>';
  function go(){ if(window.TZMetas){ TZMetas.init(base); } }
  if(window.TZMetas){ go(); }
  else{ $.getScript(base + 'lib/props/objetivos.js').done(go); }
})();
</script>
