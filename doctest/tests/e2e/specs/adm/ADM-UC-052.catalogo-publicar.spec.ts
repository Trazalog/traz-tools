/**
 * Caso de uso: ADM-UC-052 — Publicar funcionalidades del catálogo
 * Catálogo: catalogo/adm/ADM-UC-052.yaml
 *
 * Pestaña "Catálogo": tabla con búsqueda/filtros y ficha de la opción (textos,
 * ícono, tipo), publicar/despublicar y "Me interesa".
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { urlConsola } from '../../pages/adm/ConsolaPage.ts';

test.describe('@adm @ADM-UC-052 Publicar funcionalidades del catálogo', () => {
  test('@smoke el superusuario ve la tabla y la ficha', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/catalogo'));

    await expect(pagina.locator('[data-testid="adm-catalogo"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-catalogo-tabla"]')).toBeVisible();

    await pagina.locator('#cat_tabla tr[data-estado]').first().click();
    await expect(pagina.locator('[data-testid="adm-catalogo-ficha"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-catalogo-nombre"]')).not.toHaveValue('');

    await pagina.context().close();
  });

  test('guarda los textos de una opción', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/catalogo'));

    await pagina.locator('#cat_tabla tr[data-estado]').first().click();
    const nombre = pagina.locator('[data-testid="adm-catalogo-nombre"]');
    const original = await nombre.inputValue();

    await nombre.fill(original + ' ');
    await pagina.locator('[data-testid="adm-catalogo-guardar"]').click();
    await expect(pagina.locator('.toast', { hasText: 'Guardado' })).toBeVisible({ timeout: 20000 });

    // Restaura el texto original.
    await nombre.fill(original);
    await pagina.locator('[data-testid="adm-catalogo-guardar"]').click();

    await pagina.context().close();
  });

  test('los filtros muestran solo el estado elegido', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/catalogo'));

    await pagina.locator('[data-testid="adm-catalogo-filtro-publicada"]').click();
    await expect(pagina.locator('#cat_tabla tr[data-estado="sin_publicar"]:visible')).toHaveCount(0);

    await pagina.context().close();
  });

  test('un administrador de empresa no entra al catálogo', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlConsola('/catalogo'));
    await expect(paginaEmpresa1.locator('[data-testid="adm-sin-permiso"]')).toBeVisible();
  });
});
