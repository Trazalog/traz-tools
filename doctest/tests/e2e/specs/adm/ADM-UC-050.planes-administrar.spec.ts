/**
 * Caso de uso: ADM-UC-050 — Administrar los planes de Trazalog
 * Catálogo: catalogo/adm/ADM-UC-050.yaml
 *
 * Pantalla "Consola → Planes": matriz de planes y formulario de nuevo/editar plan.
 * Depende del ADMDataService desplegado y de un usuario de test con la marca de superusuario.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { urlConsola } from '../../pages/adm/ConsolaPage.ts';

test.describe('@adm @ADM-UC-050 Administrar los planes', () => {
  test('@smoke el superusuario ve la matriz de planes', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/planes'));

    await expect(pagina.locator('[data-testid="adm-planes"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-planes-matriz"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-planes-nuevo"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-plan-form"]')).toBeVisible();

    await pagina.context().close();
  });

  test('crea un plan, lo ve en la matriz y lo da de baja', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/planes'));

    const codigo = 'dt_' + Date.now();

    await pagina.locator('[data-testid="adm-planes-nuevo"]').click();
    await pagina.locator('#f_codigo').fill(codigo);
    await pagina.locator('#f_nombre').fill('DocTest Plan');
    await pagina.locator('#f_orden').fill('99');
    await pagina.locator('#f_tope').fill('5');
    await pagina.locator('[data-testid="adm-plan-guardar"]').click();

    const fila = pagina.locator('[data-testid="adm-plan-' + codigo + '"]');
    await expect(fila).toBeVisible({ timeout: 20000 });

    // Dar de baja (no tiene empresas).
    await fila.locator('[data-testid="adm-plan-baja"]').click();
    await pagina.locator('[data-testid="adm-plan-baja-confirmar"]').click();
    await expect(pagina.locator('[data-testid="adm-plan-' + codigo + '"]')).toHaveCount(0, { timeout: 20000 });

    await pagina.context().close();
  });

  test('un administrador de empresa no entra a Planes', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlConsola('/planes'));
    await expect(paginaEmpresa1.locator('[data-testid="adm-sin-permiso"]')).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-planes"]')).toHaveCount(0);
  });
});
