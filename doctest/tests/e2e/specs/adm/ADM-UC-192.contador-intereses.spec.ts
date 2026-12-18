/**
 * Caso de uso: ADM-UC-192 — Ver cuántos "Me interesa" tiene cada funcionalidad
 * Catálogo: catalogo/adm/ADM-UC-192.yaml (estado: validado)
 *
 * El contador del catálogo y la ficha de la opción ya existen (REQ-005). En
 * REQ-012 se verifica que cuenten los avisos reales hechos con el botón y que
 * solo los vea el superusuario. El filtro de empresas dadas de baja se prueba
 * en la corrida de base de la Tarea 2 (no se puede armar desde la pantalla).
 *
 * La prueba prepara un aviso de prueba para que el contador tenga algo que
 * mostrar, y lo borra al terminar.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { urlConsola } from '../../pages/adm/ConsolaPage.ts';
import { urlPortal } from '../../pages/adm/PortalPage.ts';
import {
  conInteres,
  conOpcionEnPlanConPermiso,
  empresa1,
} from '../../helpers/adm-fixtures.ts';

test.describe('@adm @ADM-UC-192 Contador de "Me interesa" del catálogo', () => {
  test('el superusuario ve el total y el desglose por empresa', async ({ browser }) => {
    const empresa = empresa1();
    const restaurar = conInteres(
      empresa.emprId,
      'doctest-interes@trazalog.com',
      'ALM',
      'entrega_abm',
    );
    try {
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

      expect(elegida, 'tiene que haber una funcionalidad con "Me interesa" en el catálogo').not.toBeNull();
      if (!elegida) {
        await pagina.context().close();
        return;
      }

      await elegida.click();

      const ficha = pagina.locator('[data-testid="adm-catalogo-intereses"]');
      await expect(ficha).toContainText(/Me interesa \(\d+\)/);
      await expect(ficha).toContainText('×');

      await pagina.context().close();
    } finally {
      restaurar();
    }
  });

  test('una persona que no es superusuario recibe "sin permiso"', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conOpcionEnPlanConPermiso(empresa.emprId, empresa.nombre, empresa.email);
    try {
      await paginaEmpresa1.goto(urlPortal('/funcionalidades'));
      const respuesta = await paginaEmpresa1.request.get(
        urlConsola(`/intereses_opcion/${encodeURIComponent(opcion.modulo)}/${encodeURIComponent(opcion.opcion)}`),
      );

      expect(respuesta.status()).toBe(403);
    } finally {
      opcion.restaurar();
    }
  });
});
