/**
 * Caso: ADM-UC-092 — Aceptar la invitación con el enlace del correo.
 * Catálogo: catalogo/adm/ADM-UC-092.yaml
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlInvitacion(codigo: string): string {
  return (
    requerirUrlDeApp('tools').replace(/\/$/, '') +
    '/traz-comp-adm/invitacion/aceptar/' + encodeURIComponent(codigo)
  );
}

test.describe('@adm @ADM-UC-092 Aceptar la invitación', () => {
  test('un código inventado no deja activar', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();

    await pagina.goto(urlInvitacion('inventado'));

    await expect(pagina.locator('[data-testid="adm-invitacion"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-invitacion-invalida"]')).toBeVisible();

    await contexto.close();
  });
});
