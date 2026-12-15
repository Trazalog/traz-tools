/**
 * Caso: ADM-UC-272 (parte de datos).
 * Catálogo: catalogo/adm/ADM-UC-272.yaml
 *
 * Tarea 6 del plan REQ-016: el script de verificación final (solo lectura) que
 * arma el informe por ambiente y termina en "Ambiente listo" o "Ambiente no
 * listo". Cubre el menú (M-8/CP-M1), plan, membresías, funcionalidades,
 * superusuario, variables y herramientas del agente.
 *
 * Por qué esta prueba no es E2E: la corrida real contra una copia de DEMO con el
 * orden completo se hace en la Tarea 7 (y necesita `psql` y la copia). Acá se
 * verifica el CONTRATO del script y de su documento, sin conectarse a la base,
 * igual que las pruebas de contrato de ADM-UC-270 y ADM-UC-271.
 */

import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const SQL = `${RAIZ}/doc/v3/administracion/sql`;
const ARCHIVO = `${SQL}/REQ-016-verificacion.sql`;
const M8 = `${SQL}/REQ-009-M8-comparacion.sql`;
const DOC = `${RAIZ}/doc/v3/administracion/REQ-016-T6-VERIFICACION.md`;

function normalizar(texto: string): string {
  // Sin comentarios y con espacios colapsados: se compara el SQL, no el texto.
  return texto
    .split(/\r?\n/)
    .filter((linea) => !linea.trim().startsWith('--'))
    .join('\n')
    .replace(/\s+/g, ' ')
    .trim()
    .toLowerCase();
}

const CRUDO = readFileSync(ARCHIVO, 'utf8');
const IDA = normalizar(CRUDO);
const M8_CRUDO = readFileSync(M8, 'utf8');
const M8_IDA = normalizar(M8_CRUDO);
const DOC_CRUDO = readFileSync(DOC, 'utf8');

/** Las 13 variables fijas: 9 de RF-102 + 3 de REQ-008 + 1 de REQ-009. */
const VARIABLES = [
  'texto_suspension_empresa',
  'texto_suspension_miembro',
  'contacto_soporte',
  'validez_invitacion_dias',
  'validez_recuperacion_horas',
  'aviso_cuota_porcentaje',
  'zona_horaria_cuotas',
  'remitente_correo',
  'monedas_permitidas',
  'aviso_vencimiento_dias',
  'notificacion_infra_url',
  'notificacion_infra_email',
  'menu_resuelto_en_tools',
];

/** Las 25 herramientas del contrato doc/api/trazalog-operaciones.yaml (M-2). */
const HERRAMIENTAS = [
  'man_get_equipos',
  'man_get_equipo',
  'man_get_ots',
  'man_get_ot',
  'man_create_ot',
  'man_get_lecturas',
  'man_get_preventivos',
  'man_get_kpi_disponibilidad',
  'man_get_kpi_mttr',
  'man_get_kpi_mttf',
  'man_get_kpi_fallas',
  'core_get_empresa_actual',
  'pan_get_herramientas',
  'pan_get_herramienta',
  'pan_get_movimientos',
  'pan_get_certificaciones',
  'alm_get_stock',
  'alm_get_depositos',
  'alm_get_vencimientos',
  'alm_get_movimientos',
  'alm_get_entregas',
  'alm_get_movimientos_internos',
  'alm_get_pedidos_materiales',
  'alm_get_pedido_material',
  'alm_crear_pedido_materiales',
];

test.describe('@adm @ADM-UC-272 Verificación final (Tarea 6)', () => {
  test('el script existe, declara el caso, el alcance y cómo se ejecuta', () => {
    expect(existsSync(ARCHIVO)).toBe(true);
    expect(CRUDO).toContain('ADM-UC-272');
    expect(CRUDO).toMatch(/solo lectura/i);
    expect(CRUDO).toContain('psql -h <host>');
    expect(CRUDO).toMatch(/no cambia ningún dato/i);
    // El informe se guarda fuera del repositorio.
    expect(CRUDO).toMatch(/fuera del repositorio/i);
  });

  test('es de solo lectura: transacción read only y ninguna escritura ni DDL', () => {
    expect(IDA).toContain('set transaction read only');
    expect(IDA).toMatch(/^begin; set transaction read only;[\s\S]*commit;$/);
    for (const palabra of [
      'insert',
      'update',
      'delete',
      'truncate',
      'alter',
      'drop',
      'create',
    ]) {
      expect(IDA, `el script no debe tener ${palabra}`).not.toMatch(
        new RegExp(`\\b${palabra}\\b`),
      );
    }
    // Sin tablas temporales: el informe sale de una sola consulta.
    expect(IDA).not.toContain('create temp');
    expect(IDA).not.toContain('into ');
  });

  test('reusa la comparación de REQ-009 sin modificar su archivo', () => {
    expect(CRUDO).toContain('REQ-009-M8-comparacion.sql');
    expect(CRUDO).toMatch(/copia literal/i);
    expect(M8_CRUDO).toContain('REQ-009 · M-8');

    const fragmentos = [
      'select lower(mu.email) as email, e.empr_id, e.nombre as empresa',
      'select distinct lower(v.email) as email, v."group" as grupo, v.modulo, v.opcion',
      'cross join lateral seg.menu_resuelto(u.email, u.empr_id, null, false, true) r',
      "where r.estado = 'visible'",
      'full outer join nuevo',
      "case when n.email is null then 'falta_en_nuevo' else 'sobra_en_nuevo' end as diferencia",
      "when n.email is null and ef.activa = false then 'apagada_en_empresa'",
      "else 'revisar_comodin_todos'",
      'where h.email is null or n.email is null',
    ];
    for (const fragmento of fragmentos) {
      expect(M8_IDA, `REQ-009 debería tener: ${fragmento}`).toContain(fragmento);
      expect(IDA, `el informe debería copiar: ${fragmento}`).toContain(fragmento);
    }
  });

  test('solo justifica los tres motivos de CP-M1 y frena con el resto', () => {
    expect(IDA).toContain('menu_motivo as');
    expect(IDA).toContain("then 'regla_todos_los_hijos'");
    expect(IDA).toContain("else 'sin_justificar'");
    expect(IDA).toContain('opcion_despublicada');
    expect(IDA).toContain('membresia_sin_empresa');
    expect(CRUDO).toMatch(/solo son justificadas/i);
    expect(CRUDO).toMatch(/regla "todos los hijos"/i);
    expect(CRUDO).toMatch(/opción despublicada/i);
    expect(CRUDO).toMatch(/membresía sin empresa/i);
  });

  test('detecta la regla "todos los hijos" solo en las diferencias que corresponden', () => {
    expect(IDA).toContain("m.diferencia = 'falta_en_nuevo'");
    expect(IDA).toContain('mm.opcion_padre is not null');
    expect(IDA).toContain('not exists ( select 1 from vista v');
    // La diferencia tiene que ser de una opción hija que la vista vieja no
    // habilitaba: si estaba habilitada, es una diferencia real.
    expect(IDA).toContain('and v.opcion = m.opcion');
  });

  test('lista las opciones despublicadas que la vista vieja todavía devuelve', () => {
    expect(IDA).toContain('menu_despublicadas as');
    expect(IDA).toContain("m.publicacion <> 'publicada' or m.eliminado <> 0");
    // Solo si la raíz sigue visible en el menú viejo (sin mirar publicación ni
    // baja: justamente la opción es la que está despublicada).
    expect(IDA).toContain('join vista vr');
    expect(IDA).toContain('then m.opcion else m.opcion_padre end');
  });

  test('lista las membresías que no resuelven empresa y las justifica', () => {
    expect(IDA).toContain('membresias_sin_empresa as');
    expect(IDA).toContain('not exists ( select 1 from core.empresas e');
    expect(IDA).toContain('where e.nombre = mu."group" and e.eliminado = false');
    expect(IDA).toContain('membresía sin empresa');
    expect(IDA).toContain('membresia_sin_empresa');
  });

  test('verifica que toda empresa tenga plan, también las dadas de baja', () => {
    expect(IDA).toContain('plan_falta as');
    expect(IDA).toContain('from core.empresas e');
    expect(IDA).toContain('where e.plan_id is null');
    // No filtra por eliminado: M-3 migra también las empresas dadas de baja.
    expect(IDA).not.toContain('where e.plan_id is null and e.eliminado');
  });

  test('verifica que toda membresía tenga estado', () => {
    expect(IDA).toContain('membresias_sin_estado as');
    expect(IDA).toContain('from seg.membresias_estado me');
    expect(IDA).toContain('where me.email = mu.email and me."group" = mu."group"');
  });

  test('verifica que toda empresa activa tenga al menos una funcionalidad activa', () => {
    expect(IDA).toContain('funcionalidades_falta as');
    expect(IDA).toContain('from seg.empresas_funcionalidades ef');
    expect(IDA).toContain('where ef.empr_id = e.empr_id and ef.activa = true');
    expect(IDA).toContain("coalesce(e.estado, 'activa') = 'activa'");
    expect(IDA).toContain('e.eliminado = false');
  });

  test('verifica que haya al menos un superusuario', () => {
    expect(IDA).toContain('superusuarios as');
    expect(IDA).toContain('from seg.users');
    expect(IDA).toContain('where superusuario = true');
    expect(IDA).toContain('case when superusuarios > 0 then \'ok\' else \'falta\' end');
  });

  test('verifica las 13 variables fijas de RF-102, REQ-008 y REQ-009', () => {
    expect(IDA).toContain('variables_esperadas as');
    expect(IDA).toContain('from core.tablas t');
    expect(IDA).toContain('t.empr_id is null');
    for (const clave of VARIABLES) {
      expect(IDA, `falta la variable ${clave}`).toContain(`('${clave}')`);
    }
  });

  test('verifica precio_plan_<codigo> para los planes que se venden', () => {
    expect(IDA).toContain('precios_falta as');
    expect(IDA).toContain("'precio_plan_' || p.codigo");
    expect(IDA).toContain('from seg.planes p');
    expect(IDA).toContain('p.activo = true');
    expect(IDA).toContain('coalesce(p.base, false) = false');
    expect(IDA).toContain("p.codigo <> 'completo'");
    // La columna `precio` de seg.planes no se usa: el precio vive en la variable.
    expect(IDA).not.toContain('p.precio is not null');
  });

  test('verifica las 25 herramientas del agente como tool_mcp publicadas', () => {
    expect(IDA).toContain('herramientas_esperadas as');
    expect(IDA).toContain('herramientas_falta as');
    expect(IDA).toContain("m.modulo = 'mcp'");
    expect(IDA).toContain("m.tipo = 'tool_mcp'");
    expect(IDA).toContain("m.publicacion = 'publicada'");
    for (const herramienta of HERRAMIENTAS) {
      expect(IDA, `falta la herramienta ${herramienta}`).toContain(`('${herramienta}')`);
    }
  });

  test('el informe dice "Ambiente listo" solo si pasan todas las verificaciones', () => {
    expect(CRUDO).toContain('"Ambiente listo"');
    expect(CRUDO).toContain('"Ambiente no listo"');
    expect(IDA).toContain("then 'ambiente listo' else 'ambiente no listo' end");
    expect(IDA).toContain('from resumen r cross join fallas f');
    expect(IDA).toContain('concat_ws');
    // La lista de lo que falta nombra cada verificación.
    for (const seccion of [
      'menú',
      'plan',
      'membresías',
      'funcionalidades',
      'superusuario',
      'variables',
      'herramientas',
    ]) {
      expect(IDA, `el resumen debería nombrar ${seccion}`).toContain(seccion);
    }
  });

  test('no enciende menu_resuelto_en_tools: solo deja el informe', () => {
    expect(CRUDO).toMatch(/no enciende `menu_resuelto_en_tools`/i);
    expect(IDA).not.toMatch(/update\s+core\.tablas/);
    expect(IDA).not.toContain('menu_resuelto_en_tools = \'si\'');
    expect(IDA).not.toContain("menu_resuelto_en_tools = 'sí'");
  });

  test('termina con el resultado y deja el informe ordenado para leer', () => {
    expect(IDA.trim().endsWith('commit;')).toBe(true);
    expect(IDA).toContain('order by orden, seccion, referencia, detalle');
    expect(IDA).toContain("'resultado'");
    expect(IDA).toContain("'ambiente listo'");
  });

  test('el documento de la tarea deja escritas las decisiones menores', () => {
    expect(existsSync(DOC)).toBe(true);
    expect(DOC_CRUDO).toContain('ADM-UC-272');
    expect(DOC_CRUDO).toMatch(/decisiones menores/i);
    expect(DOC_CRUDO).toMatch(/copia literal/i);
    expect(DOC_CRUDO).toMatch(/25 herramientas/i);
    expect(DOC_CRUDO).toMatch(/precio_plan_/);
    expect(DOC_CRUDO).toContain('REQ-016-orden-ejecucion.md');
    expect(DOC_CRUDO).toMatch(/solo lectura/i);
  });

  test('el documento enlaza el requerimiento, el plan, el script y la comparación M-8', () => {
    expect(DOC_CRUDO).toContain(
      '../../../requerimientos/REQ-016-administracion-migracion-completa.plan.md',
    );
    expect(DOC_CRUDO).toContain(
      '../../../requerimientos/REQ-016-administracion-migracion-completa.md',
    );
    expect(DOC_CRUDO).toContain('sql/REQ-016-verificacion.sql');
    expect(DOC_CRUDO).toContain('REQ-009-M8-comparacion.sql');
  });

  test('el script no lleva correos, cadenas de conexión ni secretos', () => {
    expect(CRUDO).not.toMatch(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i);
    expect(CRUDO).not.toMatch(/postgres(?:ql)?:\/\//i);
    expect(CRUDO).not.toMatch(/password\s*=/i);
    expect(CRUDO).not.toMatch(/BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY/);
  });
});
