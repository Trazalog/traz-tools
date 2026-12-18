/**
 * Caso de uso: DNATO-UC-023 — Dar de alta una empresa desde la administración
 * Catálogo: catalogo/dnato/DNATO-UC-023.yaml
 *
 * El camino principal es del superusuario del ambiente, que no es ninguna de las
 * empresas de test. Se verifica la mitad que protege al sistema.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario, sesionSuperusuarioEnEmpresa } from '../../fixtures/auth-super.ts';
import { verificarEmpresaApuntaAlGlobal } from '../../fixtures/empresa-globales.ts';
import { LoginPage } from '../../pages/dnato/LoginPage.ts';
import { urlDnato } from '../../config/apps.ts';

const SELLO = new Date().toISOString().replace(/\D/g, '').slice(8, 14);
const EMPRESA = `DOCTEST EMPRESA ${SELLO}`;
// La tarjeta del paso 2 del ingreso muestra la descripción de la empresa.
const DESCRIPCION = `Alta DNATO DocTest ${SELLO}`;
const PNG_1X1 = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Wl2n1cAAAAASUVORK5CYII=',
  'base64',
);

test.describe('@dnato @DNATO-UC-023 @ADM-UC-291 Dar de alta una empresa desde la administración', () => {
  test('un administrador común no puede abrir el alta de empresas', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlDnato('empresa/agregarEmpresa'), { waitUntil: 'domcontentloaded' });

    expect(paginaEmpresa1.url()).not.toContain('agregarEmpresa');
    await expect(paginaEmpresa1.locator('input[name="cuit"]')).toHaveCount(0);
  });

  test('sin sesión, el alta de empresas manda al ingreso', async ({ page }) => {
    await page.goto(urlDnato('empresa/agregarEmpresa'), { waitUntil: 'domcontentloaded' });
    await expect(new LoginPage(page).email).toBeVisible();
  });

  test('el superusuario da de alta una empresa y queda apuntando al global, sin formularios copiados', async ({
    browser,
  }) => {
    test.setTimeout(300_000);

    const admin = await sesionSuperusuario(browser);
    try {
      await admin.goto(`${urlDnato('empresa/agregarEmpresa')}`, { waitUntil: 'domcontentloaded' });
      await admin.locator('#nombre').fill(EMPRESA);
      await admin.locator('#cuit').fill(`30-${SELLO.slice(0, 8)}-6`);
      await admin.locator('#descripcion').fill(DESCRIPCION);
      await admin.locator('#telefono').fill('+54 9 2645 123456');
      await admin.locator('#email').fill(`admin-${SELLO}@doctest-empresa.com`);
      await admin.locator('#pais_id').selectOption({ label: 'Argentina' });
      await admin
        .locator('#prov_id option')
        .nth(1)
        .waitFor({ state: 'attached', timeout: 30_000 });
      await admin.locator('#prov_id').selectOption({ label: 'San Juan' });
      await admin
        .locator('#loca_id option')
        .nth(1)
        .waitFor({ state: 'attached', timeout: 30_000 });
      await admin.locator('#loca_id').selectOption({ index: 1 });
      await admin.locator('#image').setInputFiles({ name: 'logo.png', mimeType: 'image/png', buffer: PNG_1X1 });
      await admin.locator('input[type="submit"], button[type="submit"]').first().click({ noWaitAfter: true });
      await admin.waitForURL(/empresa\/listarEmpresas/i, { timeout: 180_000 });
    } finally {
      await admin.context().close();
    }

    const nueva = await sesionSuperusuarioEnEmpresa(browser, DESCRIPCION);
    try {
      // La empresa recién creada no tiene usuarios propios todavía; la sesión es la
      // del superusuario, que en Tools lee la configuración sin empresa. Se verifica
      // la configuración de la empresa por el Portal; la pantalla de entrega directa
      // se prueba en ADM-UC-291 con el responsable de almacén.
      await verificarEmpresaApuntaAlGlobal(nueva, { entregaDirecta: false });
    } finally {
      await nueva.context().close();
    }
  });
});
