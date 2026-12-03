/**
 * Caso de uso: ADM-UC-130 — Armar un menú para la empresa
 * Catálogo: catalogo/adm/ADM-UC-130.yaml (estado: borrador)
 *
 * Verifica el Constructor: marco, "Mis menús" con el Predeterminado, alta de un
 * grupo y el rechazo de un menú sin opciones. No guarda nada.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { MenusPage } from '../../pages/adm/MenusPage.ts';

test.describe('@adm @ADM-UC-130 Armar un menú', () => {
  test('el administrador ve el Constructor con el menú Predeterminado', async ({ paginaEmpresa1 }) => {
    const menus = new MenusPage(paginaEmpresa1);
    await menus.abrir();

    await expect(menus.raiz).toBeVisible();
    await expect(menus.menuPortal).toHaveClass(/active/);
    await expect(menus.predeterminado).toBeVisible();
    await expect(menus.tabConstructor).toHaveClass(/active/);
    await expect(menus.panel).toBeVisible();
  });

  test('"Nuevo menú" abre un borrador y "Nuevo grupo" agrega un grupo', async ({ paginaEmpresa1 }) => {
    const menus = new MenusPage(paginaEmpresa1);
    await menus.abrir();
    await menus.nuevo.click();

    await expect(menus.nombre).toHaveValue('Nuevo menú');

    paginaEmpresa1.once('dialog', (d) => d.accept('Mi trabajo'));
    paginaEmpresa1.once('dialog', (d) => d.accept('🔧'));
    await menus.nuevoGrupo.click();

    await expect(menus.arbol).toContainText('Mi trabajo');
  });

  test('un menú sin opciones no se guarda', async ({ paginaEmpresa1 }) => {
    const menus = new MenusPage(paginaEmpresa1);
    await menus.abrir();
    await menus.nuevo.click();
    await menus.nombre.fill('Menú sin opciones ' + Date.now());

    paginaEmpresa1.once('dialog', (d) => d.accept('Vacío'));
    await menus.nuevoGrupo.click();
    await menus.guardar.click();

    await expect(menus.error).toContainText('Agregá al menos una opción');
  });

  test('el Predeterminado no se edita ni se borra', async ({ paginaEmpresa1 }) => {
    const menus = new MenusPage(paginaEmpresa1);
    await menus.abrir();
    await menus.predeterminado.click();

    await expect(menus.nombre).toBeDisabled();
    await expect(menus.borrar).toHaveCount(0);
  });
});
