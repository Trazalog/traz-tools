/**
 * Caso de uso: ADM-UC-191 — Avisarle al administrador que me interesa una funcionalidad
 * Catálogo: catalogo/adm/ADM-UC-191.yaml (estado: validado)
 *
 * El botón "👍 Me interesa" llama a POST /interes. El interés queda guardado y,
 * si la persona vuelve a la vista, ve "Ya avisaste el <fecha>" con el botón apagado.
 *
 * La prueba de "dos toques a la vez" no va por navegador: se hace con pedidos
 * directos al recurso y está documentada en el plan de REQ-012 (Tarea 4); acá se
 * comprueba el comportamiento visible después de avisar.
 */

import { expect, test } from '../../fixtures/auth.ts';
import type { Page } from '@playwright/test';
import { urlPortal } from '../../pages/adm/PortalPage.ts';
import { PresentacionPage, urlInteres } from '../../pages/adm/PresentacionPage.ts';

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

test.describe('@adm @ADM-UC-191 Avisar que me interesa una funcionalidad', () => {
  test('tocar "Me interesa" guarda el aviso y apaga el botón', async ({ paginaEmpresa1 }) => {
    const otro = await primeraDeOtroPlan(paginaEmpresa1);
    if (!otro) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    await otro.fila.click();
    const pagina = new PresentacionPage(paginaEmpresa1);
    await expect(pagina.interes).toBeVisible();

    await pagina.interes.click();

    await expect(pagina.yaAviso).toContainText(/Ya avisaste( el \d{2}\/\d{2})?\./);
    await expect(pagina.interes).toBeDisabled();
  });

  test('al volver a la vista muestra la fecha del aviso', async ({ paginaEmpresa1 }) => {
    const otro = await primeraDeOtroPlan(paginaEmpresa1);
    if (!otro) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    await otro.fila.click();
    const pagina = new PresentacionPage(paginaEmpresa1);
    await pagina.interes.click();
    await expect(pagina.interes).toBeDisabled();

    await paginaEmpresa1.reload();

    await expect(pagina.yaAviso).toContainText(/Ya avisaste el \d{2}\/\d{2}\./);
    await expect(pagina.interes).toBeDisabled();
  });

  test('no acepta el aviso de una funcionalidad que ya está en el plan', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));
    const fila = paginaEmpresa1.locator('tbody[data-grupo="activa"] tr[data-modulo]').first();
    if ((await fila.count()) === 0) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades activas para probar el rechazo.');
      return;
    }

    const modulo = (await fila.getAttribute('data-modulo')) ?? '';
    const opcion = (await fila.getAttribute('data-opcion')) ?? '';
    const pagina = new PresentacionPage(paginaEmpresa1);
    const respuesta = await pagina.enviarInteres(modulo, opcion);
    const cuerpo = (await respuesta.json()) as { ok?: boolean; error?: string };

    expect(respuesta.status()).toBe(200);
    expect(cuerpo.ok).toBe(false);
    expect(cuerpo.error).toBe('no_corresponde');
  });

  test('sin sesión el POST de "Me interesa" no se acepta', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const respuesta = await contexto.request.post(urlInteres(), {
      form: { adm_token: 'x', modulo: 'ALM', opcion: 'entrega_abm' },
      headers: { 'X-Requested-With': 'XMLHttpRequest' },
    });

    expect(respuesta.status()).toBe(401);

    await contexto.close();
  });
});
