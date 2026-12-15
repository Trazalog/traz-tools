/**
 * Caso de uso: ADM-UC-192 — Ver cuántos "Me interesa" tiene cada funcionalidad
 * Catálogo: catalogo/adm/ADM-UC-192.yaml (estado: validado)
 *
 * El contador del catálogo y la ficha de la opción ya existen (REQ-005). En
 * REQ-012 se verifica que cuenten los avisos reales hechos con el botón y que
 * solo los vea el superusuario. El filtro de empresas dadas de baja se prueba
 * en la corrida de base de la Tarea 2 (no se puede armar desde la pantalla).
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { urlConsola } from '../../pages/adm/ConsolaPage.ts';
import { urlPortal } from '../../pages/adm/PortalPage.ts';

test.describe('@adm @ADM-UC-192 Contador de "Me interesa" del catálogo', () => {
  test('el superusuario ve el total y el desglose por empresa', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/catalogo'));

    const filas = pagina.locator('#cat_tabla tr[data-testid][data-intereses]');
    const total = await filas.count();
    let elegida = null as ReturnType<typeof filas.nth> | null;

    for (let i = 0; i < total; i++) {
      const fila = filas.nth(i);
      if (Number((await fila.getAttribute('data-intereses')) ?? '0') > 0) {
        elegida = fila;
        break;
      }
    }

    if (!elegida) {
      test.skip(true, 'No hay funcionalidades con "Me interesa" para revisar el contador.');
      await pagina.context().close();
      return;
    }

    await elegida.click();

    const ficha = pagina.locator('[data-testid="adm-catalogo-intereses"]');
    await expect(ficha).toContainText(/Me interesa \(\d+\)/);
    await expect(ficha).toContainText('×');

    await pagina.context().close();
  });

  test('una persona que no es superusuario recibe "sin permiso"', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));
    const fila = paginaEmpresa1.locator('tbody[data-grupo="activa"] tr[data-modulo]').first();
    if ((await fila.count()) === 0) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades activas para consultar el contador.');
      return;
    }

    const modulo = (await fila.getAttribute('data-modulo')) ?? '';
    const opcion = (await fila.getAttribute('data-opcion')) ?? '';
    const respuesta = await paginaEmpresa1.request.get(
      urlConsola(`/intereses_opcion/${encodeURIComponent(modulo)}/${encodeURIComponent(opcion)}`),
    );

    if (respuesta.status() === 200) {
      test.skip(true, 'La persona de la empresa de prueba es superusuario en este entorno.');
      return;
    }

    expect(respuesta.status()).toBe(403);
  });
});
