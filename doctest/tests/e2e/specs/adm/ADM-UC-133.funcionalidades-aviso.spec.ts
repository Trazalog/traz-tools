/**
 * Caso de uso: ADM-UC-133 — Apagar una funcionalidad que está en menús
 * Catálogo: catalogo/adm/ADM-UC-133.yaml (estado: borrador)
 *
 * Apagar una funcionalidad que está en un menú muestra el aviso; Cancelar deja
 * el interruptor encendido. Si no hay ninguna que esté en menús, el paso se saltea.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlFuncionalidades(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal/funcionalidades';
}

test.describe('@adm @ADM-UC-133 Aviso en Funcionalidades', () => {
  test('Cancelar el aviso deja la funcionalidad encendida', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlFuncionalidades());

    const activas = paginaEmpresa1.locator('tbody[data-grupo="activa"] tr[data-modulo] .switch.on');
    if ((await activas.count()) === 0) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades activas para apagar');
    }

    const sw = activas.first();
    await sw.click();

    const aviso = paginaEmpresa1.locator('[data-testid="adm-func-aviso-menus"]');
    if (await aviso.isVisible()) {
      await expect(aviso).toContainText('dejará de verse');
      await paginaEmpresa1.locator('[data-testid="adm-func-aviso-cancelar"]').click();
      await expect(aviso).toBeHidden();
      await expect(sw).toHaveClass(/on/);
    }
  });
});
