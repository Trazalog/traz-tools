/**
 * Caso de uso: ADM-190 — Ver qué trae una funcionalidad de otro plan
 * Catálogo: catalogo/adm/ADM-UC-190.yaml (estado: validado)
 *
 * La fila 💎 de Funcionalidades del Portal abre la vista de presentación como
 * página del Portal: tarjeta con el plan que la incluye, texto de presentación,
 * fondo de relleno y "👍 Me interesa" (más "Ver planes" para el administrador).
 *
 * La prueba prepara la funcionalidad de otro plan y el permiso del rol cuando
 * el fixture no los trae; no se saltea por datos.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { consultar, ejecutar } from '../../helpers/db-adm.ts';
import {
  conFuncionalidadDeOtroPlan,
  conOpcionEnPlanConPermiso,
  empresa1,
} from '../../helpers/adm-fixtures.ts';
import { urlPortal } from '../../pages/adm/PortalPage.ts';
import { PresentacionPage, urlPresentacion } from '../../pages/adm/PresentacionPage.ts';

test.describe('@adm @ADM-UC-190 Vista de presentación de otro plan', () => {
  test('la fila 💎 del Portal abre la vista como página completa', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conFuncionalidadDeOtroPlan(empresa.emprId);
    try {
      await paginaEmpresa1.goto(urlPortal('/funcionalidades'));

      const fila = paginaEmpresa1
        .locator(
          `tbody[data-grupo="otros"] tr[data-modulo="${opcion.modulo}"][data-opcion="${opcion.opcion}"]`,
        )
        .first();
      await expect(fila).toHaveCount(1);

      await fila.click();

      const pagina = new PresentacionPage(paginaEmpresa1);
      await expect(paginaEmpresa1).toHaveURL(/\/traz-comp-adm\/presentacion\//);
      await expect(pagina.paginaCompleta).toBeVisible();
      await expect(pagina.raiz).toBeVisible();
      await expect(pagina.raiz).toHaveAttribute('data-estado', /fuera_plan|no_disponible/);
    } finally {
      opcion.restaurar();
    }
  });

  test('la tarjeta muestra el plan que incluye la funcionalidad', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conFuncionalidadDeOtroPlan(empresa.emprId);
    try {
      const pagina = new PresentacionPage(paginaEmpresa1);
      await pagina.abrirVista(opcion.modulo, opcion.opcion, 'portal');

      const texto = (await pagina.tarjeta.innerText()).replace(/\s+/g, ' ');
      expect(texto).toMatch(/No está en tu plan .+ · está incluido en el plan .+/);
      await expect(pagina.verPlanes).toBeVisible();
    } finally {
      opcion.restaurar();
    }
  });

  test('el fondo de relleno no muestra datos reales de la empresa', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conFuncionalidadDeOtroPlan(empresa.emprId);
    try {
      const pagina = new PresentacionPage(paginaEmpresa1);
      await pagina.abrirVista(opcion.modulo, opcion.opcion, 'portal');

      await expect(pagina.fondo).toBeVisible();
      await expect(pagina.fondo).toHaveAttribute('aria-hidden', 'true');
      const texto = await pagina.fondo.innerText();
      expect(texto).toContain('00');
      expect(texto).not.toContain(empresa.nombre);
    } finally {
      opcion.restaurar();
    }
  });

  test('una funcionalidad que ya está en el plan muestra "Abrir"', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conOpcionEnPlanConPermiso(empresa.emprId, empresa.nombre, empresa.email);
    try {
      const pagina = new PresentacionPage(paginaEmpresa1);
      await pagina.abrirVista(opcion.modulo, opcion.opcion, 'portal');

      await expect(pagina.visible).toBeVisible();
      await expect(pagina.visible).toContainText('Esta funcionalidad ya está en tu plan.');
      await expect(pagina.abrirBoton).toBeVisible();
    } finally {
      opcion.restaurar();
    }
  });

  test('una opción inexistente responde "Esta página no está disponible."', async ({ paginaEmpresa1 }) => {
    const respuesta = await paginaEmpresa1.goto(urlPresentacion('NOEXISTE', 'no_existe'));
    const pagina = new PresentacionPage(paginaEmpresa1);

    expect(respuesta?.status()).toBe(404);
    await expect(pagina.noDisponible).toBeVisible();
    await expect(pagina.raiz).toHaveAttribute('data-estado', 'no_disponible');
  });

  test('sin sesión la vista manda al ingreso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();
    const respuesta = await pagina.goto(urlPresentacion('ALM', 'entrega_abm'));

    expect([200, 302, 303, 401]).toContain(respuesta?.status());
    expect(pagina.url()).toMatch(/main\/login/i);

    await contexto.close();
  });

  test('la opción sombreada del menú de Tools navega a la vista', async ({ paginaEmpresa1 }) => {
    const antes =
      consultar(
        "select coalesce(valor, '') as valor from core.tablas where tabla = 'menu_resuelto_en_tools' and empr_id is null",
      )[0]?.valor ?? 'no';
    try {
      ejecutar(
        "update core.tablas set valor = 'si' where tabla = 'menu_resuelto_en_tools' and empr_id is null",
      );
      await paginaEmpresa1.goto(requerirUrlDeApp('tools'));

      const opcion = paginaEmpresa1.locator('[data-testid="adm-tools-menu-otro-plan"]').first();
      await expect(opcion).toHaveCount(1);

      const onclick = (await opcion.getAttribute('onclick')) ?? '';
      expect(onclick).toContain('linkTo(');
      expect(onclick).not.toContain('return false');
    } finally {
      ejecutar(
        `update core.tablas set valor = '${antes === 'si' ? 'si' : 'no'}' ` +
          "where tabla = 'menu_resuelto_en_tools' and empr_id is null",
      );
    }
  });
});
