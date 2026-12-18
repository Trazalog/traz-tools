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
 * Usa `RegistroPage`, que abre la identidad configurada (la copia del módulo
 * Administración si `DOCTEST_<ambiente>_URL_IDENTIDAD` está seteada). El correo de
 * activación se lee por IMAP (Gmail), no por una casilla descartable.
 */

import { expect, test } from '@playwright/test';

import { RegistroPage } from '../../pages/dnato/RegistroPage.ts';
import { LoginPage } from '../../pages/dnato/LoginPage.ts';
import { casillaBase, esperarEnlaceActivacion, hayImap, variantePorPuntos } from '../../fixtures/mail-imap.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { verificarEmpresaApuntaAlGlobal } from '../../fixtures/empresa-globales.ts';

test.describe('@dnato @alta-empresa @DNATO-UC-002 @DNATO-UC-003 @DNATO-UC-004 @DNATO-UC-005 @ADM-UC-291 Alta completa de una empresa', () => {
  test('registra, activa, completa los datos y deja la empresa lista para usar', async ({ page, browser }) => {
    test.setTimeout(600_000);
    if (!hayImap()) {
      throw new Error('Falta DOCTEST_MAIL_IMAP_* en .env para leer el correo de activación.');
    }

    const marca = new Date().toISOString().slice(2, 16).replace(/[-:T]/g, '');
    const razonSocial = `DocTest Alta ${marca}`;
    const password = 'Doctest2026!';

    // DNATO-UC-001 — registro. La app no acepta "+" en el correo, así que se
    // usan variantes con puntos; si el email ya existe, se prueba otra.
    const registro = new RegistroPage(page);
    let email = '';
    let registrado = false;
    for (let intento = 0; intento < 8 && !registrado; intento++) {
      email = variantePorPuntos(casillaBase(), Math.floor(Math.random() * 16384));
      await registro.abrir();
      await registro.completar({
        nombre: 'DocTest',
        apellido: 'Alta',
        email,
        razonSocial,
        telefono: '+54 92645123456',
        pais: 'Argentina',
      });
      await registro.enviar();
      const mensaje = await registro.esperarMensaje(
        /registro exitoso|ya existe|ya está en uso|formato de email/i,
        120_000,
      );
      if (/registro exitoso/i.test(mensaje)) {
        registrado = true;
        break;
      }
      if (!/ya existe|ya está en uso/i.test(mensaje)) {
        throw new Error(`Registro rechazado: ${mensaje}`);
      }
    }
    if (!registrado) {
      throw new Error('No se pudo registrar con un correo libre después de 8 intentos.');
    }

    // DNATO-UC-002 — activación: el enlace llega por correo y lo lee el propio test
    const enlace = await esperarEnlaceActivacion(email);
    await page.goto(enlace, { waitUntil: 'domcontentloaded' });
    await page.locator('input[name="password"]').fill(password);
    await page.locator('input[name="passconf"]').fill(password);
    await page.locator('input[type="submit"]').first().click({ noWaitAfter: true });
    await page.waitForLoadState('networkidle', { timeout: 180_000 }).catch(() => {});

    // DNATO-UC-003 — información adicional: tres preguntas obligatorias
    await expect(page.getByText(/informaci[óo]n adicional/i).first()).toBeVisible({ timeout: 60_000 });
    for (const respuesta of ['Internet', 'Minería', '5 a 20']) {
      await page.getByText(respuesta, { exact: true }).first().click();
    }
    // El formulario de información adicional usa un botón "Guardar" con JS,
    // no un submit clásico; se prueban las dos variantes.
    const guardar = page.getByRole('button', { name: /Guardar/i }).first();
    if (await guardar.count()) {
      await guardar.click({ noWaitAfter: true });
    } else {
      await page.locator('input[type="submit"], button[type="submit"]').first().click({ noWaitAfter: true });
    }
    // El botón Guardar hace un AJAX y recién después redirige con JS a
    // register/crearEmpresa (o a register/elegirPlan). Hay que esperar esa
    // navegación real: si se navega a mano antes, se pisa el POST en curso.
    await page
      .waitForURL(/register\/(?:crearEmpresa|elegirPlan)/i, { timeout: 120_000 })
      .catch(() => {});
    await page.waitForLoadState('domcontentloaded', { timeout: 120_000 }).catch(() => {});

    // DNATO-UC-004 — alta de la empresa
    if (!/register\/(?:crearEmpresa|elegirPlan)/i.test(page.url())) {
      for (let intento = 0; intento < 3; intento++) {
        try {
          await page.goto(page.url().replace(/register\/.*$/, 'register/crearEmpresa'), {
            waitUntil: 'domcontentloaded',
          });
          break;
        } catch {
          await page.waitForTimeout(2000);
        }
      }
    }
    // REQ-010 (ADM-UC-154): desde la copia de identidad, antes de los datos de la
    // empresa está el paso "Elegí tu plan". Si el controlador redirige allí, se
    // elige el plan base (gratuito) y se sigue a crearEmpresa.
    const cuit = page.locator('input[name="cuit"]');
    if ((await cuit.count()) === 0) {
      await expect(page.locator('[data-testid="adm-registro-plan"]')).toBeVisible({ timeout: 60_000 });
      const planBase = page.locator('.reg-plan-card.base button[name="plan_id"]');
      const botonPlan = (await planBase.count()) > 0 ? planBase.first() : page.locator('button[name="plan_id"]').first();
      await botonPlan.click({ noWaitAfter: true });
      await page.waitForURL(/register\/crearEmpresa/i, { timeout: 60_000 }).catch(() => {});
      await expect(cuit).toBeVisible({ timeout: 60_000 });
    }
    const dominio = page.locator('input[name="company_domain"]');
    if (await dominio.count()) await dominio.fill(`doctest-${marca}.com`);
    await cuit.fill(`30-${marca.slice(-8)}-9`);
    await page.locator('select[name="prov_id"]').selectOption({ label: 'San Juan' });
    await page.locator('select[name="loca_id"] option').nth(1).waitFor({ state: 'attached', timeout: 60_000 });
    await page.locator('select[name="loca_id"]').selectOption({ index: 1 });
    await page.locator('input[type="submit"], button[type="submit"]').first().click({ noWaitAfter: true });

    // DNATO-UC-005 — bienvenida con los usuarios iniciales
    await expect(page.getByText(/registro completado/i).first()).toBeVisible({ timeout: 180_000 });
    const texto = (await page.locator('body').innerText()).replace(/\s+/g, ' ');
    for (const alias of ['usuario@', 'almacen@', 'panol@', 'produccion@', 'mantenimiento@']) {
      expect(texto).toContain(alias);
    }

    // ADM-UC-291: la empresa nueva apunta al global "Entrega Materiales" y no
    // tiene formularios propios copiados. Se comprueba con la sesión del
    // administrador recién creado, entrando a Tools por el ingreso real.
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const admin = await contexto.newPage();
    try {
      const login = new LoginPage(admin);
      await login.abrir(requerirUrlDeApp('dnato'));
      await login.ingresar({ email, password, empresa: razonSocial });
      await verificarEmpresaApuntaAlGlobal(admin);
    } finally {
      await contexto.close();
    }
  });
});
