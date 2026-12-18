/**
 * Acceso a la base del entorno local/DEV para las pruebas ADM que necesitan
 * preparar datos de prueba o verificar el estado real de una tabla.
 *
 * El trabajo lo hace `doctest/scripts/adm-db.php` con la conexión que ya está
 * en `application/config/database.php`; acá solo se arma el pedido y se lee el
 * JSON de respuesta. No se guardan credenciales nuevas en el repo.
 */

import { spawnSync } from 'node:child_process';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const AQUI = resolve(fileURLToPath(import.meta.url), '..');
const RAIZ = resolve(AQUI, '..', '..', '..', '..');
const SCRIPT = resolve(RAIZ, 'doctest', 'scripts', 'adm-db.php');

type Respuesta =
  | { ok: true; filas: Record<string, string | null>[] }
  | { ok: true; filas_afectadas: number }
  | { ok: true; rechazado: boolean; error: string }
  | { ok: true; [clave: string]: unknown }
  | { ok: false; error: string };

function llamar(pedido: Record<string, unknown>): Respuesta {
  const php = process.env.PHP_BIN ?? 'php';
  const codificado = Buffer.from(JSON.stringify(pedido), 'utf8').toString('base64');
  const r = spawnSync(php, ['-d', 'display_errors=stderr', SCRIPT, codificado], {
    encoding: 'utf8',
    timeout: 60_000,
    cwd: RAIZ,
  });

  if (r.error) throw new Error(`No se pudo ejecutar el apoyo PHP de base: ${r.error.message}`);
  const texto = (r.stdout ?? '').trim();
  if (!texto) {
    throw new Error(`El apoyo PHP de base no devolvió salida (código ${r.status}): ${r.stderr}`);
  }

  let respuesta: Respuesta;
  try {
    respuesta = JSON.parse(texto) as Respuesta;
  } catch {
    throw new Error(`Respuesta inválida del apoyo PHP de base: ${texto}\n${r.stderr}`);
  }
  if (!respuesta.ok) {
    throw new Error(`Apoyo PHP de base: ${'error' in respuesta ? respuesta.error : 'error desconocido'}\n${r.stderr}`);
  }
  return respuesta;
}

/** Corre una consulta de solo lectura y devuelve las filas como objetos. */
export function consultar(sql: string): Record<string, string | null>[] {
  const r = llamar({ op: 'query', sql });
  if (!('filas' in r)) throw new Error('Respuesta sin filas');
  return (r as { filas: Record<string, string | null>[] }).filas;
}

/** Corre una sentencia que modifica datos. */
export function ejecutar(sql: string): number {
  const r = llamar({ op: 'exec', sql });
  return Number((r as { filas_afectadas?: number }).filas_afectadas ?? 0);
}

/** Intenta una sentencia que la base debería rechazar. */
export function ejecutarEsperandoError(sql: string): { rechazado: boolean; error: string } {
  const r = llamar({ op: 'exec_error', sql });
  return {
    rechazado: Boolean((r as { rechazado?: boolean }).rechazado),
    error: String((r as { error?: string }).error ?? ''),
  };
}

/** Ejecuta un archivo .sql versionado (ruta absoluta o relativa a la raíz). */
export function ejecutarScript(ruta: string): number {
  const archivo = /^[a-zA-Z]:[\\/]/.test(ruta) || ruta.startsWith('/') ? ruta : resolve(RAIZ, ruta);
  const r = llamar({ op: 'script', file: archivo });
  return Number((r as { filas_afectadas?: number }).filas_afectadas ?? 0);
}

/** Prueba el script M-4 y su vuelta atrás dentro de una transacción descartable. */
export function verificarM4(ruta: string, vueltaAtras: string): {
  inicial: number;
  despues_1: number;
  despues_2: number;
  tras_vuelta_atras: number;
  final: number;
  duplicados: number[];
  faltan_hijas: number;
  memberships_menues: number[];
} {
  const archivo = resolve(RAIZ, ruta);
  const rollback = resolve(RAIZ, vueltaAtras);
  return llamar({ op: 'm4_check', file: archivo, rollback_file: rollback }) as never;
}
