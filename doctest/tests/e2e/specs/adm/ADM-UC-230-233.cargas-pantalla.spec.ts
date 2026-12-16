/**
 * Casos: ADM-UC-230, ADM-UC-231, ADM-UC-232 y ADM-UC-233 (pantalla).
 * Catálogo: catalogo/adm/ADM-UC-230.yaml a ADM-UC-233.yaml
 *
 * Tarea 8 del plan REQ-014: la pantalla Cargas masivas, el menú lateral y los
 * `data-testid` explícitos. La prueba funcional completa contra el MI/BPM es la
 * Tarea 10.
 *
 * Qué se verifica acá:
 *   - el contrato de la vista: textos, testids, menú, historial y resultado;
 *   - que la pantalla NO muestre la leyenda técnica de la maqueta;
 *   - que el controlador use el catálogo y las librerías de las Tareas 6 y 7,
 *     tome empresa y correo de la sesión y limpie el archivo siempre;
 *   - el render real de la vista con datos de ejemplo y la plantilla .xlsx de
 *     Usuarios (apoyo PHP, sin pila).
 */

import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect } from '@playwright/test';

import { test } from '../../fixtures/auth.ts';
import { CargasPage } from '../../pages/adm/CargasPage.ts';
import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const MODULO = `${RAIZ}/application/modules/traz-comp-adm`;
const HARNESS = `${RAIZ}/doctest/scripts/adm-uc-230-233-pantalla.php`;

const HTML_VISTA = leerModulo('views/portal_cargas.php');
const SIDEBAR = leerModulo('views/_portal_sidebar.php');
const CONTROL = leerModulo('controllers/Portal.php');
const MODELO_TXT = leerModulo('models/Cargas.php');
const ASSET = leerModulo('libraries/Carga_asset.php');
const MASIVA = leerModulo('libraries/Carga_masiva.php');

/** Texto con espacios colapsados, para comparar código sin formateo. */
function plano(texto: string): string {
  return texto.replace(/\s+/g, ' ').trim();
}

/** JSON que devuelve el apoyo PHP, o null si no hay PHP CLI. */
function correrHarness(): Record<string, any> | null {
  const php = process.env.PHP_BIN ?? 'php';
  const r = spawnSync(php, ['-d', 'display_errors=stderr', HARNESS], {
    encoding: 'utf8',
    timeout: 30_000,
  });

  if (r.error && (r.error as NodeJS.ErrnoException).code === 'ENOENT') {
    return null;
  }

  if (r.status !== 0) {
    throw new Error(`El render de Cargas masivas falló (código ${r.status}): ${r.stderr || r.stdout}`);
  }

  return JSON.parse(r.stdout);
}

const SALIDA = HAY_MODULO_ADM ? correrHarness() : null;

const TESTIDS = [
  'adm-cargas',
  'adm-cargas-entidad',
  'adm-cargas-plantilla',
  'adm-cargas-archivo',
  'adm-cargas-aviso-tope',
  'adm-cargas-procesar',
  'adm-cargas-historial',
  'adm-cargas-resultado',
  'adm-cargas-resultado-exportar',
];

const VISTAS_CON_MENU = [
  'portal.php',
  'portal_usuarios.php',
  'portal_roles.php',
  'portal_menus.php',
  'portal_funcionalidades.php',
  'portal_plan.php',
  'portal_actividad.php',
];

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee sus archivos.');

test.describe('@adm @ADM-UC-230 @ADM-UC-231 @ADM-UC-232 @ADM-UC-233 Pantalla Cargas masivas (Tarea 8)', () => {
  test('publica todos los data-testid y el menú lateral', () => {
    for (const testid of TESTIDS) {
      expect(HTML_VISTA, `falta data-testid="${testid}"`).toContain(`data-testid="${testid}"`);
    }

    // El menú lateral es una vista compartida (_portal_sidebar): Cargas masivas
    // aparece ahí y cada pantalla del Portal la carga.
    expect(HTML_VISTA).toContain("$this->load->view(ADM.'_portal_sidebar'");
    expect(SIDEBAR).toContain('data-testid="adm-portal-menu-cargas"');
    expect(SIDEBAR).toContain("site_url(ADM.'portal/cargas')");
    expect(HTML_VISTA).toContain('data-testid="adm-carga-<?php echo (int) $f->carga_id; ?>"');

    for (const vista of [...VISTAS_CON_MENU, 'portal_cargas.php']) {
      const html = readFileSync(`${MODULO}/views/${vista}`, 'utf8');
      expect(html, `falta la barra lateral compartida en ${vista}`).toContain(
        "_portal_sidebar",
      );
    }

    // El acceso del Inicio que anuncia REQ-013 aparece con este requerimiento.
    const inicio = readFileSync(`${MODULO}/views/portal.php`, 'utf8');
    expect(inicio).toContain('data-testid="adm-inicio-acceso-cargas"');
  });

  test('tiene el título, el subtítulo y los textos de la maqueta', () => {
    const html = plano(HTML_VISTA);

    expect(html).toContain('Cargas masivas');
    expect(html).toContain(
      'Cargá artículos, herramientas, lotes, etapas o solicitantes desde una planilla. Mismo circuito de hoy, con historial.',
    );
    expect(html).toContain('Nueva carga');
    expect(html).toContain('Historial de cargas');
    expect(html).toContain('Arrastrá el .xlsx o hacé clic para elegirlo');
    expect(html).toContain('Procesar carga');
    expect(html).toContain('Descargar plantilla');
    expect(html).toContain('Resultado');
    expect(html).toContain('&#11015; CSV');
  });

  test('muestra "(AssetPlanner)" en las entidades de Mantenimiento y suma Usuarios', () => {
    const html = plano(HTML_VISTA);

    expect(html).toContain("$motor_entidad === 'mariadb' ? ' (AssetPlanner)'");
    expect(html).toContain("'Usuarios'");
    expect(html).toContain('Elegí una entidad');
  });

  test('el aviso del tope aparece solo con Usuarios y con tope del plan', () => {
    const html = plano(HTML_VISTA);

    expect(html).toContain('data-testid="adm-cargas-aviso-tope"');
    expect(html).toContain('Si la planilla crea usuarios, se respeta el tope de tu plan');
    expect(html).toContain('si no entran todos, no se carga ninguno.');
    expect(html).toContain("entidad === 'Usuarios'");
    expect(html).toContain('$hay_tope');
    // Sin tope no se dibuja el aviso (ADM-UC-233, empresa sin tope).
    expect(html).toContain('<?php if ($hay_tope): ?>');
  });

  test('la leyenda técnica de la maqueta no va en la pantalla', () => {
    const html = plano(HTML_VISTA).toLowerCase();

    expect(html).not.toContain('sta.entidades_negocio');
    expect(html).not.toContain('el procedimiento nunca viene del navegador');
    expect(html).not.toContain('nota de maqueta');
    expect(html).not.toContain('stored_procedure');
  });

  test('el historial y el resultado usan los datos de la empresa de la sesión', () => {
    const html = plano(CONTROL + ' ' + MODELO_TXT + ' ' + HTML_VISTA);

    expect(html).toContain("$this->session->userdata('empr_id')");
    expect(html).toContain("$this->session->userdata('email')");
    expect(html).toContain('Resultado ·');
    expect(html).toContain('<th>Fila</th><th>Nivel</th><th>Mensaje</th>');
    expect(html).toContain('Todavía no hay cargas.');
    expect(html).toContain('Cada carga queda guardada con su detalle.');
    expect(html).toContain('data-testid="adm-cargas-resultado-exportar"');
  });

  test('el controlador arma la pantalla con el catálogo y las librerías de las Tareas 6 y 7', () => {
    const control = plano(CONTROL);
    const modelo = plano(MODELO_TXT);
    const asset = plano(ASSET);

    for (const metodo of ['cargas', 'carga_plantilla', 'carga_procesar', 'carga_exportar']) {
      expect(control).toContain(`public function ${metodo}()`);
    }

    expect(control).toContain("load->view(ADM.'portal_cargas'");
    expect(control).toContain("$this->load->model(ADM.'Cargas', 'cargas_model')");
    expect(control).toContain("$this->load->library('carga_masiva')");
    expect(control).toContain("$this->load->library('carga_usuarios')");
    expect(control).toContain("$this->load->library('carga_asset')");
    expect(control).toContain("$this->input->post('entidad')");
    expect(control).toContain("$_FILES['archivo']");
    expect(control).toContain('limpiar(');
    expect(control).toContain('Elegí qué vas a cargar.');
    expect(control).toContain('Esa entidad no se puede cargar.');
    expect(plano(MASIVA)).toContain('public function generar_xlsx');
    expect(plano(MASIVA)).toContain('Elegí el archivo que vas a cargar.');

    expect(modelo).toContain("REST_ADM.'/cargas/entidades'");
    expect(modelo).toContain("REST_ADM.'/empresa/'.(int) $empr_id.'/cargas'");
    expect(modelo).toContain("'/carga/'.(int) $carga_id");
    expect(modelo).toContain("REST_ADM.'/carga?'");
    expect(modelo).toContain("REST_ADM.'/carga/resultado?'");
    expect(modelo).toContain("REST_ADM.'/empresa/'.(int) $empr_id.'/vinculo-asset'");
    expect(modelo).toContain('Mantenimiento Equipos');
    expect(asset).toContain('empr_id_mysql');
  });

  test('no acepta un procedimiento del navegador ni consulta la base directo', () => {
    const control = plano(CONTROL).toLowerCase();
    const modelo = plano(MODELO_TXT).toLowerCase();
    const asset = plano(ASSET).toLowerCase();

    expect(control).not.toContain("input->post('procedimiento')");
    expect(control).not.toContain("input->get('procedimiento')");
    expect(control).not.toContain('stored_procedure');
    expect(control).not.toContain('$this->db');
    expect(modelo).not.toContain('$this->db');
    expect(modelo).not.toContain('load->database');
    expect(asset).not.toContain('$this->db');
    expect(asset).not.toContain('load->database');
  });
});

test.describe('@adm @ADM-UC-230 @ADM-UC-231 @ADM-UC-232 @ADM-UC-233 Cargas masivas: render real (Tarea 8)', () => {
  test('la vista se renderiza con catálogo, historial y resultado', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const html = String(SALIDA.html ?? '');

    expect(html).toContain('data-testid="adm-cargas"');
    expect(html).toContain('value="Usuarios" selected');
    expect(html).toContain('Mantenimiento · Equipos (AssetPlanner)');
    expect(html).toContain('12/12 10:30');
    expect(html).toContain('data-testid="adm-carga-12"');
    expect(html).toContain('tope</span>');
    expect(html).toContain('Resultado · Usuarios · 12/12 10:30');
    expect(html).toContain('2 ok · 2 con error');
    expect(html).toContain('Tope del plan: no hay lugar para carga3@doctest.invalid.');
    expect(html).toContain('Descargar plantilla Usuarios.xlsx');
    expect(html).toContain('3 de 5 hoy');
    expect(html).not.toContain('sta.entidades_negocio');
  });

  test('la plantilla de Usuarios es un .xlsx con Correo, Nombre, Apellido y Rol', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    expect(SALIDA.xlsx_ok).toBe(true);
    expect(SALIDA.xlsx_encabezado).toEqual(['Correo', 'Nombre', 'Apellido', 'Rol']);
  });

  test('AssetPlanner mapea el encabezado por nombre y arma el lote con los separadores del DataService', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const asset = SALIDA.asset as Record<string, any>;

    expect(asset.ok).toBe(true);
    expect(asset.filas_bien).toBe(2);
    expect(asset.carga_id).toBe(99);
    expect(asset.empr_id_mysql).toBe(17);
    expect(asset.lote).toBe(
      ['ART-1', 'UN', 'Tuerca'].join(String.fromCharCode(31)) +
        String.fromCharCode(30) +
        ['ART-2', 'L', 'Caño'].join(String.fromCharCode(31)),
    );
  });
});

test.describe('@adm @ADM-UC-230 Pantalla Cargas masivas: sesión real', () => {
  test('@smoke el administrador abre la pantalla y ve el menú y el formulario', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);

    await cargas.abrir();

    await expect(cargas.raiz).toBeVisible();
    await expect(cargas.titulo).toBeVisible();
    await expect(cargas.descripcion).toContainText('Mismo circuito de hoy, con historial.');
    await expect(cargas.menuCargas).toBeVisible();
    await expect(cargas.entidad).toBeVisible();
    await expect(cargas.archivo).toBeVisible();
    await expect(cargas.procesar).toBeVisible();

    // Con el DataService desplegado hay catálogo; sin desplegar, la pantalla
    // avisa y no deja procesar. Las dos cosas son válidas para esta tarea.
    const errorEntidades = paginaEmpresa1.locator('[data-testid="adm-cargas-error"]');
    if ((await errorEntidades.count()) > 0) {
      await expect(errorEntidades).toContainText(
        'No pudimos cargar las entidades. Probá de nuevo en un rato.',
      );
      await expect(cargas.procesar).toBeDisabled();
    } else {
      const opciones = await cargas.entidad.locator('option').allTextContents();
      expect(opciones.join(' · ')).toContain('Usuarios');
    }
  });
});
