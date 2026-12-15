/**
 * Caso: ADM-UC-231 (formato de archivo, archivo obligatorio y paso de
 * solicitantes de transporte).
 * Catálogo: catalogo/adm/ADM-UC-231.yaml
 *
 * Tarea 6 del plan REQ-014: la conversión de la planilla y el paso de
 * solicitantes en el módulo Administración.
 *
 * La pantalla de Cargas masivas llega en la Tarea 8 y la prueba funcional
 * completa en la Tarea 10. Mientras tanto:
 *   - se ejecuta DE VERDAD la conversión con PHP CLI sobre un .xlsx generado
 *     por la propia prueba (scripts/adm-uc-231-conversion.php);
 *   - se verifica el contrato de la copia de DNATO y del paso de solicitantes
 *     leyendo el módulo y el DataService, como las pruebas de las Tareas 2 a 5.
 *
 * Si la máquina no tiene PHP CLI, la prueba de conversión se saltea y las de
 * contrato siguen corriendo.
 */

import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const MODULO = `${RAIZ}/application/modules/traz-comp-adm`;
const HARNESS = `${RAIZ}/doctest/scripts/adm-uc-231-conversion.php`;
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;
const SQL_FUNCION = `${RAIZ}/doc/v3/administracion/sql/REQ-014-ejecutar-carga.sql`;

const LIB = leerModulo('libraries/Carga_masiva.php');
const XML = readFileSync(DBS, 'utf8');
const SQL = readFileSync(SQL_FUNCION, 'utf8');

/** Texto con espacios colapsados, para comparar código sin formateo. */
function plano(texto: string): string {
  return texto.replace(/\s+/g, ' ').trim();
}

/** JSON que devuelve el apoyo PHP, o null si no hay PHP CLI. */
function correrConversion(): Record<string, any> | null {
  const php = process.env.PHP_BIN ?? 'php';
  const r = spawnSync(php, ['-d', 'display_errors=stderr', HARNESS], {
    encoding: 'utf8',
    timeout: 30_000,
  });

  if (r.error && (r.error as NodeJS.ErrnoException).code === 'ENOENT') {
    return null;
  }

  if (r.status !== 0) {
    throw new Error(`La conversión falló (código ${r.status}): ${r.stderr || r.stdout}`);
  }

  return JSON.parse(r.stdout);
}

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee su librería.');

test.describe('@adm @ADM-UC-231 Conversión de la planilla (Tarea 6)', () => {
  test('acepta solo .xlsx y .xls, con el mensaje exacto del requerimiento', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain("protected $extensiones = array('xlsx', 'xls');");
    expect(codigo).toContain("pathinfo((string) $nombre, PATHINFO_EXTENSION)");
    expect(codigo).toContain('Solo se permiten archivos Excel (.xlsx, .xls)');
    expect(codigo).toContain('Elegí el archivo que vas a cargar.');
  });

  test('la conversión es la misma lógica de DNATO (SimpleXLSX y respaldo manual)', () => {
    const codigo = plano(LIB);

    expect(existsSync(`${MODULO}/third_party/simplexlsx/SimpleXLSX.php`)).toBe(true);
    expect(codigo).toContain('SimpleXLSX::parse($ruta)');
    expect(codigo).toContain('require_once $ruta_simplexlsx;');
    expect(codigo).toContain('convertir_xlsx_manual');
    expect(codigo).toContain('convertir_xls_manual');
    expect(codigo).toContain('get_column_index');
    // Mismo escapado y mismo fin de línea que DNATO (COPY ... FROM).
    expect(codigo).toContain("str_replace('\"', '\"\"', (string) $celda)");
    expect(codigo).toContain('implode(\',\', $csv_fila)."\\n"');
  });

  test('guarda con nombre único en la carpeta de paso compartida con DNATO', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain('ADM_BULKLOAD_STAGING_DIR');
    expect(codigo).toContain('BULKLOAD_STAGING_DIR');
    expect(codigo).toContain("'adm_bulkload_'.date('Y-m-d_H-i-s').'_'.uniqid().'.'.$extension");
    expect(codigo).toContain('COPY ... FROM');
  });

  test('borra la planilla y el CSV al terminar', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain('public function limpiar($excel, $csv)');
    expect(codigo).toContain('@unlink($ruta);');
    expect(codigo).toContain("$this->limpiar($destino, '');");
    expect(codigo).toContain('$this->limpiar($destino, $csv);');
  });
});

test.describe('@adm @ADM-UC-231 Conversión real con PHP (Tarea 6)', () => {
  test('convierte un .xlsx igual que DNATO, rechaza otros formatos y limpia', () => {
    const salida = correrConversion();

    if (salida === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const c = salida.casos;

    expect(c.extension_xlsx).toBe(true);
    expect(c.extension_xls).toBe(true);
    expect(c.extension_pdf).toBe(false);
    expect(c.mensaje_formato).toBe(
      'Formato de archivo no válido. Solo se permiten archivos Excel (.xlsx, .xls)',
    );

    expect(c.xlsx_ok).toBe(true);
    expect(c.xlsx_nombre).toMatch(/^adm_bulkload_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}_[0-9a-z]+\.xlsx$/);
    expect(c.xlsx_csv).toBe(
      '"Codigo","Descripcion"\n' +
        '"ART-1","Tuerca"\n' +
        '"ART-2","Con ""comillas"""\n',
    );
    expect(c.xlsx_existe).toBe(true);
    expect(c.xlsx_limpiado).toBe(true);

    expect(c.pdf_error).toBe('formato');
    expect(c.pdf_mensaje).toBe(
      'Formato de archivo no válido. Solo se permiten archivos Excel (.xlsx, .xls)',
    );
    expect(c.sin_archivo_error).toBe('sin_archivo');

    // DNATO acepta la extensión .xls pero SimpleXLSX no la puede convertir:
    // se copia el mismo comportamiento, no se inventa uno nuevo.
    expect(c.xls_error).toBe('conversion');
    expect(c.xls_quedo_limpio).toBe(true);

    expect(c.vacio_error).toBe('vacio');
    expect(c.vacio_quedo_limpio).toBe(true);
  });
});

test.describe('@adm @ADM-UC-231 Solicitantes de transporte (Tarea 6)', () => {
  test('por cada SOTR_ID crea la empresa y actualiza el vínculo, sin base directa', () => {
    const salida = correrConversion();

    if (salida === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const c = salida.casos;

    expect(c.solicitantes.ok).toBe(true);
    expect(c.solicitantes.creadas).toBe(2);
    expect(c.solicitantes.errores).toBe(0);
    expect(c.solicitantes_sin_base_directa).toBe(true);

    const llamadas = c.solicitantes_llamadas as Array<{ metodo: string; url: string; datos: any }>;
    expect(llamadas).toHaveLength(6);

    for (const sotr of [41, 42]) {
      expect(llamadas).toContainEqual(
        expect.objectContaining({
          metodo: 'GET',
          url: expect.stringContaining(`/getSolicitanteTransporte/${sotr}`),
        }),
      );
      expect(llamadas).toContainEqual(
        expect.objectContaining({
          metodo: 'POST',
          url: expect.stringContaining('/core/empresa'),
        }),
      );
      expect(llamadas).toContainEqual(
        expect.objectContaining({
          metodo: 'PUT',
          url: expect.stringContaining(`/carga/solicitante/${sotr}/empresa/55`),
        }),
      );
    }

    const alta = llamadas.find((l) => l.metodo === 'POST');
    expect(alta?.datos).toEqual({
      empresa: {
        nombre: 'ACME SA',
        cuit: '20111111112',
        descripcion: 'ACME SA',
        telefono: '',
        email: '',
        pais_id: '',
        prov_id: '',
        loca_id: '',
        imagepath: '',
        image: '',
      },
    });
  });

  test('el módulo no se conecta a la base: el update va por un recurso del DataService', () => {
    const codigo = plano(LIB);

    expect(codigo).not.toContain('$this->db');
    expect(codigo).not.toContain('$this->load->database');
    expect(codigo).toContain("rtrim(REST_ADM, '/').'/carga/solicitante/'");
    expect(codigo).toContain("callAPI('PUT', $url)");

    expect(plano(XML)).toContain(
      'update log.solicitantes_transporte set empr_id = cast(:empr_id as integer) where sotr_id = cast(:sotr_id as integer)',
    );
    expect(plano(XML)).toContain(
      '<resource method="PUT" path="/carga/solicitante/{sotr_id}/empresa/{empr_id}">',
    );
  });

  test('la carga devuelve los SOTR_IDs que necesita el paso de solicitantes', () => {
    const sql = plano(SQL).toLowerCase();

    expect(sql).toContain("'sotr_ids', coalesce(v_sotr_ids, '')");
    expect(sql).toContain("substring(v_resultado from 'sotr_ids:[[:space:]]*([0-9,[:space:]]+)')");
  });
});
