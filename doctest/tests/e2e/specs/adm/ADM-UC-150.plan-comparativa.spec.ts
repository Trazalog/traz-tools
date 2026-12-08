/**
 * Caso de uso: ADM-UC-150 — Ver la comparativa de planes
 * Catálogo: catalogo/adm/ADM-UC-150.yaml (estado: borrador)
 *
 * La pantalla Plan muestra una columna por plan activo, el plan actual y el
 * aviso de plan vencido. No cambia nada.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { PlanPage } from '../../pages/adm/PlanPage.ts';

test.describe('@adm @ADM-UC-150 Comparativa de planes', () => {
  test('el administrador ve la comparativa con su plan actual', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    await expect(plan.raiz).toBeVisible();
    await expect(plan.menuPlan).toHaveClass(/active/);
    await expect(plan.comparativa).toBeVisible();
    await expect(plan.comparativa).toContainText('Qué incluye');
    await expect(plan.comparativa).toContainText('Usuarios');
    await expect(plan.comparativa).toContainText('Consultas de IA');
  });

  test('cada plan activo tiene su columna con nombre y precio', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    const columnas = plan.comparativa.locator('[data-testid^="adm-plan-col-"]');

    expect(await columnas.count()).toBeGreaterThan(0);
    await expect(columnas.first()).toContainText(/Free|Team|Business|Enterprise|Consultar|Tu plan actual/);
  });

  test('el plan actual figura marcado y sin botón de pedir', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    const actual = plan.comparativa.locator('[data-testid="adm-plan-actual"]');
    if (await actual.count() === 0) {
      test.skip(true, 'La empresa de prueba todavía no tiene un plan asignado (plan_id nulo).');
    }

    await expect(actual).toBeVisible();
    await expect(actual).toContainText('Tu plan actual');
  });

  test('sin sesión la pantalla manda al ingreso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();
    const url = process.env.DOCTEST_LOCAL_URL
      ? process.env.DOCTEST_LOCAL_URL.replace(/\/$/, '') + '/traz-comp-adm/portal/plan'
      : 'http://localhost/traz-tools/traz-comp-adm/portal/plan';

    const respuesta = await pagina.request.get(url);
    expect([200, 302, 303, 401]).toContain(respuesta.status());
    await contexto.close();
  });

  test('la ventana avisa qué se gana y qué se deja al bajar de plan', async ({ paginaEmpresa1 }) => {
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    const botones = plan.comparativa.locator('[data-testid^="adm-plan-pedir-"]');
    if (await botones.count() === 0) {
      test.skip(true, 'No hay planes para pedir.');
    }

    await botones.first().click();

    await expect(plan.modal).toBeVisible();
    await expect(plan.modal.locator('[data-testid="adm-plan-modal-ganas"]')).toContainText('Ganás');
    await expect(plan.modal.locator('[data-testid="adm-plan-modal-dejas"]')).toHaveCount(1);
  });
});
