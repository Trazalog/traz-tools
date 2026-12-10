/**
 * Caso: ADM-UC-232 (cargar una planilla en Mantenimiento / AssetPlanner).
 * Catálogo: catalogo/adm/ADM-UC-232.yaml
 *
 * Tarea 5 del plan REQ-014: los recursos de AssetPlanner (MariaDB) en
 * ADMDataService.dbs:
 *   - GET  /empresa/{empr_id}/vinculo-asset          → core.empresas.empr_id_mysql
 *   - GET  /carga-asset/{entidad}/pendientes         → filas sin procesar del staging
 *   - GET  /carga-asset/{entidad}/columnas           → columnas reales para mapear el CSV
 *   - POST /carga-asset/mantenimiento-equipos        → inserta el lote + CALL bulkload_equipos
 *   - POST /carga-asset/mantenimiento-articulos      → inserta el lote + CALL bulkload_articulos
 *
 * Por qué esta prueba no es E2E todavía: la pantalla de Cargas masivas llega en
 * la Tarea 8 y la prueba funcional completa en la Tarea 10. Mientras tanto se
 * verifica el CONTRATO de los recursos contra las tablas reales de AssetPlanner
 * (sta_equipos y sta_articulos), igual que las pruebas de contrato de las
 * Tareas 2, 3 y 4. Con la pila local (BPM + MI) caída, esta prueba igual corre
 * porque solo lee el .dbs.
 *
 * El nombre del procedimiento NUNCA es un dato del pedido: queda fijo en la
 * consulta de cada recurso, y por eso el recurso se elige por la entidad del
 * catálogo (no por un procedimiento que mande el navegador).
 *
 * La corrida real de los recursos (curl contra el MI) queda documentada en
 * doc/v3/administracion/REQ-014-T5-DATASERVICE-ASSETPLANNER.md.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;

const XML = readFileSync(DBS, 'utf8');

const VINCULO = 'getVinculoAsset';
const PENDIENTES = 'getCargaAssetPendientes';
const COLUMNAS = 'getCargaAssetColumnas';
const INSERT_EQUIPOS = 'setCargaAssetEquipos';
const PROC_EQUIPOS = 'procCargaAssetEquipos';
const INSERT_ARTICULOS = 'setCargaAssetArticulos';
const PROC_ARTICULOS = 'procCargaAssetArticulos';
const FUENTE = 'AssetPlannerCargasDataSource';

function escaparRegex(texto: string): string {
  return texto.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** El bloque XML de una consulta, por id. */
function consulta(id: string): string {
  const bloque = XML.match(new RegExp(`<query id="${escaparRegex(id)}"[\\s\\S]*?</query>`));
  if (!bloque) throw new Error(`No encuentro la consulta "${id}" en ADMDataService.dbs`);
  return bloque[0];
}

/** El SQL de una consulta, con los espacios colapsados y las entidades XML resueltas. */
function sql(id: string): string {
  const bloque = consulta(id).match(/<sql>([\s\S]*?)<\/sql>/);
  if (!bloque) throw new Error(`La consulta "${id}" no tiene <sql>`);
  return bloque[1]
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&amp;/g, '&')
    .replace(/\s+/g, ' ')
    .trim();
}

/** El bloque XML de una fuente de datos, por id. */
function configuracion(id: string): string {
  const bloque = XML.match(new RegExp(`<config[^>]*id="${escaparRegex(id)}"[\\s\\S]*?</config>`));
  if (!bloque) throw new Error(`No encuentro la configuración "${id}" en ADMDataService.dbs`);
  return bloque[0];
}

/** El cuerpo de un recurso (método y path). */
function recurso(metodo: string, path: string): string {
  const bloque = XML.match(
    new RegExp(`<resource method="${metodo}" path="${escaparRegex(path)}">([\\s\\S]*?)</resource>`),
  );
  if (!bloque) throw new Error(`No encuentro el recurso ${metodo} ${path} en ADMDataService.dbs`);
  return bloque[1];
}

test.describe('@adm @ADM-UC-232 Vínculo con AssetPlanner (Tarea 5)', () => {
  test('publica GET /empresa/{empr_id}/vinculo-asset', () => {
    const vinculo = recurso('GET', '/empresa/{empr_id}/vinculo-asset');

    expect(vinculo).toContain(`href="${VINCULO}"`);
    expect(vinculo).toContain('<with-param name="empr_id" query-param="empr_id"/>');
  });

  test('traduce la empresa por core.empresas.empr_id_mysql, sin inventar el vínculo', () => {
    const consultaSql = sql(VINCULO);

    expect(consultaSql).toContain('from core.empresas e');
    expect(consultaSql).toContain('empr_id_mysql');
    expect(consultaSql).toContain('cast(:empr_id as integer)');
    expect(consultaSql).toContain('coalesce(e.eliminado, false) = false');
    // Solo lee: el vínculo lo completa soporte a mano, no esta carga.
    expect(consultaSql.toLowerCase()).not.toMatch(/\b(insert|update|delete|truncate|alter|drop)\b/);
  });

  test('dice si la empresa está vinculada y devuelve el id de AssetPlanner', () => {
    expect(consulta(VINCULO)).toContain('"vinculada":"$vinculada"');
    expect(consulta(VINCULO)).toContain('"empr_id_mysql":"$empr_id_mysql"');
    expect(sql(VINCULO)).toContain("when coalesce(e.empr_id_mysql, 0) > 0 then 'si' else 'no' end");
  });
});

test.describe('@adm @ADM-UC-232 Carga anterior sin terminar (Tarea 5)', () => {
  test('publica GET /carga-asset/{entidad}/pendientes', () => {
    const pendientes = recurso('GET', '/carga-asset/{entidad}/pendientes');

    expect(pendientes).toContain(`href="${PENDIENTES}"`);
    expect(pendientes).toContain('<with-param name="entidad" query-param="entidad"/>');
  });

  test('cuenta las filas sin procesar de la tabla de paso que corresponde a la entidad', () => {
    const consultaSql = sql(PENDIENTES);

    expect(consultaSql).toContain('from sta_equipos eq where eq.procesado = 0');
    expect(consultaSql).toContain('from sta_articulos ar where ar.procesado = 0');
    expect(consultaSql).toContain("f.entidad = 'Mantenimiento Equipos'");
    expect(consultaSql).toContain(
      "in ('Mantenimiento Equipos', 'Mantenimiento Articulos')",
    );
  });

  test('NO borra ni marca las filas pendientes: solo las cuenta', () => {
    const consultaSql = sql(PENDIENTES).toLowerCase();

    expect(consultaSql).toContain('count(*)');
    expect(consultaSql).not.toMatch(/\b(delete|update|truncate|alter|drop)\b/);
  });

  test('una entidad fuera del catálogo de Mantenimiento no devuelve pendientes', () => {
    const consultaSql = sql(PENDIENTES);

    expect(consultaSql).toContain("where f.entidad in ('Mantenimiento Equipos', 'Mantenimiento Articulos')");
    // El procedimiento no se expone ni se acepta como entrada.
    expect(consultaSql).not.toContain('bulkload');
    expect(consultaSql).not.toContain('stored_procedure');
  });

  test('lee la tabla de paso por la fuente de AssetPlanner, no por Tools', () => {
    expect(consulta(PENDIENTES)).toContain(`useConfig="${FUENTE}"`);
  });
});

test.describe('@adm @ADM-UC-232 Columnas para mapear el encabezado (Tarea 5)', () => {
  test('publica GET /carga-asset/{entidad}/columnas', () => {
    const columnas = recurso('GET', '/carga-asset/{entidad}/columnas');

    expect(columnas).toContain(`href="${COLUMNAS}"`);
    expect(columnas).toContain('<with-param name="entidad" query-param="entidad"/>');
  });

  test('lee las columnas reales de information_schema y excluye las del procedimiento', () => {
    const consultaSql = sql(COLUMNAS);

    expect(consultaSql).toContain('information_schema.COLUMNS');
    expect(consultaSql).toContain('c.TABLE_SCHEMA = database()');
    expect(consultaSql).toContain("c.COLUMN_NAME not in ('procesado', 'fec_proceso')");
    expect(consultaSql).toContain('order by c.ORDINAL_POSITION');
  });

  test('resuelve sta_equipos o sta_articulos por el nombre exacto de la entidad', () => {
    const consultaSql = sql(COLUMNAS);

    expect(consultaSql).toContain("then 'sta_equipos' else 'sta_articulos' end");
    expect(consultaSql).toContain("in ('Mantenimiento Equipos', 'Mantenimiento Articulos')");
  });
});

test.describe('@adm @ADM-UC-232 Carga de Equipos de Mantenimiento (Tarea 5)', () => {
  test('publica POST /carga-asset/mantenimiento-equipos', () => {
    const carga = recurso('POST', '/carga-asset/mantenimiento-equipos');

    expect(carga).toContain(`href="${INSERT_EQUIPOS}"`);
    expect(carga).toContain(`href="${PROC_EQUIPOS}"`);
    expect(carga).toContain('<with-param name="filas" query-param="filas"/>');
    expect(carga).toContain('<with-param name="empr_id_mysql" query-param="empr_id_mysql"/>');
  });

  test('inserta el lote en sta_equipos con las 16 columnas reales de la tabla', () => {
    const consultaSql = sql(INSERT_EQUIPOS);

    expect(consultaSql).toContain('insert into sta_equipos');
    for (const columna of [
      'descripcion',
      'fecha_ingreso',
      'fecha_garantia',
      'marca',
      'codigo',
      'sector',
      'grupo',
      'criticidad',
      'estado',
      'fecha_ultimalectura',
      'ultima_lectura',
      'descrip_tecnica',
      'area',
      'proceso',
      'numero_serie',
      'meta_disponibilidad',
    ]) {
      expect(consultaSql, columna).toContain(columna);
    }
    expect(consultaSql).not.toContain('procesado');
    expect(consultaSql).not.toContain('fec_proceso');
  });

  test('parsea el lote con char(30)/char(31) y seq_1_to_1000, en un solo INSERT ... SELECT', () => {
    const consultaSql = sql(INSERT_EQUIPOS);

    expect(consultaSql).toContain('char(30)');
    expect(consultaSql).toContain('char(31)');
    expect(consultaSql).toContain('seq_1_to_1000');
    expect(consultaSql.split('insert into').length - 1).toBe(1);
    // 16 campos por fila: 15 separadores char(31).
    expect(consultaSql).toContain("(length(r.fila) - length(replace(r.fila, char(31), ''))) = 15");
  });

  test('llama a bulkload_equipos con el empr_id_mysql, con el nombre fijo en la consulta', () => {
    const consultaSql = sql(PROC_EQUIPOS);

    expect(consultaSql).toContain('call bulkload_equipos(cast(:empr_id_mysql as signed))');
    expect(consultaSql).not.toContain(':entidad');
    expect(consultaSql).not.toContain(':procedimiento');
  });

  test('el procedimiento no viene del navegador (no hay parámetro de procedimiento)', () => {
    const carga = recurso('POST', '/carga-asset/mantenimiento-equipos');

    expect(carga.toLowerCase()).not.toContain('procedimiento');
    expect(carga.toLowerCase()).not.toContain('stored_procedure');
    expect(consulta(INSERT_EQUIPOS).toLowerCase()).not.toContain('procedimiento');
    expect(consulta(PROC_EQUIPOS).toLowerCase()).not.toContain('procedimiento');
  });
});

test.describe('@adm @ADM-UC-232 Carga de Artículos de Mantenimiento (Tarea 5)', () => {
  test('publica POST /carga-asset/mantenimiento-articulos', () => {
    const carga = recurso('POST', '/carga-asset/mantenimiento-articulos');

    expect(carga).toContain(`href="${INSERT_ARTICULOS}"`);
    expect(carga).toContain(`href="${PROC_ARTICULOS}"`);
    expect(carga).toContain('<with-param name="filas" query-param="filas"/>');
    expect(carga).toContain('<with-param name="empr_id_mysql" query-param="empr_id_mysql"/>');
  });

  test('inserta el lote en sta_articulos con codigo, u_medida y descripcion', () => {
    const consultaSql = sql(INSERT_ARTICULOS);

    expect(consultaSql).toContain('insert into sta_articulos (codigo, u_medida, descripcion)');
    expect(consultaSql).toContain('seq_1_to_1000');
    expect(consultaSql).toContain("(length(r.fila) - length(replace(r.fila, char(31), ''))) = 2");
  });

  test('llama a bulkload_articulos con el empr_id_mysql, con el nombre fijo en la consulta', () => {
    const consultaSql = sql(PROC_ARTICULOS);

    expect(consultaSql).toContain('call bulkload_articulos(cast(:empr_id_mysql as signed))');
    expect(consultaSql).not.toContain(':entidad');
    expect(consultaSql).not.toContain(':procedimiento');
  });
});

test.describe('@adm @ADM-UC-232 Fuente aparte y sin SQL dinámico (Tarea 5)', () => {
  test('las consultas de AssetPlanner usan una fuente propia del módulo', () => {
    for (const id of [PENDIENTES, COLUMNAS, INSERT_EQUIPOS, PROC_EQUIPOS, INSERT_ARTICULOS, PROC_ARTICULOS]) {
      expect(consulta(id), id).toContain(`useConfig="${FUENTE}"`);
    }
    expect(configuracion(FUENTE)).toContain(
      '<property name="carbon_datasource_name">AssetPlannerDataSource</property>',
    );
  });

  test('no usa SQL dinámico (QUERY_STRING): todo el SQL está fijo en el .dbs', () => {
    for (const id of [PENDIENTES, COLUMNAS, INSERT_EQUIPOS, PROC_EQUIPOS, INSERT_ARTICULOS, PROC_ARTICULOS]) {
      expect(consulta(id).toLowerCase(), id).not.toContain('query_string');
    }
  });
});
