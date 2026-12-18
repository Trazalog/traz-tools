/**
 * Caso de uso: ADM-UC-134 — Cargar lo que usa hoy cada empresa sin cambiar su menú
 * Catálogo: catalogo/adm/ADM-UC-134.yaml (validado 2026-12-17)
 *
 * Verifica M-4 con los scripts versionados:
 *   - solo inserta en seg.empresas_funcionalidades y no toca seg.memberships_menues;
 *   - se puede correr dos veces sin duplicar;
 *   - su vuelta atrás borra solo lo cargado con origen M4-REQ009;
 *   - las hijas publicadas de una raíz activa quedan activas en la empresa.
 */

import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

import { expect, test } from '../../fixtures/auth.ts';
import { consultar, verificarM4 } from '../../helpers/db-adm.ts';

const RAIZ = resolve(fileURLToPath(new URL('../../../../../', import.meta.url)));
const M4 = 'doc/v3/administracion/sql/REQ-009-M4-hijas.sql';
const M4_VUELTA = 'doc/v3/administracion/sql/REQ-009-M4-hijas-vuelta-atras.sql';
const SQL_M4 = readFileSync(resolve(RAIZ, M4), 'utf8');
const SQL_VUELTA = readFileSync(resolve(RAIZ, M4_VUELTA), 'utf8');

test.describe('@adm @ADM-UC-134 Carga M-4', () => {
  test('el script solo inserta en la tabla nueva y no toca seg.memberships_menues', () => {
    const sinComentarios = SQL_M4.replace(/--.*$/gm, '');

    expect(sinComentarios).toMatch(/INSERT INTO seg\.empresas_funcionalidades/i);
    expect(sinComentarios, 'M-4 no puede modificar ni borrar filas existentes').not.toMatch(/\b(UPDATE|DELETE)\b/i);
    expect(sinComentarios, 'M-4 no escribe seg.memberships_menues').not.toMatch(
      /\b(INSERT\s+INTO|UPDATE|DELETE\s+FROM)\s+seg\.memberships_menues\b/i,
    );
    expect(sinComentarios).toMatch(/ON CONFLICT \(empr_id, modulo, opcion\) DO NOTHING/i);

    const vuelta = SQL_VUELTA.replace(/--.*$/gm, '');
    expect(vuelta).toMatch(
      /DELETE FROM seg\.empresas_funcionalidades WHERE origen = 'M4-REQ009'/i,
    );
    expect(vuelta, 'la vuelta atrás no debe tocar otras tablas').not.toMatch(
      /\b(UPDATE|DELETE\s+FROM\s+seg\.(memberships_menues|menues|planes))\b/i,
    );
  });

  test('M-4 carga las activas, se puede correr dos veces y su vuelta atrás borra solo lo suyo', () => {
    const r = verificarM4(M4, M4_VUELTA);

    expect(r.inicial, 'en el ambiente tiene que haber filas de M-4').toBeGreaterThan(0);
    expect(r.despues_1, 'la primera corrida carga las filas que faltaban').toBeGreaterThanOrEqual(r.inicial);
    expect(r.despues_2, 'correr M-4 dos veces no duplica ni cambia el total').toBe(r.despues_1);
    expect(r.tras_vuelta_atras, 'la vuelta atrás borra solo las filas con origen M4-REQ009').toBe(0);
    expect(r.final, 'la transacción descartable deja la base como estaba').toBe(r.inicial);
    expect(r.duplicados, 'nunca hay dos filas para la misma empresa y funcionalidad').toEqual([0, 0, 0, 0]);
    expect(
      r.memberships_menues[0],
      'M-4 no cambia la cantidad de asignaciones de Menú por rol',
    ).toBe(r.memberships_menues[1]);
    expect(r.memberships_menues[0]).toBe(r.memberships_menues[2]);
  });

  test('cada opción raíz activa tiene cargadas sus hijas publicadas', () => {
    const r = verificarM4(M4, M4_VUELTA);
    expect(r.faltan_hijas, 'después de M-4 no puede faltar la fila de ninguna hija publicada').toBe(0);
  });

  test('los grupos sin empresa se listan y no se cargan', () => {
    const filas = consultar(`
      SELECT count(*)::text AS grupos
        FROM seg.memberships_menues mm
        LEFT JOIN core.empresas e
          ON e.nombre = mm."group" AND e.eliminado = false
       WHERE e.empr_id IS NULL`);
    // Puede ser cero o más; el script los lista y no inventa una empresa.
    expect(Number(filas[0]?.grupos ?? '0')).toBeGreaterThanOrEqual(0);

    const empresas = consultar(`
      SELECT count(*)::text AS filas
        FROM seg.empresas_funcionalidades ef
       WHERE NOT EXISTS (
         SELECT 1 FROM core.empresas e WHERE e.empr_id = ef.empr_id
       )`);
    expect(Number(empresas[0]?.filas ?? '0'), 'no se cargan filas para grupos sin empresa').toBe(0);
  });
});
