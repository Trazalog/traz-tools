/**
 * Caso de uso: ADM-UC-190 — Ver qué trae una funcionalidad de otro plan
 * Catálogo: catalogo/adm/ADM-UC-190.yaml (estado: validado)
 *
 * La fila 💎 de Funcionalidades del Portal abre la vista de presentación como
 * página del Portal: tarjeta con el plan que la incluye, texto de presentación,
 * fondo de relleno y "👍 Me interesa" (más "Ver planes" para el administrador).
 *
 * Las pruebas que dependen de datos (que la empresa tenga una funcionalidad de
 * otro plan) se saltean con un mensaje claro si el fixture no los trae. Las
 * opciones `tool_mcp` no tienen pantalla de presentación, así que se buscan
 * filas hasta encontrar una que abra la tarjeta.
 */

import { credenciales, expect, test } from '../../fixtures/auth.ts';
import type { Page } from '@playwright/test';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { consultar, ejecutar } from '../../helpers/db-adm.ts';
import { urlPortal } from '../../pages/adm/PortalPage.ts';
import {
  PresentacionPage,
  buscarVistaDeOtroPlan,
  urlPresentacion,
} from '../../pages/adm/PresentacionPage.ts';

/** Una opción que ya está en el plan y tiene pantalla para abrir. */
async function buscarEnPlan(page: Page) {
  await page.goto(urlPortal('/funcionalidades'));
  const filas = page.locator('tbody[data-grupo="activa"] tr[data-modulo]');
  const total = Math.min(await filas.count(), 200);

  const candidatas: Array<{ modulo: string; opcion: string }> = [];
  for (let i = 0; i < total; i++) {
    const fila = filas.nth(i);
    const modulo = (await fila.getAttribute('data-modulo')) ?? '';
    const opcion = (await fila.getAttribute('data-opcion')) ?? '';
    if (modulo !== '' && opcion !== '') {
      candidatas.push({ modulo, opcion });
    }
  }

  for (const candidata of candidatas) {
    const respuesta = await page.request.get(urlPresentacion(candidata.modulo, candidata.opcion));
    const html = await respuesta.text();
    if (!html.includes('adm-presentacion-abrir')) continue;

    const pagina = new PresentacionPage(page);
    await pagina.abrirVista(candidata.modulo, candidata.opcion);
    return { pagina, modulo: candidata.modulo, opcion: candidata.opcion };
  }

  return null;
}

test.describe('@adm @ADM-UC-190 Vista de presentación de otro plan', () => {
  test('la fila 💎 del Portal abre la vista como página completa', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));

    const fila = paginaEmpresa1.locator('tbody[data-grupo="otros"] tr[data-href]').first();
    if ((await fila.count()) === 0) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    await fila.click();

    const pagina = new PresentacionPage(paginaEmpresa1);
    await expect(paginaEmpresa1).toHaveURL(/\/traz-comp-adm\/presentacion\//);
    await expect(pagina.paginaCompleta).toBeVisible();
    await expect(pagina.raiz).toBeVisible();
    await expect(pagina.raiz).toHaveAttribute('data-estado', /fuera_plan|no_disponible/);
  });

  test('la tarjeta muestra el plan que incluye la funcionalidad', async ({ paginaEmpresa1 }) => {
    const vista = await buscarVistaDeOtroPlan(paginaEmpresa1);
    if (!vista) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    const texto = (await vista.pagina.tarjeta.innerText()).replace(/\s+/g, ' ');
    expect(texto).toMatch(/No está en tu plan .+ · está incluido en el plan .+/);
    await expect(vista.pagina.verPlanes).toBeVisible();
  });

  test('el fondo de relleno no muestra datos reales de la empresa', async ({ paginaEmpresa1 }) => {
    const vista = await buscarVistaDeOtroPlan(paginaEmpresa1);
    if (!vista) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades de otros planes en el fixture.');
      return;
    }

    await expect(vista.pagina.fondo).toBeVisible();
    await expect(vista.pagina.fondo).toHaveAttribute('aria-hidden', 'true');
    const texto = await vista.pagina.fondo.innerText();
    expect(texto).toContain('00');
    expect(texto).not.toContain('MinTest');
  });

  test('una funcionalidad que ya está en el plan muestra "Abrir"', async ({ paginaEmpresa1 }) => {
    const cred = credenciales('empresa1');
    const email = cred.email.replace(/'/g, "''");
    const empresa = cred.empresa.replace(/'/g, "''");
    const filaRol = consultar(
      `select role from seg.memberships_users where lower(email) = lower('${email}') ` +
        `and "group" = '${empresa}' limit 1`,
    )[0];
    const rol = String(filaRol?.role ?? '').replace(/'/g, "''");
    const yaTiene = consultar(
      `select count(*)::text as n from seg.memberships_menues where "group" = '${empresa}' ` +
        `and role = '${rol}' and modulo = 'ALM' and opcion = 'almacenes' and eliminado = 0`,
    )[0]?.n;
    let agregado = false;
    if (Number(yaTiene ?? '0') === 0) {
      ejecutar(
        `insert into seg.memberships_menues (modulo, opcion, "group", role, fec_alta, usuario, usuario_app, eliminado) ` +
          `values ('ALM', 'almacenes', '${empresa}', '${rol}', current_date, 'doctest', 'doctest', 0)`,
      );
      agregado = true;
    }
    try {
      const vista = await buscarEnPlan(paginaEmpresa1);
      expect(vista, 'el fixture tiene que ofrecer al menos una funcionalidad del plan con permiso').not.toBeNull();
      if (!vista) return;

      await expect(vista.pagina.visible).toBeVisible();
      await expect(vista.pagina.visible).toContainText('Esta funcionalidad ya está en tu plan.');
      await expect(vista.pagina.abrirBoton).toBeVisible();
    } finally {
      if (agregado) {
        ejecutar(
          `delete from seg.memberships_menues where "group" = '${empresa}' and role = '${rol}' ` +
            "and modulo = 'ALM' and opcion = 'almacenes' and usuario = 'doctest'",
        );
      }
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
