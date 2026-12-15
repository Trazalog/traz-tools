/**
 * Casos: ADM-UC-231 (carga de Tools), ADM-UC-232 y ADM-UC-233 (guardado del
 * resultado de AssetPlanner y Usuarios) y ADM-UC-234 (rechazo de entidad).
 * Catálogo: catalogo/adm/ADM-UC-231.yaml a ADM-UC-234.yaml
 *
 * Tarea 4 del plan REQ-014: los recursos de ESCRITURA de Cargas masivas en
 * ADMDataService.dbs:
 *   - POST /carga           → seg.ejecutar_carga(...) (ADM-UC-231 y 234)
 *   - POST /carga/resultado → guarda el resumen de AssetPlanner/Usuarios
 *                             en seg.cargas_resultados (ADM-UC-232 y 233)
 *
 * Por qué esta prueba no es E2E todavía: la pantalla de Cargas masivas llega en
 * la Tarea 8 y la prueba funcional completa en la Tarea 10. Mientras tanto se
 * verifica el CONTRATO de los recursos contra las columnas reales de
 * seg.cargas_resultados, igual que las pruebas de contrato de ADM-UC-213,
 * ADM-UC-231/234 (Tarea 2) y ADM-UC-230/231 (Tarea 3). Con la pila local
 * (BPM + MI) caída, esta prueba igual corre porque solo lee el .dbs.
 *
 * La corrida real de los recursos (curl contra el MI) queda documentada en
 * doc/v3/administracion/REQ-014-T4-DATASERVICE-ESCRITURAS.md.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;

const XML = readFileSync(DBS, 'utf8');

const CARGA = 'setCarga';
const RESULTADO = 'setCargaResultado';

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

test.describe('@adm @ADM-UC-231 @ADM-UC-234 Ejecutar carga de Tools (Tarea 4)', () => {
  test('publica POST /carga con la entidad, el archivo, la empresa y el correo', () => {
    const carga = recurso('POST', '/carga');

    expect(carga).toContain(`href="${CARGA}"`);
    for (const parametro of ['entidad', 'ruta_archivo', 'empr_id', 'email']) {
      expect(carga, parametro).toContain(
        `<with-param name="${parametro}" query-param="${parametro}"/>`,
      );
    }
  });

  test('llama a seg.ejecutar_carga con la entidad y la ruta del archivo del pedido', () => {
    expect(sql(CARGA)).toContain(
      'select seg.ejecutar_carga(:entidad, :ruta_archivo, cast(:empr_id as integer), :email) as resultado',
    );
    expect(consulta(CARGA)).toContain('"resultado":"$resultado"');
  });

  test('NUNCA acepta el nombre del procedimiento: lo resuelve la función en la base (ADM-UC-234)', () => {
    const consultaSql = sql(CARGA).toLowerCase();
    const cuerpo = consulta(CARGA).toLowerCase();

    for (const prohibido of ['stored_procedure', 'ejecutar_carga_masiva', 'sta.', 'procedimiento']) {
      expect(consultaSql, prohibido).not.toContain(prohibido);
      expect(cuerpo, prohibido).not.toContain(prohibido);
    }
  });

  test('la empresa y el correo viajan como parámetros para que el módulo los ponga desde la sesión', () => {
    const consultaSql = sql(CARGA);

    expect(consultaSql).toContain('cast(:empr_id as integer)');
    expect(consultaSql).toContain(':email');
    // Un solo parámetro de cada uno (el EI 6.5 no soporta repetidos).
    expect(consultaSql.split(':empr_id').length - 1).toBe(1);
    expect(consultaSql.split(':email').length - 1).toBe(1);
  });

  test('la función ya guarda el historial: el recurso no vuelve a insertar', () => {
    const consultaSql = sql(CARGA).toLowerCase();

    expect(consultaSql).not.toMatch(/\b(insert|update|delete|truncate|alter|drop)\b/);
    expect(consultaSql).not.toContain('seg.cargas_resultados');
  });

  test('el rechazo de una entidad desconocida lo hace la función, no el recurso', () => {
    // El recurso solo delega: no arma una lista fija ni ejecuta otro camino.
    const consultaSql = sql(CARGA);

    expect(consultaSql).not.toContain('entidades_negocio');
    expect(consultaSql).not.toContain('union');
    expect(consultaSql).not.toContain("'Artículos'");
    expect(consultaSql).not.toContain("'Usuarios'");
  });
});

test.describe('@adm @ADM-UC-232 @ADM-UC-233 Guardar resultado de cargas del módulo (Tarea 4)', () => {
  test('publica POST /carga/resultado con el resumen de la carga', () => {
    const resultado = recurso('POST', '/carga/resultado');

    expect(resultado).toContain(`href="${RESULTADO}"`);
    for (const parametro of ['empr_id', 'email', 'entidad', 'filas_bien', 'filas_error', 'detalle']) {
      expect(resultado, parametro).toContain(
        `<with-param name="${parametro}" query-param="${parametro}"/>`,
      );
    }
  });

  test('guarda en seg.cargas_resultados con empresa, usuario, entidad, fecha y conteos', () => {
    const consultaSql = sql(RESULTADO);

    expect(consultaSql).toContain('insert into seg.cargas_resultados');
    for (const columna of [
      'empr_id',
      'usuario',
      'entidad',
      'fecha',
      'filas_bien',
      'filas_error',
      'detalle',
    ]) {
      expect(consultaSql, columna).toContain(columna);
    }
    expect(consultaSql).toContain('cast(:empr_id as integer)');
    expect(consultaSql).toContain(':entidad');
    expect(consultaSql).toContain('now()');
  });

  test('el correo de la sesión se guarda como usuario (con respaldo si viene vacío)', () => {
    expect(sql(RESULTADO)).toContain("coalesce(nullif(btrim(:email), ''), 'desconocido')");
  });

  test('el detalle se guarda tal cual lo arma el módulo (o [] si viene vacío)', () => {
    expect(sql(RESULTADO)).toContain("coalesce(nullif(btrim(:detalle), ''), '[]')");
  });

  test('los conteos vacíos quedan en 0 y no en nulo', () => {
    const consultaSql = sql(RESULTADO);

    expect(consultaSql).toContain("coalesce(cast(nullif(:filas_bien, '') as integer), 0)");
    expect(consultaSql).toContain("coalesce(cast(nullif(:filas_error, '') as integer), 0)");
  });

  test('devuelve el carga_id de la fila guardada para abrir el resultado', () => {
    expect(sql(RESULTADO)).toContain('returning carga_id');
    expect(consulta(RESULTADO)).toContain('"carga_id":"$carga_id"');
  });

  test('no ejecuta procedimientos ni lee el catálogo: solo guarda el resumen', () => {
    const consultaSql = sql(RESULTADO).toLowerCase();

    expect(consultaSql).not.toContain('sta.');
    expect(consultaSql).not.toContain('ejecutar_carga');
    expect(consultaSql).not.toContain('entidades_negocio');
  });

  test('solo inserta: no modifica ni borra cargas anteriores', () => {
    const consultaSql = sql(RESULTADO).toLowerCase();

    expect(consultaSql).not.toMatch(/\b(update|delete|truncate|alter|drop)\b/);
  });
});
