/**
 * Caso de uso: ADM-UC-135 — Ver en Tools el menú que me toca
 * Catálogo: catalogo/adm/ADM-UC-135.yaml (validado 2026-12-17)
 *
 * Con la variable menu_resuelto_en_tools apagada el menú es el de hoy; con la
 * variable encendida Tools dibuja exactamente el menú del servicio. Si el
 * servicio no trae opciones, vuelve al menú de hoy (respaldo).
 */

import { spawnSync } from 'node:child_process';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import { expect, test } from '../../fixtures/auth.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { consultar, ejecutar } from '../../helpers/db-adm.ts';
import { credencialesNoAdmin, sesionConCredenciales } from '../../helpers/sesion.ts';

const RAIZ = resolve(fileURLToPath(new URL('../../../../../', import.meta.url)));
const HARNESS = resolve(RAIZ, 'doctest/scripts/adm-uc-135-menu.php');

function variableActual(): string {
  const filas = consultar(
    "select coalesce(valor, '') as valor from core.tablas where tabla = 'menu_resuelto_en_tools' and empr_id is null",
  );
  return filas[0]?.valor ?? '';
}

function ponerVariable(valor: 'si' | 'no'): void {
  ejecutar(
    `update core.tablas set valor = '${valor}' where tabla = 'menu_resuelto_en_tools' and empr_id is null`,
  );
}

interface RespuestaMenu {
  html: string;
  vacio: string;
  solo_grupo_vacio: string;
}

function apoyoMenu(): RespuestaMenu {
  const php = process.env.PHP_BIN ?? 'php';
  const r = spawnSync(php, ['-d', 'display_errors=stderr', HARNESS], {
    encoding: 'utf8',
    timeout: 30_000,
    cwd: RAIZ,
  });
  if (r.status !== 0) {
    throw new Error(`El apoyo PHP del menú falló: ${r.stderr || r.stdout}`);
  }
  return JSON.parse(r.stdout) as RespuestaMenu;
}

test.describe('@adm @ADM-UC-135 Menú lateral de Tools', () => {
  test('con la variable apagada el menú es el de hoy', async ({ paginaEmpresa1 }) => {
    const antes = variableActual();
    try {
      ponerVariable('no');
      await paginaEmpresa1.goto(requerirUrlDeApp('tools'));

      const menu = paginaEmpresa1.locator('[data-testid="adm-tools-menu"]');
      await expect(menu).toBeVisible();
      await expect(menu).toHaveAttribute('data-origen', 'respaldo');
      await expect(paginaEmpresa1.locator('[data-testid="adm-tools-menu-otro-plan"]')).toHaveCount(0);
    } finally {
      ponerVariable(antes === 'si' ? 'si' : 'no');
    }
  });

  test('con la variable encendida el menú sale del servicio', async ({ paginaEmpresa1 }) => {
    const antes = variableActual();
    try {
      ponerVariable('si');
      await paginaEmpresa1.goto(requerirUrlDeApp('tools'));

      const menu = paginaEmpresa1.locator('[data-testid="adm-tools-menu"]');
      await expect(menu).toBeVisible();
      await expect(menu).toHaveAttribute('data-origen', 'resuelto');

      const urlServicio =
        requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/servicios/menu-resuelto';
      const respuesta = await paginaEmpresa1.request.get(urlServicio);
      expect(respuesta.status()).toBe(200);
      const servicio = (await respuesta.json()) as {
        grupos: {
          etiqueta: string;
          opciones: { modulo: string; opcion: string; etiqueta: string; estado: string }[];
        }[];
      };

      const gruposEsperados = servicio.grupos
        .map((g) => ({
          etiqueta: g.etiqueta.trim(),
          opciones: g.opciones.filter((o) => o.etiqueta.trim() !== ''),
        }))
        .filter((g) => g.etiqueta !== '' && g.opciones.length > 0);
      expect(gruposEsperados.length, 'el servicio tiene que traer opciones para la empresa').toBeGreaterThan(0);

      const gruposDom = menu.locator(':scope > li.treeview');
      await expect(gruposDom).toHaveCount(gruposEsperados.length);

      for (let i = 0; i < gruposEsperados.length; i++) {
        const grupo = gruposEsperados[i];
        const li = gruposDom.nth(i);
        await expect(li.locator(':scope > a > span').first()).toHaveText(grupo.etiqueta);

        const opcionesDom = li.locator(':scope > ul.treeview-menu > li');
        await expect(opcionesDom).toHaveCount(grupo.opciones.length);

        for (let j = 0; j < grupo.opciones.length; j++) {
          const opcion = grupo.opciones[j];
          const opLi = opcionesDom.nth(j);
          if (opcion.estado === 'otro_plan') {
            await expect(opLi).toHaveClass(/menu-otro-plan/);
            await expect(opLi.locator('.menu-otro-plan-texto')).toHaveText(opcion.etiqueta.trim());
            await expect(opLi).toHaveAttribute('title', /^Incluido en el plan /);
          } else {
            await expect(opLi.locator('a > span').first()).toHaveText(opcion.etiqueta.trim());
          }
        }
      }
    } finally {
      ponerVariable(antes === 'si' ? 'si' : 'no');
    }
  });

  test('si el servicio no trae opciones, Tools muestra el menú de hoy', async ({ browser }) => {
    const antes = variableActual();
    const pagina = await sesionConCredenciales(browser, credencialesNoAdmin());
    try {
      ponerVariable('si');
      await pagina.goto(requerirUrlDeApp('tools'));

      const menu = pagina.locator('[data-testid="adm-tools-menu"]');
      await expect(menu).toBeVisible();
      await expect(menu).toHaveAttribute('data-origen', 'respaldo');
    } finally {
      await pagina.context().close();
      ponerVariable(antes === 'si' ? 'si' : 'no');
    }
  });

  test('el dibujo del menú escapa etiquetas y conserva el sombreado de otro plan', () => {
    const r = apoyoMenu();

    expect(r.html).toContain('data-origen="resuelto"');
    expect(r.html, 'la etiqueta con HTML se muestra como texto').toContain(
      '&lt;b&gt;Ajustes de stock&lt;/b&gt;',
    );
    expect(r.html).not.toContain('<b>Ajustes de stock</b>');
    expect(r.html).toContain('class="treeview menu-otro-plan"');
    expect(r.html).toContain('title="Incluido en el plan Team"');
    expect(r.html).toContain('🥈');
    expect(r.html).toContain("linkTo('traz-comp-adm/presentacion/ALM/ajustes')");
    expect(r.html, 'sin URL de presentación no navega').toContain('onclick="return false;"');
    expect(r.html, 'los grupos vacíos no se dibujan').not.toContain('No va');
    expect(r.vacio, 'un menú sin opciones devuelve vacío para que Tools use el respaldo').toBe('');
    expect(r.solo_grupo_vacio).toBe('');
  });
});
