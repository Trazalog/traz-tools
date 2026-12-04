/**
 * Caso de uso: ADM-UC-051 — Definir qué trae cada plan
 * Catálogo: catalogo/adm/ADM-UC-051.yaml
 *
 * Matriz planes × funcionalidades: las casillas y el tope/cuota se guardan solos.
 * Si un cambio restringe un plan con empresas, pide confirmación antes de guardar.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { urlConsola } from '../../pages/adm/ConsolaPage.ts';

test.describe('@adm @ADM-UC-051 Definir qué trae cada plan', () => {
  test('@smoke las columnas de funcionalidades se despliegan', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/planes'));

    await pagina.locator('[data-mod-btn="ALM"]').click();
    await expect(pagina.locator('[data-testid^="adm-plan-casilla-free-ALM-"]').first()).toBeVisible();

    await pagina.context().close();
  });

  test('marcar una casilla la guarda sola', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/planes'));

    await pagina.locator('[data-mod-btn="ALM"]').click();
    const casilla = pagina.locator('[data-testid^="adm-plan-casilla-team-ALM-"]').first();
    await expect(casilla).toBeVisible();

    await casilla.click();
    await expect(pagina.locator('.toast', { hasText: 'Guardado' })).toBeVisible({ timeout: 20000 });

    // Vuelve a dejarla como estaba.
    await casilla.click();
    await pagina.context().close();
  });

  test('bajar el tope de un plan con empresas pide confirmación', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    await pagina.goto(urlConsola('/planes'));

    const tope = pagina.locator('[data-testid="adm-plan-tope-free"] input');
    const original = await tope.inputValue();
    const nuevo = original ? String(Math.max(1, parseInt(original, 10) - 1)) : '1';

    await tope.fill(nuevo);
    await tope.blur();
    await expect(pagina.locator('#restriccion-modal.open')).toBeVisible({ timeout: 20000 });

    await pagina.locator('[data-testid="adm-plan-restriccion-cancelar"]').click();
    await expect(tope).toHaveValue(original);

    await pagina.context().close();
  });
});
