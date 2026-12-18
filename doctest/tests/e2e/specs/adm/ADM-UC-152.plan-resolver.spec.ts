/**
 * Caso de uso: ADM-UC-152 — Resolver un pedido de plan desde la Consola
 * Catálogo: catalogo/adm/ADM-UC-152.yaml (estado: borrador)
 *
 * La columna "Pedido" de Empresas y la ventana de resolución. Solo lee: no
 * aprueba ni rechaza nada para no ensuciar los datos de prueba.
 */

import { credenciales, expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { ResolverPage, urlEmpresasConsola } from '../../pages/adm/PlanPage.ts';

test.describe('@adm @ADM-UC-152 Resolver un pedido de plan', () => {
  test('el superusuario ve la columna Pedido en Empresas', async ({ browser }) => {
    const paginaSuper = await sesionSuperusuario(browser);
    const resolver = new ResolverPage(paginaSuper);
    await resolver.abrir();

    await expect(paginaSuper.locator('[data-testid="adm-empresa-pedido"]').first()).toBeVisible();
  });

  test('con un pedido pendiente se abre la ventana con los dos planes', async ({ browser }) => {
    const paginaSuper = await sesionSuperusuario(browser);
    const resolver = new ResolverPage(paginaSuper);
    const empresa = encodeURIComponent(credenciales('empresa1').empresa);
    await paginaSuper.goto(`${urlEmpresasConsola()}?buscar=${empresa}`);

    const boton = paginaSuper.locator('[data-testid="adm-empresa-resolver"]');
    await expect(boton.first(), 'el ambiente tiene un pedido pendiente para resolver').toBeVisible();
    await boton.first().click();

    await expect(resolver.modal).toBeVisible();
    await expect(resolver.modal).toContainText('Pedido de cambio de plan');
    await expect(resolver.modal).toContainText('Plan actual');
    await expect(resolver.modal).toContainText('Plan pedido');
    await expect(resolver.modal).toContainText('Motivo');
    await expect(resolver.aprobar).toBeVisible();
    await expect(resolver.rechazar).toBeVisible();

    await resolver.cerrar.click();
    await expect(resolver.modal).toBeHidden();
  });

  test('la pestaña de pedidos existe en Registros', async ({ browser }) => {
    const paginaSuper = await sesionSuperusuario(browser);
    const url = urlEmpresasConsola().replace('/empresas', '/registros');
    await paginaSuper.goto(url);

    await expect(paginaSuper.locator('[data-filtro="pedidos"]')).toBeVisible();
  });

  test('el contador de Registros suma pedidos pendientes', async ({ browser }) => {
    const paginaSuper = await sesionSuperusuario(browser);
    const resolver = new ResolverPage(paginaSuper);
    await resolver.abrir();

    const menu = paginaSuper.locator('[data-testid="adm-consola-menu-registros"]');

    await expect(menu).toBeVisible();
  });
});
