/**
 * Datos de prueba para los specs funcionales de Administración (ADM).
 *
 * La regla de DocTest es que una prueba salteada no cuenta como verde: si un
 * caso necesita un dato del fixture (un plan, un período de cuota, una fila de
 * auditoría, una funcionalidad de otro plan), la prueba lo prepara acá y lo
 * deja como estaba al terminar. Los helpers son síncronos porque `db-adm` usa
 * `spawnSync`; cada función devuelve una acción de restauración (no-op si el
 * dato ya existía).
 */

import { credenciales } from '../fixtures/auth.ts';
import { consultar, ejecutar } from './db-adm.ts';

export type Restaurar = () => void;

const NOOP: Restaurar = () => {};

function esc(valor: string | number): string {
  return String(valor).replace(/'/g, "''");
}

function uno(sql: string): Record<string, string | null> | undefined {
  return consultar(sql)[0];
}

function numero(valor: string | null | undefined, porDefecto = 0): number {
  const n = Number(valor);
  return Number.isFinite(n) ? n : porDefecto;
}

/** La empresa de la sesión `paginaEmpresa1` (sus datos salen de `doctest/.env`). */
export function empresa1(): { emprId: number; nombre: string; email: string; role: string } {
  const cred = credenciales('empresa1');
  const fila = uno(
    `select empr_id from core.empresas where lower(nombre) = lower('${esc(cred.empresa)}') ` +
      'and eliminado = false limit 1',
  );
  if (!fila || !fila.empr_id) {
    throw new Error(`No encontré la empresa de empresa1 ("${cred.empresa}") en core.empresas`);
  }
  const rol = uno(
    `select role from seg.memberships_users where lower(email) = lower('${esc(cred.email)}') ` +
      `and "group" = '${esc(cred.empresa)}' order by role limit 1`,
  );
  return {
    emprId: numero(fila.empr_id),
    nombre: cred.empresa,
    email: cred.email,
    role: String(rol?.role ?? ''),
  };
}

/** Se asegura de que la empresa tenga un plan asignado (si no, le pone uno activo). */
export function conPlanAsignado(emprId: number): Restaurar {
  const emp = uno(`select plan_id from core.empresas where empr_id = ${emprId}`);
  if (emp && emp.plan_id) return NOOP;

  const existente = uno(
    'select plan_id from seg.planes where activo = true order by base desc, orden, plan_id limit 1',
  );
  let planId = existente?.plan_id ? numero(existente.plan_id) : 0;
  let codigo = '';
  if (planId === 0) {
    codigo = `doctest-free-${Date.now()}`;
    ejecutar(
      'insert into seg.planes (codigo, nombre, orden, tope_usuarios, cuota_mcp, periodo, gratuito, activo) ' +
        `values ('${esc(codigo)}', 'DocTest Free', 999, 5, 30, 'mes', true, true)`,
    );
    const creado = uno(`select plan_id from seg.planes where codigo = '${esc(codigo)}' limit 1`);
    planId = numero(creado?.plan_id);
  }

  ejecutar(`update core.empresas set plan_id = ${planId} where empr_id = ${emprId}`);
  return () => {
    ejecutar(`update core.empresas set plan_id = null where empr_id = ${emprId}`);
    if (codigo !== '') ejecutar(`delete from seg.planes where codigo = '${esc(codigo)}'`);
  };
}

/** Un plan activo que no sea el actual de la empresa y que se pueda pedir (nunca "Completo"). */
export function conPlanAlternativo(emprId: number): { planId: number; restaurar: Restaurar } {
  const actual = uno(`select plan_id from core.empresas where empr_id = ${emprId}`);
  const actualId = actual?.plan_id ? numero(actual.plan_id) : -1;
  const otro = uno(
    'select plan_id from seg.planes where activo = true ' +
      "and coalesce(lower(codigo), '') <> 'completo' " +
      `and plan_id <> ${actualId} order by orden, plan_id limit 1`,
  );
  if (otro && otro.plan_id) return { planId: numero(otro.plan_id), restaurar: NOOP };

  const codigo = `doctest-plan-${Date.now()}`;
  ejecutar(
    'insert into seg.planes (codigo, nombre, orden, tope_usuarios, cuota_mcp, periodo, gratuito, activo) ' +
      `values ('${esc(codigo)}', 'DocTest Plan', 998, 5, 30, 'mes', false, true)`,
  );
  const creado = uno(`select plan_id from seg.planes where codigo = '${esc(codigo)}' limit 1`);
  const planId = numero(creado?.plan_id);
  return {
    planId,
    restaurar: () => ejecutar(`delete from seg.planes where plan_id = ${planId}`),
  };
}

/** Cancela temporalmente los pedidos pendientes de una empresa y los restaura al final. */
export function cancelarPedidosPendientes(emprId: number): Restaurar {
  const filas = consultar(
    'select pedido_id, estado, coalesce(quien_resolvio, \'\') as quien_resolvio, ' +
      'coalesce(to_char(cuando_resolvio, \'YYYY-MM-DD HH24:MI:SS\'), \'\') as cuando_resolvio, ' +
      'coalesce(motivo_resolucion, \'\') as motivo_resolucion ' +
      `from seg.pedidos_plan where empr_id = ${emprId} and estado = 'pendiente'`,
  );
  if (filas.length === 0) return NOOP;

  ejecutar(
    "update seg.pedidos_plan set estado = 'cancelado', quien_resolvio = 'doctest', " +
      "cuando_resolvio = now(), motivo_resolucion = 'cancelado temporalmente por DocTest' " +
      `where empr_id = ${emprId} and estado = 'pendiente'`,
  );

  return () => {
    for (const f of filas) {
      const quien = f.quien_resolvio ? `'${esc(f.quien_resolvio)}'` : 'null';
      const cuando = f.cuando_resolvio ? `'${esc(f.cuando_resolvio)}'::timestamp` : 'null';
      const motivo = f.motivo_resolucion ? `'${esc(f.motivo_resolucion)}'` : 'null';
      ejecutar(
        `update seg.pedidos_plan set estado = '${esc(f.estado ?? 'pendiente')}', ` +
          `quien_resolvio = ${quien}, cuando_resolvio = ${cuando}, motivo_resolucion = ${motivo} ` +
          `where pedido_id = ${numero(f.pedido_id)}`,
      );
    }
  };
}

/** Deja un pedido pendiente para la empresa (si ya hay uno, lo usa) y lo borra si lo creó. */
export function conPedidoPendiente(emprId: number): Restaurar {
  const existente = uno(
    `select pedido_id from seg.pedidos_plan where empr_id = ${emprId} and estado = 'pendiente' limit 1`,
  );
  if (existente && existente.pedido_id) return NOOP;

  const plan = conPlanAlternativo(emprId);
  const cred = credenciales('empresa1');
  const actual = uno(`select plan_id from core.empresas where empr_id = ${emprId}`);
  const actualSql = actual?.plan_id ? String(numero(actual.plan_id)) : 'null';
  const motivo = `DOC-DOCTEST-PEDIDO-${Date.now()}`;

  ejecutar(
    'insert into seg.pedidos_plan ' +
      '(empr_id, plan_actual_id, plan_pedido_id, motivo, estado, quien_pidio, cuando_pidio, origen) ' +
      `values (${emprId}, ${actualSql}, ${plan.planId}, '${esc(motivo)}', 'pendiente', ` +
      `'${esc(cred.email)}', now(), 'portal')`,
  );
  const creado = uno(
    `select pedido_id from seg.pedidos_plan where empr_id = ${emprId} and motivo = '${esc(motivo)}' limit 1`,
  );
  const pedidoId = numero(creado?.pedido_id);

  return () => {
    if (pedidoId > 0) ejecutar(`delete from seg.pedidos_plan where pedido_id = ${pedidoId}`);
    plan.restaurar();
  };
}

/** Deja un período de cuota de IA abierto (en curso) para la empresa. */
export function conPeriodoCuotaAbierto(emprId: number): Restaurar {
  const restaurarPlan = conPlanAsignado(emprId);
  const abierto = uno(
    'select periodo_id from seg.cuota_periodos ' +
      `where empr_id = ${emprId} ` +
      "and (now() at time zone 'utc') >= inicio and (now() at time zone 'utc') < fin limit 1",
  );
  if (abierto && abierto.periodo_id) return restaurarPlan;

  const datos = uno(
    'select e.plan_id, coalesce(nullif(pl.cuota_mcp, 0), 30) as cuota ' +
      'from core.empresas e left join seg.planes pl on pl.plan_id = e.plan_id ' +
      `where e.empr_id = ${emprId}`,
  );
  const planSql = datos?.plan_id ? String(numero(datos.plan_id)) : 'null';
  const cuota = numero(datos?.cuota, 30) || 30;
  ejecutar(
    'insert into seg.cuota_periodos ' +
      '(empr_id, inicio, fin, cuota, bonificacion, consumidas, plan_id) values ' +
      `(${emprId}, (now() at time zone 'utc') - interval '1 hour', ` +
      `(now() at time zone 'utc') + interval '7 days', ${cuota}, 0, 0, ${planSql})`,
  );
  const creado = uno(
    `select max(periodo_id) as id from seg.cuota_periodos where empr_id = ${emprId}`,
  );
  const periodoId = numero(creado?.id);
  return () => {
    if (periodoId > 0) ejecutar(`delete from seg.cuota_periodos where periodo_id = ${periodoId}`);
    restaurarPlan();
  };
}

/** Deja un menú de la empresa que incluye la opción (para disparar el aviso de ADM-UC-133). */
export function conMenuParaOpcion(
  emprId: number,
  modulo: string,
  opcion: string,
  usuario: string,
): Restaurar {
  const existente = uno(
    'select mc.menu_id from seg.menus_custom mc ' +
      'join seg.menus_custom_items i on i.menu_id = mc.menu_id ' +
      `where mc.empr_id = ${emprId} and mc.eliminado = false ` +
      "and i.tipo = 'opcion' " +
      `and i.modulo = '${esc(modulo)}' and i.opcion = '${esc(opcion)}' limit 1`,
  );
  if (existente && existente.menu_id) return NOOP;

  const nombre = `DOC-MENU-${Date.now()}`;
  ejecutar(
    'insert into seg.menus_custom (empr_id, nombre, descripcion, eliminado, usuario) ' +
      `values (${emprId}, '${esc(nombre)}', 'Menú temporal de DocTest', false, '${esc(usuario)}')`,
  );
  const menu = uno(
    `select menu_id from seg.menus_custom where empr_id = ${emprId} and nombre = '${esc(nombre)}' limit 1`,
  );
  const menuId = numero(menu?.menu_id);
  ejecutar(
    'insert into seg.menus_custom_items (menu_id, tipo, modulo, opcion, orden) ' +
      `values (${menuId}, 'opcion', '${esc(modulo)}', '${esc(opcion)}', 1)`,
  );
  return () => {
    ejecutar(`delete from seg.menus_custom_items where menu_id = ${menuId}`);
    ejecutar(`delete from seg.menus_custom where menu_id = ${menuId}`);
  };
}

/** Una funcionalidad publicada de otro plan (con plan mínimo visible) para ADM-UC-190/191. */
export function conFuncionalidadDeOtroPlan(
  emprId: number,
): { modulo: string; opcion: string; restaurar: Restaurar } {
  const actual = uno(`select plan_id from core.empresas where empr_id = ${emprId}`);
  const actualSql = actual?.plan_id ? String(numero(actual.plan_id)) : '-1';
  const buscar = (): Record<string, string | null> | undefined =>
    uno(
      'select m.modulo, m.opcion from seg.menues m ' +
        'join seg.planes_funcionalidades pf on pf.modulo = m.modulo and pf.opcion = m.opcion ' +
        'join seg.planes p on p.plan_id = pf.plan_id and p.activo = true ' +
        'where m.publicacion = \'publicada\' ' +
        "and coalesce(m.url, '') <> '' and coalesce(m.tipo, '') <> 'tool_mcp' " +
        `and not exists (select 1 from seg.planes_funcionalidades pf2 ` +
        `where pf2.plan_id = ${actualSql} and pf2.modulo = m.modulo and pf2.opcion = m.opcion) ` +
        'order by m.modulo, m.opcion, p.orden limit 1',
    );

  const existente = buscar();
  if (existente && existente.modulo && existente.opcion) {
    return { modulo: existente.modulo, opcion: existente.opcion, restaurar: NOOP };
  }

  // Fallback: la opción conocida ALM/entrega_abm en un plan activo que no sea el actual.
  const plan = conPlanAlternativo(emprId);
  const menu = uno(
    "select modulo, opcion from seg.menues where modulo = 'ALM' and opcion = 'entrega_abm' " +
      "and publicacion = 'publicada' and coalesce(url, '') <> '' limit 1",
  );
  if (!menu) {
    plan.restaurar();
    throw new Error('No hay ninguna funcionalidad publicada de otro plan para probar ADM-UC-190/191');
  }
  const modulo = String(menu.modulo);
  const opcion = String(menu.opcion);
  const yaPfa = uno(
    `select 1 as ok from seg.planes_funcionalidades where plan_id = ${plan.planId} ` +
      `and modulo = '${esc(modulo)}' and opcion = '${esc(opcion)}' limit 1`,
  );
  let insertoPf = false;
  if (!yaPfa) {
    ejecutar(
      'insert into seg.planes_funcionalidades (plan_id, modulo, opcion) ' +
        `values (${plan.planId}, '${esc(modulo)}', '${esc(opcion)}')`,
    );
    insertoPf = true;
  }
  return {
    modulo,
    opcion,
    restaurar: () => {
      if (insertoPf) {
        ejecutar(
          `delete from seg.planes_funcionalidades where plan_id = ${plan.planId} ` +
            `and modulo = '${esc(modulo)}' and opcion = '${esc(opcion)}'`,
        );
      }
      plan.restaurar();
    },
  };
}

/** Una funcionalidad activa que ya está en el plan, con permiso para el rol de la persona. */
export function conOpcionEnPlanConPermiso(
  emprId: number,
  nombreEmpresa: string,
  email: string,
): { modulo: string; opcion: string; restaurar: Restaurar } {
  const rol = uno(
    `select role from seg.memberships_users where lower(email) = lower('${esc(email)}') ` +
      `and "group" = '${esc(nombreEmpresa)}' order by role limit 1`,
  );
  const role = String(rol?.role ?? '');
  if (role === '') throw new Error(`No encontré el rol de ${email} en ${nombreEmpresa}`);

  const opcion = uno(
    'select m.modulo, m.opcion from seg.menues m ' +
      'join core.empresas e on e.empr_id = ' +
      `${emprId} and e.eliminado = false ` +
      'join seg.planes_funcionalidades pf on pf.plan_id = e.plan_id ' +
      'and pf.modulo = m.modulo and pf.opcion = m.opcion ' +
      'join seg.empresas_funcionalidades ef on ef.empr_id = e.empr_id ' +
      'and ef.modulo = m.modulo and ef.opcion = m.opcion and ef.activa = true ' +
      "where m.publicacion = 'publicada' " +
      "and coalesce(m.url, '') <> '' and coalesce(m.tipo, '') <> 'tool_mcp' " +
      'order by m.modulo, m.opcion limit 1',
  );
  if (!opcion || !opcion.modulo || !opcion.opcion) {
    throw new Error('No hay ninguna funcionalidad activa en el plan de la empresa para probar');
  }
  const modulo = String(opcion.modulo);
  const elegida = String(opcion.opcion);

  const yaExiste = uno(
    "select 1 as ok from seg.memberships_menues " +
      `where "group" = '${esc(nombreEmpresa)}' and role = '${esc(role)}' ` +
      `and modulo = '${esc(modulo)}' and opcion = '${esc(elegida)}' and eliminado = 0 limit 1`,
  );
  if (yaExiste) return { modulo, opcion: elegida, restaurar: NOOP };

  ejecutar(
    'insert into seg.memberships_menues ' +
      '(modulo, opcion, "group", role, fec_alta, usuario, usuario_app, eliminado) values ' +
      `('${esc(modulo)}', '${esc(elegida)}', '${esc(nombreEmpresa)}', '${esc(role)}', ` +
      "current_date, 'doctest', 'doctest', 0)",
  );
  return {
    modulo,
    opcion: elegida,
    restaurar: () => {
      ejecutar(
        'delete from seg.memberships_menues ' +
          `where "group" = '${esc(nombreEmpresa)}' and role = '${esc(role)}' ` +
          `and modulo = '${esc(modulo)}' and opcion = '${esc(elegida)}' and usuario = 'doctest'`,
      );
    },
  };
}

/** Deja un aviso "Me interesa" de esa persona para esa funcionalidad. */
export function conInteres(
  emprId: number,
  email: string,
  modulo: string,
  opcion: string,
): Restaurar {
  const yaExiste = uno(
    `select interes_id from seg.intereses where empr_id = ${emprId} ` +
      `and lower(usuario) = lower('${esc(email)}') ` +
      `and modulo = '${esc(modulo)}' and opcion = '${esc(opcion)}' limit 1`,
  );
  if (yaExiste && yaExiste.interes_id) return NOOP;

  ejecutar(
    'insert into seg.intereses (empr_id, usuario, modulo, opcion, fecha) values ' +
      `(${emprId}, lower('${esc(email)}'), '${esc(modulo)}', '${esc(opcion)}', now())`,
  );
  const creado = uno(
    `select interes_id from seg.intereses where empr_id = ${emprId} ` +
      `and lower(usuario) = lower('${esc(email)}') ` +
      `and modulo = '${esc(modulo)}' and opcion = '${esc(opcion)}' limit 1`,
  );
  const id = numero(creado?.interes_id);
  return () => {
    if (id > 0) ejecutar(`delete from seg.intereses where interes_id = ${id}`);
  };
}

/** Borra el aviso de esa persona para esa funcionalidad (sin restaurar). */
export function eliminarInteres(
  emprId: number,
  email: string,
  modulo: string,
  opcion: string,
): void {
  ejecutar(
    `delete from seg.intereses where empr_id = ${emprId} ` +
      `and lower(usuario) = lower('${esc(email)}') ` +
      `and modulo = '${esc(modulo)}' and opcion = '${esc(opcion)}'`,
  );
}

/** Quita (si existe) el aviso de esa persona para esa funcionalidad; devuelve su borrado. */
export function borrarInteres(
  emprId: number,
  email: string,
  modulo: string,
  opcion: string,
): Restaurar {
  const existente = uno(
    `select interes_id from seg.intereses where empr_id = ${emprId} ` +
      `and lower(usuario) = lower('${esc(email)}') ` +
      `and modulo = '${esc(modulo)}' and opcion = '${esc(opcion)}' limit 1`,
  );
  if (!existente || !existente.interes_id) return NOOP;
  const id = numero(existente.interes_id);
  ejecutar(`delete from seg.intereses where interes_id = ${id}`);
  return () => {
    ejecutar(
      'insert into seg.intereses (empr_id, usuario, modulo, opcion, fecha) values ' +
        `(${emprId}, lower('${esc(email)}'), '${esc(modulo)}', '${esc(opcion)}', now()) ` +
        'on conflict (empr_id, lower(usuario), modulo, opcion) do nothing',
    );
  };
}

/** Inserta una fila de auditoría solo si no hay otra equivalente (la auditoría no se borra). */
export function asegurarAuditoria(
  emprId: number | null,
  accion: string,
  entidad: string,
  identificador: string,
  detalle: Record<string, unknown> = {},
  quien = 'doctest@trazalog.com',
): void {
  const emprSql = emprId === null ? 'null' : String(emprId);
  const filtroEmpresa = emprId === null ? 'empr_id is null' : `empr_id = ${emprId}`;
  const ya = uno(
    `select 1 as ok from seg.auditoria where ${filtroEmpresa} ` +
      `and accion = '${esc(accion)}' limit 1`,
  );
  if (ya) return;
  ejecutar(
    'insert into seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle) values ' +
      `('${esc(quien)}', ${emprSql}, '${esc(accion)}', '${esc(entidad)}', ` +
      `'${esc(identificador)}', '${esc(JSON.stringify(detalle))}'::jsonb)`,
  );
}

/** Asegura al menos una acción de usuarios (miembro.*) de esa empresa. */
export function asegurarActividadDeUsuarios(emprId: number): void {
  const ya = uno(
    `select 1 as ok from seg.auditoria where empr_id = ${emprId} and accion like 'miembro.%' limit 1`,
  );
  if (ya) return;
  asegurarAuditoria(emprId, 'miembro.invitar', 'miembro', 'doctest@trazalog.com', {});
}

/** Asegura una acción de un superusuario real de la plataforma en esa empresa. */
export function asegurarActividadDeSuperusuario(emprId: number): void {
  const sup = uno(
    'select email from seg.users where superusuario = true order by id limit 1',
  );
  const email = String(sup?.email ?? 'admin@gmail.com');
  const ya = uno(
    `select 1 as ok from seg.auditoria where empr_id = ${emprId} ` +
      `and lower(quien) = lower('${esc(email)}') limit 1`,
  );
  if (ya) return;
  asegurarAuditoria(emprId, 'miembro.invitar', 'miembro', 'doctest@trazalog.com', {}, email);
}

/** Asegura una acción sin empresa (plan.*) para el filtro "—" de la Consola. */
export function asegurarActividadSinEmpresa(): void {
  const ya = uno(
    "select 1 as ok from seg.auditoria where empr_id is null and accion like 'plan.%' limit 1",
  );
  if (ya) return;
  asegurarAuditoria(null, 'plan.editar', 'plan', 'team', { nombre: 'Team' });
}

/** Inserta hoy una fila de auditoría marcada como de DocTest si todavía no hay una. */
function asegurarAuditoriaDeHoy(
  emprId: number,
  accion: string,
  entidad: string,
  identificador: string,
  detalle: Record<string, unknown>,
): void {
  const ya = uno(
    `select 1 as ok from seg.auditoria where empr_id = ${emprId} ` +
      `and accion = '${esc(accion)}' and detalle->>'doc' = 'true' ` +
      "and fecha >= (now() at time zone 'utc')::date limit 1",
  );
  if (ya) return;
  const conMarca = { ...detalle, doc: true };
  ejecutar(
    'insert into seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle) values ' +
      `('doctest@trazalog.com', ${emprId}, '${esc(accion)}', '${esc(entidad)}', ` +
      `'${esc(identificador)}', '${esc(JSON.stringify(conMarca))}'::jsonb)`,
  );
}

/** Asegura las cinco acciones de ejemplo que traduce Actividad (ADM-UC-214). */
export function asegurarAccionesDeActividad(emprId: number): void {
  asegurarAuditoriaDeHoy(emprId, 'miembro.invitar', 'miembro', 'doctest@trazalog.com', {});
  asegurarAuditoriaDeHoy(emprId, 'miembro.banear', 'miembro', 'doctest@trazalog.com', {
    motivo: 'doctest',
  });
  asegurarAuditoriaDeHoy(emprId, 'menu.asignar', 'menu', 'menu-doctest', {
    menu: 'Menú DocTest',
    rol: 'Administrador',
  });
  asegurarAuditoriaDeHoy(emprId, 'funcionalidad.interes', 'funcionalidad', 'ALM/entrega_abm', {
    modulo: 'ALM',
    opcion: 'entrega_abm',
    persona: 'doctest@trazalog.com',
  });
  asegurarAuditoriaDeHoy(emprId, 'plan.funcionalidad.quitar', 'plan', 'ALM/entrega_abm', {
    plan_id: '7',
  });
}
