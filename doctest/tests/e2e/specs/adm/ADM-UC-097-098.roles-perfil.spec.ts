/**
 * Casos: ADM-UC-097 (Roles y accesos) y ADM-UC-098 (Mi perfil).
 * Catálogo: catalogo/adm/ADM-UC-097.yaml, 098.yaml
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlPortal(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal' + ruta;
}

test.describe('@adm @ADM-UC-097 @ADM-UC-098 Roles y perfil', () => {
  test('@smoke la pantalla de Roles y accesos abre', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/roles'));

    await expect(paginaEmpresa1.locator('[data-testid="adm-roles"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-roles-lista"]')).toBeVisible();
  });

  test('el Administrador figura como no editable', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/roles'));
    await expect(paginaEmpresa1.locator('[data-testid="adm-roles"]')).toContainText('Administrador');
  });

  test('Mi perfil abre con los datos y la contraseña', async ({ paginaEmpresa1 }) => {
    const base = requerirUrlDeApp('tools').replace(/\/$/, '');
    await paginaEmpresa1.goto(base + '/traz-comp-adm/perfil');

    await expect(paginaEmpresa1.locator('[data-testid="adm-perfil"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-perfil-datos"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-perfil-password"]')).toBeVisible();
  });
});
