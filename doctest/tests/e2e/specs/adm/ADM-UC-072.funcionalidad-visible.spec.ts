/**
 * Caso de uso: ADM-UC-072 — Preguntar si una funcionalidad está habilitada para mí
 * Catálogo: catalogo/adm/ADM-UC-072.yaml
 *
 * Servicio "Funcionalidad visible": 200 visible, 403 con motivo, 404 si no existe,
 * 401 sin sesión. La empresa y la persona salen de la sesión.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlServicio(modulo: string, opcion: string): string {
  return (
    requerirUrlDeApp('tools').replace(/\/$/, '') +
    `/traz-comp-adm/servicios/funcionalidad-visible/${encodeURIComponent(modulo)}/${encodeURIComponent(opcion)}`
  );
}

test.describe('@adm @ADM-UC-072 Preguntar si una funcionalidad está habilitada', () => {
  test('@smoke el servicio responde según la empresa y el rol', async ({ paginaEmpresa1 }) => {
    const r = await paginaEmpresa1.request.get(urlServicio('MAN', 'equipos'), {
      headers: { 'X-Requested-With': 'XMLHttpRequest' },
    });

    expect([200, 403]).toContain(r.status());
    const body = await r.json();

    if (r.status() === 200) {
      expect(body.visible).toBe(true);
    } else {
      expect(body.visible).toBe(false);
      expect(body.motivo).toBeTruthy();
      expect(body.mensaje).toBeTruthy();
    }
  });

  test('lo que no existe responde 404', async ({ paginaEmpresa1 }) => {
    const r = await paginaEmpresa1.request.get(urlServicio('NOEXISTE', 'nada'), {
      headers: { 'X-Requested-With': 'XMLHttpRequest' },
    });

    expect(r.status()).toBe(404);
    const body = await r.json();
    expect(body.motivo).toBe('no_existe');
  });

  test('sin sesión responde 401', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();

    const r = await pagina.request.get(urlServicio('MAN', 'equipos'), {
      headers: { 'X-Requested-With': 'XMLHttpRequest' },
    });

    expect(r.status()).toBe(401);
    await contexto.close();
  });
});
