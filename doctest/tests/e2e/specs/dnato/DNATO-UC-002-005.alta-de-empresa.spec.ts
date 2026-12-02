/**
 * Casos de uso: DNATO-UC-002 (activación), UC-003 (información adicional),
 * UC-004 (alta de la empresa) y UC-005 (bienvenida).
 * Catálogo: catalogo/dnato/DNATO-UC-00{2,3,4,5}.yaml
 *
 * ⚠️ Etiquetado `@alta-empresa` y EXCLUIDO de las corridas normales: cada ejecución
 * crea una empresa real con sus 16 roles, su establecimiento, su depósito y cinco
 * usuarios, y no hay forma automática de darla de baja (queda anotado como deuda en
 * el registro de hallazgos). Se corre a demanda:
 *
 *     npm run test:alta-empresa
 *
 * Usa el flujo compartido `registrar-empresa.ts`, que lee el correo de activación
 * por IMAP (Gmail) en vez de depender de una casilla descartable.
 */

import { expect, test } from '@playwright/test';

import { crearCapturador } from '../../fixtures/capturas.ts';
import { registrarEmpresa } from '../../flows/registrar-empresa.ts';

test.describe('@dnato @alta-empresa @DNATO-UC-002 @DNATO-UC-003 @DNATO-UC-004 @DNATO-UC-005 Alta completa de una empresa', () => {
  test('registra, activa, completa los datos y deja la empresa lista para usar', async ({ page }) => {
    test.setTimeout(600_000);

    const cap = crearCapturador('dnato-002-005');
    const empresa = await registrarEmpresa(page, cap);

    expect(empresa.razonSocial).toContain('DocTest');

    const texto = (await page.locator('body').innerText()).replace(/\s+/g, ' ');
    expect(texto).toMatch(/Registro Completado|bienvenid/i);
    for (const alias of ['usuario@', 'almacen@', 'panol@', 'produccion@', 'mantenimiento@']) {
      expect(texto).toContain(alias);
    }
  });
});
