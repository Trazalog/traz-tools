/**
 * Caso: ADM-UC-233 (cargar usuarios desde una planilla sin pasar el tope del
 * plan). Catálogo: catalogo/adm/ADM-UC-233.yaml
 *
 * Tarea 7 del plan REQ-014: la carga de usuarios del módulo Administración,
 * con validación de todas las filas antes de crear nada, tope del plan,
 * todo o nada, compensación si una invitación falla a mitad de camino y
 * correos recién al final.
 *
 * La pantalla de Cargas masivas es la Tarea 8 y la prueba funcional completa
 * la Tarea 10. Mientras tanto esta prueba:
 *   - ejecuta DE VERDAD la clase Carga_usuarios con dobles de Membresias,
 *     Roles, correo y ADMDataService (scripts/adm-uc-233-carga-usuarios.php);
 *   - verifica el contrato de la clase y de la compensación de Membresias.
 */

import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const MODULO = `${RAIZ}/application/modules/traz-comp-adm`;
const LIBRERIA = `${MODULO}/libraries/Carga_usuarios.php`;
const MEMBRESIAS = `${MODULO}/models/Membresias.php`;
const HARNESS = `${RAIZ}/doctest/scripts/adm-uc-233-carga-usuarios.php`;

const LIB = readFileSync(LIBRERIA, 'utf8');
const MODELO = readFileSync(MEMBRESIAS, 'utf8');

/** Texto con espacios colapsados, para comparar código sin formateo. */
function plano(texto: string): string {
  return texto.replace(/\s+/g, ' ').trim();
}

/** JSON que devuelve el apoyo PHP, o null si no hay PHP CLI. */
function correrHarness(): Record<string, any> | null {
  const php = process.env.PHP_BIN ?? 'php';
  const r = spawnSync(php, ['-d', 'display_errors=stderr', HARNESS], {
    encoding: 'utf8',
    timeout: 30_000,
  });

  if (r.error && (r.error as NodeJS.ErrnoException).code === 'ENOENT') {
    return null;
  }

  if (r.status !== 0) {
    throw new Error(`La carga de usuarios falló (código ${r.status}): ${r.stderr || r.stdout}`);
  }

  return JSON.parse(r.stdout);
}

const SALIDA = correrHarness();
const CASOS: Record<string, any> = (SALIDA?.casos ?? {}) as Record<string, any>;

test.describe('@adm @ADM-UC-233 Carga de usuarios: contrato (Tarea 7)', () => {
  test('la planilla tiene Correo, Nombre, Apellido, Rol y un máximo de 100 filas', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain("const MAXIMO_FILAS = 100;");
    expect(codigo).toContain("const COLUMNAS = 'Correo,Nombre,Apellido,Rol';");
    expect(codigo).toContain("'La planilla de usuarios puede tener hasta '.self::MAXIMO_FILAS.' filas.'");
  });

  test('valida todas las filas antes de invitar: correo, repetidos, rol y membresía', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain('FILTER_VALIDATE_EMAIL');
    expect(codigo).toContain('El correo no es válido.');
    expect(codigo).toContain('El correo está repetido en la planilla.');
    expect(codigo).toContain('El rol no existe en la empresa.');
    expect(codigo).toContain("'Ya es miembro (estado: '");
    expect(codigo).toContain('Tope del plan: no hay lugar para ');
    expect(codigo).toContain('No se cargó ninguna fila: ');
  });

  test('es todo o nada y compensa si una invitación falla a mitad de camino', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain('$this->compensar($empr_id, $quien, $hechas);');
    expect(codigo).toContain('compensar_invitacion(');
    expect(codigo).toContain('No pudimos procesar la carga. Probá de nuevo en un rato.');
    // Los correos salen después del bucle de invitaciones, no antes.
    expect(codigo.indexOf('$this->compensar($empr_id, $quien, $hechas);')).toBeLessThan(
      codigo.indexOf('$this->enviar_correo('),
    );
  });

  test('manda los correos al final y avisa cuando uno no salió', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain('No pudimos mandar el correo; reenviá la invitación desde Usuarios.');
    expect(codigo).toContain("'correos_fallidos'");
    expect(codigo).toContain('url_invitacion');
    expect(codigo).toContain("'invitacion/aceptar/'");
  });

  test('el resultado va a POST /carga/resultado con entidad Usuarios, sin base directa', () => {
    const codigo = plano(LIB);

    expect(codigo).toContain("const ENTIDAD = 'Usuarios';");
    expect(codigo).toContain("rtrim(REST_ADM, '/').'/carga/resultado?'");
    expect(codigo).toContain("'entidad' => self::ENTIDAD");
    expect(codigo).not.toContain('$this->db');
    expect(codigo).not.toContain('load->database');
  });

  test('Membresias tiene la compensación: quita el rol, quema el enlace y restaura el estado', () => {
    const codigo = plano(MODELO);

    expect(codigo).toContain(
      'public function compensar_invitacion($empr_id, $email, $rol, $enlace, $anterior, $quien)',
    );
    expect(codigo).toContain('desasignar_rol_api($email, $empresa, $rol, $empr_id)');
    expect(codigo).toContain("$this->put('/invitacion/usada'");
    expect(codigo).toContain("hash('sha256', (string) $enlace)");
    expect(codigo).toContain('$this->cambiar_estado($empr_id, $email, $estado');
  });
});

test.describe('@adm @ADM-UC-233 Carga de usuarios: ejecución real (Tarea 7)', () => {
  test('el encabezado incompleto y más de 100 filas se rechazan sin invitar', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    expect(CASOS.encabezado.ok).toBe(false);
    expect(CASOS.encabezado.error).toBe('encabezado');
    expect(CASOS.encabezado.mensaje).toBe(
      'La planilla no tiene las columnas Correo, Nombre, Apellido y Rol.',
    );

    expect(CASOS.maximo.ok).toBe(false);
    expect(CASOS.maximo.error).toBe('maximo');
    expect(CASOS.maximo.mensaje).toBe('La planilla de usuarios puede tener hasta 100 filas.');
    expect(CASOS.maximo_invitaciones).toBe(0);
    expect(CASOS.maximo_guardados).toBe(0);
  });

  test('una fila inválida, repetida, con rol inexistente o ya miembro frena todo', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const r = CASOS.invalidas;
    expect(r.ok).toBe(false);
    expect(r.error).toBe('filas');
    expect(r.filas_bien).toBe(0);
    expect(r.filas_error).toBe(4);
    expect(r.mensaje).toBe(
      'No se cargó ninguna fila: 4 con error. Corregí la planilla y volvé a cargarla.',
    );
    expect(r.detalle).toEqual([
      { fila: 3, nivel: 'ERROR', mensaje: 'El correo no es válido.' },
      { fila: 4, nivel: 'ERROR', mensaje: 'El correo está repetido en la planilla.' },
      { fila: 5, nivel: 'ERROR', mensaje: 'El rol no existe en la empresa.' },
      { fila: 6, nivel: 'ERROR', mensaje: 'Ya es miembro (estado: activo).' },
    ]);
    expect(CASOS.invalidas_invitaciones).toBe(0);
    expect(CASOS.invalidas_guardados).toBe(1);
  });

  test('con 3 de 5 lugares y 4 filas, las 2 que no entran quedan por tope y no se invita a nadie', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const r = CASOS.tope;
    expect(r.ok).toBe(false);
    expect(r.filas_bien).toBe(0);
    expect(r.filas_error).toBe(2);
    expect(r.detalle).toEqual([
      {
        fila: 4,
        nivel: 'ERROR',
        mensaje: 'Tope del plan: no hay lugar para carga3@doctest.invalid.',
      },
      {
        fila: 5,
        nivel: 'ERROR',
        mensaje: 'Tope del plan: no hay lugar para carga4@doctest.invalid.',
      },
    ]);
    expect(CASOS.tope_invitaciones).toBe(0);

    const lleno = CASOS.tope_alcanzado;
    expect(lleno.ok).toBe(false);
    expect(lleno.filas_bien).toBe(0);
    expect(lleno.filas_error).toBe(2);
    expect(lleno.detalle[0].mensaje).toBe(
      'Tope del plan: no hay lugar para carga1@doctest.invalid.',
    );
  });

  test('sin tope invita a todos y manda los correos recién después de las invitaciones', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const r = CASOS.sin_tope;
    expect(r.ok).toBe(true);
    expect(r.mensaje).toBe('Listo: se cargaron 4 filas.');
    expect(r.entidad).toBe('Usuarios');
    expect(r.filas_bien).toBe(4);
    expect(r.filas_error).toBe(0);
    expect(r.detalle).toHaveLength(4);
    expect(r.correos).toEqual([
      'carga1@doctest.invalid',
      'carga2@doctest.invalid',
      'carga3@doctest.invalid',
      'carga4@doctest.invalid',
    ]);

    const timeline = CASOS.sin_tope_timeline as string[];
    const ultimaInvitacion = timeline.map((e) => e.startsWith('invitar:')).lastIndexOf(true);
    const primerCorreo = timeline.map((e) => e.startsWith('correo:')).indexOf(true);
    expect(ultimaInvitacion).toBeGreaterThanOrEqual(0);
    expect(primerCorreo).toBeGreaterThan(ultimaInvitacion);

    const guardado = (CASOS.sin_tope_guardado as any[])[0];
    expect(guardado.metodo).toBe('POST');
    expect(guardado.url).toContain('/carga/resultado');
    expect(guardado.params).toMatchObject({
      empr_id: '187',
      email: 'ana@doctest.invalid',
      entidad: 'Usuarios',
      filas_bien: '4',
      filas_error: '0',
    });
    expect(JSON.parse(guardado.params.detalle)).toHaveLength(4);
  });

  test('si la segunda invitación falla, deshace la primera y no manda correos', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const r = CASOS.mitad;
    expect(r.ok).toBe(false);
    expect(r.error).toBe('mitad');
    expect(r.mensaje).toBe('No pudimos procesar la carga. Probá de nuevo en un rato.');
    expect(r.filas_bien).toBe(0);
    expect(r.filas_error).toBe(3);
    expect(CASOS.mitad_correos).toBe(0);

    expect(CASOS.mitad_timeline).toEqual([
      'invitar:carga1@doctest.invalid',
      'invitar:carga2@doctest.invalid',
      'compensar:carga1@doctest.invalid',
      'guardar',
    ]);
    expect(CASOS.mitad_compensaciones).toEqual([
      [
        187,
        'carga1@doctest.invalid',
        'Mantenedor MinTest_SJ',
        'inv-1-carga1@doctest.invalid',
        '',
        'ana@doctest.invalid',
      ],
    ]);
  });

  test('si un correo no sale, la fila queda ok con el aviso para reenviar', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const r = CASOS.correo_falla;
    expect(r.ok).toBe(true);
    expect(r.filas_bien).toBe(2);
    expect(r.correos_fallidos).toEqual(['carga2@doctest.invalid']);
    expect(r.detalle[1]).toEqual({
      fila: 3,
      nivel: 'OK',
      mensaje: 'No pudimos mandar el correo; reenviá la invitación desde Usuarios.',
    });
    expect(CASOS.correo_falla_timeline).toEqual([
      'invitar:carga1@doctest.invalid',
      'invitar:carga2@doctest.invalid',
      'correo:carga1@doctest.invalid',
      'correo:carga2@doctest.invalid',
      'guardar',
    ]);
  });

  test('acepta el rol base de la planilla y reutiliza a una persona de baja', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const invitacion = (CASOS.rol_base_invitacion as any[])[0];
    expect(invitacion[4]).toBe('Mantenedor MinTest_SJ');
    expect(invitacion[5]).toBe('Mantenedor');

    expect(CASOS.baja.ok).toBe(false);
    expect(CASOS.baja_compensaciones).toEqual([
      [
        187,
        'vuelve@doctest.invalid',
        'Mantenedor MinTest_SJ',
        'inv-1-vuelve@doctest.invalid',
        'baja',
        'ana@doctest.invalid',
      ],
    ]);
  });

  test('lee el CSV real que deja la conversión y no consulta la base directo', () => {
    if (SALIDA === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    expect(CASOS.csv.ok).toBe(true);
    expect(CASOS.csv.filas_bien).toBe(1);
    expect(CASOS.csv.entidad).toBe('Usuarios');
    expect(CASOS.sin_base_directa).toBe(true);
  });
});
