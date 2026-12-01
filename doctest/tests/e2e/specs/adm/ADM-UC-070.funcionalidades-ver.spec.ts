/**
 * Caso de uso: ADM-UC-070 — Ver qué funcionalidades tiene la empresa
 * Catálogo: catalogo/adm/ADM-UC-070.yaml
 *
 * Portal → Funcionalidades: los tres grupos (✅ activas, 💤 sin activar, 💎 de otros
 * planes) y el plan en la cabecera.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlPortal(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal' + ruta;
}

test.describe('@adm @ADM-UC-070 Ver qué funcionalidades tiene la empresa', () => {
  test('@smoke el administrador ve los tres grupos y el plan', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));

    await expect(paginaEmpresa1.locator('[data-testid="adm-funcionalidades"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-portal-plan"]')).toContainText('Plan');

    await expect(paginaEmpresa1.locator('[data-testid="adm-func-activas"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-func-sin-activar"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-func-otros-planes"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-func-ayuda"]')).toBeVisible();
  });

  test('las de otros planes no tienen interruptor', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));

    const otros = paginaEmpresa1.locator('[data-testid="adm-func-otros-planes"] tr[data-modulo]');
    if ((await otros.count()) > 0) {
      await expect(otros.first().locator('.switch')).toHaveCount(0);
      await expect(otros.first().locator('[data-testid^="adm-func-plan-"]')).toBeVisible();
    }
  });

  test('sin sesión, el Portal manda al ingreso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();
    await pagina.goto(urlPortal('/funcionalidades'));
    await expect(pagina).toHaveURL(/main\/login/);
    await contexto.close();
  });
});
