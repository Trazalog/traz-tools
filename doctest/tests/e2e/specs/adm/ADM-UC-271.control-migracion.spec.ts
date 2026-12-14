/**
 * Caso: ADM-UC-271 (parte de datos).
 * Catálogo: catalogo/adm/ADM-UC-271.yaml
 *
 * Tareas 1 y 5 del plan REQ-016:
 *   - Tarea 1: el script de control `seg.migracion_scripts` (paso 0 del orden).
 *   - Tarea 5: el documento `REQ-016-orden-ejecucion.md` con el orden único de
 *     ejecución por ambiente (paso 0 + 22 pasos numerados), sus reglas,
 *     aprobaciones, ambientes y vuelta atrás.
 *
 * Por qué esta prueba no es E2E todavía: el orden completo y la corrida real en
 * una copia de DEMO se prueban en las tareas 5 a 7. Mientras tanto se verifica
 * el CONTRATO del script aditivo y del documento, sin conectarse a la base,
 * igual que las pruebas de contrato de ADM-UC-213 y ADM-UC-231.
 *
 * La corrida real del script dentro de una transacción con INSERT/SELECT de
 * prueba y rollback queda en doc/v3/administracion/REQ-016-T1-CONTROL.md. La
 * corrida real del orden queda en REQ-016-orden-ejecucion.md (sección 11).
 */

import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const SQL = `${RAIZ}/doc/v3/administracion/sql`;
const ARCHIVO = `${SQL}/REQ-016-control.sql`;

function normalizar(ruta: string): string {
  // Sin comentarios y con espacios colapsados: se compara el SQL, no el texto.
  return readFileSync(ruta, 'utf8')
    .split(/\r?\n/)
    .filter((linea) => !linea.trim().startsWith('--'))
    .join('\n')
    .replace(/\s+/g, ' ')
    .toLowerCase();
}

const ida = normalizar(ARCHIVO);
const crudo = readFileSync(ARCHIVO, 'utf8');

test.describe('@adm @ADM-UC-271 Control de la migración (Tarea 1)', () => {
  test('crea seg.migracion_scripts en el esquema seg, no en core ni dnato', () => {
    expect(ida).toContain('create table if not exists seg.migracion_scripts');
    // Paso 0 del orden: no puede depender de tablas de otros requerimientos
    // que todavía no se corrieron en el ambiente.
    expect(ida).not.toMatch(/\bcore\./);
    expect(ida).not.toMatch(/\bdnato\./);
    expect(ida).not.toMatch(/\bsta\./);
    expect(ida).not.toMatch(/\breferences\b/);
  });

  test('tiene las seis columnas del requerimiento, con sus tipos', () => {
    expect(ida).toContain('script varchar(200) not null primary key');
    expect(ida).toContain('requerimiento varchar(20) not null');
    expect(ida).toContain('fecha timestamp not null default (now() at time zone \'utc\')');
    expect(ida).toContain('resultado varchar(10) not null');
    expect(ida).toContain('detalle text,');
    expect(ida).toContain('usuario varchar(100) not null default current_user');
  });

  test('la unicidad es por script y la garantiza la base', () => {
    // Una fila por script: el ejecutor actualiza la que existe cuando reintenta.
    expect(ida.match(/\bprimary key\b/g) ?? []).toHaveLength(1);
    expect(ida).toMatch(/script varchar\(200\) not null primary key/);
    expect(ida).not.toMatch(/\bunique\s*\(/);
  });

  test('resultado solo admite ok o error', () => {
    expect(ida).toContain('constraint migracion_scripts_resultado_ck');
    expect(ida).toContain("check (resultado in ('ok', 'error'))");
  });

  test('la fecha es UTC y el usuario es el de base, no el correo de la sesión', () => {
    expect(ida).toContain("default (now() at time zone 'utc')");
    expect(ida).toContain('default current_user');
    // El correo de Tools no va como columna: el script se corre por terminal.
    expect(ida).not.toMatch(/\bemail\s+(varchar|text)/);
    expect(ida).not.toMatch(/\bcorreo\s+(varchar|text)/);
  });

  test('el detalle es opcional y no se guarda vacío', () => {
    expect(ida).toContain('detalle text,');
    expect(ida).not.toContain('detalle text not null');
  });

  test('es idempotente: si la tabla ya existe no hace nada', () => {
    expect(ida).toContain('create table if not exists seg.migracion_scripts');
    expect(ida).not.toMatch(/\balter table\b/);
    expect(ida).not.toMatch(/\bdrop table\b/);
    expect(ida).not.toMatch(/\badd column\b/);
  });

  test('es aditiva: no modifica ni borra filas de ninguna tabla', () => {
    expect(ida).not.toMatch(/\binsert\b/);
    expect(ida).not.toMatch(/\bupdate\b/);
    expect(ida).not.toMatch(/\bdelete\b/);
    expect(ida).not.toMatch(/\btruncate\b/);
    expect(ida).not.toMatch(/\bdrop\b/);
    expect(ida).not.toMatch(/\balter\b/);
  });

  test('no lleva vuelta atrás: es un registro histórico', () => {
    expect(existsSync(`${SQL}/REQ-016-control-vuelta-atras.sql`)).toBe(false);
    expect(crudo).toContain('No lleva vuelta atrás');
  });
});

/**
 * Tarea 5: el orden único escrito en el documento. Estas pruebas verifican el
 * CONTRATO del documento (orden, columnas, reglas, aprobaciones y vueltas
 * atrás), no una corrida contra la base. La corrida real se completa cuando
 * exista la copia del ambiente y las aprobaciones.
 */
const DOC_ORDEN = `${RAIZ}/doc/v3/administracion/REQ-016-orden-ejecucion.md`;

interface FilaOrden {
  paso: number;
  script: string;
  requerimiento: string;
  deja: string;
  aprobacion: string;
  donde: string;
  vuelta: string;
}

const ORDEN_CRUDO = readFileSync(DOC_ORDEN, 'utf8');
const BLOQUE_ORDEN =
  ORDEN_CRUDO.split('<!-- INICIO ORDEN -->')[1]?.split('<!-- FIN ORDEN -->')[0] ?? '';

const FILAS_ORDEN: FilaOrden[] = BLOQUE_ORDEN.split(/\r?\n/)
  .filter((linea) => /^\|\s*\d+\s*\|/.test(linea))
  .map((linea) => {
    const celdas = linea.split('|').slice(1, -1).map((celda) => celda.trim());
    const [paso, script, requerimiento, deja, aprobacion, donde, vuelta] = celdas;
    return {
      paso: Number(paso),
      // El nombre va entre backticks; si no, se usa el texto de la celda.
      script: script.match(/`([^`]+)`/)?.[1] ?? script,
      requerimiento,
      deja,
      aprobacion,
      donde,
      vuelta,
    };
  });

/**
 * Los 23 pasos en el orden exacto del requerimiento: el paso 0 de control más
 * los 22 numerados (Bloque 1: 1 a 17; Bloque 2: 18 a 20; Bloque 3: 21 y 22).
 */
const SCRIPTS_ESPERADOS = [
  'REQ-016-control.sql',
  'REQ-004-base-y-atributos.sql',
  'REQ-005-catalogo-y-planes.sql',
  'REQ-006-funcionalidades.sql',
  'REQ-007-usuarios-roles-perfil.sql',
  'REQ-007-funciones.sql',
  'REQ-007-fix-vista-menues.sql',
  'REQ-008-consola-empresas.sql',
  'REQ-009-menus.sql',
  'REQ-009-fix-jsonb-dss.sql',
  'REQ-010-plan-y-pedidos.sql',
  'REQ-012-visibilidad.sql',
  'REQ-013-actividad-auditoria.sql',
  'REQ-014-ejecutar-carga.sql',
  'REQ-014-catalogo-articulos-acento.sql',
  'REQ-014-solicitantes-todo-o-nada.sql',
  'REQ-011-cuota-agente.sql',
  'REQ-015-formularios.sql',
  'REQ-006-funcionalidades-m4.sql',
  'REQ-009-M4-hijas.sql',
  'REQ-016-plan-completo.sql',
  'REQ-009-M8-comparacion.sql',
  'REQ-016-verificacion.sql',
];

/**
 * Ya no quedan scripts pendientes: REQ-011 y REQ-015 están terminados y unidos
 * a `develop`, y el script de verificación (paso 22) lo entregó la Tarea 6.
 */
const PENDIENTES = new Set<string>();

test.describe('@adm @ADM-UC-271 Orden único de ejecución (Tarea 5)', () => {
  test('el documento existe y declara el caso, el alcance y la fecha', () => {
    expect(existsSync(DOC_ORDEN)).toBe(true);
    expect(ORDEN_CRUDO).toContain('ADM-UC-271');
    expect(ORDEN_CRUDO).toMatch(/orden único de ejecución/i);
    expect(ORDEN_CRUDO).toContain('2026-12-12');
    // Aclara la diferencia con el plan: 23 ejecuciones = paso 0 + 22 numerados.
    expect(ORDEN_CRUDO).toMatch(/23 ejecuciones/i);
    expect(ORDEN_CRUDO).toMatch(/paso 0 más los 22 pasos numerados/i);
  });

  test('respeta el orden exacto: paso 0 y los 22 pasos numerados', () => {
    expect(FILAS_ORDEN).toHaveLength(23);
    expect(FILAS_ORDEN.map((fila) => fila.paso)).toEqual(
      Array.from({ length: 23 }, (_, indice) => indice),
    );
    expect(FILAS_ORDEN.map((fila) => fila.script)).toEqual(SCRIPTS_ESPERADOS);
  });

  test('el paso 0 va primero y crea el control en seg', () => {
    const control = FILAS_ORDEN[0];
    expect(control.script).toBe('REQ-016-control.sql');
    expect(control.requerimiento).toBe('REQ-016');
    expect(control.deja).toContain('seg.migracion_scripts');
    expect(control.vuelta).toMatch(/No lleva/i);
    expect(ORDEN_CRUDO).toContain('seg.migracion_scripts');
  });

  test('cada paso dice requerimiento, qué deja, aprobación, dónde y vuelta atrás', () => {
    for (const fila of FILAS_ORDEN) {
      expect(fila.paso, 'falta el número de paso').toBeGreaterThanOrEqual(0);
      expect(fila.script, `paso ${fila.paso}: falta el script`).not.toBe('');
      expect(fila.requerimiento, `paso ${fila.paso}: falta el requerimiento`).toMatch(
        /^REQ-\d{3}$/,
      );
      expect(fila.deja, `paso ${fila.paso}: falta qué deja`).not.toBe('');
      expect(fila.aprobacion, `paso ${fila.paso}: falta la aprobación o el impacto`).not.toBe('');
      expect(fila.donde, `paso ${fila.paso}: falta dónde se corre`).toMatch(/terminal/i);
      expect(fila.donde, `paso ${fila.paso}: falta la terminal con psql`).toMatch(/psql/i);
      expect(fila.vuelta, `paso ${fila.paso}: falta la vuelta atrás`).not.toBe('');
    }
  });

  test('los scripts y sus vueltas atrás existen todos', () => {
    for (const fila of FILAS_ORDEN) {
      expect(
        existsSync(`${SQL}/${fila.script}`),
        `paso ${fila.paso}: no existe ${fila.script}`,
      ).toBe(true);

      const archivoVuelta = fila.vuelta.match(/`([^`]+\.sql)`/)?.[1];
      if (archivoVuelta) {
        expect(
          existsSync(`${SQL}/${archivoVuelta}`),
          `paso ${fila.paso}: no existe la vuelta atrás ${archivoVuelta}`,
        ).toBe(true);
      }
    }
  });

  test('no quedan scripts pendientes y ordena parar sin saltearlo en silencio', () => {
    expect(PENDIENTES.size).toBe(0);
    for (const fila of FILAS_ORDEN) {
      expect(
        `${fila.deja} ${fila.aprobacion}`,
        `paso ${fila.paso}: todavía figura como pendiente`,
      ).not.toMatch(/pendiente/i);
    }
    expect(ORDEN_CRUDO).toMatch(/se para en el primer error/i);
    expect(ORDEN_CRUDO).toMatch(/si falta un script, también se para/i);
    expect(ORDEN_CRUDO).toMatch(/no se saltea en silencio/i);
  });

  test('la puerta de M-3 y las aprobaciones de REQ-004 quedan escritas', () => {
    expect(ORDEN_CRUDO).toMatch(/Rodolfo aprueba este script antes de correrlo/i);
    expect(ORDEN_CRUDO).toContain('2026-11-24');
    expect(ORDEN_CRUDO).toMatch(/M-7 lo corrige Rodolfo/i);
    expect(ORDEN_CRUDO).toMatch(/no se corre en ningún ambiente/i);
    expect(ORDEN_CRUDO).toMatch(/núcleo/i);
    // La aprobación del script de M-3 ya está confirmada.
    expect(ORDEN_CRUDO).toMatch(/Aprobación confirmada por Pablo el 2026-12-12/i);
  });

  test('el control se consulta, se saltea lo ok y se corta en el primer error', () => {
    expect(ORDEN_CRUDO).toMatch(/resultado = 'ok'/);
    expect(ORDEN_CRUDO).toMatch(/se saltea/i);
    expect(ORDEN_CRUDO).toContain('ON CONFLICT (script)');
    expect(ORDEN_CRUDO).toContain('ON_ERROR_STOP=1');
    expect(ORDEN_CRUDO).toMatch(/transacción aparte/i);
    expect(ORDEN_CRUDO).toMatch(/primer error/i);
  });

  test('el correo del superusuario y los valores de M-7 no quedan en el repositorio', () => {
    expect(ORDEN_CRUDO).toContain('<CORREO_TOOLS_ADMIN>');
    expect(ORDEN_CRUDO).toMatch(/copia temporal/i);
    expect(ORDEN_CRUDO).toMatch(/no se commitean/i);
    // Ni un correo real escrito en el documento.
    expect(ORDEN_CRUDO).not.toMatch(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i);
  });

  test('los tres bloques terminan en la comparación M-8 y el informe de solo lectura', () => {
    expect(ORDEN_CRUDO).toContain('Bloque 1');
    expect(ORDEN_CRUDO).toContain('Bloque 2');
    expect(ORDEN_CRUDO).toContain('Bloque 3');
    expect(FILAS_ORDEN.slice(-2).map((fila) => fila.script)).toEqual([
      'REQ-009-M8-comparacion.sql',
      'REQ-016-verificacion.sql',
    ]);
    expect(ORDEN_CRUDO).toMatch(/solo lectura/i);
    expect(ORDEN_CRUDO).toContain('"Ambiente listo"');
    expect(ORDEN_CRUDO).toContain('"Ambiente no listo"');
    expect(ORDEN_CRUDO).toContain('menu_resuelto_en_tools');
    expect(ORDEN_CRUDO).toMatch(/no enciende `menu_resuelto_en_tools`/i);
  });

  test('los ambientes van en el orden acordado y producción no la corre Pablo', () => {
    const copiaDemo = ORDEN_CRUDO.indexOf('**Copia de DEMO.**');
    const demo = ORDEN_CRUDO.indexOf('**DEMO.**');
    const copiaProduccion = ORDEN_CRUDO.indexOf('**Copia de producción.**');
    const produccion = ORDEN_CRUDO.indexOf('**Producción.**');

    expect(copiaDemo).toBeGreaterThan(-1);
    expect(demo).toBeGreaterThan(-1);
    expect(copiaProduccion).toBeGreaterThan(-1);
    expect(produccion).toBeGreaterThan(-1);
    expect(copiaDemo).toBeLessThan(demo);
    expect(demo).toBeLessThan(copiaProduccion);
    expect(copiaProduccion).toBeLessThan(produccion);

    expect(ORDEN_CRUDO).toMatch(/Rodolfo o el especialista de infraestructura/);
    expect(ORDEN_CRUDO).toMatch(/Nunca Pablo directo/);
  });

  test('la vuelta atrás va en orden inverso; control y verificaciones no llevan', () => {
    expect(ORDEN_CRUDO).toMatch(/orden inverso/i);
    for (const paso of [0, 21, 22]) {
      const fila = FILAS_ORDEN.find((candidata) => candidata.paso === paso);
      expect(fila?.vuelta).toMatch(/No lleva/i);
    }
    const m3 = FILAS_ORDEN.find((fila) => fila.paso === 20);
    expect(m3?.vuelta).toContain('REQ-016-plan-completo-vuelta-atras.sql');
    expect(ORDEN_CRUDO).toMatch(/auditoría `empresa\.cambiar_plan` con origen `migracion`/);
    expect(ORDEN_CRUDO).toMatch(/No borra el plan/i);
    expect(ORDEN_CRUDO).toMatch(/restaura el \*\*respaldo\*\*/i);
  });

  test('el documento no lleva secretos ni datos de conexión reales', () => {
    expect(ORDEN_CRUDO).not.toMatch(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i);
    expect(ORDEN_CRUDO).not.toMatch(/postgres(?:ql)?:\/\//i);
    expect(ORDEN_CRUDO).not.toMatch(/password\s*=/i);
    expect(ORDEN_CRUDO).not.toMatch(/BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY/);
    expect(ORDEN_CRUDO).not.toMatch(/\b10\.\d{1,3}\.\d{1,3}\.\d{1,3}\b/);
  });

  test('el documento enlaza el requerimiento, el plan, el control y su detalle', () => {
    expect(ORDEN_CRUDO).toContain(
      '../../../requerimientos/REQ-016-administracion-migracion-completa.md',
    );
    expect(ORDEN_CRUDO).toContain(
      '../../../requerimientos/REQ-016-administracion-migracion-completa.plan.md',
    );
    expect(ORDEN_CRUDO).toContain('sql/REQ-016-control.sql');
    expect(ORDEN_CRUDO).toContain('REQ-016-T1-CONTROL.md');
  });
});
