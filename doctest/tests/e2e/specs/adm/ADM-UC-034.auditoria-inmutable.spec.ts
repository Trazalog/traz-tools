/**
 * Caso de uso: ADM-UC-034 — Dejar rastro de cada cambio sin que se pueda borrar
 * Catálogo: catalogo/adm/ADM-UC-034.yaml
 *
 * Cada cambio de una variable deja su fila en seg.auditoria y la base rechaza
 * modificar o borrar filas de auditoría (disparador de solo inserción).
 */

import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import { expect, test } from '../../fixtures/auth.ts';
import { ConsolaPage } from '../../pages/adm/ConsolaPage.ts';
import { consultar, ejecutar, ejecutarEsperandoError } from '../../helpers/db-adm.ts';
import { credencialesSuperusuario, sesionSuperusuario } from '../../helpers/sesion.ts';

const RAIZ = resolve(fileURLToPath(new URL('../../../../../', import.meta.url)));
const DBS = readFileSync(
  resolve(RAIZ, '_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs'),
  'utf8',
);

function ultimaAuditoriaDe(clave: string): Record<string, string | null> | undefined {
  const filas = consultar(
    `select auditoria_id, quien, accion, entidad, identificador, detalle
       from seg.auditoria
      where accion = 'variable_sistema' and identificador = '${clave}'
      order by auditoria_id desc
      limit 1`,
  );
  return filas[0];
}

test.describe('@adm @ADM-UC-034 Dejar rastro de cada cambio sin que se pueda borrar', () => {
  test('cada cambio de variable deja su fila de auditoría', async ({ browser }) => {
    const superusuario = credencialesSuperusuario();
    const pagina = await sesionSuperusuario(browser);
    let original = '';
    try {
      const consola = new ConsolaPage(pagina);
      await consola.abrir('/variables');

      const fila = pagina.locator('[data-testid="adm-variable-contacto_soporte"]');
      const input = fila.locator('input');
      original = await input.inputValue();
      const nuevo = `soporte-doctest-${Date.now()}@trazalog.com`;

      const antes = ultimaAuditoriaDe('contacto_soporte');
      const idAntes = Number(antes?.auditoria_id ?? 0);

      await input.fill(nuevo);
      await pagina.locator('[data-testid="adm-variables-guardar"]').click();
      await expect(pagina.locator('[data-testid="adm-variables-ok"]')).toBeVisible();

      const primera = ultimaAuditoriaDe('contacto_soporte');
      expect(Number(primera?.auditoria_id ?? 0), 'el cambio dejó una fila nueva').toBeGreaterThan(idAntes);
      expect(primera?.quien).toBe(superusuario.email);
      expect(primera?.detalle ?? '').toContain(original);
      expect(primera?.detalle ?? '').toContain(nuevo);

      const filaTrasCambio = pagina.locator('[data-testid="adm-variable-contacto_soporte"]');
      await filaTrasCambio.locator('a', { hasText: 'Historial' }).click();
      await expect(pagina.locator('[data-testid="adm-variable-historial"]')).toBeVisible();
      await pagina.locator('[data-testid="adm-variable-volver"]').first().click();
      await expect(pagina.locator('[data-testid="adm-variables-ok"]')).toBeVisible();

      const segunda = ultimaAuditoriaDe('contacto_soporte');
      expect(Number(segunda?.auditoria_id ?? 0), 'la vuelta atrás agrega otra fila separada').toBeGreaterThan(
        Number(primera?.auditoria_id ?? 0),
      );
      expect(segunda?.detalle ?? '').toContain(nuevo);
      expect(segunda?.detalle ?? '').toContain(original);
    } finally {
      // Si la prueba falló a mitad de camino, se restaura el valor por base para no
      // dejar el ambiente con un contacto de soporte falso.
      if (original !== '') {
        const actual = consultar(
          "select valor from core.tablas where tabla = 'contacto_soporte' and empr_id is null",
        )[0]?.valor;
        if (actual !== original) {
          const valor = original.replace(/'/g, "''");
          ejecutar(
            `update core.tablas set valor = '${valor}' where tabla = 'contacto_soporte' and empr_id is null`,
          );
        }
      }
      await pagina.context().close();
    }
  });

  test('la base rechaza modificar o borrar una fila de auditoría', () => {
    const antes = consultar('select count(*)::text as n from seg.auditoria')[0]?.n ?? '0';
    const fila = consultar('select auditoria_id from seg.auditoria order by auditoria_id desc limit 1')[0]?.auditoria_id;
    expect(fila, 'tiene que haber al menos una fila de auditoría').toBeTruthy();

    const update = ejecutarEsperandoError(
      `update seg.auditoria set detalle = detalle where auditoria_id = ${fila}`,
    );
    expect(update.rechazado, 'la base debe rechazar el UPDATE de auditoría').toBe(true);
    expect(update.error).toMatch(/solo insercion/i);

    const deleteRow = ejecutarEsperandoError(`delete from seg.auditoria where auditoria_id = ${fila}`);
    expect(deleteRow.rechazado, 'la base debe rechazar el DELETE de auditoría').toBe(true);
    expect(deleteRow.error).toMatch(/solo insercion/i);

    const despues = consultar('select count(*)::text as n from seg.auditoria')[0]?.n ?? '0';
    expect(despues).toBe(antes);
  });

  test('el servicio de datos solo permite agregar auditoría, no cambiarla ni borrarla', () => {
    const limpio = DBS.replace(/<!--[\s\S]*?-->/g, '');
    expect(limpio).toMatch(/<resource method="POST" path="\/auditoria">/);
    expect(limpio, 'no puede haber UPDATE sobre seg.auditoria en el servicio').not.toMatch(
      /\bupdate\s+seg\.auditoria\b/i,
    );
    expect(limpio, 'no puede haber DELETE sobre seg.auditoria en el servicio').not.toMatch(
      /\bdelete\s+from\s+seg\.auditoria\b/i,
    );
    expect(limpio, 'no puede haber un PUT/DELETE del recurso auditoría').not.toMatch(
      /<resource method="(PUT|DELETE)" path="[^"]*auditoria/i,
    );
  });
});
