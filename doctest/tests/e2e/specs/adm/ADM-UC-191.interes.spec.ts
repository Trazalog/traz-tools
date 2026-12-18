/**
 * Caso de uso: ADM-UC-191 — Avisarle al administrador que me interesa una funcionalidad
 * Catálogo: catalogo/adm/ADM-UC-191.yaml (estado: validado)
 *
 * El botón "👍 Me interesa" llama a POST /interes. El interés queda guardado y,
 * si la persona vuelve a la vista, ve "Ya avisaste el <fecha>" con el botón apagado.
 *
 * El aviso es para siempre (decisión aprobada), así que la suite no puede
 * suponer que el botón está disponible: busca una opción sin aviso para el
 * primer toque y una ya avisada para la fecha. Si no encuentra ninguna, se
 * saltea con un mensaje claro en vez de fallar por datos.
 *
 * La prueba de "dos toques a la vez" no va por navegador: se hace con pedidos
 * directos al recurso y está documentada en el plan de REQ-012 (Tarea 4); acá se
 * comprueba el comportamiento visible después de avisar.
 */

import { credenciales, expect, test } from '../../fixtures/auth.ts';
import { urlPortal } from '../../pages/adm/PortalPage.ts';
import {
  PresentacionPage,
  buscarVistaDeOtroPlan,
  urlInteres,
} from '../../pages/adm/PresentacionPage.ts';
import { ejecutar } from '../../helpers/db-adm.ts';

test.describe('@adm @ADM-UC-191 Avisar que me interesa una funcionalidad', () => {
  test('tocar "Me interesa" guarda el aviso y apaga el botón', async ({ paginaEmpresa1 }) => {
    const email = credenciales('empresa1').email.replace(/'/g, "''");
    // La prueba de alta deja su propio aviso: se limpia el de esta persona y
    // funcionalidad para que la corrida siguiente también tenga una opción libre.
    ejecutar(
      `delete from seg.intereses where empr_id = 223 and lower(usuario) = lower('${email}') ` +
        "and modulo = 'ALM' and opcion = 'entrega_abm'",
    );

    const vista = await buscarVistaDeOtroPlan(paginaEmpresa1, 'libre');
    expect(vista, 'tiene que haber una funcionalidad de otro plan sin aviso').not.toBeNull();
    if (!vista) return;

    await vista.pagina.interes.click();

    await expect(vista.pagina.yaAviso).toContainText(/Ya avisaste el \d{2}\/\d{2}\./);
    await expect(vista.pagina.interes).toBeDisabled();
  });

  test('al volver a la vista muestra la fecha del aviso', async ({ paginaEmpresa1 }) => {
    const vista = await buscarVistaDeOtroPlan(paginaEmpresa1, 'avisada');
    if (!vista) {
      test.skip(true, 'No hay ninguna funcionalidad de otro plan con aviso previo.');
      return;
    }

    const antes = (await vista.pagina.yaAviso.innerText()).replace(/\s+/g, ' ');
    expect(antes).toMatch(/Ya avisaste el \d{2}\/\d{2}\./);

    await paginaEmpresa1.reload();

    await expect(vista.pagina.yaAviso).toContainText(/Ya avisaste el \d{2}\/\d{2}\./);
    await expect(vista.pagina.interes).toBeDisabled();
  });

  test('no acepta el aviso de una funcionalidad que ya está en el plan', async ({ paginaEmpresa1 }) => {
    await paginaEmpresa1.goto(urlPortal('/funcionalidades'));
    const fila = paginaEmpresa1.locator('tbody[data-grupo="activa"] tr[data-modulo]').first();
    if ((await fila.count()) === 0) {
      test.skip(true, 'La empresa de prueba no tiene funcionalidades activas para probar el rechazo.');
      return;
    }

    const modulo = (await fila.getAttribute('data-modulo')) ?? '';
    const opcion = (await fila.getAttribute('data-opcion')) ?? '';
    const pagina = new PresentacionPage(paginaEmpresa1);
    const respuesta = await pagina.enviarInteres(modulo, opcion);
    const cuerpo = (await respuesta.json()) as { ok?: boolean; error?: string };

    expect(respuesta.status()).toBe(200);
    expect(cuerpo.ok).toBe(false);
    expect(cuerpo.error).toBe('no_corresponde');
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
