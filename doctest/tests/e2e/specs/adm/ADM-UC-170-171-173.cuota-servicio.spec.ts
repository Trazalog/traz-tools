/**
 * Casos: ADM-UC-170 (descontar una consulta del agente de IA), ADM-UC-171
 * (renovar la cuota cada período y al cambiar de plan) y ADM-UC-173 (avisos
 * de cuota al 80 % y al 100 %).
 * Catálogo: catalogo/adm/ADM-UC-170.yaml, ADM-UC-171.yaml y ADM-UC-173.yaml.
 *
 * Pruebas de contrato estáticas (corren sin la pila): verifican que el
 * DataService, las funciones de base y el proceso del módulo cumplan las reglas
 * R5/R6 documentadas en el catálogo. Las pruebas funcionales contra una copia
 * de DEMO quedan fueran de esta suíte porque necesitan datos y correo reales.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect } from '@playwright/test';

import { test } from '../../fixtures/auth.ts';
import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const SQL_CUOTA = `${RAIZ}/doc/v3/administracion/sql/REQ-011-cuota-agente.sql`;
const DBS_ADM = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;

const SQL = readFileSync(SQL_CUOTA, 'utf8');
const DBS = readFileSync(DBS_ADM, 'utf8');

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee sus archivos.');

function recurso(xml: string, metodo: string, ruta: string): string {
  const i = xml.toLowerCase().indexOf(`<resource method="${metodo.toLowerCase()}" path="${ruta.toLowerCase()}">`);
  expect(i, `no existe el recurso ${metodo} ${ruta}`).toBeGreaterThanOrEqual(0);
  const fin = xml.indexOf('</resource>', i);
  return xml.slice(i, fin > i ? fin : undefined);
}

test.describe('@adm @ADM-UC-170 Descontar una consulta del agente de IA (contrato)', () => {
  test('el DataService expone POST /cuota/consumir y llama a seg.consumir_cuota con sus tres datos', () => {
    const recursoConsumir = recurso(DBS, 'POST', '/cuota/consumir');
    expect(recursoConsumir).toContain('href="setConsumirCuota"');
    expect(recursoConsumir).toContain('name="empr_id"');
    expect(recursoConsumir).toContain('name="email"');
    expect(recursoConsumir).toContain('name="herramienta"');

    const consulta = DBS.slice(DBS.indexOf('id="setConsumirCuota"'));
    expect(consulta).toContain('seg.consumir_cuota(cast(:empr_id as integer), :email, :herramienta)');
    for (const clave of ['resultado', 'codigo_http', 'mensaje', 'restantes', 'fin_periodo']) {
      expect(consulta, `falta la clave "${clave}" en la respuesta`).toContain(`"${clave}":"$${clave}"`);
    }
  });

  test('respeta el orden acceso → plan vencido → plan → IA → cuota y registra cada intento', () => {
    const fn = SQL.slice(SQL.indexOf('CREATE OR REPLACE FUNCTION seg.consumir_cuota'), SQL.indexOf('CREATE OR REPLACE FUNCTION seg.renovar_cuotas'));

    const iAcceso = fn.indexOf("resultado := 'sin_acceso'");
    const iVencido = fn.indexOf("resultado := 'plan_vencido'");
    const iFueraPlan = fn.indexOf("resultado := 'fuera_plan'");
    const iSinIa = fn.indexOf("resultado := 'sin_ia'");
    const iSinCuota = fn.indexOf("resultado := 'sin_cuota'");
    const iOk = fn.indexOf("resultado := 'ok'");
    expect(iAcceso).toBeGreaterThan(-1);
    expect(iVencido).toBeGreaterThan(iAcceso);
    expect(iFueraPlan).toBeGreaterThan(iVencido);
    expect(iSinIa).toBeGreaterThan(iFueraPlan);
    expect(iSinCuota).toBeGreaterThan(iSinIa);
    expect(iOk).toBeGreaterThan(iSinCuota);

    expect(fn).toContain("'sin_acceso'; codigo_http := 401");
    expect(fn).toContain("'plan_vencido'; codigo_http := 403");
    expect(fn).toContain("'sin_ia'; codigo_http := 403");
    expect(fn).toContain("'sin_cuota'; codigo_http := 429");
    expect(fn).toContain('Tu plan no incluye IA');
    expect(fn).toContain('Tu administrador puede pedir un cambio de plan desde Mi empresa → Uso de IA');
    expect(fn).toContain('Tu administrador puede pedir un plan desde Mi empresa → Plan');
    expect(fn).toContain('INSERT INTO seg.consumos_mcp');
    expect(fn).toContain("'ok'");
  });

  test('el descuento es atómico y no supera el tope (cuota + bonificación)', () => {
    const fn = SQL.slice(SQL.indexOf('CREATE OR REPLACE FUNCTION seg.consumir_cuota'), SQL.indexOf('CREATE OR REPLACE FUNCTION seg.renovar_cuotas'));
    expect(fn).toContain('UPDATE seg.cuota_periodos');
    expect(fn).toContain('SET consumidas = consumidas + 1');
    expect(fn).toContain('AND (cuota IS NULL OR consumidas < cuota + bonificacion)');
    expect(fn).toContain('RETURNING consumidas, cuota, bonificacion');
    expect(fn).toContain('IF NOT FOUND THEN');
    // Sin período en curso lo abre al vuelo y es idempotente por (empr_id, inicio).
    expect(fn).toContain('IF NOT FOUND THEN');
    expect(fn).toContain('ON CONFLICT (empr_id, inicio)');
  });

  test('marca los avisos del 80 % y del 100 % una sola vez por período', () => {
    const fn = SQL.slice(SQL.indexOf('CREATE OR REPLACE FUNCTION seg.consumir_cuota'), SQL.indexOf('CREATE OR REPLACE FUNCTION seg.renovar_cuotas'));
    expect(fn).toContain("aviso_umbral = 'pendiente'");
    expect(fn).toContain("aviso_total = 'pendiente'");
    expect(fn).toContain("AND v_aviso_umbral = 'no'");
    expect(fn).toContain("AND v_aviso_total = 'no'");
    expect(fn).toContain("tabla = 'aviso_cuota_porcentaje'");
    expect(fn).toContain('ceil(v_cuota * v_pct / 100.0)');
  });
});

test.describe('@adm @ADM-UC-171 Renovar la cuota cada período y al cambiar de plan (contrato)', () => {
  test('el DataService expone POST /cuota/renovar y llama a seg.renovar_cuotas', () => {
    const recursoRenovar = recurso(DBS, 'POST', '/cuota/renovar');
    expect(recursoRenovar).toContain('href="setCuotaRenovar"');
    expect(DBS).toContain('select seg.renovar_cuotas((now() at time zone \'UTC\')) as abiertos');
  });

  test('renovar abre los períodos que faltan sin duplicar y reinicia la bonificación', () => {
    const fn = SQL.slice(SQL.indexOf('CREATE OR REPLACE FUNCTION seg.renovar_cuotas'), SQL.indexOf('CREATE OR REPLACE FUNCTION seg.recalcular_periodo'));
    expect(fn).toContain('INSERT INTO seg.cuota_periodos');
    expect(fn).toContain("VALUES (v_emp.empr_id, v_emp.plan_id, v_ini, v_fin, v_emp.cuota_mcp, 0, 0, 'no', 'no')");
    expect(fn).toContain('ON CONFLICT (empr_id, inicio) DO NOTHING');
    expect(fn).toContain('v_abiertos := v_abiertos + 1');
    expect(fn).toContain('RETURN v_abiertos');
  });

  test('recalcular al cambiar de plan conserva lo consumido y toma cuota y fin nuevos', () => {
    const fn = SQL.slice(SQL.indexOf('CREATE OR REPLACE FUNCTION seg.recalcular_periodo'), SQL.indexOf('CREATE OR REPLACE FUNCTION seg.bonificar_cuota'));
    expect(fn).toContain('SET plan_id = v_plan_id, cuota = v_cuota, fin = v_fin');
    expect(fn).not.toMatch(/SET[^;]*\bconsumidas\s*=/);
    expect(fn).toContain('ON CONFLICT (empr_id, inicio) DO UPDATE SET plan_id = excluded.plan_id, cuota = excluded.cuota, fin = excluded.fin');
  });

  test('bonificar suma al período en curso, audita y rechaza montos inválidos', () => {
    const fn = SQL.slice(SQL.indexOf('CREATE OR REPLACE FUNCTION seg.bonificar_cuota'));
    expect(fn).toContain("IF p_cantidad IS NULL OR p_cantidad <= 0 THEN");
    expect(fn).toContain("RAISE EXCEPTION 'cantidad_invalida'");
    expect(fn).toContain("RAISE EXCEPTION 'ilimitado'");
    expect(fn).toContain("RAISE EXCEPTION 'sin_ia'");
    expect(fn).toContain('SET bonificacion = bonificacion + p_cantidad');
    expect(fn).toContain("'cuota.bonificar'");
  });

  test('el proceso del módulo renovar_cuotas llama al DataService e informa los abiertos', () => {
    const procesos = leerModulo('controllers/Procesos.php');
    expect(procesos).toContain('public function renovar_cuotas()');
    expect(procesos).toContain('$this->cuota->renovar()');
    expect(procesos).toContain("echo 'abiertos='.$abiertos");
    const modelo = leerModulo('models/Cuota.php');
    expect(modelo).toContain("$this->pedir('POST', REST_ADM.'/cuota/renovar')");
  });
});

test.describe('@adm @ADM-UC-173 Recibir el aviso de que se está acabando la cuota de IA (contrato)', () => {
  test('el DataService expone los avisos pendientes y marcar enviado', () => {
    const recursoPendientes = recurso(DBS, 'GET', '/cuota/avisos-pendientes');
    expect(recursoPendientes).toContain('href="getCuotaAvisosPendientes"');
    const recursoEnviado = recurso(DBS, 'PUT', '/cuota/aviso-enviado');
    expect(recursoEnviado).toContain('href="setCuotaAvisoEnviado"');
    expect(recursoEnviado).toContain('name="periodo_id"');
    expect(recursoEnviado).toContain('name="tipo"');
    expect(DBS).toContain("(cp.aviso_umbral = 'pendiente' or cp.aviso_total = 'pendiente')");
    expect(DBS).toContain("when param.p_tipo = 'umbral' then 'enviado'");
    expect(DBS).toContain("when param.p_tipo = 'total' then 'enviado'");
  });

  test('el proceso avisos_cuota manda los dos asuntos a los administradores y reintenta si falla', () => {
    const procesos = leerModulo('controllers/Procesos.php');
    expect(procesos).toContain('public function avisos_cuota()');
    expect(procesos).toContain('$this->cuota->avisos_pendientes()');
    expect(procesos).toContain("'Usaste el 80 % de tu cuota de IA'");
    expect(procesos).toContain("'Usaste toda tu cuota de IA'");
    expect(procesos).toContain('$this->administradores_de($empr_id)');
    expect(procesos).toContain('$this->cuota->marcar_aviso($periodo_id, $tipo)');
    // Si falla un correo no marca enviado: queda pendiente para la próxima corrida.
    expect(procesos).toContain('if ( ! $this->enviar_correo($email, $asunto, $cuerpo))');
    expect(procesos).toContain('$fallidos++;');
  });

  test('el modelo de Cuota pide y marca los avisos por el DataService', () => {
    const modelo = leerModulo('models/Cuota.php');
    expect(modelo).toContain("$this->pedir('GET', REST_ADM.'/cuota/avisos-pendientes')");
    expect(modelo).toContain("$this->pedir('PUT', REST_ADM.'/cuota/aviso-enviado'");
    expect(modelo).toContain("'tipo'       => (string) $tipo");
  });
});
