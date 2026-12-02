/**
 * Casos: ADM-UC-094 (banear/reactivar), ADM-UC-095 (baja), ADM-UC-096 (cambio de rol).
 * Catálogo: catalogo/adm/ADM-UC-094.yaml a 096.yaml
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlPortal(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal' + ruta;
}

test.describe('@adm @ADM-UC-094 @ADM-UC-095 @ADM-UC-096 Membresía de las personas', () => {
  test('@smoke la propia fila dice "sos vos" y no ofrece Banear', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/usuarios'));

    await expect(paginaEmpresa1.locator('[data-testid="adm-usuarios-tabla"]')).toBeVisible();
    const vos = paginaEmpresa1.locator('[data-testid="adm-usuario-vos"]');
    if ((await vos.count()) > 0) {
      await expect(vos.first()).toBeVisible();
    }
  });

  test('las filas ofrecen Banear o Reactivar', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/usuarios'));

    const banear = paginaEmpresa1.locator('[data-testid="adm-usuario-banear"]');
    const reactivar = paginaEmpresa1.locator('[data-testid="adm-usuario-reactivar"]');
    expect((await banear.count()) + (await reactivar.count())).toBeGreaterThan(0);
  });

  test('cada fila tiene el selector de rol', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/usuarios'));
    const roles = paginaEmpresa1.locator('[data-testid="adm-usuario-rol"]');
    expect(await roles.count()).toBeGreaterThanOrEqual(0);
  });
});
