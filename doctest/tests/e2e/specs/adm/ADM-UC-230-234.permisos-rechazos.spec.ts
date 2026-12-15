/**
 * Casos: ADM-UC-234 (entidad fuera del catálogo, no administrador y envío
 * falsificado) y el flujo "usuario que no es administrador" de ADM-UC-230.
 * Catálogo: catalogo/adm/ADM-UC-234.yaml y ADM-UC-230.yaml
 *
 * Tarea 9 del plan REQ-014: el módulo valida la entidad ANTES de preparar el
 * archivo y de llamar a POST /carga, para que el rechazo quede en el log con el
 * correo. El controlador base de REQ-002 ya corta al no administrador y a los
 * envíos sin código de seguridad; acá se comprueba que Cargas masivas quede
 * alcanzada por ese control y que los mensajes sean los del requerimiento.
 *
 * La función de base y el recurso POST /carga ya tienen sus pruebas de
 * contrato en las Tareas 2 y 4. Esta tarea prueba el lado del módulo.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect } from '@playwright/test';

import { test } from '../../fixtures/auth.ts';
import { sesionDeRol } from '../../fixtures/roles-alm.ts';
import { CargasPage, urlCargaProcesar } from '../../pages/adm/CargasPage.ts';
import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const MODULO = `${RAIZ}/application/modules/traz-comp-adm`;
const VISTA_SIN_PERMISO = `${MODULO}/views/errores/sin_permiso.php`;
const VISTA_ENVIO_RECHAZADO = `${MODULO}/views/errores/envio_rechazado.php`;

const CONTROL = leerModulo('controllers/Portal.php');
const BASE_TXT = leerModulo('core/ADM_Controller.php');

/** Texto con espacios colapsados, para comparar código sin formateo. */
function plano(texto: string): string {
  return texto.replace(/\s+/g, ' ').trim();
}

/** Cuerpo de un método público del controlador, hasta el próximo método. */
function metodo(fuente: string, nombre: string): string {
  const inicio = fuente.indexOf(`public function ${nombre}(`);
  expect(inicio, `no está el método ${nombre}()`).toBeGreaterThan(-1);

  const fin = fuente.indexOf('public function ', inicio + 1);

  return fuente.slice(inicio, fin === -1 ? undefined : fin);
}

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee su controlador.');

test.describe('@adm @ADM-UC-234 @ADM-UC-230 Tarea 9 · Permisos y rechazos', () => {
  test('la entidad se valida contra el catálogo ANTES de preparar el archivo y de cargar', () => {
    const cuerpo = plano(metodo(CONTROL, 'carga_procesar'));

    const catalogo = cuerpo.indexOf("$this->cargas_model->entidades()");
    const rechazo = cuerpo.indexOf('Esa entidad no se puede cargar.');
    const preparar = cuerpo.indexOf('$this->carga_masiva->preparar(');
    const ejecutar = cuerpo.indexOf('->ejecutar_tools(');

    expect(catalogo).toBeGreaterThan(-1);
    expect(rechazo).toBeGreaterThan(catalogo);
    expect(preparar).toBeGreaterThan(rechazo);
    expect(ejecutar).toBeGreaterThan(preparar);
  });

  test('el rechazo queda en el log del módulo con el correo y la entidad, sin datos de filas', () => {
    const cuerpo = plano(metodo(CONTROL, 'carga_procesar'));
    const desde = cuerpo.indexOf("log_message('DEBUG'", cuerpo.indexOf('$es_usuarios'));
    const hasta = cuerpo.indexOf('$this->volver_a_cargas(', desde);
    const log = cuerpo.slice(desde, hasta);

    expect(desde).toBeGreaterThan(-1);
    expect(log).toContain('entidad desconocida');
    expect(log).toContain('$email');
    expect(log).toContain('$entidad');
    expect(log).toContain('empr');
  });

  test('el procedimiento nunca se toma del navegador y la empresa sale de la sesión', () => {
    const cuerpo = plano(metodo(CONTROL, 'carga_procesar'));

    expect(cuerpo).not.toContain("input->post('procedimiento')");
    expect(cuerpo).not.toContain("input->get('procedimiento')");
    expect(cuerpo).toContain("$this->session->userdata('empr_id')");
    expect(cuerpo).toContain("$this->session->userdata('email')");
    // A la carga de Tools solo le llega el nombre que salió del catálogo.
    expect(cuerpo).toContain('$item->nombre, $preparado');
  });

  test('el controlador base corta al no administrador y al envío sin código, en ese orden', () => {
    const base = plano(BASE_TXT);

    const sesion = base.indexOf('if ( ! $this->hay_sesion())');
    const permiso = base.indexOf('if ( ! $this->tiene_permiso())');
    const codigo = base.indexOf('if ( ! $this->es_lectura() && ! $this->token_valido())');
    const ejecuta = base.indexOf('call_user_func_array');

    expect(sesion).toBeGreaterThan(-1);
    expect(permiso).toBeGreaterThan(sesion);
    expect(codigo).toBeGreaterThan(permiso);
    expect(ejecuta).toBeGreaterThan(codigo);

    expect(base).toContain("$this->session->userdata('adm_token')");
    expect(base).toContain("hash_equals");
    expect(plano(CONTROL)).toContain("protected $permiso = 'administrador';");
  });

  test('los mensajes de la tabla del requerimiento son los que ve la persona', () => {
    const sinPermiso = plano(readFileSync(VISTA_SIN_PERMISO, 'utf8'));
    const vencida = plano(readFileSync(VISTA_ENVIO_RECHAZADO, 'utf8'));

    expect(sinPermiso).toContain('No tenés permiso para entrar a esta pantalla.');
    expect(sinPermiso).toContain('data-testid="adm-sin-permiso"');
    expect(vencida).toContain('La página venció. Volvé a cargarla e intentá de nuevo.');
    expect(vencida).toContain('data-testid="adm-envio-rechazado"');
    expect(vencida).toContain('Por seguridad no se guardó nada.');
  });

  test('Cargas masivas pide administrador y publica el código de seguridad', () => {
    const vista = plano(readFileSync(`${MODULO}/views/portal_cargas.php`, 'utf8'));

    expect(plano(CONTROL)).toContain("protected $permiso = 'administrador';");
    expect(vista).toContain('name="adm_token"');
    expect(vista).toContain('meta name="adm-token"');
  });
});

test.describe('@adm @ADM-UC-234 @ADM-UC-230 Tarea 9 · Permisos y rechazos (pantalla real)', () => {
  test('una persona que no es administradora no entra a Cargas masivas', async ({ browser }) => {
    const pagina = await sesionDeRol(browser, 'almacen');
    const cargas = new CargasPage(pagina);

    const respuesta = await cargas.abrir();

    expect(respuesta?.status()).toBe(403);
    await expect(cargas.sinPermiso).toBeVisible();
    await expect(cargas.sinPermiso).toContainText('No tenés permiso para entrar a esta pantalla.');
    await expect(cargas.raiz).toHaveCount(0);
    await expect(cargas.procesar).toHaveCount(0);

    await pagina.context().close();
  });

  test('un envío sin el código de seguridad no procesa nada', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();

    const respuesta = await paginaEmpresa1.request.post(urlCargaProcesar(), {
      form: { entidad: 'Usuarios' },
    });

    expect(respuesta.status()).toBe(403);
    const cuerpo = await respuesta.text();
    expect(cuerpo).toContain('La página venció. Volvé a cargarla e intentá de nuevo.');
    expect(cuerpo).toContain('adm-envio-rechazado');
  });

  test('un procedimiento inventado se rechaza en el módulo y no agrega historial', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();

    // Sin el catálogo desplegado no se puede distinguir "entidad desconocida"
    // de "servicio caído"; el caso queda cubierto por las pruebas de contrato
    // de la Tarea 3 y por la corrida funcional de la Tarea 10.
    const errorEntidades = paginaEmpresa1
      .locator('[data-testid="adm-cargas-error"]')
      .filter({ hasText: 'No pudimos cargar las entidades.' });
    if ((await errorEntidades.count()) > 0) {
      test.skip(true, 'ADMDataService no está desplegado: no hay catálogo para comparar la entidad');
      return;
    }

    const token = await cargas.token();
    expect(token, 'la pantalla tiene que publicar el código de seguridad').not.toBe('');

    const filasAntes = await cargas.filasHistorial.count();

    const respuesta = await cargas.enviar(
      { entidad: 'sta.cualquier_cosa', adm_token: token },
      false,
    );

    // El controlador redirige a la pantalla con el mensaje del requerimiento.
    // El envío es POST: la redirección después del envío es 303.
    expect([302, 303]).toContain(respuesta.status());
    expect(respuesta.headers()['location']).toContain('/traz-comp-adm/portal/cargas');

    await cargas.abrir();

    const error = paginaEmpresa1
      .locator('[data-testid="adm-cargas-error"]')
      .filter({ hasText: 'Esa entidad no se puede cargar.' });
    await expect(error).toBeVisible();
    expect(await cargas.filasHistorial.count()).toBe(filasAntes);
    await expect(cargas.ok).toHaveCount(0);
  });
});
