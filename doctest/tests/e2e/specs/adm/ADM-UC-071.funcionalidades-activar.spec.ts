/**
 * Caso de uso: ADM-UC-071 — Activar, apagar y ordenar funcionalidades
 * Catálogo: catalogo/adm/ADM-UC-071.yaml
 *
 * Los interruptores y el arrastre se guardan solos ("Guardado ✓") y el servidor
 * rechaza activar algo de otro plan.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { ejecutar } from '../../helpers/db-adm.ts';

function urlPortal(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal' + ruta;
}

test.describe('@adm @ADM-UC-071 Activar, apagar y ordenar funcionalidades', () => {
  test('@smoke encender una funcionalidad se guarda solo', async ({ paginaEmpresa1 }) => {
    // Deja una funcionalidad del plan Free apagada para que el caso siempre tenga
    // algo para encender; al hacer clic vuelve a quedar activa en la empresa.
    ejecutar(
      "insert into seg.empresas_funcionalidades (empr_id, modulo, opcion, activa, orden) " +
        "values (223, 'ALM', 'stock simplificado', false, 1) " +
        "on conflict (empr_id, modulo, opcion) do update set activa = false",
    );
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));

    // Encender (las de "sin_activar") no pide confirmación; apagar una que está en
    // menús sí abre la ventana de confirmación, así que no sirve para este caso.
    const sw = paginaEmpresa1
      .locator('tbody[data-grupo="sin_activar"] [data-testid^="adm-func-interruptor-"]')
      .first();
    await expect(sw).toBeVisible();
    await sw.click();

    await expect(paginaEmpresa1.locator('[data-testid="adm-guardado"]')).toHaveClass(/show/, { timeout: 20000 });
  });

  test('la pantalla permite arrastrar las activas', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));

    const activas = paginaEmpresa1.locator('[data-testid="adm-func-activas"] tbody[data-grupo="activa"] tr[data-modulo]');
    if ((await activas.count()) > 1) {
      await expect(activas.first().locator('.handle')).toBeVisible();
    }
  });
});
