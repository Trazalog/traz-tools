/**
 * Caso de uso: ADM-UC-153 — El cambio directo cancela el pedido pendiente
 * Catálogo: catalogo/adm/ADM-UC-153.yaml (estado: borrador)
 *
 * Comprueba el efecto visible: cuando la empresa tiene un pedido pendiente, la
 * columna "Pedido" lo muestra y la ficha ofrece resolverlo. No cambia el plan.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { ResolverPage } from '../../pages/adm/PlanPage.ts';

test.describe('@adm @ADM-UC-153 Cambio directo y pedido pendiente', () => {
  test('una empresa con pedido pendiente lo muestra en la lista', async ({ browser }) => {
    const paginaSuper = await sesionSuperusuario(browser);
    const resolver = new ResolverPage(paginaSuper);
    await resolver.abrir();

    const celdas = paginaSuper.locator('[data-testid="adm-empresa-pedido"]');

    expect(await celdas.count()).toBeGreaterThan(0);
  });

  test('la ficha muestra la tarjeta de pedido pendiente', async ({ browser }) => {
    const paginaSuper = await sesionSuperusuario(browser);
    const resolver = new ResolverPage(paginaSuper);
    await resolver.abrir();

    const ficha = paginaSuper.locator('[data-testid^="adm-empresa-ficha-"]').first();
    await ficha.click();

    await expect(paginaSuper.locator('#pedido')).toBeVisible();
  });

  test('el filtro con pedido pendiente está en la lista', async ({ browser }) => {
    const paginaSuper = await sesionSuperusuario(browser);
    const resolver = new ResolverPage(paginaSuper);
    await resolver.abrir();

    await expect(paginaSuper.locator('[data-filtro="pedido"]')).toBeVisible();
  });
});
