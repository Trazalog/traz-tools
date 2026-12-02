/**
 * Casos: ADM-UC-117 (Registros y aprobación de planes), ADM-UC-118 (usuarios de la
 * plataforma) y ADM-UC-119 (superusuarios y ban global).
 * Catálogo: catalogo/adm/ADM-UC-117.yaml a 119.yaml
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

function urlConsola(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/consola' + ruta;
}

test.describe('@adm @ADM-UC-117 @ADM-UC-118 @ADM-UC-119 Registros y usuarios', () => {
  test('@smoke Registros abre con las tarjetas y la tabla', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/registros'));

    await expect(pagina.locator('[data-testid="adm-consola-registros"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-registros-pendientes"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-registros-tabla"]')).toBeVisible();
  });

  test('Usuarios de la plataforma abre con la tabla', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/usuarios'));

    await expect(pagina.locator('[data-testid="adm-consola-usuarios"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-usuarios-tabla"]')).toBeVisible();
  });

  test('Usuarios muestra la columna Súper', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/usuarios'));

    await expect(pagina.locator('[data-testid="adm-usuarios-tabla"]')).toContainText('Súper');
  });

  test('Usuarios muestra las membresías de cada persona', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/usuarios'));

    await expect(pagina.locator('[data-testid="adm-usuario-membresias"]').first()).toBeVisible();
  });

  test('Usuarios con el filtro de empresa muestra la llegada filtrada', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/usuarios?empresa=MinTest_SJ'));

    await expect(pagina.locator('[data-testid="adm-usuarios-llegada"]')).toBeVisible();
  });
});
