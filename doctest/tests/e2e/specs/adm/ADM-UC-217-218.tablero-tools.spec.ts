/**
 * Casos: ADM-UC-217 y ADM-UC-218 — tablero del Administrador de Tools.
 * Catálogo: catalogo/adm/ADM-UC-217.yaml, ADM-UC-218.yaml
 *
 * Tarea 10 del plan REQ-013 (núcleo de traz-tools):
 *   - `Dash::index()` registra un acceso por sesión y empresa (`POST /acceso`).
 *   - `Dash::dashboard()` pide el Contexto en modo "tablero" y, solo si la
 *     persona es administradora y hay plan, reemplaza la suscripción, los
 *     módulos y los últimos movimientos.
 *   - Si el Contexto falla o el módulo no está, se ve exactamente el tablero
 *     de hoy ("Freemium", MAN/ALM/HER, sin tarjeta).
 *
 * El primer bloque es de CONTRATO: lee el código y corre sin sesión ni pila
 * (BPM + MI). El segundo es funcional y necesita Apache + MI + BPM.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '../../fixtures/auth.ts';
import { sesionDeRol } from '../../fixtures/roles-alm.ts';
import { TableroToolsPage } from '../../pages/adm/TableroToolsPage.ts';
import {
  asegurarActividadDeUsuarios,
  conPlanAsignado,
  empresa1,
} from '../../helpers/adm-fixtures.ts';
import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;
const XML = readFileSync(DBS, 'utf8');

const DASH = readFileSync(`${RAIZ}/application/controllers/Dash.php`, 'utf8');
const VISTA = readFileSync(`${RAIZ}/application/views/dashboard/admin_dashboard.php`, 'utf8');
const CONTEXTO = leerModulo('models/Contexto.php');

const TESTIDS_TABLERO = [
  'adm-tablero-plan',
  'adm-tablero-plan-nombre',
  'adm-tablero-lugares',
  'adm-tablero-ia',
  'adm-tablero-pedido',
  'adm-tablero-aviso',
  'adm-tablero-ir-portal',
  'adm-tablero-suscripcion',
  'adm-tablero-modulos',
  'adm-tablero-actividad',
  'adm-tablero-ver-actividad',
];

function escaparRegex(texto: string): string {
  return texto.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function consulta(id: string): string {
  const bloque = XML.match(new RegExp(`<query id="${escaparRegex(id)}"[\\s\\S]*?</query>`));
  if (!bloque) throw new Error(`No encuentro la consulta "${id}" en ADMDataService.dbs`);
  return bloque[0];
}

function sql(id: string): string {
  const bloque = consulta(id).match(/<sql>([\s\S]*?)<\/sql>/);
  if (!bloque) throw new Error(`La consulta "${id}" no tiene <sql>`);
  return bloque[1].replace(/\s+/g, ' ').trim();
}

function recurso(metodo: string, path: string): string {
  const bloque = XML.match(
    new RegExp(`<resource method="${metodo}" path="${escaparRegex(path)}">([\\s\\S]*?)</resource>`),
  );
  if (!bloque) throw new Error(`No encuentro el recurso ${metodo} ${path} en ADMDataService.dbs`);
  return bloque[1];
}

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee su modelo.');

test.describe('@adm @ADM-UC-217 @ADM-UC-218 Tablero de Tools (contrato)', () => {
  test('el Contexto tiene un modo de tablero y cae sin cortar la página (F1)', () => {
    expect(CONTEXTO).toContain("$modo === 'completo' || $modo === 'tablero'");
    expect(CONTEXTO).toContain('private function tablero_datos(');
    expect(CONTEXTO).toContain("'/empresa/'.(int) $empr_id.'/actividad?limite=5'");
    expect(CONTEXTO).toContain('function modulos_activos(');

    // F1 del impacto: nada de REST::callAPI en el Contexto; cURL propio con
    // 2 s de conexión y 3 s totales, que devuelve null en vez de cortar.
    expect(CONTEXTO).not.toContain('callAPI(');
    expect(CONTEXTO).toContain('CURLOPT_CONNECTTIMEOUT, 2');
    expect(CONTEXTO).toContain('CURLOPT_TIMEOUT, 3');
    expect(CONTEXTO).toContain('private function http_get(');
  });

  test('el tablero pide el Contexto completo pero solo pinta si es administrador y hay plan', () => {
    expect(DASH).toContain("adm_contexto('tablero')");
    expect(DASH).toContain("!empty($ctx['es_admin'])");
    expect(DASH).toContain("isset($ctx['plan'])");

    // Los valores de hoy quedan cargados ANTES del Contexto: es la caída.
    expect(DASH).toContain("$data['tipo_suscripcion']  = 'Freemium'");
    expect(DASH).toContain("$data['modulos']           = $cfg['dashboard_modulos']");
    expect(DASH).toContain("$data['adm_tablero']       = false");
    expect(DASH).toContain("'Sin plan asignado'");

    // Los módulos salen de las funcionalidades activas; sin datos, la config.
    expect(DASH).toContain('private function modulos_del_tablero(');
    expect(DASH).toContain("$m['estado'] = $activas[$cod].' activas'");
  });

  test('el registro de accesos es un POST por sesión y empresa, sin cortar la página', () => {
    expect(DASH).toContain('registrar_acceso_si_corresponde()');
    expect(DASH).toContain("$this->session->userdata('adm_accesos')");
    expect(DASH).toContain("$this->session->set_userdata('adm_accesos', $registradas)");
    expect(DASH).toContain('private function registrar_acceso(');
    expect(DASH).toContain('CURLOPT_POST, true');
    expect(DASH).toContain('CURLOPT_CONNECTTIMEOUT, 2');
    expect(DASH).toContain('CURLOPT_TIMEOUT, 3');
    // Si falla, solo deja una línea en el log.
    expect(DASH).toContain('#TRAZA | CORE | Dash | registrar_acceso()');

    const setAcceso = sql('setAcceso');
    expect(setAcceso).toContain('insert into seg.accesos');
    expect(setAcceso).not.toMatch(/\b(update|delete from|truncate)\b/i);

    const acceso = recurso('POST', '/acceso');
    expect(acceso).toContain('href="setAcceso"');
    expect(acceso).toContain('<with-param name="email" query-param="email"/>');
    expect(acceso).toContain('<with-param name="empr_id" query-param="empr_id"/>');
  });

  test('la vista publica todos los data-testid y los textos del tablero', () => {
    for (const testid of TESTIDS_TABLERO) {
      expect(VISTA, `falta data-testid="${testid}"`).toContain(`data-testid="${testid}"`);
    }
    expect(VISTA).toContain('data-testid="adm-tablero-aviso" data-tipo=');
    expect(VISTA).toContain('data-testid="adm-tablero-modulo-');

    for (const texto of [
      'Últimos movimientos de tu cuenta',
      'Ver toda la actividad',
      'Ir a Mi empresa',
      'Pedido pendiente',
      'Lugares',
      'Consultas de IA',
      'Se renueva el',
      'Todavía no hay actividad registrada.',
      'Tu plan no incluye IA',
      'Sin tope',
    ]) {
      expect(VISTA, `falta el texto "${texto}"`).toContain(texto);
    }

    // La tarjeta es nueva: no arrastra los datos fijos de "actividad" de la config.
    expect(VISTA).not.toContain("$actividad['MAN']");
  });

  test('los avisos críticos del tablero son los tres del caso de uso', () => {
    expect(DASH).toContain("in_array($tipo, array('plan_vencido', 'vence_pronto', 'tope_alcanzado'), true)");
    // "Tope alcanzado" sí se muestra acá (el Inicio lo esconde).
    expect(VISTA).toContain('adm-tablero-aviso');
    const noCriticos = ['funcionalidad_quitada', 'plan_restringido', 'invitacion', 'cuota_agotada'];
    for (const tipo of noCriticos) {
      expect(DASH).not.toContain(`'${tipo}'`);
    }
  });

  test('los indicadores de operación siguen después de la tarjeta y no se tocan', () => {
    expect(VISTA.indexOf('data-testid="adm-tablero-plan"')).toBeGreaterThan(0);
    expect(VISTA.indexOf('id="tz-kpis-wrap"')).toBeGreaterThan(VISTA.indexOf('data-testid="adm-tablero-plan"'));
    expect(VISTA).toContain('Indicadores de tu operación');
    expect(VISTA).toContain('data-kpi=');
    // El JS de los KPI no se reemplaza ni se refresca solo.
    expect(VISTA).toContain("$.getScript(base + 'lib/props/dashboard_kpis.js')");
    expect(VISTA).not.toContain('setInterval');
    expect(DASH).not.toContain('ToolsKPIDataService');
  });

  test('el recurso de actividad ya limita a cinco filas y los casos apuntan a esta prueba', () => {
    const actividad = recurso('GET', '/empresa/{empr_id}/actividad');
    expect(actividad).toContain('href="getEmpresaActividad"');
    // El límite lo pone el tablero; el recurso lo acepta como query-param.
    expect(actividad).toContain('<with-param name="limite" query-param="limite"/>');

    for (const caso of ['ADM-UC-217', 'ADM-UC-218']) {
      const catalogo = readFileSync(`${RAIZ}/doctest/catalogo/adm/${caso}.yaml`, 'utf8');
      expect(catalogo).toContain(
        'test_e2e: tests/e2e/specs/adm/ADM-UC-217-218.tablero-tools.spec.ts',
      );
    }
  });
});

/**
 * Pruebas funcionales del tablero (ADM-UC-217 y ADM-UC-218).
 *
 * Necesitan la pila local arriba (Apache + MI + BPM): el ingreso valida contra
 * el sistema de procesos y el Contexto consulta el ADMDataService.
 */
test.describe('@adm @ADM-UC-217 @ADM-UC-218 Tablero de Tools (pantalla)', () => {
  test('@smoke el administrador ve la tarjeta con su plan y uso', async ({ paginaEmpresa1 }) => {
    const tablero = new TableroToolsPage(paginaEmpresa1);
    await tablero.abrir();

    await expect(tablero.plan).toBeVisible();
    await expect(tablero.planNombre).toBeVisible();
    await expect(tablero.lugares).toBeVisible();
    await expect(tablero.ia).toBeVisible();
    await expect(tablero.irPortal).toBeVisible();
    await expect(tablero.suscripcion).toBeVisible();
    await expect(tablero.modulos).toBeVisible();
    // Los KPI de siempre siguen ahí, debajo. En la primera visita del día el
    // tablero los oculta y muestra "¿Comenzamos el día?"; se toca Comenzar.
    if (!(await paginaEmpresa1.locator('#tz-kpis-wrap').isVisible())) {
      const comenzar = paginaEmpresa1.locator('.tzdash .tz-start-btn');
      if (await comenzar.isVisible()) {
        await comenzar.click();
      }
    }
    await expect(tablero.kpis).toBeVisible();
  });

  test('la píldora y "Suscripción" muestran el mismo plan real', async ({ paginaEmpresa1 }) => {
    const tablero = new TableroToolsPage(paginaEmpresa1);
    await tablero.abrir();

    const plan = (await tablero.planNombre.innerText()).trim();
    const suscripcion = (await tablero.suscripcion.innerText()).trim();
    expect(suscripcion).toBe(plan);
    expect(plan.toLowerCase()).not.toBe('freemium');
  });

  test('los módulos habilitados tienen su conteo de funcionalidades activas', async ({ paginaEmpresa1 }) => {
    const tablero = new TableroToolsPage(paginaEmpresa1);
    await tablero.abrir();

    const texto = (await tablero.modulos.innerText()).replace(/\s+/g, ' ');
    expect(texto).toMatch(/\d+ activas|Operativo/);
  });

  test('"Últimos movimientos" muestra hasta cinco acciones y lleva a Actividad', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurarPlan = conPlanAsignado(empresa.emprId);
    asegurarActividadDeUsuarios(empresa.emprId);
    try {
      const tablero = new TableroToolsPage(paginaEmpresa1);
      await tablero.abrir();

      await expect(tablero.actividad, 'el tablero tiene que mostrar los últimos movimientos').toBeVisible();

      const filas = tablero.actividad.locator('li');
      expect(await filas.count()).toBeLessThanOrEqual(5);
      await expect(tablero.verActividad).toHaveAttribute('href', /\/traz-comp-adm\/portal\/actividad/);

      if ((await filas.count()) === 0) {
        await expect(tablero.actividad).toContainText('Todavía no hay actividad registrada.');
      }
    } finally {
      restaurarPlan();
    }
  });

  test('"Ir a Mi empresa" abre el Inicio del Portal', async ({ paginaEmpresa1 }) => {
    const tablero = new TableroToolsPage(paginaEmpresa1);
    await tablero.abrir();

    await tablero.irPortal.click();
    await expect(paginaEmpresa1).toHaveURL(/\/traz-comp-adm\/portal/);
    await expect(paginaEmpresa1.locator('[data-testid="adm-portal"]')).toBeVisible();
  });

  test('un usuario que no es administrador no ve la tarjeta, ni por la dirección', async ({ browser }) => {
    const pagina = await sesionDeRol(browser, 'almacen');
    const tablero = new TableroToolsPage(pagina);

    await tablero.abrirDirecto();

    await expect(tablero.plan).toHaveCount(0);
    await expect(tablero.actividad).toHaveCount(0);
    await expect(tablero.raiz).toBeVisible();

    await pagina.context().close();
  });
});
