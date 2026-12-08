/**
 * Caso de uso: ADM-UC-151 — Pedir un cambio de plan y cancelarlo
 * Catálogo: catalogo/adm/ADM-UC-151.yaml (estado: borrador)
 *
 * Abre la ventana de pedido, no envía nada (deja la empresa sin pedido) y
 * comprueba que el plan actual no se pueda pedir.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { PlanPage } from '../../pages/adm/PlanPage.ts';

test.describe('@adm @ADM-UC-151 Pedir un cambio de plan', () => {
  test('la ventana de pedido pide motivo y muestra el aviso de aprobación', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    const botones = plan.comparativa.locator('[data-testid^="adm-plan-pedir-"]');
    if (await botones.count() === 0) {
      test.skip(true, 'La empresa ya tiene un pedido pendiente o no hay planes para pedir.');
    }

    await botones.first().click();

    await expect(plan.modal).toBeVisible();
    await expect(plan.modal).toContainText('Pedir cambio al plan');
    await expect(plan.modal).toContainText('Motivo');
    await expect(plan.modal).toContainText('Los cambios de plan los aprueba Trazalog');
    await expect(plan.enviar).toBeVisible();
  });

  test('con un pedido pendiente se ve el aviso y se puede cancelar', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    if (await plan.pedido.count() === 0) {
      test.skip(true, 'La empresa no tiene un pedido pendiente.');
    }

    await expect(plan.pedido).toContainText('Pediste pasar al plan');
    await expect(plan.cancelarPedido).toBeVisible();
  });

  test('cerrar la ventana no deja pedido', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    const botones = plan.comparativa.locator('[data-testid^="adm-plan-pedir-"]');
    if (await botones.count() === 0) {
      test.skip(true, 'No hay planes para pedir.');
    }

    // No se supone que la empresa esté sin pedido: se compara antes y después, así
    // el caso sigue valiendo aunque la empresa ya tenga un pedido pendiente.
    const antes = await plan.pedido.count();

    await botones.first().click();
    await expect(plan.modal).toBeVisible();
    await paginaEmpresa1.locator('#adm-plan-modal-cerrar').click();
    await expect(plan.modal).toBeHidden();
    await expect(plan.pedido).toHaveCount(antes);
  });

  test('el plan actual no tiene botón de pedir', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    const actual = plan.comparativa.locator('[data-testid="adm-plan-actual"]');
    if (await actual.count() === 0) {
      test.skip(true, 'La empresa no tiene plan asignado.');
    }

    await expect(actual).toBeVisible();
    const columna = plan.comparativa.locator('th.plan.cur');
    await expect(columna.locator('[data-testid^="adm-plan-pedir-"]')).toHaveCount(0);
  });
});
