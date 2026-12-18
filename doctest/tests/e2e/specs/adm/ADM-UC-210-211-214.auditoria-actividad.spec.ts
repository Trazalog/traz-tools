/**
 * Casos: ADM-UC-210, ADM-UC-211 (parte de datos) y ADM-UC-214.
 * Catálogo: catalogo/adm/ADM-UC-210.yaml, ADM-UC-211.yaml, ADM-UC-214.yaml
 *
 * Tarea 3 del plan REQ-013: los recursos nuevos de ADMDataService
 *   GET /consola/auditoria        (Consola → Auditoría, ADM-UC-210)
 *   GET /empresa/{empr_id}/actividad (Portal → Actividad, ADM-UC-214)
 * El recurso de Actividad es el que recorre la prueba de ADM-UC-211 para
 * comprobar que cada acción auditada queda visible.
 *
 * Por qué esta prueba no es E2E todavía: la Tarea 3 es solo el DataService; las
 * pantallas llegan en las Tareas 7 y 8 y la prueba funcional completa en la
 * Tarea 11. Mientras tanto se verifica el CONTRATO de los recursos contra las
 * columnas reales de seg.auditoria y seg.users: filtros, paginado, orden,
 * total, restricciones del plan y que no escriban nada. Con la pila local
 * (BPM + MI) caída, esta prueba igual corre porque lee el .dbs.
 *
 * La corrida de cada filtro por HTTP queda en la Tarea 7/8, cuando exista la
 * pantalla y una pila completa contra la cual pedir.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect } from '@playwright/test';

import { credenciales, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import { sesionDeRol } from '../../fixtures/roles-alm.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';
import { ejecutar } from '../../helpers/db-adm.ts';
import { ActividadPortalPage } from '../../pages/adm/ActividadPortalPage.ts';
import { AuditoriaConsolaPage } from '../../pages/adm/AuditoriaConsolaPage.ts';
import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;
const XML = readFileSync(DBS, 'utf8');
const VISTA_CONSOLA = leerModulo('views/consola_auditoria.php');
const VISTA_PORTAL = leerModulo('views/portal_actividad.php');
const SIDEBAR_CONSOLA = leerModulo('views/_consola_sidebar.php');
const SIDEBAR_PORTAL = leerModulo('views/_portal_sidebar.php');

const CONSOLA = 'getConsolaAuditoria';
const ACTIVIDAD = 'getEmpresaActividad';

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

/** El cuerpo del recurso GET de una dirección. */
function recurso(path: string): string {
  const bloque = XML.match(
    new RegExp(`<resource method="GET" path="${escaparRegex(path)}">([\\s\\S]*?)</resource>`),
  );
  if (!bloque) throw new Error(`No encuentro el recurso GET ${path} en ADMDataService.dbs`);
  return bloque[1];
}

/** Cuántas veces aparece un texto (los parámetros no se pueden repetir en el EI 6.5). */
function veces(texto: string, aguja: string): number {
  return texto.split(aguja).length - 1;
}

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee sus pantallas.');

/** Deja al menos una fila de acción de usuarios (miembro.*) para probar los filtros. */
function asegurarActividadDeUsuarios(): void {
  ejecutar(
    "insert into seg.auditoria (quien, empr_id, accion, entidad, identificador, detalle) " +
      "select 'doctest@trazalog.com', 223, 'miembro.invitar', 'miembro', 'doctest@trazalog.com', '{}'::jsonb " +
      "where not exists (select 1 from seg.auditoria where accion = 'miembro.invitar')",
  );
}

test.describe('@adm @ADM-UC-210 @ADM-UC-211 @ADM-UC-214 Auditoría y actividad (DataService)', () => {
  test('publica los dos recursos nuevos con sus filtros', () => {
    const auditoria = recurso('/consola/auditoria');
    expect(auditoria).toContain(`href="${CONSOLA}"`);
    for (const filtro of ['empresa', 'grupo', 'persona', 'desde', 'hasta', 'pagina', 'limite']) {
      expect(auditoria).toContain(`<with-param name="${filtro}" query-param="${filtro}"/>`);
    }

    const actividad = recurso('/empresa/{empr_id}/actividad');
    expect(actividad).toContain(`href="${ACTIVIDAD}"`);
    for (const filtro of ['empr_id', 'filtro', 'desde', 'hasta', 'pagina', 'limite']) {
      expect(actividad).toContain(`<with-param name="${filtro}" query-param="${filtro}"/>`);
    }
  });

  test('la auditoría filtra en el servidor por empresa, grupo, persona y fechas', () => {
    const consultaSql = sql(CONSOLA);

    // Empresa: por empr_id, con "" o "0" como "todas".
    expect(consultaSql).toContain("p.empresa = '' or p.empresa = '0' or cast(a.empr_id as varchar) = p.empresa");
    // Grupo de acción: "plan.*" o "plan" (se descarta el asterisco).
    expect(consultaSql).toContain("a.accion like replace(p.grupo, '*', '') || '%'");
    // Persona: la historia completa, quién o el identificador (correo).
    expect(consultaSql).toContain('lower(a.quien) like');
    expect(consultaSql).toContain("lower(coalesce(a.identificador, '')) like");
    // Rango de fechas inclusivo: hasta + 1 día.
    expect(consultaSql).toContain('a.fecha >= cast(p.desde as date)');
    expect(consultaSql).toContain("a.fecha &lt; cast(p.hasta as date) + interval '1 day'");
    // La empresa se muestra por nombre; las acciones sin empresa quedan en "".
    expect(consultaSql).toContain('left join core.empresas e on e.empr_id = a.empr_id');
    expect(consultaSql).toContain("coalesce(e.nombre, '') as empresa");
  });

  test('la auditoría pagina en el servidor y ordena del más nuevo al más viejo', () => {
    const consultaSql = sql(CONSOLA);

    expect(consultaSql).toContain('order by a.fecha desc, a.auditoria_id desc');
    expect(consultaSql).toContain('count(*) over() as total');
    // limite = 0 significa "sin paginar": lo usa la exportación.
    expect(consultaSql).toContain('case when p2.limite > 0 then p2.limite else null end');
    expect(consultaSql).toContain('(p2.pagina - 1) * p2.limite');
    expect(consultaSql).toContain('coalesce(cast(nullif(:limite, \'\') as integer), 50) as limite');
    expect(consultaSql).toContain('coalesce(cast(nullif(:pagina, \'\') as integer), 1) as pagina');
  });

  test('la auditoría trae el total y cuántas empresas tiene hoy el plan afectado', () => {
    // ADM-UC-210 espera que plan.funcionalidad.quitar diga cuántas empresas afectó.
    // F3: la auditoría no guarda el número histórico; se cuenta el plan actual.
    const consultaSql = sql(CONSOLA);

    expect(consultaSql).toContain("a.accion = 'plan.funcionalidad.quitar'");
    expect(consultaSql).toContain("(a.detalle->>'plan_id') ~ '^[0-9]+$'");
    expect(consultaSql).toContain('from core.empresas ae where ae.plan_id =');
    expect(consultaSql).toContain('ae.eliminado = false');
    expect(consultaSql).toContain('as empresas_afectadas');
    expect(consulta(CONSOLA)).toContain('"total":"$total"');
  });

  test('la actividad queda atada a la empresa de la sesión y suma las restricciones de su plan', () => {
    const consultaSql = sql(ACTIVIDAD);

    // Solo la empresa que llega por el controlador (nunca del navegador).
    expect(consultaSql).toContain('a.empr_id = e.empr_id');
    expect(consultaSql).toContain('join p on p.empr_id = emp.empr_id');
    expect(consultaSql).toContain('where emp.eliminado = false');

    // Restricciones del plan actual: filas con empr_id nulo.
    expect(consultaSql).toContain('a.empr_id is null');
    expect(consultaSql).toContain("a.accion = 'plan.funcionalidad.quitar'");
    expect(consultaSql).toContain("(a.detalle->>'plan_id') = cast(e.plan_id as varchar)");
    expect(consultaSql).toContain("a.accion = 'plan.editar'");
    expect(consultaSql).toContain('a.identificador = e.plan_codigo');
  });

  test('la actividad resuelve el nombre de quién y si es superusuario', () => {
    const consultaSql = sql(ACTIVIDAD);

    expect(consultaSql).toContain('as quien_nombre');
    expect(consultaSql).toContain("from seg.users u where lower(u.email) = lower(a.quien)");
    expect(consultaSql).toContain('as superusuario');
    expect(consultaSql).toContain('coalesce(u2.superusuario, false)');
    expect(consulta(ACTIVIDAD)).toContain('"quien_nombre":"$quien_nombre"');
    expect(consulta(ACTIVIDAD)).toContain('"superusuario":"$superusuario"');
  });

  test('la actividad aplica los filtros de la maqueta', () => {
    const consultaSql = sql(ACTIVIDAD);

    // Usuarios = miembros y roles; Menús = menu.*; Plan = plan.*, pedido.* y los
    // códigos sueltos; Funcionalidades = funcionalidad.*.
    expect(consultaSql).toContain("p.filtro = 'usuarios' and (a.accion like 'miembro.%' or a.accion like 'rol.%')");
    expect(consultaSql).toContain("p.filtro = 'menus' and a.accion like 'menu.%'");
    expect(consultaSql).toContain("a.accion like 'pedido.%'");
    expect(consultaSql).toContain("'empresa.cambiar_plan', 'empresa.vencimiento', 'empresa.vencer_plan', 'cuota.bonificar'");
    expect(consultaSql).toContain("p.filtro = 'funcionalidades' and a.accion like 'funcionalidad.%'");
    expect(consultaSql).toContain("p.filtro = 'todas'");
  });

  test('la actividad también pagina y trae el total', () => {
    const consultaSql = sql(ACTIVIDAD);

    expect(consultaSql).toContain('count(*) over() as total');
    expect(consultaSql).toContain('order by a.fecha desc, a.auditoria_id desc');
    expect(consultaSql).toContain('case when p2.limite > 0 then p2.limite else null end');
    expect(consultaSql).toContain('(p2.pagina - 1) * p2.limite');
  });

  test('cada parámetro aparece una sola vez (el EI 6.5 no soporta repetidos)', () => {
    const parametros = {
      [CONSOLA]: ['empresa', 'grupo', 'persona', 'desde', 'hasta', 'pagina', 'limite'],
      [ACTIVIDAD]: ['empr_id', 'filtro', 'desde', 'hasta', 'pagina', 'limite'],
    };

    for (const [id, nombres] of Object.entries(parametros)) {
      const consultaSql = sql(id);
      for (const nombre of nombres) {
        expect(veces(consultaSql, `:${nombre}`), `:${nombre} en ${id}`).toBe(1);
      }
    }
  });

  test('los recursos nuevos no modifican ni borran la auditoría', () => {
    for (const id of [CONSOLA, ACTIVIDAD]) {
      const consultaSql = sql(id).toLowerCase();
      expect(consultaSql).not.toMatch(/\b(insert into|update|delete from)\s+seg\.auditoria\b/);
      expect(consultaSql).not.toContain('truncate');
    }
  });
});

/**
 * Tarea 11: contrato de las dos pantallas, sin pila.
 *
 * Estas pruebas cuidan los `data-testid` que usan los page objects y las
 * marcas de fila que leen las pruebas funcionales. Si una vista se rehace y
 * pierde un testid, el fallo aparece acá aunque el MI/BPM estén caídos.
 */
const TESTIDS_CONSOLA = [
  'adm-auditoria',
  'adm-consola-menu-auditoria',
  'adm-auditoria-tab-auditoria',
  'adm-auditoria-tab-uso',
  'adm-auditoria-exportar',
  'adm-auditoria-llegaste',
  'adm-auditoria-quitar-filtro',
  'adm-auditoria-filtros',
  'adm-auditoria-filtro-empresa',
  'adm-auditoria-filtro-accion',
  'adm-auditoria-filtro-persona',
  'adm-auditoria-filtro-desde',
  'adm-auditoria-filtro-hasta',
  'adm-auditoria-tabla',
  'adm-auditoria-fila',
  'adm-auditoria-vacio',
  'adm-auditoria-pie',
  'adm-auditoria-paginas',
  'adm-uso',
  'adm-uso-mes',
  'adm-uso-tabla',
];

const TESTIDS_ACTIVIDAD = [
  'adm-actividad',
  'adm-portal-menu-actividad',
  'adm-actividad-exportar',
  'adm-actividad-filtros',
  'adm-actividad-filtro-acciones',
  'adm-actividad-filtro-desde',
  'adm-actividad-filtro-hasta',
  'adm-actividad-tabla',
  'adm-actividad-fila',
  'adm-actividad-vacio',
  'adm-actividad-error',
  'adm-actividad-pie',
  'adm-actividad-paginas',
];

test.describe('@adm @ADM-UC-210 @ADM-UC-214 Contrato de las pantallas', () => {
  test('Consola → Auditoría y uso publica todos los data-testid', () => {
    for (const testid of TESTIDS_CONSOLA) {
      // El menú lateral es la vista compartida _consola_sidebar.
      const origen = testid.startsWith('adm-consola-menu-') ? SIDEBAR_CONSOLA : VISTA_CONSOLA;
      expect(origen, `falta data-testid="${testid}"`).toContain(`data-testid="${testid}"`);
    }
    expect(VISTA_CONSOLA).toContain("$this->load->view(ADM.'_consola_sidebar'");
    // Lo que leen las pruebas funcionales de cada fila.
    for (const atributo of ['data-id', 'data-accion', 'data-quien', 'data-empresa']) {
      expect(VISTA_CONSOLA, `falta ${atributo} en la fila`).toContain(`${atributo}="`);
    }
    // El testid del error cambia según la pestaña abierta.
    expect(VISTA_CONSOLA).toContain("$tab === 'uso' ? 'adm-uso-error' : 'adm-auditoria-error'");
    // Las dos pestañas comparten la tabla; la de Uso marca sus filas por empresa.
    expect(VISTA_CONSOLA).toContain('data-empresa="<?php echo (int) $u->empr_id; ?>"');
  });

  test('la auditoría es solo de lectura: no hay formularios POST ni acciones de escritura', () => {
    expect(VISTA_CONSOLA).not.toMatch(/method="post"/i);
    expect(VISTA_CONSOLA).not.toMatch(/data-testid="adm-(auditoria|uso)-(editar|borrar|eliminar|guardar)"/);
    // Los únicos formularios son los filtros (GET) y el selector del mes.
    expect((VISTA_CONSOLA.match(/method="get"/gi) ?? []).length).toBe(2);
  });

  test('Portal → Actividad publica todos los data-testid y las marcas de fila', () => {
    for (const testid of TESTIDS_ACTIVIDAD) {
      // El menú lateral es la vista compartida _portal_sidebar.
      const origen = testid.startsWith('adm-portal-menu-') ? SIDEBAR_PORTAL : VISTA_PORTAL;
      expect(origen, `falta data-testid="${testid}"`).toContain(`data-testid="${testid}"`);
    }
    expect(VISTA_PORTAL).toContain("$this->load->view(ADM.'_portal_sidebar'");
    for (const atributo of ['data-id', 'data-accion', 'data-quien', 'data-superusuario']) {
      expect(VISTA_PORTAL, `falta ${atributo} en la fila`).toContain(`${atributo}="`);
    }
    // La empresa sale siempre de la sesión, nunca de la dirección.
    expect(VISTA_PORTAL).not.toContain("input->get('empr_id')");
    expect(VISTA_PORTAL).not.toContain('name="empr_id"');
    expect(VISTA_PORTAL).toContain('Solo lectura');
  });
});

/**
 * Tarea 7 del plan REQ-013: la pantalla de la Consola (ADM-UC-210).
 *
 * Estas pruebas son las funcionales: filtros en el servidor, paginado,
 * exportación CSV, "Llegaste desde" y el rechazo al administrador que no es
 * superusuario. Las pruebas de contrato de arriba siguen corriendo sin sesión.
 */
test.describe('@adm @ADM-UC-210 Consola → Auditoría y uso', () => {
  test('@smoke el superusuario entra y ve la auditoría', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir();

    await expect(auditoria.raiz).toBeVisible();
    await expect(auditoria.titulo).toBeVisible();
    await expect(auditoria.tabAuditoria).toHaveClass(/active/);
    await expect(auditoria.tabUso).toBeVisible();
    await expect(auditoria.exportar).toBeVisible();
    await expect(auditoria.tabla).toBeVisible();
    await expect(auditoria.tabla).toContainText('Fecha');
    await expect(auditoria.tabla).toContainText('Quién');
    await expect(auditoria.tabla).toContainText('Empresa');
    await expect(auditoria.tabla).toContainText('Acción');
    await expect(auditoria.tabla).toContainText('Entidad');
    await expect(auditoria.tabla).toContainText('Detalle');
    await expect(auditoria.pie).toContainText('solo lectura, se conservan 5 años');
    await expect(auditoria.menuAuditoria).toBeVisible();

    await pagina.context().close();
  });

  test('el filtro de acción se aplica en el servidor', async ({ browser }) => {
    asegurarActividadDeUsuarios();
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir();
    await Promise.all([
      pagina.waitForURL((u) => u.searchParams.get('accion') === 'miembro.*'),
      auditoria.filtroAccion.selectOption('miembro.*'),
    ]);

    expect(new URL(pagina.url()).searchParams.get('accion')).toBe('miembro.*');

    const filas = auditoria.filas;
    const total = await filas.count();
    if (total === 0) {
      test.skip(true, 'El fixture no tiene filas de miembro.* para comprobar el filtro.');
      return;
    }

    for (let i = 0; i < total; i++) {
      expect((await filas.nth(i).getAttribute('data-accion')) ?? '').toMatch(/^miembro\./);
    }

    await pagina.context().close();
  });

  test('"Ver actividad" llega con la persona filtrada y se puede quitar', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=auditoria&persona=ana%40&origen=persona');

    await expect(auditoria.llegaste).toContainText('Llegaste desde ana@');
    await expect(auditoria.filtroPersona).toHaveValue('ana@');

    const filas = auditoria.filas;
    const total = await filas.count();
    if (total > 0) {
      for (let i = 0; i < total; i++) {
        expect(((await filas.nth(i).getAttribute('data-quien')) ?? '').toLowerCase()).toContain('ana@');
      }
    }

    await Promise.all([
      pagina.waitForURL((u) => (u.searchParams.get('persona') ?? '') === ''),
      auditoria.quitarFiltro.click(),
    ]);
    expect(new URL(pagina.url()).searchParams.get('persona') ?? '').toBe('');
    await expect(auditoria.llegaste).toHaveCount(0);

    await pagina.context().close();
  });

  test('la ficha de la empresa llega con la empresa filtrada', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);

    // Se usa una empresa cualquiera del listado para no depender del fixture.
    await pagina.goto(requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/consola/empresas');
    const enlace = pagina.locator('a[href*="/traz-comp-adm/consola/empresa/"]').first();
    if ((await enlace.count()) === 0) {
      test.skip(true, 'El listado de empresas no tiene filas en el fixture.');
      return;
    }

    const href = (await enlace.getAttribute('href')) ?? '';
    const emprId = /consola\/empresa\/(\d+)/.exec(href)?.[1] ?? '';
    if (emprId === '') {
      test.skip(true, 'No se pudo leer el empr_id de la ficha.');
      return;
    }

    await pagina.goto(requerirUrlDeApp('tools').replace(/\/$/, '') + `/traz-comp-adm/consola/empresa/${emprId}`);
    const actividad = pagina.locator('[data-testid="adm-ficha-actividad"]');
    await expect(actividad).toBeVisible();
    await Promise.all([
      pagina.waitForURL((u) => u.pathname.includes('/traz-comp-adm/consola/auditoria')),
      actividad.click(),
    ]);

    const auditoria = new AuditoriaConsolaPage(pagina);
    expect(new URL(pagina.url()).searchParams.get('empresa')).toBe(emprId);
    await expect(auditoria.llegaste).toContainText('Llegaste desde');
    await expect(auditoria.filtroEmpresa).toHaveValue(emprId);

    await pagina.context().close();
  });

  test('las fechas al revés muestran el error', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=auditoria&desde=2026-12-31&hasta=2026-01-01');

    await expect(auditoria.error).toBeVisible();
    await expect(auditoria.error).toContainText("La fecha 'Desde' tiene que ser anterior a 'Hasta'.");

    await pagina.context().close();
  });

  test('sin resultados muestra el mensaje con los filtros puestos', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=auditoria&persona=persona-que-no-existe-013');

    await expect(auditoria.vacio).toBeVisible();
    await expect(auditoria.vacio).toContainText('No hay registros con esos filtros.');

    await pagina.context().close();
  });

  test('el CSV baja el listado filtrado', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=auditoria&accion=miembro.%2A');

    const [descarga] = await Promise.all([
      pagina.waitForEvent('download'),
      auditoria.exportar.click(),
    ]);
    const ruta = await descarga.path();
    expect(ruta).not.toBeNull();

    const texto = readFileSync(ruta as string, 'utf8');
    const cabecera = (texto.split('\n')[0] ?? '').replace(/"/g, '');
    expect(cabecera).toContain('Fecha,Quién,Empresa,Acción,Entidad,Detalle');
    expect(texto.trim().length).toBeGreaterThan(0);

    await pagina.context().close();
  });

  test('una acción que no es de una empresa muestra "—"', async ({ browser }) => {
    const pagina = await sesionSuperusuario(browser);
    const auditoria = new AuditoriaConsolaPage(pagina);

    await auditoria.abrir('?tab=auditoria&accion=plan.%2A');

    const fila = auditoria.filas.filter({ has: pagina.locator('td:nth-child(3)', { hasText: '—' }) }).first();
    if ((await fila.count()) === 0) {
      test.skip(true, 'El fixture no tiene acciones de plan sin empresa.');
      return;
    }
    await expect(fila.locator('td:nth-child(3)')).toHaveText('—');

    await pagina.context().close();
  });

  test('un administrador que no es superusuario no entra', async ({ paginaEmpresa1 }) => {
    const auditoria = new AuditoriaConsolaPage(paginaEmpresa1);

    await auditoria.abrir();

    await expect(paginaEmpresa1.locator('[data-testid="adm-sin-permiso"]')).toBeVisible();
    await expect(auditoria.raiz).toHaveCount(0);
  });
});

/**
 * Tarea 8 del plan REQ-013: la pantalla de Actividad del Portal (ADM-UC-214).
 *
 * Pruebas funcionales: solo la empresa de la sesión, textos en lenguaje de
 * usuario ("Trazalog" para superusuarios), filtros en el servidor, CSV, pie y
 * el rechazo a quien no es administrador.
 */
test.describe('@adm @ADM-UC-214 Portal → Actividad', () => {
  test('@smoke el administrador ve la actividad de su empresa', async ({ paginaEmpresa1 }) => {
    const actividad = new ActividadPortalPage(paginaEmpresa1);

    await actividad.abrir();

    await expect(actividad.raiz).toBeVisible();
    await expect(actividad.titulo).toBeVisible();
    await expect(actividad.descripcion).toContainText('Quién hizo qué en');
    await expect(actividad.descripcion).toContainText(credenciales('empresa1').empresa);
    await expect(actividad.menuActividad).toBeVisible();
    await expect(actividad.exportar).toBeVisible();
    await expect(actividad.tabla).toContainText('Fecha');
    await expect(actividad.tabla).toContainText('Quién');
    await expect(actividad.tabla).toContainText('Qué hizo');
    await expect(actividad.pie).toContainText('Solo lectura');
    await expect(actividad.filtroAcciones).toBeVisible();
  });

  test('la empresa que llega en la dirección se ignora', async ({ paginaEmpresa1 }) => {
    const actividad = new ActividadPortalPage(paginaEmpresa1);

    // Un número inventado: la pantalla sigue mostrando la empresa de la sesión.
    await actividad.abrir('?empr_id=999999');

    await expect(actividad.descripcion).toContainText(credenciales('empresa1').empresa);
  });

  test('el filtro Usuarios se aplica en el servidor', async ({ paginaEmpresa1 }) => {
    asegurarActividadDeUsuarios();
    const actividad = new ActividadPortalPage(paginaEmpresa1);

    await actividad.abrir();
    await actividad.filtrarPor('usuarios');

    expect(new URL(paginaEmpresa1.url()).searchParams.get('filtro')).toBe('usuarios');

    const filas = actividad.filas;
    const total = await filas.count();
    if (total === 0) {
      test.skip(true, 'El fixture no tiene actividad de usuarios en esta empresa.');
      return;
    }

    for (let i = 0; i < total; i++) {
      expect((await filas.nth(i).getAttribute('data-accion')) ?? '').toMatch(/^(miembro|rol)\./);
    }
  });

  test('las acciones se leen en lenguaje de usuario', async ({ paginaEmpresa1 }) => {
    asegurarActividadDeUsuarios();
    const actividad = new ActividadPortalPage(paginaEmpresa1);

    await actividad.abrir();

    const ejemplos = [
      ['plan.funcionalidad.quitar', /Quitó .+ del plan .+/],
      ['funcionalidad.interes', /Marcó "Me interesa" en .+/],
      ['menu.asignar', /Asignó el menú /],
      ['miembro.invitar', /Invitó a /],
      ['miembro.banear', /Baneó a /],
    ] as const;

    let probadas = 0;
    for (const [accion, frase] of ejemplos) {
      const fila = paginaEmpresa1
        .locator(`[data-testid="adm-actividad-fila"][data-accion="${accion}"]`)
        .first();
      if ((await fila.count()) === 0) continue;

      probadas++;
      expect(await actividad.textoDeFila(fila)).toMatch(frase);
    }

    test.skip(probadas === 0, 'El fixture no tiene ninguna de las acciones de ejemplo.');
  });

  test('lo que hizo un superusuario figura como "Trazalog"', async ({ paginaEmpresa1 }) => {
    const actividad = new ActividadPortalPage(paginaEmpresa1);

    await actividad.abrir();

    const fila = paginaEmpresa1
      .locator('[data-testid="adm-actividad-fila"][data-superusuario="true"]')
      .first();
    if ((await fila.count()) === 0) {
      test.skip(true, 'El fixture no tiene actividad de un superusuario en esta empresa.');
      return;
    }

    await expect(fila.locator('td:nth-child(2)')).toHaveText('Trazalog');
  });

  test('sin actividad en el rango muestra el mensaje vacío', async ({ paginaEmpresa1 }) => {
    const actividad = new ActividadPortalPage(paginaEmpresa1);

    await actividad.abrir('?desde=2099-01-01&hasta=2099-01-31');

    await expect(actividad.error).toHaveCount(0);
    await expect(actividad.vacio).toBeVisible();
    await expect(actividad.vacio).toContainText('Todavía no hay actividad registrada.');
  });

  test('el CSV baja el listado con los mismos textos', async ({ paginaEmpresa1 }) => {
    const actividad = new ActividadPortalPage(paginaEmpresa1);

    await actividad.abrir();

    const [descarga] = await Promise.all([
      paginaEmpresa1.waitForEvent('download'),
      actividad.exportar.click(),
    ]);
    const ruta = await descarga.path();
    expect(ruta).not.toBeNull();

    const texto = readFileSync(ruta as string, 'utf8');
    // El exportador usa fputcsv: los campos con espacios van entre comillas.
    const cabecera = (texto.split('\n')[0] ?? '').replace(/"/g, '');
    expect(cabecera).toContain('Fecha,Quién,Qué hizo');

    // Las filas del CSV son las mismas que se ven en pantalla (mismos filtros).
    const filas = await actividad.filas.count();
    if (filas > 0) {
      expect(texto.trim().split('\n').length).toBeGreaterThan(1);
    }
  });

  test('un usuario que no es administrador no entra', async ({ browser }) => {
    const pagina = await sesionDeRol(browser, 'almacen');
    const actividad = new ActividadPortalPage(pagina);

    await actividad.abrir();

    await expect(actividad.sinPermiso).toBeVisible();
    await expect(actividad.raiz).toHaveCount(0);

    await pagina.context().close();
  });
});
