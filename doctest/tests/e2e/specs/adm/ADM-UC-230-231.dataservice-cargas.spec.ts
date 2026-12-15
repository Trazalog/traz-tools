/**
 * Casos: ADM-UC-230 (catálogo de entidades) y ADM-UC-231 (historial y resultado).
 * Catálogo: catalogo/adm/ADM-UC-230.yaml y catalogo/adm/ADM-UC-231.yaml
 *
 * Tarea 3 del plan REQ-014: los recursos de LECTURA de Cargas masivas en
 * ADMDataService.dbs:
 *   - GET /cargas/entidades
 *   - GET /empresa/{empr_id}/cargas
 *   - GET /empresa/{empr_id}/carga/{carga_id}
 *
 * Por qué esta prueba no es E2E todavía: la pantalla de Cargas masivas llega en
 * la Tarea 8 y la prueba funcional completa en la Tarea 10. Mientras tanto se
 * verifica el CONTRATO de los recursos contra las columnas reales de
 * sta.entidades_negocio y seg.cargas_resultados, igual que las pruebas de
 * contrato de ADM-UC-213 y ADM-UC-231/234 de la Tarea 2. Con la pila local
 * (BPM + MI) caída, esta prueba igual corre porque solo lee el .dbs.
 *
 * La corrida real de los recursos (curl contra el MI) queda documentada en
 * doc/v3/administracion/REQ-014-T3-DATASERVICE-LECTURAS.md.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;

const XML = readFileSync(DBS, 'utf8');

const ENTIDADES = 'getCargasEntidades';
const HISTORIAL = 'getEmpresaCargas';
const RESULTADO = 'getEmpresaCarga';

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

/** El cuerpo de un recurso (método y path). */
function recurso(metodo: string, path: string): string {
  const bloque = XML.match(
    new RegExp(`<resource method="${metodo}" path="${escaparRegex(path)}">([\\s\\S]*?)</resource>`),
  );
  if (!bloque) throw new Error(`No encuentro el recurso ${metodo} ${path} en ADMDataService.dbs`);
  return bloque[1];
}

test.describe('@adm @ADM-UC-230 Catálogo de entidades de Cargas masivas (Tarea 3)', () => {
  test('publica GET /cargas/entidades', () => {
    const entidades = recurso('GET', '/cargas/entidades');

    expect(entidades).toContain(`href="${ENTIDADES}"`);
  });

  test('las entidades salen del catálogo, no de una lista fija en el código', () => {
    const consultaSql = sql(ENTIDADES);

    expect(consultaSql).toContain('from sta.entidades_negocio en');
    // Nada de "lista de prueba": ni UNION con literales ni nombres conocidos.
    expect(consultaSql).not.toContain('union');
    for (const nombre of ['Artículos', 'Herramientas', 'Stock', 'Solicitantes', 'Mantenimiento']) {
      expect(consultaSql, nombre).not.toContain(`'${nombre}`);
    }
  });

  test('devuelve nombre, plantilla y motor de cada entidad', () => {
    const consultaSql = sql(ENTIDADES);

    expect(consultaSql).toContain('en.nombre');
    expect(consultaSql).toContain('en.template as plantilla');
    expect(consultaSql).toContain('en.motor_bd as motor');
    expect(consulta(ENTIDADES)).toContain('"nombre":"$nombre"');
    expect(consulta(ENTIDADES)).toContain('"plantilla":"$plantilla"');
    expect(consulta(ENTIDADES)).toContain('"motor":"$motor"');
    // La clave sale con el nombre que usa la pantalla, no con el de la base.
    expect(consulta(ENTIDADES)).not.toContain('"template"');
  });

  test('NUNCA devuelve el nombre del procedimiento al navegador', () => {
    expect(consulta(ENTIDADES)).not.toContain('stored_procedure');
    expect(sql(ENTIDADES)).not.toContain('stored_procedure');
    expect(sql(ENTIDADES)).not.toContain('ejecutar_carga_masiva');
  });

  test('ordena por nombre y no escribe nada', () => {
    const consultaSql = sql(ENTIDADES).toLowerCase();

    expect(consultaSql).toContain('order by en.nombre');
    expect(consultaSql).not.toMatch(/\b(insert|update|delete|truncate)\b/);
  });
});

test.describe('@adm @ADM-UC-231 Historial y resultado de Cargas masivas (Tarea 3)', () => {
  test('publica GET /empresa/{empr_id}/cargas con la empresa', () => {
    const historial = recurso('GET', '/empresa/{empr_id}/cargas');

    expect(historial).toContain(`href="${HISTORIAL}"`);
    expect(historial).toContain('<with-param name="empr_id" query-param="empr_id"/>');
  });

  test('el historial es solo de la empresa de la sesión y va de la más nueva a la más vieja', () => {
    const consultaSql = sql(HISTORIAL);

    expect(consultaSql).toContain('from seg.cargas_resultados c');
    expect(consultaSql).toContain('c.empr_id = cast(:empr_id as integer)');
    expect(consultaSql).toContain('order by c.fecha desc, c.carga_id desc');
    // Un solo parámetro de empresa (el EI 6.5 no soporta repetidos).
    expect(consultaSql.split(':empr_id').length - 1).toBe(1);
  });

  test('cada fila trae fecha, quién, entidad, ok y con error', () => {
    const consultaSql = sql(HISTORIAL);

    for (const columna of ['carga_id', 'fecha', 'usuario', 'entidad', 'filas_bien', 'filas_error']) {
      expect(consultaSql, columna).toContain(columna);
    }
    for (const clave of ['carga_id', 'fecha', 'usuario', 'entidad', 'filas_bien', 'filas_error']) {
      expect(consulta(HISTORIAL), clave).toContain(`"${clave}":"$${clave}"`);
    }
  });

  test('el historial marca los rechazos por tope del plan sin abrir el resultado', () => {
    const consultaSql = sql(HISTORIAL);

    expect(consultaSql).toContain('jsonb_array_elements');
    expect(consultaSql).toContain("lower(coalesce(d->>'mensaje', '')) like 'tope del plan%'");
    expect(consultaSql).toContain('as filas_tope');
    expect(consulta(HISTORIAL)).toContain('"filas_tope":"$filas_tope"');
  });

  test('publica GET /empresa/{empr_id}/carga/{carga_id}', () => {
    const resultado = recurso('GET', '/empresa/{empr_id}/carga/{carga_id}');

    expect(resultado).toContain(`href="${RESULTADO}"`);
    expect(resultado).toContain('<with-param name="empr_id" query-param="empr_id"/>');
    expect(resultado).toContain('<with-param name="carga_id" query-param="carga_id"/>');
  });

  test('un resultado se pide por carga Y por empresa: no se puede leer el de otra empresa', () => {
    const consultaSql = sql(RESULTADO);

    expect(consultaSql).toContain('from seg.cargas_resultados c');
    expect(consultaSql).toContain('c.carga_id = cast(:carga_id as integer)');
    expect(consultaSql).toContain('c.empr_id = cast(:empr_id as integer)');
    expect(consultaSql.split(':carga_id').length - 1).toBe(1);
    expect(consultaSql.split(':empr_id').length - 1).toBe(1);
  });

  test('el resultado trae el detalle guardado (o una lista vacía si no hay)', () => {
    const consultaSql = sql(RESULTADO);

    expect(consultaSql).toContain("coalesce(c.detalle, '[]') as detalle");
    expect(consulta(RESULTADO)).toContain('"detalle":"$detalle"');
    expect(consulta(RESULTADO)).toContain('"filas_bien":"$filas_bien"');
    expect(consulta(RESULTADO)).toContain('"filas_error":"$filas_error"');
  });

  test('el historial y el resultado son solo de lectura', () => {
    for (const id of [HISTORIAL, RESULTADO]) {
      const consultaSql = sql(id).toLowerCase();
      expect(consultaSql, id).not.toMatch(/\b(insert|update|delete|truncate|drop|alter)\b/);
    }
  });
});
