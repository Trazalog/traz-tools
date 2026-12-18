/**
 * Caso de uso: ADM-UC-031 — Ser superusuario por la marca en el usuario
 * Catálogo: catalogo/adm/ADM-UC-031.yaml
 *
 * Depende de la marca `seg.users.superusuario` en el ambiente de test (M-6) y del
 * ADMDataService desplegado. El correo de TOOLS_ADMIN_USER ya no autoriza en el módulo.
 */

import { credenciales, expect, test } from '../../fixtures/auth.ts';
import { ConsolaPage } from '../../pages/adm/ConsolaPage.ts';
import { ejecutar } from '../../helpers/db-adm.ts';
import { credencialesSuperusuario, sesionConCredenciales, sesionSuperusuario } from '../../helpers/sesion.ts';

test.describe('@adm @ADM-UC-031 Ser superusuario por la marca en el usuario', () => {
  test('con la marca, el superusuario entra a la Consola', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    try {
      const consola = new ConsolaPage(pagina);
      await consola.abrir();
      await expect(consola.raiz).toBeVisible();
    } finally {
      await pagina.context().close();
    }
  });

  test('sin la marca, el correo de TOOLS_ADMIN_USER no entra a la Consola', async ({ browser }) => {
    const email = credencialesSuperusuario().email;
    const escapado = email.replace(/'/g, "''");

    // Se le saca la marca solo para esta prueba; siempre se vuelve a dejar como estaba.
    const pagina = await sesionSuperusuario(browser);
    try {
      ejecutar(`update seg.users set superusuario = false where lower(email) = lower('${escapado}')`);

      const consola = new ConsolaPage(pagina);
      await consola.abrir();
      await expect(consola.sinPermiso).toBeVisible();
      await expect(consola.raiz).toHaveCount(0);
    } finally {
      ejecutar(`update seg.users set superusuario = true where lower(email) = lower('${escapado}')`);
      await pagina.context().close();
    }
  });

  test('otro usuario con la marca también entra a la Consola', async ({ browser }) => {
    const otro = credenciales('empresa1');
    const escapado = otro.email.replace(/'/g, "''");

    ejecutar(`update seg.users set superusuario = true where lower(email) = lower('${escapado}')`);
    const pagina = await sesionConCredenciales(browser, otro);
    try {
      const consola = new ConsolaPage(pagina);
      await consola.abrir();
      await expect(consola.raiz).toBeVisible();
    } finally {
      await pagina.context().close();
      ejecutar(`update seg.users set superusuario = false where lower(email) = lower('${escapado}')`);
    }
  });
});
