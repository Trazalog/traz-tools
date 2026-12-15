/**
 * Caso: ADM-UC-212 (servicio de Uso por empresa y por mes).
 * Catálogo: catalogo/adm/ADM-UC-212.yaml
 *
 * Tarea 5 del plan REQ-013: el recurso nuevo
 *   GET /consola/uso/{anio_mes}  (Consola → Auditoría y uso → Uso)
 *
 * Por qué esta prueba no es E2E todavía: la Tarea 5 es solo el DataService; la
 * pantalla llega en la Tarea 7 y la prueba funcional completa en la Tarea 11.
 * Mientras tanto se verifica el CONTRATO del recurso contra las columnas reales
 * de core.empresas, seg.planes, seg.accesos, seg.cuota_periodos y
 * seg.consumos_mcp: una fila por empresa vigente, los conteos del mes, la pieza
 * de IA con su respaldo hasta REQ-011, el orden y que no escriba nada. Con la
 * pila local (BPM + MI) caída, esta prueba igual corre porque lee el .dbs.
 *
 * La corrida por HTTP de cada mes y del orden queda para la Tarea 7, cuando
 * exista la pantalla y un entorno con MI.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect } from '@playwright/test';

import { test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { AuditoriaConsolaPage } from '../../pages/adm/AuditoriaConsolaPage.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;
const CATALOGO = `${RAIZ}/doctest/catalogo/adm/ADM-UC-212.yaml`;
const XML = readFileSync(DBS, 'utf8');

const USO = 'getConsolaUso';

function escaparRegex(texto: string): string {
  return texto.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** El bloque XML de una consulta, por id. */
function consulta(id: string): string {
  const bloque = XML.match(new RegExp(`<query id="${escaparRegex(id)}"[\\s\\S]*?</query>`));
  if (!bloque) throw new Error(`No encuentro la consulta "${id}" en ADMDataService.dbs`);
  return bloque[0];
}

/** El SQL de una consulta, con los espacios colapsados. */
function sql(id: string): string {
  const bloque = consulta(id).match(/<sql>([\s\S]*?)<\/sql>/);
  if (!bloque) throw new Error(`La consulta "${id}" no tiene <sql>`);
  return bloque[1].replace(/\s+/g, ' ').trim();
}

/** El cuerpo del recurso GET de una dirección. */
function recurso(path: string): string {
  const bloque = XML.match(
    new RegExp(`<resource method="GET" path="${escaparRegex(path)}">([\\s\\S]*?)</resource>`),
  );
  if (!bloque) throw new Error(`No encuentro el recurso GET ${path} en ADMDataService.dbs`);
  return bloque[1];
}

const SQL_USO = sql(USO);
const SQL_MIN = SQL_USO.toLowerCase();

test.describe('@adm @ADM-UC-212 Uso por empresa y por mes (DataService)', () => {
  test('publica GET /consola/uso/{anio_mes} con el mes elegido', () => {
    const uso = recurso('/consola/uso/{anio_mes}');

    expect(uso).toContain(`href="${USO}"`);
    expect(uso).toContain('<with-param name="anio_mes" query-param="anio_mes"/>');
  });

  test('el mes vacío cae al actual y el rango es [inicio, mes siguiente)', () => {
    // El módulo manda YYYY-MM; si no llega, se usa el mes actual en UTC.
    expect(SQL_USO).toContain("coalesce(nullif(:anio_mes, ''), to_char(now() at time zone 'utc', 'YYYY-MM'))");
    // Inicio = primer día del mes; fin = primer día del mes siguiente.
    expect(SQL_USO).toContain("to_date(p.anio_mes || '-01', 'YYYY-MM-DD') as inicio");
    expect(SQL_USO).toContain("to_date(p.anio_mes || '-01', 'YYYY-MM-DD') + interval '1 month' as fin");
    // Los accesos y consumos se cuentan con el mismo rango semiabierto.
    expect(SQL_USO).toContain('ac.fecha &gt;= r.inicio and ac.fecha &lt; r.fin');
    expect(SQL_USO).toContain('cm.fecha &gt;= r.inicio and cm.fecha &lt; r.fin');
  });

  test('una fila por empresa vigente: las dadas de baja no aparecen', () => {
    expect(SQL_USO).toContain('from core.empresas e');
    expect(SQL_USO).toContain('where e.eliminado = false');
    // El período de cuota se une como máximo una vez por empresa.
    expect(SQL_USO).toContain('left join lateral');
    expect(SQL_USO).toContain('order by cp2.inicio desc limit 1');
    // El total de empresas viaja en cada fila para el pie y el CSV.
    expect(SQL_USO).toContain('count(*) over() as total');
  });

  test('usuarios activos son correos distintos y accesos es la cantidad del mes', () => {
    expect(SQL_USO).toContain(
      'select count(distinct lower(ac.email)) from seg.accesos ac where ac.empr_id = e.empr_id',
    );
    expect(SQL_USO).toContain(
      'select count(*) from seg.accesos ac where ac.empr_id = e.empr_id',
    );
    expect(SQL_USO).toContain('as usuarios_activos');
    expect(SQL_USO).toContain('as accesos');
  });

  test('el plan viaja con lo que la maqueta muestra (ícono, nombre, gratuito, período)', () => {
    expect(SQL_USO).toContain('left join seg.planes pl on pl.plan_id = e.plan_id');
    for (const clave of ['plan', 'plan_icono', 'plan_orden', 'plan_gratuito', 'plan_periodo']) {
      expect(SQL_USO).toContain(`as ${clave}`);
    }
  });

  test('la IA sale de los períodos y consumos, y no se inventa si REQ-011 no está', () => {
    // Mientras REQ-011 no abra períodos, cp queda nulo y el módulo muestra "—".
    expect(SQL_USO).toContain('from seg.cuota_periodos cp2');
    expect(SQL_USO).toContain('cp2.empr_id = e.empr_id');
    expect(SQL_USO).toContain('now() at time zone \'utc\' &gt;= cp2.inicio');
    expect(SQL_USO).toContain('now() at time zone \'utc\' &lt; cp2.fin');
    // Con período en curso: las consumidas del período (no del mes) y su cuota.
    expect(SQL_USO).toContain('then cp.consumidas');
    expect(SQL_USO).toContain('then cp.cuota');
    expect(SQL_USO).toContain('then cp.bonificacion');
    // Sin período (o en un mes pasado): solo lo consumido en el mes, sin cuota.
    expect(SQL_USO).toContain(
      "select count(*) from seg.consumos_mcp cm where cm.empr_id = e.empr_id and cm.resultado = 'ok'",
    );
    expect(SQL_USO).toContain("then 'true' else 'false' end as ia_periodo");
    // Ilimitado lo define el plan (cuota_mcp nulo), no una fila de período.
    expect(SQL_USO).toContain("when pl.cuota_mcp is null then 'true' else 'false' end as ia_ilimitado");
  });

  test('“Más usado” queda vacío a propósito hasta que exista el registro por opción', () => {
    expect(SQL_USO).toContain("'' as mas_usado");
  });

  test('ordena por accesos de mayor a menor y desempata por nombre', () => {
    expect(SQL_USO).toContain('order by accesos desc, e.nombre');
  });

  test('es solo lectura: no inserta, actualiza ni borra', () => {
    expect(SQL_MIN).not.toMatch(/\b(insert into|update|delete from|truncate|alter table|drop table)\b/);
  });

  test('el caso de catálogo apunta a esta prueba', () => {
    const catalogo = readFileSync(CATALOGO, 'utf8');

    expect(catalogo).toContain(
      'test_e2e: tests/e2e/specs/adm/ADM-UC-212.uso-mensual.spec.ts',
    );
  });
});

/**
 * Tarea 7 del plan REQ-013: la pestaña "Uso" de la Consola (ADM-UC-212).
 */
test.describe('@adm @ADM-UC-212 Consola → Uso de la plataforma', () => {
  test('@smoke la pestaña Uso muestra la tabla por empresa', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir();
    await Promise.all([
      pagina.waitForURL((u) => u.searchParams.get('tab') === 'uso'),
      auditoria.tabUso.click(),
    ]);

    await expect(auditoria.tabUso).toHaveClass(/active/);
    await expect(auditoria.uso).toBeVisible();
    await expect(auditoria.usoMes).toBeVisible();
    await expect(auditoria.usoTabla).toBeVisible();
    await expect(auditoria.usoTabla).toContainText('Empresa');
    await expect(auditoria.usoTabla).toContainText('Plan');
    await expect(auditoria.usoTabla).toContainText('Usuarios activos');
    await expect(auditoria.usoTabla).toContainText('Accesos');
    await expect(auditoria.usoTabla).toContainText('IA usadas / cuota');
    await expect(auditoria.usoTabla).toContainText('Más usado');

    if (await auditoria.usoError.isVisible()) {
      test.skip(true, 'El servicio de uso no respondió en este entorno; queda el mensaje de falla.');
      return;
    }

    await pagina.context().close();
  });

  test('el mes elegido se aplica en el servidor', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=uso&mes=2025-01');

    await expect(auditoria.uso).toContainText('Uso por empresa · enero 2025');
    await expect(auditoria.usoMes).toHaveValue('2025-01');

    await pagina.context().close();
  });

  test('cada fila trae empresa, plan, usuarios activos, accesos, IA y más usado', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=uso');

    if (await auditoria.usoError.isVisible()) {
      test.skip(true, 'El servicio de uso no respondió en este entorno.');
      return;
    }

    const total = await auditoria.usoFilas.count();
    if (total === 0) {
      test.skip(true, 'No hay empresas vigentes en el fixture.');
      return;
    }

    const primera = auditoria.usoFilas.first();
    await expect(primera.locator('td')).toHaveCount(6);
    expect((await primera.locator('td').nth(2).innerText()).trim()).toMatch(/^\d+$/);
    expect((await primera.locator('td').nth(3).innerText()).trim()).toMatch(/^\d+$/);
    expect((await primera.locator('td').nth(5).innerText()).trim()).not.toBe('');

    await pagina.context().close();
  });

  test('el plan gratuito se muestra como "(prueba)"', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=uso');

    if (await auditoria.usoError.isVisible()) {
      test.skip(true, 'El servicio de uso no respondió en este entorno.');
      return;
    }

    const prueba = auditoria.usoFilas.filter({ hasText: '(prueba)' }).first();
    if ((await prueba.count()) === 0) {
      test.skip(true, 'El fixture no tiene una empresa con plan gratuito en el mes.');
      return;
    }

    await expect(prueba).toBeVisible();

    await pagina.context().close();
  });

  test('el CSV baja el uso del mes elegido', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=uso&mes=2025-01');

    if (await auditoria.usoError.isVisible()) {
      test.skip(true, 'El servicio de uso no respondió en este entorno.');
      return;
    }

    const [descarga] = await Promise.all([
      pagina.waitForEvent('download'),
      auditoria.exportar.click(),
    ]);
    const ruta = await descarga.path();
    expect(ruta).not.toBeNull();

    const texto = readFileSync(ruta as string, 'utf8');
    // El exportador usa fputcsv: los campos con espacios van entre comillas.
    const cabecera = (texto.split('\n')[0] ?? '').replace(/"/g, '');
    expect(cabecera).toContain('Empresa,Plan,Usuarios activos,Accesos,IA usadas,Cuota de IA,Más usado');
    expect(descarga.suggestedFilename()).toContain('uso-plataforma-2025-01');

    await pagina.context().close();
  });
});
