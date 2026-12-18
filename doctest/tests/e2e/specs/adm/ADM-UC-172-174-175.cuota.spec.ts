/**
 * Casos: ADM-UC-172 (pantalla Uso de IA), ADM-UC-174 (bonificación en la Consola)
 * y ADM-UC-175 (indicador de cuota en las barras y columna de Usuarios).
 * Catálogo: catalogo/adm/ADM-UC-172.yaml, ADM-UC-174.yaml, ADM-UC-175.yaml.
 *
 * Los casos de servicio/proceso (ADM-UC-170, 171 y 173) se prueban con pedidos
 * directos al DataService y por línea de comandos, no con navegador.
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { UsoIaPage } from '../../pages/adm/UsoIaPage.ts';
import { conPeriodoCuotaAbierto, empresa1 } from '../../helpers/adm-fixtures.ts';

function urlConsola(ruta = ''): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/consola' + ruta;
}

async function abrirFicha(browser: Parameters<typeof sesionSuperusuario>[0]) {
  const pagina = await sesionSuperusuario(browser);
  await pagina.goto(urlConsola('/empresas'));
  await pagina.locator('[data-testid^="adm-empresa-ficha-"]').first().click();
  await expect(pagina.locator('[data-testid="adm-consola-empresa"]')).toBeVisible();

  return pagina;
}

test.describe('@adm @ADM-UC-172 Uso de IA', () => {
  test('el administrador abre la pantalla y ve la tarjeta del período', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurar = conPeriodoCuotaAbierto(empresa.emprId);
    try {
      const uso = new UsoIaPage(paginaEmpresa1);
      await uso.abrir();

      await expect(uso.raiz).toBeVisible();
      await expect(uso.menu).toHaveClass(/active/);
      await expect(uso.exportar).toBeVisible();

      const estado = await uso.tarjeta.getAttribute('data-estado');
      expect(estado, 'la tarjeta tiene que traer el estado del período').toBeTruthy();
      expect(['normal', 'aviso', 'bloqueado', 'sin_ia', 'ilimitado']).toContain(estado);
    } finally {
      restaurar();
    }
  });

  test('la tarjeta muestra un solo estado y las tres secciones', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurar = conPeriodoCuotaAbierto(empresa.emprId);
    try {
      const uso = new UsoIaPage(paginaEmpresa1);
      await uso.abrir();

      const estado = await uso.tarjeta.getAttribute('data-estado');
      expect(estado, 'la tarjeta tiene que traer el estado del período').toBeTruthy();

      await expect(uso.porDia).toBeVisible();
      await expect(uso.porPersona).toBeVisible();
      await expect(uso.porHerramienta).toBeVisible();
      await expect(uso.periodos).toBeVisible();

      if (estado === 'bloqueado') {
        await expect(uso.mensajeAgente).toBeVisible();
        await expect(uso.pedirPlan).toBeVisible();
      }
    } finally {
      restaurar();
    }
  });
});

test.describe('@adm @ADM-UC-174 Bonificación de IA', () => {
  test('la ficha de la Consola muestra la tarjeta y el formulario', async ({ browser }) => {
    const pagina = await abrirFicha(browser);

    await expect(pagina.locator('[data-testid="adm-ficha-ia"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-ficha-bonificar"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-bonificar-cantidad"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-bonificar-motivo"]')).toBeVisible();
    await expect(pagina.locator('[data-testid="adm-bonificar-enviar"]')).toBeVisible();
  });

  test('bonificar una cantidad inválida muestra el error', async ({ browser }) => {
    const pagina = await abrirFicha(browser);

    await pagina.locator('[data-testid="adm-bonificar-cantidad"]').fill('0');
    await pagina.locator('[data-testid="adm-bonificar-enviar"]').click();

    await expect(pagina.locator('[data-testid="adm-ficha-error"]')).toBeVisible();
  });
});

test.describe('@adm @ADM-UC-175 Indicador de cuota', () => {
  test('el indicador aparece en la barra de Tools para el administrador', async ({ paginaEmpresa1 }) => {
    const empresa = empresa1();
    const restaurar = conPeriodoCuotaAbierto(empresa.emprId);
    try {
      await paginaEmpresa1.goto(requerirUrlDeApp('tools'));

      const indicador = paginaEmpresa1.locator('[data-testid="adm-tools-cuota"]');
      await expect(indicador).toBeVisible();
    } finally {
      restaurar();
    }
  });

  test('Usuarios del Portal muestra la columna de IA del período', async ({ paginaEmpresa1 }) => {
    const base = requerirUrlDeApp('tools').replace(/\/$/, '');
    await paginaEmpresa1.goto(`${base}/traz-comp-adm/portal/usuarios`);

    await expect(paginaEmpresa1.locator('th', { hasText: 'IA del período' })).toHaveCount(1);
    await expect(paginaEmpresa1.locator('[data-testid="adm-usuarios-ia"]').first()).toBeAttached();
  });
});

test.describe('@adm Barra lateral del Portal igual en todas las pantallas', () => {
  const rutas = ['', '/usuarios', '/roles', '/menus', '/funcionalidades', '/plan', '/uso_ia'];

  for (const ruta of rutas) {
    test(`la barra lateral muestra las mismas opciones en ${ruta || '/'}`, async ({ paginaEmpresa1 }) => {
      const base = requerirUrlDeApp('tools').replace(/\/$/, '');
      await paginaEmpresa1.goto(`${base}/traz-comp-adm/portal${ruta}`);

      const menu = paginaEmpresa1.locator('[data-testid="adm-portal-menu"]');
      await expect(menu).toBeVisible();
      for (const id of ['usuarios', 'roles', 'menus', 'funcionalidades', 'plan', 'uso-ia', 'perfil']) {
        await expect(menu.locator(`[data-testid="adm-portal-menu-${id}"]`)).toHaveCount(1);
      }
    });
  }
});
