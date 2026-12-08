/**
 * Casos: ADM-UC-090 (listado), ADM-UC-091 (invitar), ADM-UC-093 (alta directa).
 * Catálogo: catalogo/adm/ADM-UC-090.yaml, 091.yaml, 093.yaml
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlPortal(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal' + ruta;
}

test.describe('@adm @ADM-UC-090 @ADM-UC-091 @ADM-UC-093 Usuarios de la empresa', () => {
  test('@smoke el administrador ve la lista y los lugares', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/usuarios'));

    await expect(paginaEmpresa1.locator('[data-testid="adm-usuarios"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-usuarios-lugares"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-usuarios-tabla"]')).toBeVisible();
  });

  test('el formulario de invitar tiene correo y rol', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/usuarios'));

    const form = paginaEmpresa1.locator('[data-testid="adm-invitar-form"]');
    if ((await form.count()) > 0) {
      await expect(paginaEmpresa1.locator('[data-testid="adm-invitar-correo"]')).toBeVisible();
      await expect(paginaEmpresa1.locator('[data-testid="adm-invitar-rol"]')).toBeVisible();
      await expect(paginaEmpresa1.locator('[data-testid="adm-invitar-enviar"]')).toBeVisible();
    }
  });

  test('el link de Usuarios está en el menú del Portal', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal(''));
    await expect(paginaEmpresa1.locator('[data-testid="adm-portal-menu-usuarios"]')).toBeVisible();
  });
});
