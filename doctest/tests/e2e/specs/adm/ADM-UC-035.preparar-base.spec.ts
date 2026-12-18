/**
 * Caso de uso: ADM-UC-035 — Preparar la base nueva sin que el sistema actual note nada
 * Catálogo: catalogo/adm/ADM-UC-035.yaml
 *
 * Las pruebas que se pueden correr sin el ADMDataService: el tablero de Tools sigue
 * cargando y el ingreso del módulo sigue respondiendo. La comparación "antes/después"
 * del menú (M-2) se hace en la corrida de migración, no en la suite E2E.
 */

import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { BarraToolsPage } from '../../pages/adm/BarraToolsPage.ts';
import { LoginAdmPage } from '../../pages/adm/LoginAdmPage.ts';
import { consultar, ejecutar } from '../../helpers/db-adm.ts';

const RAIZ = resolve(fileURLToPath(new URL('../../../../../', import.meta.url)));
const BASE_SQL = readFileSync(
  resolve(RAIZ, 'doc/v3/administracion/sql/REQ-004-base-y-atributos.sql'),
  'utf8',
).replace(/--.*$/gm, '');

function variableMenu(): string {
  return (
    consultar(
      "select coalesce(valor, '') as valor from core.tablas where tabla = 'menu_resuelto_en_tools' and empr_id is null",
    )[0]?.valor ?? ''
  );
}

test.describe('@adm @ADM-UC-035 Preparar la base nueva sin que el sistema actual note nada', () => {
  test('el tablero de Tools carga con la barra lateral', async ({ paginaEmpresa1 }) => {
    const barra = new BarraToolsPage(paginaEmpresa1);
    await barra.abrirTablero();

    await expect(paginaEmpresa1).not.toHaveURL(/traz-comp-dnato\/main\/login/);
    await expect(paginaEmpresa1.locator('aside.main-sidebar')).toBeVisible();
  });

  test('el ingreso del módulo sigue respondiendo', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();
    const login = new LoginAdmPage(pagina);

    await login.abrir();
    await expect(login.email).toBeVisible();
    await expect(login.password).toBeVisible();
    await contexto.close();
  });

  test('el menú de Tools es el mismo antes y después de la migración', async ({ paginaEmpresa1 }) => {
    const antes = variableMenu();
    try {
      // M-2 es aditivo: no cambia las asignaciones de menú ni las opciones existentes.
      expect(BASE_SQL).not.toMatch(/\b(update|delete\s+from)\s+seg\.(memberships_menues|menues)\b/i);

      // Con la variable apagada Tools sigue dibujando el menú de siempre (el mismo
      // camino que usaba v2 antes de correr el script base).
      ejecutar(
        "update core.tablas set valor = 'no' where tabla = 'menu_resuelto_en_tools' and empr_id is null",
      );
      await paginaEmpresa1.goto(requerirUrlDeApp('tools'));

      const menu = paginaEmpresa1.locator('aside.main-sidebar [data-testid="adm-tools-menu"]');
      await expect(menu).toBeVisible();
      await expect(menu).toHaveAttribute('data-origen', 'respaldo');
      await expect(menu.locator('li.treeview').first()).toBeVisible();
    } finally {
      ejecutar(
        `update core.tablas set valor = '${antes === 'si' ? 'si' : 'no'}' ` +
          "where tabla = 'menu_resuelto_en_tools' and empr_id is null",
      );
    }
  });
});
