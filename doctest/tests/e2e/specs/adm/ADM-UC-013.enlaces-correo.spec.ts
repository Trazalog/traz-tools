/**
 * Caso de uso: ADM-UC-013 — Los enlaces de los correos llevan al módulo
 * Catálogo: catalogo/adm/ADM-UC-013.yaml
 *
 * El registro de la copia manda el correo de activación; el enlace tiene que apuntar
 * a la copia (traz-comp-adm/main/complete/token/...) y no a DNATO. Es el requisito de
 * "todo enlace que arma la copia apunta a la copia" (regla 5 del REQ).
 *
 * El correo se lee por IMAP de la casilla de DocTest (la misma que usa DNATO-UC-002).
 */

import { expect, test } from '@playwright/test';

import { RegistroPage } from '../../pages/dnato/RegistroPage.ts';
import { casillaBase, esperarEnlaceActivacion, hayImap, variantePorPuntos } from '../../fixtures/mail-imap.ts';

// El enlace tiene que incluir el módulo como raíz; uno apuntando a DNATO no matchea.
const ENLACE_ACTIVACION_COPIA =
  /https?:\/\/[^\s"'<>]*traz-comp-adm\/main\/complete\/token\/[A-Za-z0-9_-]+/;

test.describe('@adm @ADM-UC-013 Los enlaces de los correos llevan al módulo', () => {
  test('@smoke el enlace de activación apunta a la copia', async ({ page }) => {
    test.slow();
    if (!hayImap()) {
      throw new Error('Falta DOCTEST_MAIL_IMAP_* en .env: ADM-UC-013 lee el mail de activación por IMAP (Gmail).');
    }

    const registro = new RegistroPage(page);
    const MAX_INTENTOS = 10;
    let direccion = '';
    for (let intento = 1; ; intento++) {
      direccion = variantePorPuntos(casillaBase(), Math.floor(Math.random() * 2048));
      await registro.abrir();
      await registro.completar({
        nombre: 'DocTest',
        apellido: 'Adm013',
        email: direccion,
        razonSocial: `DocTest Adm013 ${Date.now()} ${intento}`,
        telefono: '+54 92645123456',
        pais: 'Argentina',
      });
      await registro.enviar();

      const mensaje = await registro.esperarMensaje(/registro exitoso|ya existe|no es v[áa]lido/i);
      if (/registro exitoso/i.test(mensaje)) break;
      if (!/email.*ya existe/i.test(mensaje) || intento === MAX_INTENTOS) {
        throw new Error(`Registro rechazado: ${mensaje.slice(0, 300)}`);
      }
    }

    const activacion = await esperarEnlaceActivacion(direccion);

    expect(activacion).toMatch(ENLACE_ACTIVACION_COPIA);
  });
});
