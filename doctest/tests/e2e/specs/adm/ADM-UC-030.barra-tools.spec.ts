/**
 * Caso de uso: ADM-UC-030 — Llegar al Portal y a la Consola desde la barra de Tools
 * Catálogo: catalogo/adm/ADM-UC-030.yaml
 *
 * Depende del ADMDataService desplegado (el Contexto lo consulta) y de los usuarios de
 * prueba del caso: un administrador de la empresa, un no-admin y un superusuario con la
 * marca en el ambiente de test.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { BarraToolsPage } from '../../pages/adm/BarraToolsPage.ts';
import { credencialesNoAdmin, sesionConCredenciales, sesionSuperusuario } from '../../helpers/sesion.ts';

test.describe('@adm @ADM-UC-030 Llegar al Portal y a la Consola desde la barra de Tools', () => {
  test('el administrador de la empresa ve "Mi empresa" en el tablero', async ({ paginaEmpresa1 }) => {
    const barra = new BarraToolsPage(paginaEmpresa1);
    await barra.abrirTablero();
    await expect(barra.miEmpresa).toBeVisible();
  });

  test('"Mi empresa" lleva al Portal de la empresa', async ({ paginaEmpresa1 }) => {
    const barra = new BarraToolsPage(paginaEmpresa1);
    await barra.abrirTablero();
    await expect(barra.miEmpresa).toHaveAttribute('href', /traz-comp-adm\/portal/);

    await barra.miEmpresa.click();
    await expect(paginaEmpresa1).toHaveURL(/\/traz-comp-adm\/portal/);
    await expect(paginaEmpresa1.locator('[data-testid="adm-portal"]')).toBeVisible();
  });

  test('un usuario sin rol de administrador no ve los botones', async ({ browser }) => {
    const pagina = await sesionConCredenciales(browser, credencialesNoAdmin());
    try {
      const barra = new BarraToolsPage(pagina);
      await barra.abrirTablero();
      await expect(barra.miEmpresa).toHaveCount(0);
      await expect(barra.consola).toHaveCount(0);
    } finally {
      await pagina.context().close();
    }
  });

  test('un superusuario ve "Consola"', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    try {
      const barra = new BarraToolsPage(pagina);
      await barra.abrirTablero();
      await expect(barra.consola).toBeVisible();
      await barra.consola.click();
      await expect(pagina).toHaveURL(/\/traz-comp-adm\/consola/);
      await expect(pagina.locator('[data-testid="adm-consola"]')).toBeVisible();
    } finally {
      await pagina.context().close();
    }
  });
});
