/**
 * Caso de uso: ADM-UC-151 — Pedir un cambio de plan y cancelarlo
 * Catálogo: catalogo/adm/ADM-UC-151.yaml
 *
 * La prueba prepara el estado del pedido: sin pedido pendiente para ver la
 * ventana y los botones de pedir, y con pedido pendiente para ver el aviso y
 * poder cancelarlo. Al terminar deja la empresa como estaba.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { PlanPage } from '../../pages/adm/PlanPage.ts';
import {
  cancelarPedidosPendientes,
  conPedidoPendiente,
  conPlanAlternativo,
  conPlanAsignado,
  empresa1,
} from '../../helpers/adm-fixtures.ts';

test.describe('@adm @ADM-UC-151 Pedir un cambio de plan', () => {
  test('la ventana de pedido pide motivo y muestra el aviso de aprobación', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurarPlan = conPlanAsignado(empresa.emprId);
    const planAlt = conPlanAlternativo(empresa.emprId);
    const restaurarPedidos = cancelarPedidosPendientes(empresa.emprId);
    try {
      const plan = new PlanPage(paginaEmpresa1);
      await plan.abrir();

      const botones = plan.comparativa.locator('[data-testid^="adm-plan-pedir-"]');
      expect(await botones.count()).toBeGreaterThan(0);

      await botones.first().click();

      await expect(plan.modal).toBeVisible();
      await expect(plan.modal).toContainText('Pedir cambio al plan');
      await expect(plan.modal).toContainText('Motivo');
      await expect(plan.modal).toContainText('Los cambios de plan los aprueba Trazalog');
      await expect(plan.enviar).toBeVisible();
    } finally {
      restaurarPedidos();
      planAlt.restaurar();
      restaurarPlan();
    }
  });

  test('con un pedido pendiente se ve el aviso y se puede cancelar', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurarPlan = conPlanAsignado(empresa.emprId);
    const restaurarPedido = conPedidoPendiente(empresa.emprId);
    try {
      const plan = new PlanPage(paginaEmpresa1);
      await plan.abrir();

      await expect(plan.pedido).toContainText('Pediste pasar al plan');
      await expect(plan.cancelarPedido).toBeVisible();
    } finally {
      restaurarPedido();
      restaurarPlan();
    }
  });

  test('cerrar la ventana no deja pedido', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurarPlan = conPlanAsignado(empresa.emprId);
    const planAlt = conPlanAlternativo(empresa.emprId);
    const restaurarPedidos = cancelarPedidosPendientes(empresa.emprId);
    try {
      const plan = new PlanPage(paginaEmpresa1);
      await plan.abrir();

      const botones = plan.comparativa.locator('[data-testid^="adm-plan-pedir-"]');
      expect(await botones.count()).toBeGreaterThan(0);

      const antes = await plan.pedido.count();

      await botones.first().click();
      await expect(plan.modal).toBeVisible();
      await paginaEmpresa1.locator('#adm-plan-modal-cerrar').click();
      await expect(plan.modal).toBeHidden();
      await expect(plan.pedido).toHaveCount(antes);
    } finally {
      restaurarPedidos();
      planAlt.restaurar();
      restaurarPlan();
    }
  });

  test('el plan actual no tiene botón de pedir', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurarPlan = conPlanAsignado(empresa.emprId);
    try {
      const plan = new PlanPage(paginaEmpresa1);
      await plan.abrir();

      const actual = plan.comparativa.locator('[data-testid="adm-plan-actual"]');
      await expect(actual).toBeVisible();
      const columna = plan.comparativa.locator('th.plan.cur');
      await expect(columna.locator('[data-testid^="adm-plan-pedir-"]')).toHaveCount(0);
    } finally {
      restaurarPlan();
    }
  });
});
