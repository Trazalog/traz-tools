/**
 * Caso de uso: ADM-UC-133 — Apagar una funcionalidad que está en menús
 * Catálogo: catalogo/adm/ADM-UC-133.yaml
 *
 * Apagar una funcionalidad que está en un menú muestra el aviso; Cancelar deja
 * el interruptor encendido. La prueba prepara una opción activa en el plan de
 * la empresa y un menú que la incluye, para no depender de datos previos.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import {
  conMenuParaOpcion,
  conOpcionEnPlanConPermiso,
  empresa1,
} from '../../helpers/adm-fixtures.ts';

function urlFuncionalidades(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal/funcionalidades';
}

test.describe('@adm @ADM-UC-133 Aviso en Funcionalidades', () => {
  test('Cancelar el aviso deja la funcionalidad encendida', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conOpcionEnPlanConPermiso(empresa.emprId, empresa.nombre, empresa.email);
    const restaurarMenu = conMenuParaOpcion(
      empresa.emprId,
      opcion.modulo,
      opcion.opcion,
      empresa.email,
    );

    try {
      await paginaEmpresa1.goto(urlFuncionalidades());

      const fila = paginaEmpresa1.locator(
        `tbody[data-grupo="activa"] tr[data-modulo="${opcion.modulo}"][data-opcion="${opcion.opcion}"]`,
      );
      await expect(fila).toHaveCount(1);
      const sw = fila.locator('.switch.on');
      await expect(sw).toHaveCount(1);

      await sw.click();

      const aviso = paginaEmpresa1.locator('[data-testid="adm-func-aviso-menus"]');
      await expect(aviso).toBeVisible();
      await expect(aviso).toContainText('dejará de verse');

      await paginaEmpresa1.locator('[data-testid="adm-func-aviso-cancelar"]').click();
      await expect(aviso).toBeHidden();
      await expect(sw).toHaveClass(/on/);
    } finally {
      restaurarMenu();
      opcion.restaurar();
    }
  });
});
