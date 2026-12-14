/**
 * Caso: ADM-UC-270 (parte de datos).
 * Catálogo: catalogo/adm/ADM-UC-270.yaml
 *
 * Tareas 2 y 3 del plan REQ-016: el script de M-3 que crea el plan "Completo" y
 * el plan base (Freemium) en `seg.planes` / `seg.planes_funcionalidades`, y que
 * pasa a "Completo" las empresas con `plan_id` nulo dejando su auditoría.
 *
 * Por qué esta prueba no es E2E todavía: el orden de ejecución y la corrida real
 * en una copia de DEMO llegan en las tareas 5 a 7. Mientras tanto se verifica el
 * CONTRATO de los scripts, sin conectarse a la base, igual que las pruebas de
 * contrato de ADM-UC-213 y ADM-UC-271.
 *
 * La corrida real del script en una copia (dos veces, la segunda sin efecto)
 * queda documentada en REQ-016-T2-PLAN-COMPLETO.md,
 * REQ-016-T3-EMPRESAS-COMPLETO.md y REQ-016-T4-VUELTA-ATRAS.md.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, test } from '@playwright/test';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const SQL = `${RAIZ}/doc/v3/administracion/sql`;
const ARCHIVO = `${SQL}/REQ-016-plan-completo.sql`;

const CRUDO = readFileSync(ARCHIVO, 'utf8');

/**
 * Solo la parte de la Tarea 2. Las tareas 3 y 4 agregan la migración de
 * empresas y la vuelta atrás en este mismo archivo: sus sentencias no cuentan
 * para las verificaciones de "aditivo" de esta tarea.
 */
const T2_CRUDO = CRUDO.split('-- ===== INICIO TAREA 2 =====')[1]
  .split('-- ===== FIN TAREA 2 =====')[0];

/**
 * Solo la parte de la Tarea 3: la migración de las empresas y su auditoría.
 * Los marcadores la separan de la creación de planes (Tarea 2) y de la vuelta
 * atrás (Tarea 4).
 */
const T3_CRUDO = CRUDO.split('-- ===== INICIO TAREA 3 =====')[1]
  .split('-- ===== FIN TAREA 3 =====')[0];

/**
 * Tarea 4: el archivo de vuelta atrás es propio
 * (`REQ-016-plan-completo-vuelta-atras.sql`), al lado del de ida.
 */
const VUELTA_ARCHIVO = `${SQL}/REQ-016-plan-completo-vuelta-atras.sql`;
const VUELTA_CRUDO = readFileSync(VUELTA_ARCHIVO, 'utf8');

function normalizar(texto: string): string {
  // Sin comentarios y con espacios colapsados: se compara el SQL, no el texto.
  return texto
    .split(/\r?\n/)
    .filter((linea) => !linea.trim().startsWith('--'))
    .join('\n')
    .replace(/\s+/g, ' ')
    .toLowerCase();
}

const ida = normalizar(T2_CRUDO);
const empresas = normalizar(T3_CRUDO);
const vuelta = normalizar(VUELTA_CRUDO);

test.describe('@adm @ADM-UC-270 M-3: plan Completo y plan base (Tarea 2)', () => {
  test('crea el plan Completo en seg.planes solo si no existe uno con ese código', () => {
    expect(ida).toContain('insert into seg.planes');
    expect(ida).toContain("where codigo = 'completo'");
    expect(ida).toContain('if v_plan_id is null then');
    expect(ida).toContain('returning plan_id into v_plan_id');
  });

  test('el plan Completo no tiene topes, es pago, no vence y no lleva precio', () => {
    // (codigo, nombre, icono, orden, tope_usuarios, cuota_mcp, periodo,
    //  dia_renovacion, base, precio, gratuito, vencimiento_dias, unidad, activo)
    expect(ida).toContain(
      "('completo', 'completo', '⭐', 99, null, null, 'mes', null, false, null, false, null, 'dias', true)",
    );
    // Sin fila de precio en core.tablas: el plan no se vende.
    expect(ida).not.toContain('precio_plan_completo');
  });

  test('carga todas las funcionalidades publicadas, herramientas del agente incluidas', () => {
    expect(ida).toContain('insert into seg.planes_funcionalidades (plan_id, modulo, opcion)');
    expect(ida).toContain("m.publicacion = 'publicada'");
    expect(ida).toContain('m.eliminado = 0');
    expect(ida).toContain("(coalesce(m.url, '') <> '' or m.tipo = 'tool_mcp')");
    // Se puede correr de nuevo sin duplicar casillas.
    expect(ida).toContain('on conflict (plan_id, modulo, opcion) do nothing');
  });

  test('el plan base es Free: 5 usuarios, 30 de IA por semana y marcado base', () => {
    // (codigo, nombre, icono, orden, tope_usuarios, cuota_mcp, periodo,
    //  dia_renovacion, base, precio, gratuito, vencimiento_dias, unidad, activo)
    expect(ida).toContain(
      "('free', 'free', '🥉', 1, 5, 30, 'semana', 1, true, null, true, null, 'dias', true)",
    );
    // Freemium: MAN, ALM y PAN, más las herramientas del agente (30 consultas).
    expect(ida).toContain("m.modulo in ('man', 'alm', 'pan') or m.tipo = 'tool_mcp'");
  });

  test('el plan base se crea solo si no hay ninguno, y no se pisa el del superusuario', () => {
    expect(ida).toContain('where base = true');
    expect(ida).toContain('if v_base_id is not null then');
    expect(ida).toContain('return;');
    // Si existe el código `free`, se reusa ese plan en vez de duplicarlo.
    expect(ida).toContain("where codigo = 'free'");
    expect(ida).toContain('set base = true');
  });

  test('es idempotente: no borra, no trunca y no recrea lo que ya está', () => {
    expect(ida).not.toMatch(/\bdelete\b/);
    expect(ida).not.toMatch(/\btruncate\b/);
    expect(ida).not.toMatch(/\bdrop\b/);
    expect(ida).not.toMatch(/\balter table\b/);
    expect(ida.match(/on conflict/g)?.length).toBe(2);
  });

  test('la Tarea 2 no toca empresas, auditoría ni variables: eso es la Tarea 3', () => {
    expect(ida).not.toContain('core.empresas');
    expect(ida).not.toContain('seg.auditoria');
    expect(ida).not.toContain('core.tablas');
    expect(ida).not.toContain('insert into seg.migracion_scripts');
    // No manda correos ni avisos.
    expect(ida).not.toMatch(/\b(correo|email|mail)\b/);
  });

  test('deja en la salida qué plan creó y cuántas funcionalidades cargó', () => {
    expect(ida).toContain('raise notice');
    expect(ida).toContain('plan completo');
    expect(ida).toContain('plan base');
    expect(ida).toContain('funcionalidad(es)');
    expect(ida).toContain('get diagnostics');
  });

  test('corre en una sola transacción y documenta cómo se ejecuta', () => {
    const lineas = CRUDO.split(/\r?\n/).filter((linea) => !linea.trim().startsWith('--'));
    expect(lineas.join('\n').trim().toLowerCase()).toMatch(/^begin;[\s\S]*commit;$/);
    expect(CRUDO).toContain('psql -h <host>');
    // La puerta de aprobación del requerimiento queda escrita en el archivo.
    expect(CRUDO.toLowerCase()).toContain('rodolfo lo aprueba');
  });

  test('esta tarea no borra planes: la vuelta atrás es de la Tarea 4', () => {
    // La vuelta atrás deshace empresas, no borra planes (los puede haber elegido
    // una empresa después). Se escribe en la Tarea 4; acá se deja constancia.
    expect(CRUDO).toContain('Los planes NO se borran');
  });
});

test.describe('@adm @ADM-UC-270 M-3: empresas a Completo y auditoría (Tarea 3)', () => {
  test('pasa a Completo solo las empresas sin plan, incluidas las dadas de baja', () => {
    expect(empresas).toContain('update core.empresas');
    expect(empresas).toContain('where e.plan_id is null');
    // El supuesto de ADM-UC-270: las dadas de baja también pasan, para que al
    // recuperarlas tengan plan. No se filtra por `eliminado`.
    expect(empresas).not.toContain('eliminado = false');
    expect(empresas).not.toContain('eliminado = true');
  });

  test('llena las cuatro columnas nuevas de REQ-004', () => {
    expect(empresas).toContain(
      "set plan_id = v_plan_id, estado_plan = 'vigente', plan_vence = null, uso_plan_gratuito = false",
    );
  });

  test('usa el plan Completo existente y corta si falta o está inactivo', () => {
    expect(empresas).toContain('from seg.planes');
    expect(empresas).toContain("where codigo = 'completo'");
    expect(empresas).toContain('if v_plan_id is null then');
    expect(empresas).toContain('raise exception');
    expect(empresas).toContain('if not v_activo then');
  });

  test('deja una fila de auditoría empresa.cambiar_plan por empresa migrada', () => {
    expect(empresas).toContain('insert into seg.auditoria');
    expect(empresas).toContain("'empresa.cambiar_plan'");
    expect(empresas).toContain("'core.empresas'");
    expect(empresas).toContain('m.empr_id::varchar');
    // El UPDATE y la auditoría salen del mismo conjunto de empresas migradas.
    expect(empresas).toContain('with migradas as');
    expect(empresas).toContain('from migradas m');
  });

  test('la auditoría identifica la migración y alcanza para la vuelta atrás', () => {
    expect(empresas).toContain("'origen', 'migracion'");
    expect(empresas).toContain("'plan_anterior', null");
    expect(empresas).toContain("'plan_nuevo', 'completo'");
    expect(empresas).toContain("'plan_id', v_plan_id");
    expect(empresas).toContain("'estado_plan', 'vigente'");
    expect(empresas).toContain("'plan_vence', null");
    expect(empresas).toContain("'uso_plan_gratuito', false");
  });

  test('quién ejecutó queda registrado con el usuario de base', () => {
    // El requerimiento pide "quién = el usuario del script"; el rol de la
    // conexión es el usuario real que lo corre en cada ambiente.
    expect(empresas).toContain('current_user::varchar');
  });

  test('es repetible: un solo UPDATE sobre empresas y solo con plan_id nulo', () => {
    expect((empresas.match(/update core\.empresas/g) ?? []).length).toBe(1);
    expect(empresas).not.toMatch(/\bdelete\b/);
    expect(empresas).not.toMatch(/\btruncate\b/);
    expect(empresas).not.toMatch(/\balter table\b/);
    // La segunda corrida no encuentra empresas sin plan y no escribe auditoría.
    expect(empresas).toContain('if v_sin_plan > 0 then');
  });

  test('no recalcula cuota, no activa funcionalidades y no manda correos', () => {
    expect(empresas).not.toContain('cuota');
    expect(empresas).not.toContain('seg.empresas_funcionalidades');
    expect(empresas).not.toMatch(/\b(correo|email|mail)\b/);
    expect(empresas).not.toContain('insert into seg.planes');
    expect(empresas).not.toContain('update seg.planes');
  });

  test('deja en la salida cuántas pasó, cuántas ya tenían plan y el total', () => {
    expect(empresas).toContain('raise notice');
    expect(empresas).toContain('pasada(s) a completo');
    expect(empresas).toContain('ya tenían plan');
    expect(empresas).toContain('en total con completo');
    expect(empresas).toContain('get diagnostics v_migradas = row_count');
  });

  test('va después de la Tarea 2 y dentro de la misma transacción', () => {
    const finT2 = CRUDO.indexOf('-- ===== FIN TAREA 2 =====');
    const inicioT3 = CRUDO.indexOf('-- ===== INICIO TAREA 3 =====');
    const finT3 = CRUDO.indexOf('-- ===== FIN TAREA 3 =====');
    expect(finT2).toBeGreaterThan(-1);
    expect(inicioT3).toBeGreaterThan(finT2);
    expect(finT3).toBeGreaterThan(inicioT3);
    expect(CRUDO.lastIndexOf('COMMIT;')).toBeGreaterThan(finT3);
  });
});

test.describe('@adm @ADM-UC-270 M-3: vuelta atrás (Tarea 4)', () => {
  test('existe al lado del script de ida, corre en una transacción y dice cómo se ejecuta', () => {
    const lineas = VUELTA_CRUDO.split(/\r?\n/).filter((linea) => !linea.trim().startsWith('--'));
    expect(lineas.join('\n').trim().toLowerCase()).toMatch(/^begin;[\s\S]*commit;$/);
    expect(VUELTA_CRUDO).toContain('psql -h <host>');
    // Después del script que creó el plan "Completo" y migró las empresas.
    expect(VUELTA_CRUDO).toContain('después de `REQ-016-plan-completo.sql`');
    // La puerta de aprobación del núcleo queda escrita en el archivo.
    expect(VUELTA_CRUDO).toContain('Rodolfo');
  });

  test('revierte solo las empresas que están en Completo y tienen auditoría migracion', () => {
    expect(vuelta).toContain('update core.empresas');
    expect(vuelta).toContain('with migradas as');
    expect(vuelta).toContain('from migradas m');
    // La empresa tiene que seguir en el plan "Completo".
    expect(vuelta).toContain('where e.plan_id = v_plan_id');
    // Y tener la fila que dejó la Tarea 3, no cualquier cambio de plan.
    expect(vuelta).toContain("a.accion = 'empresa.cambiar_plan'");
    expect(vuelta).toContain("a.detalle->>'origen' = 'migracion'");
  });

  test('no toca la empresa que ya tenía plan (por ejemplo la que está en Free)', () => {
    // El UPDATE sale del conjunto de empresas en "Completo" con auditoría de la
    // migración: una empresa en Free no entra por ninguno de los dos filtros.
    expect((vuelta.match(/update core\.empresas/g) ?? []).length).toBe(1);
    expect(vuelta).not.toContain('where e.plan_id is null');
    expect(vuelta).not.toContain('uso_plan_gratuito = true');
  });

  test('vuelve plan_id y plan_vence a nulo y restaura los valores por defecto', () => {
    // estado_plan y uso_plan_gratuito son NOT NULL con default en REQ-004: se
    // restauran a 'vigente' y false, no a NULL.
    expect(vuelta).toContain(
      "set plan_id = null, estado_plan = 'vigente', plan_vence = null, uso_plan_gratuito = false",
    );
  });

  test('se apoya en el plan_id que guardó la auditoría de la Tarea 3', () => {
    expect(vuelta).toContain("a.detalle->>'plan_id' = v_plan_id::text");
    expect(vuelta).toContain("where codigo = 'completo'");
  });

  test('deja afuera a las empresas migradas que ya no están en Completo', () => {
    expect(vuelta).toContain('where e.plan_id is distinct from v_plan_id');
    expect(vuelta).toContain('ya no estaban en completo');
  });

  test('no borra planes ni funcionalidades, ni toca el plan base', () => {
    expect(vuelta).not.toMatch(/\bdelete\b/);
    expect(vuelta).not.toMatch(/\bdrop\b/);
    expect(vuelta).not.toMatch(/\btruncate\b/);
    expect(vuelta).not.toMatch(/\balter table\b/);
    expect(vuelta).not.toContain('seg.planes_funcionalidades');
    expect(vuelta).not.toContain('update seg.planes');
    expect(vuelta).not.toContain('plan base');
  });

  test('no modifica la auditoría: es de solo inserción', () => {
    expect(vuelta).not.toContain('insert into seg.auditoria');
    expect(vuelta).not.toContain('update seg.auditoria');
    expect(vuelta).not.toContain('delete from seg.auditoria');
    expect(VUELTA_CRUDO).toContain('solo inserción');
  });

  test('es repetible: la segunda corrida no encuentra nada para revertir', () => {
    expect(vuelta).toContain('if v_plan_id is null then');
    expect(vuelta).toContain('no hay nada que revertir');
    expect(vuelta).not.toMatch(/\bdelete\b/);
    expect(vuelta).not.toMatch(/\btruncate\b/);
    // Un solo UPDATE sobre empresas, condicionado a los dos filtros.
    expect((vuelta.match(/update core\.empresas/g) ?? []).length).toBe(1);
  });

  test('deja en la salida cuántas revirtió y qué quedó sin tocar', () => {
    expect(vuelta).toContain('raise notice');
    expect(vuelta).toContain('vuelta(s) a sin plan');
    expect(vuelta).toContain('get diagnostics v_revertidas = row_count');
    expect(vuelta).toContain('no se tocaron');
    expect(vuelta).toContain('v_sin_auditoria');
    expect(vuelta).toContain('v_ya_cambiadas');
  });

  test('no toca cuotas, funcionalidades, variables ni manda correos', () => {
    expect(vuelta).not.toContain('cuota');
    expect(vuelta).not.toContain('seg.empresas_funcionalidades');
    expect(vuelta).not.toContain('core.tablas');
    expect(vuelta).not.toMatch(/\b(correo|email|mail)\b/);
  });
});
