/**
 * Caso de uso: ADM-UC-191 — Avisarle al administrador que me interesa una funcionalidad
 * Catálogo: catalogo/adm/ADM-UC-191.yaml (estado: validado)
 *
 * El botón "👍 Me interesa" llama a POST /interes. El interés queda guardado y,
 * si la persona vuelve a la vista, ve "Ya avisaste el <fecha>" con el botón apagado.
 *
 * La prueba prepara el aviso y la funcionalidad de otro plan cuando hace falta,
 * y limpia lo que creó, para no depender de corridas anteriores.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { urlPortal } from '../../pages/adm/PortalPage.ts';
import {
  PresentacionPage,
  urlInteres,
} from '../../pages/adm/PresentacionPage.ts';
import {
  borrarInteres,
  conFuncionalidadDeOtroPlan,
  conInteres,
  conOpcionEnPlanConPermiso,
  eliminarInteres,
  empresa1,
} from '../../helpers/adm-fixtures.ts';

test.describe('@adm @ADM-UC-191 Avisar que me interesa una funcionalidad', () => {
  test('tocar "Me interesa" guarda el aviso y apaga el botón', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conFuncionalidadDeOtroPlan(empresa.emprId);
    const restaurarAnterior = borrarInteres(
      empresa.emprId,
      empresa.email,
      opcion.modulo,
      opcion.opcion,
    );
    try {
      const pagina = new PresentacionPage(paginaEmpresa1);
      await pagina.abrirVista(opcion.modulo, opcion.opcion, 'portal');

      await expect(pagina.interes).toBeEnabled();
      await pagina.interes.click();

      await expect(pagina.yaAviso).toContainText(/Ya avisaste el \d{2}\/\d{2}\./);
      await expect(pagina.interes).toBeDisabled();
    } finally {
      eliminarInteres(empresa.emprId, empresa.email, opcion.modulo, opcion.opcion);
      restaurarAnterior();
      opcion.restaurar();
    }
  });

  test('al volver a la vista muestra la fecha del aviso', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conFuncionalidadDeOtroPlan(empresa.emprId);
    const restaurar = conInteres(empresa.emprId, empresa.email, opcion.modulo, opcion.opcion);
    try {
      const pagina = new PresentacionPage(paginaEmpresa1);
      await pagina.abrirVista(opcion.modulo, opcion.opcion, 'portal');

      const antes = (await pagina.yaAviso.innerText()).replace(/\s+/g, ' ');
      expect(antes).toMatch(/Ya avisaste el \d{2}\/\d{2}\./);

      await paginaEmpresa1.reload();

      await expect(pagina.yaAviso).toContainText(/Ya avisaste el \d{2}\/\d{2}\./);
      await expect(pagina.interes).toBeDisabled();
    } finally {
      restaurar();
      opcion.restaurar();
    }
  });

  test('no acepta el aviso de una funcionalidad que ya está en el plan', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const opcion = conOpcionEnPlanConPermiso(empresa.emprId, empresa.nombre, empresa.email);
    try {
      await paginaEmpresa1.goto(urlPortal('/funcionalidades'));
      const pagina = new PresentacionPage(paginaEmpresa1);
      const respuesta = await pagina.enviarInteres(opcion.modulo, opcion.opcion);
      const cuerpo = (await respuesta.json()) as { ok?: boolean; error?: string };

      expect(respuesta.status()).toBe(200);
      expect(cuerpo.ok).toBe(false);
      expect(cuerpo.error).toBe('no_corresponde');
    } finally {
      opcion.restaurar();
    }
  });

  test('sin sesión el POST de "Me interesa" no se acepta', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const respuesta = await contexto.request.post(urlInteres(), {
      form: { adm_token: 'x', modulo: 'ALM', opcion: 'entrega_abm' },
      headers: { 'X-Requested-With': 'XMLHttpRequest' },
    });

    expect(respuesta.status()).toBe(401);

    await contexto.close();
  });
});
