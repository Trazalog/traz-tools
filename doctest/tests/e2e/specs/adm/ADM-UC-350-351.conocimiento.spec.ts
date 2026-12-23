/**
 * Casos de uso: ADM-UC-350 — Entrar a Conocimiento según el rol en Trazalog
 *               ADM-UC-351 — Trabajar en las pantallas de Conocimiento
 * Catálogo: catalogo/adm/ADM-UC-350.yaml y ADM-UC-351.yaml (borradores, REQ-020)
 *
 * Conocimiento (Faustino y la curaduría) pasó de DNATO a Administración. Se prueba
 * el permiso por rol (pantallas y motor), el código de seguridad y lo básico de
 * Temas y Curaduría. Nada de lo que se prueba llama a la IA.
 *
 * Usuarios: DOCTEST_<ENTORNO>_CONOCIMIENTO_{EXPERTO,CURADOR,CLIENTE}_{USER,PASS} en
 * doctest/.env. Si faltan, las pruebas se saltean con un aviso (no fallan).
 */

import { expect, test, type Browser, type Page } from '@playwright/test';

import { entornoActual } from '../../config/apps.ts';
import { LoginAdmPage, urlLoginAdm } from '../../pages/adm/LoginAdmPage.ts';

type Rol = 'EXPERTO' | 'CURADOR' | 'CLIENTE';

const PANTALLAS_EXPERTO = ['entrevistas', 'documentos', 'temas', 'validacion'];
const PANTALLAS_CURADOR = ['curaduria', 'conocimiento', 'feedback', 'entrevista_inicial'];

function credenciales(rol: Rol): { email: string; password: string } | null {
  const e = entornoActual().toUpperCase().replace(/-/g, '_');
  const email = process.env[`DOCTEST_${e}_CONOCIMIENTO_${rol}_USER`]?.trim();
  const password = process.env[`DOCTEST_${e}_CONOCIMIENTO_${rol}_PASS`]?.trim();
  return email && password ? { email, password } : null;
}

function url(pantalla = ''): string {
  return urlLoginAdm().replace(/main\/login$/, 'conocimiento/' + pantalla);
}

/** Entra por el ingreso de Administración y queda con la sesión abierta. */
async function sesion(browser: Browser, rol: Rol): Promise<Page> {
  const c = credenciales(rol);
  test.skip(!c, `Faltan los usuarios de Conocimiento (${rol}) en doctest/.env`);
  const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
  const pagina = await contexto.newPage();
  const login = new LoginAdmPage(pagina);
  await login.abrir();
  await expect(login.email).toBeVisible();
  // Se manda el formulario del ingreso con la sesión del navegador, sin seguir la
  // redirección: después del ingreso Administración manda al tablero de Tools, que en una
  // copia local puede no estar servido (la constante DE apunta a http://localhost/traz-tools/)
  // y su página de error cortaría la navegación siguiente. El ingreso en sí lo prueban
  // los casos ADM-UC-010 a 014.
  const formulario = login.email.locator('xpath=ancestor::form');
  const accion = new URL((await formulario.getAttribute('action')) || urlLoginAdm(), pagina.url()).toString();
  const campos: Record<string, string> = {};
  for (const campo of await formulario.locator('input[type=hidden]').all()) {
    const n = await campo.getAttribute('name');
    if (n) campos[n] = (await campo.getAttribute('value')) ?? '';
  }
  const r = await pagina.request.post(accion, {
    form: { ...campos, email: c!.email, password: c!.password },
    maxRedirects: 0,
  });
  expect(r.status(), 'el ingreso redirige').toBeLessThan(400);
  expect(r.headers()['location'] ?? '', 'el ingreso no vuelve al formulario').not.toMatch(/main\/login/);
  return pagina;
}

/** Pide una acción al motor desde la página, con o sin el código de seguridad. */
async function motor(pagina: Page, accion: string, conCodigo = true): Promise<number> {
  return pagina.evaluate(
    async ([base, acc, con]) => {
      const token = document.querySelector('meta[name="adm-token"]')?.getAttribute('content') ?? '';
      const headers: Record<string, string> = { 'X-Requested-With': 'XMLHttpRequest', 'Content-Type': 'application/json' };
      if (con) headers['X-ADM-Token'] = token;
      const r = await fetch(base + 'motor/' + acc, { method: 'POST', headers, body: '' });
      return r.status;
    },
    [url(), accion, conCodigo] as const,
  );
}

test.describe('@adm @ADM-UC-350 Entrar a Conocimiento según el rol en Trazalog', () => {
  test('la curadora ve las 8 pantallas, con el dibujo del módulo y sin errores', async ({ browser }) => {
    const pagina = await sesion(browser, 'CURADOR');
    const errores: string[] = [];
    pagina.on('pageerror', (e) => errores.push(e.message));

    await pagina.goto(url());
    await expect(pagina.getByTestId('adm-conocimiento-inicio')).toBeVisible();
    await expect(pagina.getByTestId('adm-conocimiento-quien')).toContainText('Curador Trazalog');
    for (const p of [...PANTALLAS_EXPERTO, ...PANTALLAS_CURADOR]) {
      await expect(pagina.getByTestId(`adm-conocimiento-tarjeta-${p}`)).toBeVisible();
      await expect(pagina.getByTestId(`adm-conocimiento-menu-${p}`)).toBeVisible();
    }
    // Sin Bootstrap: el dibujo es el de la hoja compartida del módulo.
    expect(await pagina.evaluate(() => Array.from(document.styleSheets).some((s) => (s.href ?? '').includes('bootstrap')))).toBe(false);

    for (const p of [...PANTALLAS_EXPERTO, ...PANTALLAS_CURADOR]) {
      await pagina.goto(url(p));
      await expect(pagina.getByTestId(`adm-conocimiento-${p}`)).toBeVisible();
      await expect(pagina.locator('.cargando:visible:not(:empty)')).toHaveCount(0, { timeout: 30_000 });
      await expect(pagina.getByTestId('adm-conocimiento-aviso')).toBeHidden();
    }
    expect(errores).toEqual([]);
    await pagina.context().close();
  });

  test('el experto ve solo sus 4 pantallas y no entra a las del curador', async ({ browser }) => {
    const pagina = await sesion(browser, 'EXPERTO');
    await pagina.goto(url());
    await expect(pagina.getByTestId('adm-conocimiento-quien')).toContainText('Experto Trazalog');
    for (const p of PANTALLAS_EXPERTO) await expect(pagina.getByTestId(`adm-conocimiento-menu-${p}`)).toBeVisible();
    for (const p of PANTALLAS_CURADOR) await expect(pagina.getByTestId(`adm-conocimiento-menu-${p}`)).toHaveCount(0);

    await pagina.goto(url('curaduria'));
    await expect(pagina.locator('body')).toContainText('No tenés acceso');
    await expect(pagina.getByTestId('adm-conocimiento-curaduria')).toHaveCount(0);

    // El motor aplica el mismo permiso que las pantallas.
    await pagina.goto(url());
    expect(await motor(pagina, 'temas')).toBe(200);
    expect(await motor(pagina, 'curaduria')).toBe(403);
    await pagina.context().close();
  });

  test('un usuario de un cliente no entra', async ({ browser }) => {
    const pagina = await sesion(browser, 'CLIENTE');
    const r = await pagina.goto(url());
    expect(r?.status()).toBe(403);
    await expect(pagina.locator('body')).toContainText('No tenés acceso');
    await expect(pagina.getByTestId('adm-conocimiento-menu')).toHaveCount(0);
    await pagina.context().close();
  });

  test('sin sesión lleva al ingreso', async ({ browser }) => {
    const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
    const pagina = await contexto.newPage();
    await pagina.goto(url('temas'));
    await expect(pagina).toHaveURL(/\/main\/login/);
    await contexto.close();
  });

  test('un envío al motor sin el código de seguridad se rechaza', async ({ browser }) => {
    const pagina = await sesion(browser, 'CURADOR');
    await pagina.goto(url());
    expect(await motor(pagina, 'yo', false)).toBe(403);
    expect(await motor(pagina, 'yo', true)).toBe(200);
    await pagina.context().close();
  });
});

test.describe('@adm @ADM-UC-351 Trabajar en las pantallas de Conocimiento', () => {
  test('alta y archivo de un tema en Temas', async ({ browser }) => {
    const pagina = await sesion(browser, 'CURADOR');
    const nombre = `DocTest REQ-020 ${new Date().toISOString().slice(0, 16).replace('T', ' ')}`;
    await pagina.goto(url('temas'));
    await expect(pagina.locator('#temas table')).toBeVisible({ timeout: 30_000 });

    await pagina.locator('#ft-nombre').fill(nombre);
    await pagina.locator('#ft-desc').fill('Tema de prueba automática: queda archivado.');
    await pagina.locator('#ft-guardar').click();
    await expect(pagina.getByTestId('adm-conocimiento-aviso')).toContainText('Tema agregado a la agenda.', { timeout: 30_000 });

    const fila = pagina.locator('#temas tr', { hasText: nombre });
    await expect(fila).toBeVisible({ timeout: 30_000 });
    await fila.locator('.archivar').click();
    await expect(pagina.getByTestId('adm-conocimiento-aviso')).toContainText('archivado', { timeout: 30_000 });
    await expect(pagina.locator('#temas tr', { hasText: nombre })).toHaveCount(0, { timeout: 30_000 });
    await pagina.context().close();
  });

  test('las pestañas de Curaduría y el tamaño de letra', async ({ browser }) => {
    const pagina = await sesion(browser, 'CURADOR');
    await pagina.goto(url('curaduria'));
    const pestanas = pagina.getByTestId('adm-conocimiento-curaduria-pestanas');
    await expect(pestanas).toBeVisible();

    for (const [pestana, panel] of [['documentos', '#t-documentos'], ['candidatos', '#t-candidatos'], ['hechos', '#t-hechos']]) {
      await pagina.getByTestId(`adm-conocimiento-pestana-${pestana}`).click();
      await expect(pagina.getByTestId(`adm-conocimiento-pestana-${pestana}`)).toHaveClass(/active/);
      await expect(pagina.locator(panel)).toBeVisible();
    }

    const escala = () => pagina.evaluate(() => getComputedStyle(document.documentElement).getPropertyValue('--consola-escala').trim());
    const antes = Number((await escala()) || 1);
    await pagina.getByTestId('adm-conocimiento-letra-mas').click();
    expect(Number(await escala())).toBeGreaterThan(antes);
    await pagina.goto(url('temas'));
    expect(Number(await escala())).toBeGreaterThan(antes);
    // Deja la letra como estaba.
    await pagina.getByTestId('adm-conocimiento-letra-menos').click();
    await pagina.context().close();
  });
});
