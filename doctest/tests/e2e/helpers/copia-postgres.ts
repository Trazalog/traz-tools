/**
 * Copia de DEMO con PostgreSQL — acceso de SOLO LECTURA para las pruebas de REQ-016.
 *
 * Las pruebas de ADM-UC-270 a 272 necesitan mirar una copia de la base **después**
 * de correr el orden de migración (ADM-UC-271), no la base de producción ni la
 * base de desarrollo de esta máquina. Por eso:
 *
 *   - el acceso se habilita a mano con `DOCTEST_MIGRACION_COPIA=1` (nada se conecta
 *     solo por tener `psql` instalado);
 *   - se rechaza cualquier host o base que parezca producción;
 *   - la base tiene que llamarse como una copia (`copia`, `demo`, `test`, `local`);
 *   - las pruebas que usan este helper son de lectura: no corren `M-3`, no dan de
 *     baja empresas y no encienden el menú nuevo.
 *
 * Variables (todas obligatorias salvo `PSQL` y `PORT`):
 *
 *   DOCTEST_MIGRACION_COPIA=1
 *   DOCTEST_MIGRACION_PSQL=/usr/pgsql-11/bin/psql   # opcional; si no, `psql`
 *   DOCTEST_MIGRACION_HOST=<host de la copia>
 *   DOCTEST_MIGRACION_PORT=5432                     # opcional
 *   DOCTEST_MIGRACION_USER=<usuario>
 *   DOCTEST_MIGRACION_PASSWORD=<clave>              # no se commitea
 *   DOCTEST_MIGRACION_DATABASE=<base de la copia>
 *   DOCTEST_MIGRACION_UI=1                          # opcional: la UI apunta a la copia
 *
 * Sin esas variables las pruebas se saltean con el motivo escrito, igual que los
 * flujos de REQ-014 que esperan el DataService desplegado: no se finge una corrida.
 */

import { spawnSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const AQUI = dirname(fileURLToPath(import.meta.url));
const RAIZ = resolve(AQUI, '..', '..', '..', '..');

/** Carpeta versionada de los scripts de REQ-016 (y de los requerimientos anteriores). */
export const SQL_DIR = resolve(RAIZ, 'doc', 'v3', 'administracion', 'sql');

export interface ConfigCopia {
  psql: string;
  host: string;
  port: string;
  usuario: string;
  password: string;
  base: string;
}

export type EstadoCopia =
  | { disponible: true; config: ConfigCopia }
  | { disponible: false; motivo: string };

export interface ResultadoSql {
  codigo: number;
  salida: string;
  error: string;
}

const MOTIVO_SIN_MARCA =
  'No hay copia de DEMO configurada para las pruebas de REQ-016: definí ' +
  'DOCTEST_MIGRACION_COPIA=1, DOCTEST_MIGRACION_HOST, _USER, _PASSWORD y ' +
  'DOCTEST_MIGRACION_DATABASE en doctest/.env (nunca en el repositorio). ' +
  'Se saltea para no tocar producción ni inventar el resultado.';

const MOTIVO_SIN_PSQL =
  'La copia de DEMO está configurada pero no se encontró `psql`. Instalá el cliente ' +
  'de PostgreSQL (el de la versión de la copia) o indicá su ruta en ' +
  'DOCTEST_MIGRACION_PSQL. Se saltea sin conectarse.';

/**
 * ¿El host y la base parecen una copia y no producción?
 *
 * Es deliberadamente conservador: si el nombre de la base no dice `copia`, `demo`,
 * `test`, `local` o `staging`, no se conecta. Así un error de tipeo en la variable
 * no termina leyendo producción.
 */
export function esCopiaSegura(host: string, base: string): boolean {
  const destino = `${host} ${base}`.toLowerCase();
  const nombreBase = base.trim().toLowerCase();

  // Hosts productivos conocidos y nombres que dicen producción / master.
  if (/cloudtrazalog\.com/.test(destino)) return false;
  if (/(^|[^a-z])(prod|produccion|production|master|principal)([^a-z]|$)/.test(destino)) {
    return false;
  }

  return /(copia|copy|demo|test|local|staging)/.test(nombreBase);
}

/** ¿Se puede ejecutar `psql --version`? No se conecta a ninguna base. */
function hayPsql(psql: string): boolean {
  if (/[\\/]/.test(psql) || /\.exe$/i.test(psql)) return existsSync(psql);

  const resultado = spawnSync(psql, ['--version'], { encoding: 'utf8', timeout: 10_000 });

  return resultado.status === 0;
}

/**
 * Estado del acceso a la copia. No lanza: devuelve `disponible: false` con el
 * motivo para que el test lo muestre al saltearse.
 */
export function estadoCopiaPostgres(env: NodeJS.ProcessEnv = process.env): EstadoCopia {
  if (env.DOCTEST_MIGRACION_COPIA?.trim() !== '1') {
    return { disponible: false, motivo: MOTIVO_SIN_MARCA };
  }

  const faltan = ['HOST', 'USER', 'PASSWORD', 'DATABASE'].filter(
    (sufijo) => !env[`DOCTEST_MIGRACION_${sufijo}`]?.trim(),
  );
  if (faltan.length > 0) {
    return {
      disponible: false,
      motivo:
        `Falta configurar la copia de DEMO: ${faltan.map((s) => `DOCTEST_MIGRACION_${s}`).join(', ')}. ` +
        'Se saltea sin conectarse.',
    };
  }

  const config: ConfigCopia = {
    psql: env.DOCTEST_MIGRACION_PSQL?.trim() || 'psql',
    host: env.DOCTEST_MIGRACION_HOST!.trim(),
    port: env.DOCTEST_MIGRACION_PORT?.trim() || '5432',
    usuario: env.DOCTEST_MIGRACION_USER!.trim(),
    password: env.DOCTEST_MIGRACION_PASSWORD!,
    base: env.DOCTEST_MIGRACION_DATABASE!.trim(),
  };

  if (!esCopiaSegura(config.host, config.base)) {
    return {
      disponible: false,
      motivo:
        `La base configurada ("${config.base}" en "${config.host}") no parece una copia. ` +
        'Las pruebas de REQ-016 no se conectan a producción: nombrá la copia con ' +
        '`copia`, `demo`, `test` o `local` en el nombre de la base. Se saltea.',
    };
  }

  if (!hayPsql(config.psql)) {
    return { disponible: false, motivo: MOTIVO_SIN_PSQL };
  }

  return { disponible: true, config };
}

/** Ejecuta SQL en la copia. `archivo: true` corre un `.sql` con `-f`. */
export function ejecutarSql(
  sqlOArchivo: string,
  config: ConfigCopia,
  opciones: { archivo?: boolean } = {},
): ResultadoSql {
  const args = [
    '-X',
    '-q',
    '-A',
    '-t',
    '-F',
    '\t',
    '-v',
    'ON_ERROR_STOP=1',
    '-h',
    config.host,
    '-p',
    config.port,
    '-U',
    config.usuario,
    '-d',
    config.base,
    opciones.archivo ? '-f' : '-c',
    sqlOArchivo,
  ];

  const resultado = spawnSync(config.psql, args, {
    encoding: 'utf8',
    timeout: 120_000,
    env: { ...process.env, PGPASSWORD: config.password, PGSSLMODE: 'prefer' },
  });

  return {
    codigo: resultado.status ?? 1,
    salida: resultado.stdout ?? '',
    error: resultado.stderr ?? '',
  };
}

/**
 * Corre una consulta y devuelve las filas como texto (`-A -t`, separadas por tabs).
 * Falla con el error de `psql` si la consulta no terminó bien.
 */
export function consultarFilas(sql: string, config: ConfigCopia): string[][] {
  const resultado = ejecutarSql(sql, config);
  if (resultado.codigo !== 0) {
    throw new Error(
      `La consulta a la copia falló (código ${resultado.codigo}): ${resultado.error.trim()}`,
    );
  }

  return resultado.salida
    .split(/\r?\n/)
    .filter((linea) => linea !== '')
    .map((linea) => linea.split('\t'));
}

/** Una consulta que devuelve un solo valor. */
export function consultarValor(sql: string, config: ConfigCopia): string {
  return consultarFilas(sql, config)[0]?.[0] ?? '';
}

/** Corre un script versionado de `doc/v3/administracion/sql/`. */
export function ejecutarScript(nombre: string, config: ConfigCopia): ResultadoSql {
  const ruta = resolve(SQL_DIR, nombre);
  if (!existsSync(ruta)) {
    throw new Error(`No existe el script ${ruta}`);
  }

  return ejecutarSql(ruta, config, { archivo: true });
}

/** `t` de PostgreSQL, `true` de JSON o `1` de un count: todos quieren decir "sí". */
export function esSi(valor: string): boolean {
  return /^(t|true|1|si|sí)$/i.test(valor.trim());
}
