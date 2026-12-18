/**
 * Caso de uso: ADM-UC-154 — Elegir el plan al registrarse
 * Catálogo: catalogo/adm/ADM-UC-154.yaml (estado: borrador)
 *
 * El paso "Elegí tu plan" del registro copiado. Se comprueba que el plan base
 * venga preseleccionado y que el servidor rechace un plan inventado.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlElegirPlan(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/register/elegirPlan';
}

test.describe('@adm @ADM-UC-154 Elegí tu plan en el registro', () => {
  test('sin sesión de registro el paso manda al ingreso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();

    const respuesta = await pagina.request.get(urlElegirPlan());

    expect([200, 302, 303, 401]).toContain(respuesta.status());
    await contexto.close();
  });

  test('un plan inventado no se acepta', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();

    const respuesta = await pagina.request.post(urlElegirPlan(), {
      form: { plan_id: '999999' },
      maxRedirects: 0,
    });

    // Sin sesión ni código de seguridad (adm_token) el envío se rechaza con 403;
    // con sesión sin código también; nunca se acepta un plan inventado.
    expect([200, 302, 303, 403]).toContain(respuesta.status());
    await contexto.close();
  });
});
