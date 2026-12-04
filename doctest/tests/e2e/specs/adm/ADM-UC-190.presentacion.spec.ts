/**
 * Caso de uso: ADM-UC-190 — Ver qué trae una funcionalidad de otro plan
 * Catálogo: catalogo/adm/ADM-UC-190.yaml (estado: validado)
 *
 * La fila 💎 de Funcionalidades del Portal abre la vista de presentación como
 * página del Portal: tarjeta con el plan que la incluye, texto de presentación,
 * fondo de relleno y "👍 Me interesa" (más "Ver planes" para el administrador).
 *
 * Las pruebas que dependen de datos (que la empresa tenga una funcionalidad de
 * otro plan) se saltean con un mensaje claro si el fixture no los trae.
 */

import { expect, test } from '../../fixtures/auth.ts';
import type { Page } from '@playwright/test';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { urlPortal } from '../../pages/adm/PortalPage.ts';
import { PresentacionPage, urlPresentacion } from '../../pages/adm/PresentacionPage.ts';

/** Primera fila 💎 de Funcionalidades del Portal, o null si no hay. */
async function primeraDeOtroPlan(page: Page) {
  await page.goto(urlPortal('/funcionalidades'));

  const fila = page.locator('tbody[data-grupo="otros"] tr[data-href]').first();
  if ((await fila.count()) === 0) {
    return null;
  }

  return {
    fila,
    modulo: (await fila.getAttribute('data-modulo')) ?? '',
    opcion: (await fila.getAttribute('data-opcion')) ?? '',
  };
}

test.describe('@adm @ADM-UC-190 Vista de presentación de otro plan', () => {
  test('la fila 💎 del Portal abre la vista como página completa', async ({ paginaEmpresa1 }) => {
    const otro = await primeraDeOtroPlan(paginaEmpresa1);
    if (!otro) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    await otro.fila.click();

    const pagina = new PresentacionPage(paginaEmpresa1);
    await expect(paginaEmpresa1).toHaveURL(/\/traz-comp-adm\/presentacion\//);
    await expect(pagina.paginaCompleta).toBeVisible();
    await expect(pagina.tarjeta).toBeVisible();
    await expect(pagina.fondo).toBeVisible();
    await expect(pagina.interes).toBeVisible();
    await expect(pagina.interes).toContainText('Me interesa');
    await expect(pagina.verPlanes).toBeVisible();
  });

  test('la tarjeta muestra el plan que incluye la funcionalidad', async ({ paginaEmpresa1 }) => {
    const otro = await primeraDeOtroPlan(paginaEmpresa1);
    if (!otro) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    const pagina = new PresentacionPage(paginaEmpresa1);
    await pagina.abrirVista(otro.modulo, otro.opcion, 'portal');

    const texto = (await pagina.tarjeta.innerText()).replace(/\s+/g, ' ');
    expect(texto).toMatch(/No está en tu plan .+ · está incluido en el plan .+/);
  });

  test('el fondo de relleno no muestra datos reales de la empresa', async ({ paginaEmpresa1 }) => {
    const otro = await primeraDeOtroPlan(paginaEmpresa1);
    if (!otro) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    const pagina = new PresentacionPage(paginaEmpresa1);
    await pagina.abrirVista(otro.modulo, otro.opcion);

    await expect(pagina.fondo).toBeVisible();
    await expect(pagina.fondo).toHaveAttribute('aria-hidden', 'true');
    const texto = await pagina.fondo.innerText();
    expect(texto).toContain('00');
    expect(texto).not.toContain('MinTest');
  });

  test('una funcionalidad que ya está en el plan muestra "Abrir"', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));
    const fila = paginaEmpresa1.locator('tbody[data-grupo="activa"] tr[data-modulo]').first();
    if ((await fila.count()) === 0) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades activas para abrir.');
      return;
    }

    const modulo = (await fila.getAttribute('data-modulo')) ?? '';
    const opcion = (await fila.getAttribute('data-opcion')) ?? '';
    const pagina = new PresentacionPage(paginaEmpresa1);
    await pagina.abrirVista(modulo, opcion);

    await expect(pagina.visible).toBeVisible();
    await expect(pagina.visible).toContainText('Esta funcionalidad ya está en tu plan.');
    await expect(pagina.abrirBoton).toBeVisible();
  });

  test('una opción inexistente responde "Esta página no está disponible."', async ({ paginaEmpresa1 }) => {
    const respuesta = await paginaEmpresa1.goto(urlPresentacion('NOEXISTE', 'no_existe'));
    const pagina = new PresentacionPage(paginaEmpresa1);

    expect(respuesta?.status()).toBe(404);
    await expect(pagina.noDisponible).toBeVisible();
    await expect(pagina.raiz).toHaveAttribute('data-estado', 'no_disponible');
  });

  test('sin sesión la vista manda al ingreso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();
    const respuesta = await pagina.goto(urlPresentacion('ALM', 'entrega_abm'));

    expect([200, 302, 303, 401]).toContain(respuesta?.status());
    expect(pagina.url()).toMatch(/main\/login/i);

    await contexto.close();
  });

  test('la opción sombreada del menú de Tools navega a la vista', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(requerirUrlDeApp('tools'));

    const opcion = paginaEmpresa1.locator('[data-testid="adm-tools-menu-otro-plan"]').first();
    if ((await opcion.count()) === 0) {
      test.skip(true, 'El menú de Tools no está resuelto para esta persona o la variable está apagada.');
      return;
    }

    const onclick = (await opcion.getAttribute('onclick')) ?? '';
    expect(onclick).toContain('linkTo(');
    expect(onclick).not.toContain('return false');
  });
});
