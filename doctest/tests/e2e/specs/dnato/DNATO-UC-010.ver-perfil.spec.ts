/**
 * Caso de uso: DNATO-UC-010 — Ver el perfil propio
 * Catálogo: catalogo/dnato/DNATO-UC-010.yaml
 * Gherkin:  features/dnato/DNATO-UC-010.ver-el-perfil-propio.feature
 */

import { expect, test } from '../../fixtures/auth.ts';
import { LoginPage } from '../../pages/dnato/LoginPage.ts';
import { PerfilPage } from '../../pages/dnato/PerfilPage.ts';
import { credenciales } from '../../fixtures/auth.ts';
import { urlDnato } from '../../config/apps.ts';

test.describe('@dnato @DNATO-UC-010 Ver el perfil propio', () => {
  test('muestra los datos de la cuenta y no el nombre de usuario interno', async ({ paginaEmpresa1 }) => {
    // H-031 (#463) corregido: el perfil ya no es una página en blanco. Se sacó la
    // marca de error conocido para que el caso quede como prueba normal.
    const perfil = new PerfilPage(paginaEmpresa1);
    await perfil.abrir();

    expect(await perfil.enPantalla()).toBe(true);
    const contenido = await perfil.contenido();
    expect(contenido).toContain(credenciales('empresa1').email);
    // Regla validada por el PM: el `usernick` no se muestra al usuario.
    expect(contenido.toLowerCase()).not.toContain('usernick');
  });

  test('sin sesión, la pantalla de perfil manda al ingreso', async ({ page }) => {
    await page.goto(urlDnato('main/profile'), { waitUntil: 'domcontentloaded' });
    await expect(new LoginPage(page).email).toBeVisible();
  });
});
