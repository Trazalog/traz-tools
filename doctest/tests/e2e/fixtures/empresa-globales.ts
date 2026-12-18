/**
 * Comprobación de una empresa nueva contra los formularios globales (ADM-UC-291).
 *
 * La usan las ampliaciones de DNATO-UC-002-005 (autorregistro) y DNATO-UC-023
 * (alta desde administración): la empresa recién creada tiene que apuntar al
 * global "Entrega Materiales" en "Dónde se usan" del Portal y no tener ningún
 * formulario propio copiado; la entrega directa dibuja ese global.
 */

import { expect, type Page } from '@playwright/test';

import { FormulariosAdmPage } from '../pages/adm/FormulariosAdmPage.ts';
import { EntregaDirectaPage } from '../pages/alm/EntregaDirectaPage.ts';

export async function verificarEmpresaApuntaAlGlobal(
  page: Page,
  opciones: { entregaDirecta?: boolean } = {},
): Promise<void> {
  const portal = new FormulariosAdmPage(page);

  const entrega = await portal.usoDeEmpresa('formulario_entrega_materiales');
  expect(entrega.valor, 'la entrega de materiales tiene que apuntar al global').not.toBe('0');
  expect(entrega.texto, 'el formulario de entrega tiene que ser el global "Entrega Materiales"').toMatch(
    /Entrega Materiales.*\(global\)/i,
  );

  const checklist = await portal.usoDeEmpresa('formulario_checklist_herramientas');
  expect(checklist.valor, 'un punto sin Global al alta queda sin formulario').toBe('0');

  await portal.abrirPortalListado();
  await expect(
    page.locator('[data-testid="adm-formularios-propios"]'),
    'la empresa nueva no tiene que tener ningún formulario copiado',
  ).toHaveCount(0);

  // El superusuario lee la configuración sin empresa (comportamiento de Tools), así
  // que la entrega directa se comprueba con una persona de la empresa, no con él.
  if (opciones.entregaDirecta === false) return;

  const directa = new EntregaDirectaPage(page);
  await directa.abrir();
  expect(await directa.formIdConfigurado(), 'la entrega directa tiene que dibujar el global').toBe(entrega.valor);
  await directa.esperarCamposDibujados();
}
