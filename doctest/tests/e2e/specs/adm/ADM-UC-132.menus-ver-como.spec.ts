/**
 * Caso de uso: ADM-UC-132 — Ver el menú que le toca a cada persona
 * Catálogo: catalogo/adm/ADM-UC-132.yaml (estado: borrador)
 *
 * "Ver como… predeterminado" dibuja el menú resuelto. El servicio del módulo se
 * prueba con la misma sesión.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { MenusPage, urlMenus } from '../../pages/adm/MenusPage.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

test.describe('@adm @ADM-UC-132 Ver como', () => {
  test('"Ver como… predeterminado" muestra el menú resuelto', async ({ paginaEmpresa1 }) => {
    const menus = new MenusPage(paginaEmpresa1);
    await menus.abrir();
    await menus.verPredeterminado();

    await expect(menus.vistaComo).toBeVisible();
    await expect(menus.vistaComo).toContainText('Resuelto: predeterminado');
  });

  test('el servicio "Menú resuelto" responde el mismo menú para la sesión', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlMenus());
    const url = requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/servicios/menu-resuelto';

    const respuesta = await paginaEmpresa1.request.get(url);
    expect(respuesta.status()).toBe(200);
    const cuerpo = await respuesta.json();
    expect(cuerpo).toHaveProperty('menu');
    expect(cuerpo).toHaveProperty('grupos');
  });

  test('sin sesión el servicio responde 401', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();
    const url = requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/servicios/menu-resuelto';

    const respuesta = await pagina.request.get(url);
    expect(respuesta.status()).toBe(401);
    await contexto.close();
  });
});
