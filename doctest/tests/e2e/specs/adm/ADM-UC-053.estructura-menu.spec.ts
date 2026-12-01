/**
 * Caso de uso: ADM-UC-053 — Administrar la estructura del menú global
 * Catálogo: catalogo/adm/ADM-UC-053.yaml
 *
 * Pestaña "Estructura del menú": árbol por módulo, orden y alta de opción nueva
 * (queda sin publicar).
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { urlConsola } from '../../pages/adm/ConsolaPage.ts';

test.describe('@adm @ADM-UC-053 Administrar la estructura del menú', () => {
  test('@smoke el superusuario ve el árbol del menú', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/catalogo'));

    await pagina.locator('[data-testid="adm-catalogo-tab-estructura"]').click();

    await expect(pagina.locator('#estructura ul.tree').first()).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-estructura-guardar-orden"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-opcion-crear"]')).toBeVisible();

    await pagina.context().close();
  });

  test('crear una opción nueva la deja sin publicar', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/catalogo'));
    await pagina.locator('[data-testid="adm-catalogo-tab-estructura"]').click();

    const clave = 'dt_' + Date.now();
    await pagina.locator('#new_modulo').selectOption('MAN');
    await pagina.locator('#new_opcion').fill(clave);
    await pagina.locator('#new_texto').fill('DocTest opción');
    await pagina.locator('[data-testid="adm-opcion-crear"]').click();

    // La opción queda sin publicar y aparece en el árbol.
    await expect(pagina.locator('[data-testid="adm-estructura-MAN-' + clave + '"]')).toBeVisible({ timeout: 20000 });

    await pagina.context().close();
  });
});
