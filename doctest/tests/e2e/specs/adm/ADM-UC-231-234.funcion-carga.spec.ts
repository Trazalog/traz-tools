/**
 * Caso: ADM-UC-231 (parte de datos) y ADM-UC-234 (entidad desconocida).
 * Catálogo: catalogo/adm/ADM-UC-231.yaml y ADM-UC-234.yaml
 *
 * Tarea 2 del plan REQ-014: la función seg.ejecutar_carga.
 *
 * Por qué esta prueba no es E2E todavía: la pantalla de Cargas masivas llega en
 * la Tarea 8 y la prueba funcional completa en la Tarea 10. Mientras tanto se
 * verifica el CONTRATO del script aditivo y de la vuelta atrás, sin conectarse
 * a la base, igual que la prueba de contrato de ADM-UC-213.
 *
 * La corrida real de la función en DEV (dentro de una transacción y con
 * rollback) queda en doc/v3/administracion/REQ-014-T2-FUNCION.md.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const SQL = `${RAIZ}/doc/v3/administracion/sql`;

function normalizar(ruta: string): string {
  // Sin comentarios y con espacios colapsados: se compara el SQL, no el texto.
  return readFileSync(ruta, 'utf8')
    .split(/\r?\n/)
    .filter((linea) => !linea.trim().startsWith('--'))
    .join('\n')
    .replace(/\s+/g, ' ')
    .toLowerCase();
}

const ida = normalizar(`${SQL}/REQ-014-ejecutar-carga.sql`);
const vueltaAtras = normalizar(`${SQL}/REQ-014-ejecutar-carga-vuelta-atras.sql`);
const solicitantes = normalizar(`${SQL}/REQ-014-solicitantes-todo-o-nada.sql`);

const FIRMA =
  'create or replace function seg.ejecutar_carga( p_entidad character varying, p_archivo text, p_empr_id integer, p_email character varying )';

test.describe('@adm @ADM-UC-231 @ADM-UC-234 Función de carga de Tools (Tarea 2)', () => {
  test('crea seg.ejecutar_carga con la firma del requerimiento', () => {
    expect(ida).toContain(FIRMA);
    expect(ida).toContain('returns text');
    expect(ida).toContain('language plpgsql');
  });

  test('la entidad se resuelve contra sta.entidades_negocio y solo con motor postgresql', () => {
    expect(ida).toContain('from sta.entidades_negocio en');
    expect(ida).toContain('lower(btrim(en.nombre)) = lower(p_entidad)');
    expect(ida).toContain("lower(btrim(en.motor_bd)) = 'postgresql'");
  });

  test('el procedimiento nunca llega desde el navegador: sale de la columna del catálogo', () => {
    expect(ida).toContain('select en.nombre, en.stored_procedure');
    expect(ida).not.toContain('sta.ejecutar_carga_masiva(p_entidad');
    expect(ida).not.toContain('sta.ejecutar_carga_masiva(p_procedimiento');
    expect(ida).toContain('sta.ejecutar_carga_masiva(v_procedimiento, p_archivo, p_empr_id)');
  });

  test('una entidad desconocida se rechaza ANTES de llamar a la carga', () => {
    expect(ida).toContain("'estado', 'entidad_desconocida'");
    expect(ida).toContain("'esa entidad no se puede cargar.'");

    const rechazo = ida.indexOf("'entidad_desconocida'");
    const llamada = ida.indexOf('v_resultado := sta.ejecutar_carga_masiva');
    expect(rechazo).toBeGreaterThan(-1);
    expect(llamada).toBeGreaterThan(rechazo);
  });

  test('lee temp_log_messages para armar el detalle por fila', () => {
    expect(ida).toContain('from pg_temp.temp_log_messages l');
    expect(ida).toContain("'fila', l.id");
    expect(ida).toContain("'nivel', l.level");
    expect(ida).toContain("'mensaje', l.message");
  });

  test('guarda la carga en seg.cargas_resultados con empresa, usuario, entidad y conteos', () => {
    expect(ida).toContain('insert into seg.cargas_resultados (');
    for (const columna of [
      'empr_id',
      'usuario',
      'entidad',
      'fecha',
      'filas_bien',
      'filas_error',
      'detalle',
    ]) {
      expect(ida, columna).toContain(columna);
    }
    expect(ida).toContain('p_empr_id,');
    expect(ida).toContain("coalesce(nullif(p_email, ''), 'desconocido')");
    expect(ida).toContain('v_detalle::text');
    expect(ida).toContain('returning carga_id into v_carga_id');
  });

  test('limpia la tabla temporal de la sesión', () => {
    expect(ida).toContain('drop table if exists pg_temp.temp_log_messages');
  });

  test('devuelve resumen y detalle en el contrato JSON acordado', () => {
    for (const clave of ['estado', 'mensaje', 'carga_id', 'filas_bien', 'filas_error', 'detalle']) {
      expect(ida, clave).toContain(`'${clave}',`);
    }
  });

  test('devuelve los SOTR_IDs para el paso de solicitantes de la Tarea 6', () => {
    // Sin esto el módulo no sabe qué solicitantes acaba de crear y no puede
    // crearles la empresa ni pegarles el empr_id.
    expect(ida).toContain("'sotr_ids', coalesce(v_sotr_ids, '')");
    expect(ida).toContain("substring(v_resultado from 'sotr_ids:[[:space:]]*([0-9,[:space:]]+)')");
  });

  test('Solicitantes de Transporte es todo o nada: una fila mala deshace la carga completa', () => {
    // La Tarea 1 había encontrado que este procedimiento cargaba fila por fila.
    // El 2026-12-12 Pablo decidió pasarlo a todo o nada: la migración no debe
    // tener el manejador de excepción por fila, y sí el externo que registra y
    // relanza para que `sta.ejecutar_carga_masiva` deshaga todo.
    expect(solicitantes).toContain(
      'create or replace function sta.bulkload_solicitantes_transporte',
    );
    expect((solicitantes.match(/exception\s+when\s+others\s+then/g) ?? []).length).toBe(1);
    expect(solicitantes).toContain('raise exception');
    expect(solicitantes).toContain('raise;');
    // La función general conserva la rama `parcial` como red de seguridad para
    // cualquier procedimiento que todavía se trague un error; ya no se usa para
    // Solicitantes.
    expect(ida).toContain("'parcial'");
  });

  test('no modifica objetos existentes: solo crea la función nueva', () => {
    expect(ida).not.toContain('alter table');
    expect(ida).not.toContain('alter function');
    expect(ida).not.toContain('drop function');
    expect(ida).not.toContain('drop table if exists sta.');
    expect(ida).not.toContain('drop table if exists seg.');
    expect(ida).not.toContain('delete from');
    expect(ida).not.toContain('truncate');
  });

  test('la vuelta atrás borra solo la función nueva', () => {
    expect(vueltaAtras).toContain(
      'drop function if exists seg.ejecutar_carga(character varying, text, integer, character varying)',
    );
    expect(vueltaAtras).not.toMatch(/\b(drop table|drop schema|delete|truncate|alter)\b/);
  });
});
