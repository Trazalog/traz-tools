/**
 * Casos: ADM-UC-113 (cambio de plan y vencimiento), ADM-UC-114 (suspender/reactivar),
 * ADM-UC-115 (baja y recuperación) y ADM-UC-116 (proceso diario de vencimiento).
 * Catálogo: catalogo/adm/ADM-UC-113.yaml a 116.yaml
 */

import { type Page } from '@playwright/test';

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlConsola(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/consola' + ruta;
}

async function abrirPrimeraFicha(pagina: Page): Promise<void> {
  await pagina.goto(urlConsola('/empresas'));
  await pagina.locator('[data-testid^="adm-empresa-ficha-"]').first().click();
  await expect(pagina.locator('[data-testid="adm-consola-empresa"]')).toBeVisible();
}

test.describe('@adm @ADM-UC-113 @ADM-UC-114 @ADM-UC-115 @ADM-UC-116 Plan, estado y vencimiento', () => {
  test('la ficha ofrece cambiar el plan', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await abrirPrimeraFicha(pagina);

    await expect(pagina.locator('[data-testid="adm-empresa-cambiar-plan"]')).toBeVisible();
  });

  test('el modal de plan tiene el selector de planes', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await abrirPrimeraFicha(pagina);

    await pagina.locator('[data-testid="adm-empresa-cambiar-plan"]').click();
    await expect(pagina.locator('[data-testid="adm-empresa-plan-modal"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-empresa-plan-select"]')).toBeVisible();
  });

  test('la ficha ofrece suspender o reactivar', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await abrirPrimeraFicha(pagina);

    const suspender = pagina.locator('[data-testid="adm-empresa-suspender"]');
    const reactivar = pagina.locator('[data-testid="adm-empresa-reactivar"]');
    await expect(suspender.or(reactivar)).toBeVisible();
  });

  test('la ficha ofrece dar de baja', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await abrirPrimeraFicha(pagina);

    await expect(pagina.locator('[data-testid="adm-empresa-baja"]')).toBeVisible();
  });

  test('el listado tiene el filtro Dadas de baja', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/empresas'));

    await expect(pagina.getByRole('button', { name: /Dadas de baja/i })).toBeVisible();
  });
});
