/**
 * Caso de uso: ADM-UC-033 — Editar las variables de sistema y volver atrás
 * Catálogo: catalogo/adm/ADM-UC-033.yaml
 *
 * Depende del ADMDataService desplegado (GET /variables, PUT /variable, historial) y de
 * un usuario de test con la marca de superusuario.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { ConsolaPage } from '../../pages/adm/ConsolaPage.ts';
import { sesionSuperusuario } from '../../helpers/sesion.ts';

test.describe('@adm @ADM-UC-033 Editar las variables de sistema y volver atrás', () => {
  test('un administrador sin la marca no ve las variables', async ({ paginaEmpresa1 }) => {
    const consola = new ConsolaPage(paginaEmpresa1);
    await consola.abrir('/variables');
    await expect(consola.sinPermiso).toBeVisible();
  });

  test('el superusuario ve la tabla de variables', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    try {
      const consola = new ConsolaPage(pagina);
      await consola.abrir('/variables');
      await expect(pagina.locator('[data-testid="adm-variables-tabla"]')).toBeVisible();
      await expect(pagina.locator('[data-testid="adm-variable-validez_invitacion_dias"]')).toBeVisible();
    } finally {
      await pagina.context().close();
    }
  });

  test('cambia una variable, la guarda y puede volver atrás', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    try {
      const consola = new ConsolaPage(pagina);
      await consola.abrir('/variables');

      const fila = pagina.locator('[data-testid="adm-variable-validez_invitacion_dias"]');
      const input = fila.locator('input');
      const original = await input.inputValue();
      const nuevo = original === '10' ? '7' : '10';

      await input.fill(nuevo);
      await pagina.locator('[data-testid="adm-variables-guardar"]').click();
      await expect(pagina.locator('[data-testid="adm-variables-ok"]')).toBeVisible();
      await expect(fila.locator('input')).toHaveValue(nuevo);

      await fila.locator('a', { hasText: 'Historial' }).click();
      await expect(pagina.locator('[data-testid="adm-variable-historial"]')).toBeVisible();
      await pagina.locator('[data-testid="adm-variable-volver"]').first().click();
      await expect(pagina.locator('[data-testid="adm-variables-ok"]')).toBeVisible();

      const filaFinal = pagina.locator('[data-testid="adm-variable-validez_invitacion_dias"]');
      await expect(filaFinal.locator('input')).toHaveValue(original);
      await filaFinal.locator('a', { hasText: 'Historial' }).click();
      await expect(pagina.locator('[data-testid="adm-variable-historial"]')).toContainText(original);
    } finally {
      await pagina.context().close();
    }
  });
});
