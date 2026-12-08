/**
 * Caso de uso: ADM-UC-135 — Ver en Tools el menú que me toca
 * Catálogo: catalogo/adm/ADM-UC-135.yaml (estado: borrador)
 *
 * ⏸️ PENDIENTE: la Tarea 13 (núcleo de Tools) ya está implementada y aprobada
 * (doc/v3/administracion/IMPACTO_MENU_RESUELTO_REQ009.md), pero el caso sigue en
 * borrador y falta un ambiente con Apache + MI para correr la prueba.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

test.describe('@adm @ADM-UC-135 Menú lateral de Tools', () => {
  test.fixme('con la variable apagada el menú es el de hoy', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(requerirUrlDeApp('tools'));
    await expect(paginaEmpresa1.locator('[data-testid="adm-tools-menu"]')).toHaveAttribute('data-origen', 'respaldo');
  });

  test.fixme('con la variable encendida el menú sale del servicio', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(requerirUrlDeApp('tools'));
    await expect(paginaEmpresa1.locator('[data-testid="adm-tools-menu"]')).toHaveAttribute('data-origen', 'resuelto');
  });
});
