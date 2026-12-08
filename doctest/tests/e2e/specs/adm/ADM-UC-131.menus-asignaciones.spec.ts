/**
 * Caso de uso: ADM-UC-131 — Asignar un menú a roles y a personas
 * Catálogo: catalogo/adm/ADM-UC-131.yaml (estado: borrador)
 *
 * Las dos direcciones de la asignación y el formulario "Asignar a una persona".
 */

import { expect, test } from '../../fixtures/auth.ts';
import { MenusPage } from '../../pages/adm/MenusPage.ts';

test.describe('@adm @ADM-UC-131 Asignar menús', () => {
  test('la pestaña Asignaciones muestra las dos direcciones y la leyenda', async ({ paginaEmpresa1 }) => {
    const menus = new MenusPage(paginaEmpresa1);
    await menus.abrir();
    await menus.tabAsignaciones.click();

    await expect(menus.asignaciones).toBeVisible();
    await expect(menus.porMenu).toBeVisible();
    await expect(paginaEmpresa1.locator('[data-testid="adm-asig-leyenda"]')).toContainText('Persona gana a rol');
  });

  test('"Asignar a una persona" abre el formulario', async ({ paginaEmpresa1 }) => {
    const menus = new MenusPage(paginaEmpresa1);
    await menus.abrir();
    await menus.tabAsignaciones.click();
    await menus.agregarPersona.click();

    await expect(paginaEmpresa1.locator('#asig-persona')).toBeVisible();
    await expect(paginaEmpresa1.locator('#asig-menu')).toBeVisible();
  });
});
