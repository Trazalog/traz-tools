/**
 * Sesiones de prueba para personas distintas de las dos empresas fijas.
 *
 * Las credenciales salen de `doctest/.env` (nunca del repositorio):
 *   - superusuario: DOCTEST_<AMBIENTE>_SUPER_USER / _PASS
 *   - usuario no administrador de la empresa 1: DOCTEST_ALM_SOLICITANTE_USER / _PASS
 *     (o DOCTEST_ALM_ALMACEN_USER / _PASS si falta el anterior)
 */

import type { Browser, Page } from '@playwright/test';

import { entornoActual, requerirUrlDeApp } from '../config/apps.ts';
import { LoginPage } from '../pages/dnato/LoginPage.ts';

export interface CredencialesSesion {
  email: string;
  password: string;
  empresa: string;
}

/** Inicia sesión real en DNATO y devuelve la página ya adentro de Tools. */
export async function sesionConCredenciales(
  browser: Browser,
  credenciales: CredencialesSesion,
): Promise<Page> {
  const contexto = await browser.newContext({ ignoreHTTPSErrors: true });
  const pagina = await contexto.newPage();
  const login = new LoginPage(pagina);

  await login.abrir(requerirUrlDeApp('dnato'));
  await login.ingresar(credenciales);
  await pagina
    .waitForURL((u) => !/\/main\/(login|seleccionar_empresa)/i.test(u.pathname), { timeout: 120_000 })
    .catch(() => {});
  if (!(await login.sesionIniciada())) {
    const error = await login.mensajeDeError();
    await contexto.close();
    throw new Error(
      `No se pudo iniciar sesión con "${credenciales.email}": ${error ?? 'el formulario sigue en pantalla'}`,
    );
  }

  return pagina;
}

/** Credenciales de un usuario NO administrador de la empresa 1. */
export function credencialesNoAdmin(): CredencialesSesion {
  const empresa = process.env.DOCTEST_EMPRESA1_NOMBRE?.trim() ?? '';
  const candidatos = [
    { usuario: 'DOCTEST_ALM_SOLICITANTE_USER', clave: 'DOCTEST_ALM_SOLICITANTE_PASS' },
    { usuario: 'DOCTEST_ALM_ALMACEN_USER', clave: 'DOCTEST_ALM_ALMACEN_PASS' },
  ];

  for (const c of candidatos) {
    const email = process.env[c.usuario]?.trim();
    const password = process.env[c.clave]?.trim();
    if (email && password && empresa) {
      return { email, password, empresa };
    }
  }

  throw new Error(
    'Faltan credenciales de un usuario no administrador para las pruebas ADM: definí ' +
      'DOCTEST_ALM_SOLICITANTE_USER/_PASS (o DOCTEST_ALM_ALMACEN_USER/_PASS) y ' +
      'DOCTEST_EMPRESA1_NOMBRE en doctest/.env.',
  );
}

/** Credenciales del responsable de almacén de la empresa 1. */
export function credencialesAlmacen(): CredencialesSesion {
  const empresa = process.env.DOCTEST_EMPRESA1_NOMBRE?.trim() ?? '';
  const email = process.env.DOCTEST_ALM_ALMACEN_USER?.trim();
  const password = process.env.DOCTEST_ALM_ALMACEN_PASS?.trim();
  if (!email || !password || !empresa) {
    throw new Error(
      'Faltan credenciales del responsable de almacén: definí DOCTEST_ALM_ALMACEN_USER/_PASS ' +
        'y DOCTEST_EMPRESA1_NOMBRE en doctest/.env.',
    );
  }
  return { email, password, empresa };
}

/** Credenciales del superusuario del ambiente. */
export function credencialesSuperusuario(): CredencialesSesion {
  const entorno = entornoActual().toUpperCase().replace(/-/g, '_');
  const email = process.env[`DOCTEST_${entorno}_SUPER_USER`]?.trim();
  const password = process.env[`DOCTEST_${entorno}_SUPER_PASS`]?.trim();
  const empresa = process.env.DOCTEST_EMPRESA1_NOMBRE?.trim();

  if (!email || !password || !empresa) {
    throw new Error(
      `Faltan las credenciales del superusuario del entorno (DOCTEST_${entorno}_SUPER_USER/_PASS) ` +
        'o DOCTEST_EMPRESA1_NOMBRE en doctest/.env.',
    );
  }

  return { email, password, empresa };
}

/** Sesión del superusuario en la empresa 1. */
export async function sesionSuperusuario(browser: Browser): Promise<Page> {
  return sesionConCredenciales(browser, credencialesSuperusuario());
}
