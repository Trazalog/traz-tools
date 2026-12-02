/**
 * Casos: ADM-UC-110 (listar empresas), ADM-UC-111 (alta) y ADM-UC-112 (ficha).
 * Catálogo: catalogo/adm/ADM-UC-110.yaml, 111.yaml, 112.yaml
 *
 * La Consola la ve solo el superusuario del ambiente.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlConsola(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/consola' + ruta;
}

test.describe('@adm @ADM-UC-110 @ADM-UC-111 @ADM-UC-112 Empresas de la plataforma', () => {
  test('@smoke el superusuario ve el listado de empresas', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/empresas'));

    await expect(pagina.locator('[data-testid="adm-consola-empresas"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-empresas-tabla"]')).toBeVisible();
  });

  test('el listado tiene los filtros y el botón de exportar', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/empresas'));

    await expect(pagina.locator('[data-testid="adm-empresas-filtros"]')).toBeVisible();
    await expect(pagina.getByRole('button', { name: /Exportar/i })).toBeVisible();
  });

  test('el botón Nueva empresa abre el formulario', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/empresas'));

    await pagina.locator('[data-testid="adm-empresa-nueva"]').click();
    await expect(pagina.locator('[data-testid="adm-empresa-alta-form"]')).toBeVisible();
  });

  test('la ficha de una empresa abre con su historial', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/empresas'));

    const ficha = pagina.locator('[data-testid^="adm-empresa-ficha-"]').first();
    await expect(ficha).toBeVisible();
    await ficha.click();

    await expect(pagina.locator('[data-testid="adm-consola-empresa"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-empresa-auditoria"]')).toBeVisible();
  });

  test('la ficha muestra el formulario de edición', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/empresas'));
    await pagina.locator('[data-testid^="adm-empresa-ficha-"]').first().click();

    await expect(pagina.locator('[data-testid="adm-empresa-editar"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-empresa-guardar"]')).toBeVisible();
  });
});
