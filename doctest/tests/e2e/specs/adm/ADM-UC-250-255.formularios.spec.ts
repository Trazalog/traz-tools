/**
 * Casos: ADM-UC-250, ADM-UC-251, ADM-UC-252, ADM-UC-253, ADM-UC-254 y ADM-UC-255.
 * Catálogo: catalogo/adm/ADM-UC-250.yaml a ADM-UC-255.yaml.
 *
 * Prueba funcional de las pantallas de Formularios del Portal (listado,
 * constructor, vista previa, copia y "Dónde se usan") y de Formularios globales
 * de la Consola (globales y puntos de uso).
 *
 * Reglas:
 *   - Los datos de prueba llevan el prefijo DOC-REQ015- y un sello de tiempo.
 *   - Se usa la pila local (Apache + MI + base) y las credenciales de doctest/.env.
 *   - Si falta el superusuario, la prueba de la Consola se saltea con el motivo.
 *   - El caso de otra empresa usa la empresa 2 contra un formulario de la 1.
 */

import { expect } from '@playwright/test';

import { test, credenciales } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { LoginAdmPage } from '../../pages/adm/LoginAdmPage.ts';

const BASE = (): string => requerirUrlDeApp('tools').replace(/\/$/, '');
const SELLO = new Date().toISOString().replace(/\D/g, '').slice(8, 14);
const NOMBRE = `DOC-REQ015-${SELLO}`;
const COPIA = `DOC-REQ015-COPIA-${SELLO}`;
const GLOBAL = `DOC-REQ015-GLOBAL-${SELLO}`;

let formId = 0;

test.describe.configure({ mode: 'serial' });

async function loginEmpresa(page: import('@playwright/test').Page, empresa: 'empresa1' | 'empresa2'): Promise<void> {
  const datos = credenciales(empresa);
  const login = new LoginAdmPage(page);
  await login.abrir();
  await login.email.fill(datos.email);
  await login.password.fill(datos.password);
  await login.ingresar.click({ noWaitAfter: true });
  await page.waitForFunction(() => !location.pathname.includes('/main/login'), null, { timeout: 40_000 }).catch(() => undefined);
  await page.waitForTimeout(1200);
}

async function loginSuper(page: import('@playwright/test').Page): Promise<boolean> {
  const email = process.env.DOCTEST_LOCAL_SUPER_USER?.trim();
  const pass = process.env.DOCTEST_LOCAL_SUPER_PASS?.trim();
  if (!email || !pass) {
    return false;
  }
  const login = new LoginAdmPage(page);
  await login.abrir();
  await login.email.fill(email);
  await login.password.fill(pass);
  await login.ingresar.click({ noWaitAfter: true });
  await page.waitForFunction(() => !location.pathname.includes('/main/login'), null, { timeout: 40_000 }).catch(() => undefined);
  await page.waitForTimeout(1200);
  if (page.url().includes('seleccionar_empresa')) {
    await page.locator('.tz-sel__card-btn').first().click({ noWaitAfter: true });
    await page.waitForTimeout(2500);
  }

  return !page.url().includes('main/login');
}

test.describe('@adm @REQ-015 Formularios de la empresa', () => {
  test('@smoke @ADM-UC-250 @ADM-UC-254 ADM-UC-250/254 el Portal muestra el listado y los puntos de uso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const page = await contexto.newPage();
    await loginEmpresa(page, 'empresa1');

    await page.goto(`${BASE()}/traz-comp-adm/portal/formularios`);
    await page.waitForLoadState('domcontentloaded');

    await expect(page.locator('[data-testid="adm-formularios"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-formularios-nuevo"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-formularios-tab-lista"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-formularios-tab-uso"]')).toBeVisible();

    await page.locator('[data-testid="adm-formularios-tab-uso"]').click();
    await expect(page.locator('[data-testid="adm-formularios-uso"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-uso-formulario_entrega_materiales"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-uso-formulario_salida_herramientas"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-uso-formulario_checklist_herramientas"]')).toBeVisible();
    // Salida y recepción de pañol comparten clave: son una sola fila (F-04).
    await expect(page.locator('[data-testid="adm-uso-formulario_recepcion_herramientas"]')).toHaveCount(0);

    await contexto.close();
  });

  test('@ADM-UC-251 @ADM-UC-252 @ADM-UC-253 ADM-UC-251/252/253 crear, publicar, vista previa y copiar', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const page = await contexto.newPage();
    await loginEmpresa(page, 'empresa1');

    await page.goto(`${BASE()}/traz-comp-adm/portal/formulario/nuevo`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('[data-testid="adm-constructor"]')).toBeVisible();

    await page.locator('[data-testid="adm-constructor-nombre"]').fill(NOMBRE);
    await page.locator('[data-testid="adm-tipo-input"]').click();
    await page.locator('[data-testid="adm-campo-etiqueta"]').fill('Nombre completo');
    await expect(page.locator('[data-testid="adm-campo-nombre"]')).toHaveValue('nombre_completo');

    await page.locator('[data-testid="adm-constructor-guardar"]').click();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(900);
    await expect(page.locator('[data-testid="adm-constructor-ok"]')).toContainText('Guardamos');
    formId = Number((page.url().match(/formulario\/(\d+)/) || [])[1] || 0);
    expect(formId).toBeGreaterThan(0);

    await page.locator('[data-testid="adm-constructor-publicar"]').click();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(900);
    await expect(page.locator('[data-testid="adm-constructor-ok"]')).toContainText('Guardamos');

    // Vista previa: dibuja el campo y no muestra el botón Guardar visible.
    await page.locator('[data-testid="adm-constructor-vista-previa"]').click();
    const previa = page.locator('#previa-contenido');
    await expect(previa).toContainText('Nombre completo', { timeout: 20_000 });
    await expect(previa.locator('.frm-save')).toHaveClass(/hidden/);
    await page.locator('#cerrar-previa').click();

    // Listado: el formulario aparece publicado.
    await page.goto(`${BASE()}/traz-comp-adm/portal/formularios`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(600);
    const fila = page.locator(`[data-testid="adm-formulario-${formId}"]`);
    await expect(fila).toContainText(NOMBRE);
    await expect(fila).toContainText('Publicado');

    // Vista previa desde el listado.
    await fila.locator('[data-testid="adm-formulario-vista-previa"]').click();
    await expect(page.locator('#previa-contenido')).toContainText('Nombre completo', { timeout: 20_000 });
    await page.locator('#modal-previa [data-cerrar="modal-previa"]').click();

    // Duplicar (copia en borrador).
    await fila.locator('[data-testid="adm-formulario-duplicar"]').click();
    await page.locator('#copia-nombre').fill(COPIA);
    await page.locator('[data-testid="adm-copia-confirmar"]').click();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(900);
    await expect(page.locator('[data-testid="adm-constructor-aviso-copia"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-constructor-nombre"]')).toHaveValue(COPIA);

    await contexto.close();
  });

  test('@ADM-UC-255 ADM-UC-255 la Consola muestra globales y puntos de uso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const page = await contexto.newPage();
    const haySuper = await loginSuper(page);
    test.skip(!haySuper, 'Faltan DOCTEST_LOCAL_SUPER_USER / DOCTEST_LOCAL_SUPER_PASS en doctest/.env.');

    await page.goto(`${BASE()}/traz-comp-adm/consola/formularios`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('[data-testid="adm-consola-formularios"]')).toBeVisible();
    // La base de TEST puede no tener globales: en ese caso la pantalla muestra el vacío.
    await expect(page.locator('[data-testid="adm-consola-formularios-nuevo"]')).toBeVisible();

    await page.locator('[data-testid="adm-puntos-uso-tab"]').click();
    await expect(page.locator('[data-testid="adm-puntos-uso"]')).toBeVisible();
    await expect(page.locator('[data-testid="adm-punto-formulario_entrega_materiales"]')).toBeVisible();

    // Alta de un global mínimo.
    await page.goto(`${BASE()}/traz-comp-adm/consola/formulario/nuevo`);
    await page.waitForLoadState('domcontentloaded');
    await page.locator('[data-testid="adm-constructor-nombre"]').fill(GLOBAL);
    await page.locator('[data-testid="adm-tipo-input"]').click();
    await page.locator('[data-testid="adm-campo-etiqueta"]').fill('Nombre');
    await page.locator('[data-testid="adm-constructor-guardar"]').click();
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(900);
    await expect(page.locator('[data-testid="adm-constructor-ok"]')).toContainText('Guardamos');
    const idGlobal = Number((page.url().match(/formulario\/(\d+)/) || [])[1] || 0);
    expect(idGlobal).toBeGreaterThan(0);

    await page.goto(`${BASE()}/traz-comp-adm/consola/formularios`);
    await page.waitForLoadState('domcontentloaded');
    await page.waitForTimeout(600);
    await expect(page.locator(`[data-testid="adm-global-${idGlobal}"]`)).toContainText(GLOBAL);

    await contexto.close();
  });

  test('@ADM-UC-250 ADM-UC-250 un formulario de otra empresa da 404', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const page = await contexto.newPage();
    await loginEmpresa(page, 'empresa2');

    // 76 es "Entrega Materiales" de la empresa 1: para la empresa 2 no existe.
    await page.goto(`${BASE()}/traz-comp-adm/portal/formulario/76`);
    await page.waitForLoadState('domcontentloaded');
    await expect(page.locator('[data-testid="adm-no-existe"]')).toBeVisible();

    await contexto.close();
  });
});
