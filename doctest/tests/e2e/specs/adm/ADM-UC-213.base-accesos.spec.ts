/**
 * Caso: ADM-UC-213 (base de datos).
 * Catálogo: catalogo/adm/ADM-UC-213.yaml
 *
 * Tareas 2 y 4 del plan REQ-013:
 *   - Tarea 2: la tabla seg.accesos y los índices de seg.auditoria que habilitan
 *     el registro de accesos y la Auditoría paginada.
 *   - Tarea 4: el recurso POST /acceso (una fila por sesión y empresa) y la
 *     columna "Último acceso" por empresa en GET /empresa/{empr_id}/personas,
 *     con last_login de respaldo.
 *
 * Por qué esta prueba no es E2E todavía: las pantallas llegan en las Tareas 7 a
 * 10 y la prueba funcional completa en la Tarea 11. Mientras tanto se verifica
 * el CONTRATO del script y de los recursos contra las columnas reales de
 * seg.accesos, seg.users y seg.auditoria. Con la pila local (BPM + MI) caída,
 * esta prueba igual corre porque lee el .dbs y la vista.
 *
 * La corrida real en DEV (dentro de una transacción y con rollback) queda en
 * doc/v3/administracion/sql/REQ-013-corrida-DEV-<fecha>.md.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const SQL = `${RAIZ}/doc/v3/administracion/sql`;
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;

const XML = readFileSync(DBS, 'utf8');
const VISTA = leerModulo('views/portal_usuarios.php');

const ACCESO = 'setAcceso';
const PERSONAS = 'getEmpresaPersonas';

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

const ida = normalizar(`${SQL}/REQ-013-actividad-auditoria.sql`);
const vueltaAtras = normalizar(`${SQL}/REQ-013-actividad-auditoria-vuelta-atras.sql`);

function normalizar(ruta: string): string {
  // Sin comentarios y con espacios colapsados: se compara el SQL, no el texto.
  return readFileSync(ruta, 'utf8')
    .split(/\r?\n/)
    .filter((linea) => !linea.trim().startsWith('--'))
    .join('\n')
    .replace(/\s+/g, ' ')
    .toLowerCase();
}

/** Nombres de los índices que crea el script y a qué tabla pertenecen. */
const INDICES: ReadonlyArray<{ nombre: string; tabla: string; columnas: string }> = [
  { nombre: 'accesos_empr_id_fecha_idx', tabla: 'seg.accesos', columnas: 'empr_id, fecha' },
  { nombre: 'accesos_email_empr_id_idx', tabla: 'seg.accesos', columnas: 'email, empr_id' },
  { nombre: 'auditoria_fecha_idx', tabla: 'seg.auditoria', columnas: 'fecha desc' },
  { nombre: 'auditoria_empr_id_fecha_idx', tabla: 'seg.auditoria', columnas: 'empr_id, fecha' },
  { nombre: 'auditoria_accion_fecha_idx', tabla: 'seg.auditoria', columnas: 'accion, fecha' },
  { nombre: 'auditoria_quien_fecha_idx', tabla: 'seg.auditoria', columnas: 'quien, fecha' },
];

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee su pantalla.');

test.describe('@adm @ADM-UC-213 Base de accesos y auditoría', () => {
  test('crea seg.accesos con las cuatro columnas del plan', async () => {
    expect(ida).toContain('create table if not exists seg.accesos');
    expect(ida).toMatch(/acce_id bigserial primary key/);
    expect(ida).toMatch(/email varchar\(100\) not null/);
    expect(ida).toMatch(/empr_id integer not null/);
    expect(ida).toMatch(/fecha timestamp not null default \(now\(\) at time zone 'utc'\)/);
  });

  test('agrega los seis índices con sus columnas', async () => {
    for (const { nombre, tabla, columnas } of INDICES) {
      expect(ida).toContain(`create index if not exists ${nombre} on ${tabla} (${columnas})`);
    }
  });

  test('se puede correr más de una vez sin efecto adicional', async () => {
    expect(ida).toContain('create table if not exists seg.accesos');
    for (const { nombre } of INDICES) {
      expect(ida).toContain(`create index if not exists ${nombre}`);
    }
  });

  test('la vuelta atrás borra lo creado y nada más', async () => {
    // Los índices de seg.accesos caen con la tabla; los de seg.auditoria se borran aparte.
    for (const { nombre, tabla } of INDICES) {
      if (tabla === 'seg.auditoria') {
        expect(vueltaAtras).toContain(`drop index if exists seg.${nombre}`);
      }
    }
    expect(vueltaAtras).toContain('drop table if exists seg.accesos');
    // La auditoría tiene filas que se conservan 5 años: la vuelta atrás no las toca.
    expect(vueltaAtras).not.toContain('drop table if exists seg.auditoria');
    expect(vueltaAtras).not.toMatch(/\b(delete|truncate)\b/);
  });
});

test.describe('@adm @ADM-UC-213 Alta de acceso y último acceso por empresa (Tarea 4)', () => {
  test('publica POST /acceso con el correo y la empresa', () => {
    const acceso = recurso('POST', '/acceso');

    expect(acceso).toContain(`href="${ACCESO}"`);
    expect(acceso).toContain('<with-param name="email" query-param="email"/>');
    expect(acceso).toContain('<with-param name="empr_id" query-param="empr_id"/>');
  });

  test('inserta una fila por sesión y empresa, con correo en minúsculas y fecha UTC', () => {
    const consultaSql = sql(ACCESO);

    expect(consultaSql).toContain('insert into seg.accesos (email, empr_id, fecha)');
    expect(consultaSql).toContain('lower(:email)');
    expect(consultaSql).toContain('e.empr_id');
    expect(consultaSql).toContain('cast(:empr_id as integer)');
    expect(consultaSql).toContain("now() at time zone 'utc'");
    // Solo empresas vigentes: una baja no debe generar accesos huérfanos.
    expect(consultaSql).toContain('from core.empresas e');
    expect(consultaSql).toContain('e.eliminado = false');
    // El alta devuelve el id y la fecha para poder verificarla.
    expect(consulta(ACCESO)).toContain('"acce_id":"$acce_id"');
    expect(consulta(ACCESO)).toContain('"fecha":"$fecha"');
    expect(consulta(ACCESO)).toContain('"resultado":"$resultado"');
  });

  test('el alta solo inserta: no modifica ni borra accesos', () => {
    const consultaSql = sql(ACCESO).toLowerCase();

    expect(consultaSql).not.toMatch(/\b(update|delete from|truncate)\b/);
    expect(consultaSql).not.toContain('on conflict');
  });

  test('cada parámetro de POST /acceso aparece una sola vez (el EI 6.5 no soporta repetidos)', () => {
    const consultaSql = sql(ACCESO);

    for (const nombre of ['email', 'empr_id']) {
      expect(consultaSql.split(`:${nombre}`).length - 1, `:${nombre}`).toBe(1);
    }
  });

  test('“Último acceso” es el de esa empresa: max(fecha) filtrado por correo y empr_id', () => {
    const consultaSql = sql(PERSONAS);

    expect(consultaSql).toContain('from seg.accesos ac');
    expect(consultaSql).toContain('lower(ac.email) = lower(p.email)');
    expect(consultaSql).toContain('ac.empr_id = e.empr_id');
    expect(consultaSql).toContain('max(ac.fecha)');
    expect(consultaSql).toContain('as ultimo_acceso');
    // Formato estable y en UTC, como el resto de los recursos de REQ-013.
    expect(consultaSql).toContain("to_char(max(ac.fecha), 'YYYY-MM-DD HH24:MI:SS')");
  });

  test('sin accesos registrados, la columna cae a last_login (como antes)', () => {
    const consultaSql = sql(PERSONAS);

    // La clave nueva se agrega; last_login sigue viajando igual para no romper consumidores.
    expect(consulta(PERSONAS)).toContain('"last_login":"$last_login"');
    expect(consulta(PERSONAS)).toContain('"ultimo_acceso":"$ultimo_acceso"');
    expect(consultaSql).toContain(', p.last_login) as ultimo_acceso');
    // Una empresa, un parámetro.
    expect(consultaSql.split(':empr_id').length - 1).toBe(1);
  });

  test('la vista del Portal muestra el acceso a la empresa y respalda con last_login', () => {
    // La clave nueva puede no estar si el DataService todavía no se desplegó:
    // la vista no debe romperse ni mostrar vacío en ese caso.
    expect(VISTA).toContain('$p->ultimo_acceso');
    expect(VISTA).toContain('isset($p->ultimo_acceso)');
    expect(VISTA).toContain('$p->last_login');
  });

  test('Consola → Usuarios sigue mostrando el último acceso de toda la plataforma', () => {
    const consultaSql = sql('getConsolaPersonas');

    expect(consultaSql).toContain('u.last_login');
    expect(consultaSql).not.toContain('seg.accesos');
  });
});
