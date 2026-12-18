/**
 * Caso de uso: ADM-UC-032 — Ser administrador de la empresa por una sola definición
 * Catálogo: catalogo/adm/ADM-UC-032.yaml
 *
 * Depende del ADMDataService desplegado (el Contexto resuelve es_admin) y de los
 * usuarios de prueba: administrador de la empresa, registrado con otro rol y membresía
 * suspendida.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { BarraToolsPage } from '../../pages/adm/BarraToolsPage.ts';
import { PortalPage } from '../../pages/adm/PortalPage.ts';
import { ejecutar } from '../../helpers/db-adm.ts';
import { credencialesNoAdmin, sesionConCredenciales } from '../../helpers/sesion.ts';

test.describe('@adm @ADM-UC-032 Ser administrador de la empresa por una sola definición', () => {
  test('el administrador de la empresa ve "Mi empresa" y entra al Portal', async ({ paginaEmpresa1 }) => {
    const barra = new BarraToolsPage(paginaEmpresa1);
    await barra.abrirTablero();
    await expect(barra.miEmpresa).toBeVisible();

    await barra.miEmpresa.click();
    const portal = new PortalPage(paginaEmpresa1);
    await expect(portal.raiz).toBeVisible();
  });

  test('el nivel general del usuario (role = 1) no hace administrador', async ({ browser }) => {
    const cred = credencialesNoAdmin();
    const email = cred.email.replace(/'/g, "''");
    const empresa = cred.empresa.replace(/'/g, "''");

    // El usuario de prueba no-admin tiene role general 1 (como un registrado que
    // no es Administrador de la empresa) y en la empresa tiene otro rol.
    ejecutar(`update seg.users set role = '1' where lower(email) = lower('${email}')`);
    const pagina = await sesionConCredenciales(browser, cred);
    try {
      const barra = new BarraToolsPage(pagina);
      await barra.abrirTablero();
      await expect(barra.miEmpresa).toHaveCount(0);

      const portal = new PortalPage(pagina);
      await portal.abrir();
      await expect(portal.sinPermiso).toBeVisible();
    } finally {
      await pagina.context().close();
      ejecutar(`update seg.users set role = '4' where lower(email) = lower('${email}')`);
      void empresa;
    }
  });

  test('una membresía suspendida no hace administrador', async ({ browser }) => {
    const cred = credencialesNoAdmin();
    const email = cred.email.replace(/'/g, "''");
    const empresa = cred.empresa.replace(/'/g, "''");

    ejecutar(
      `update seg.membresias_estado set estado = 'baneado', motivo = 'Prueba DocTest', quien = 'doctest' ` +
        `where lower(email) = lower('${email}') and "group" = '${empresa}'`,
    );
    const pagina = await sesionConCredenciales(browser, cred);
    try {
      const barra = new BarraToolsPage(pagina);
      await barra.abrirTablero();
      await expect(barra.miEmpresa).toHaveCount(0);

      const portal = new PortalPage(pagina);
      await portal.abrir();
      await expect(portal.sinPermiso).toBeVisible();
    } finally {
      await pagina.context().close();
      ejecutar(
        `update seg.membresias_estado set estado = 'activo', motivo = null, quien = 'doctest' ` +
          `where lower(email) = lower('${email}') and "group" = '${empresa}'`,
      );
    }
  });
});
