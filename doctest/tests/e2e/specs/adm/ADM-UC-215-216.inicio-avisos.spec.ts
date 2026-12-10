/**
 * Casos: ADM-UC-215 (parte de datos) y ADM-UC-216 (parte de datos).
 * Catálogo: catalogo/adm/ADM-UC-215.yaml, ADM-UC-216.yaml
 *
 * Tarea 6 del plan REQ-013: los recursos nuevos de ADMDataService
 *   GET /empresa/{empr_id}/resumen  (Inicio y tablero: plan, lugares, pedido, cuota)
 *   GET /empresa/{empr_id}/avisos   (restricciones del plan e invitaciones)
 *
 * Por qué esta prueba no es E2E todavía: la Tarea 6 es solo el DataService; las
 * pantallas llegan en las Tareas 7 a 10 y la prueba funcional completa en la
 * Tarea 11. Mientras tanto se verifica el CONTRATO de los recursos contra las
 * columnas reales de core.empresas, seg.planes, seg.pedidos_plan,
 * seg.cuota_periodos, seg.auditoria, seg.membresias_estado, seg.tokens y
 * seg.users. Con la pila local (BPM + MI) caída, esta prueba igual corre porque
 * lee el .dbs.
 *
 * La corrida por HTTP del resumen y de cada aviso queda para la Tarea 10, cuando
 * exista el Contexto y un entorno con MI.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { credenciales, expect, test } from '../../fixtures/auth.ts';
import { sesionDeRol } from '../../fixtures/roles-alm.ts';
import { InicioPortalPage } from '../../pages/adm/InicioPortalPage.ts';
import { HAY_MODULO_ADM, leerModulo } from './modulo-adm.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/ADMDataService.dbs`;
const XML = readFileSync(DBS, 'utf8');

const VISTA_INICIO = leerModulo('views/portal.php');
const CONTROLADOR_PORTAL = leerModulo('controllers/Portal.php');
const CONTEXTO = leerModulo('models/Contexto.php');

const RESUMEN = 'getEmpresaResumen';
const AVISOS = 'getEmpresaAvisos';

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

const SQL_RESUMEN = sql(RESUMEN);
const SQL_AVISOS = sql(AVISOS);
const SQL_RESUMEN_MIN = SQL_RESUMEN.toLowerCase();
const SQL_AVISOS_MIN = SQL_AVISOS.toLowerCase();

test.skip(!HAY_MODULO_ADM, 'Falta el submódulo privado traz-comp-adm; esta prueba lee sus pantallas.');

test.describe('@adm @ADM-UC-215 @ADM-UC-216 Resumen y avisos de la empresa (DataService)', () => {
  test('publica los dos recursos nuevos con la empresa como único parámetro', () => {
    const resumen = recurso('/empresa/{empr_id}/resumen');
    expect(resumen).toContain(`href="${RESUMEN}"`);
    expect(resumen).toContain('<with-param name="empr_id" query-param="empr_id"/>');

    const avisos = recurso('/empresa/{empr_id}/avisos');
    expect(avisos).toContain(`href="${AVISOS}"`);
    expect(avisos).toContain('<with-param name="empr_id" query-param="empr_id"/>');
  });

  test('el resumen es una sola lectura de una empresa vigente', () => {
    expect(SQL_RESUMEN).toContain('with p as ( select cast(:empr_id as integer) as empr_id )');
    expect(SQL_RESUMEN).toContain('from core.empresas emp');
    expect(SQL_RESUMEN).toContain('join p on p.empr_id = emp.empr_id');
    expect(SQL_RESUMEN).toContain('where emp.eliminado = false');
    // El pedido y el período de cuota se unen como máximo una vez.
    expect(SQL_RESUMEN).toContain('order by pp.pedido_id desc limit 1');
    expect(SQL_RESUMEN).toContain('order by cp2.inicio desc limit 1');
  });

  test('trae el plan actual con lo que necesitan las tarjetas del Inicio', () => {
    expect(SQL_RESUMEN).toContain('left join seg.planes pl on pl.plan_id = emp.plan_id');
    for (const clave of [
      'plan_codigo',
      'plan_nombre',
      'plan_icono',
      'plan_orden',
      'plan_gratuito',
      'plan_periodo',
      'plan_tope_usuarios',
      'plan_cuota_mcp',
      'estado_plan',
      'plan_vence',
    ]) {
      expect(SQL_RESUMEN).toContain(`as ${clave}`);
    }
    // Plan sin tope y plan sin IA / ilimitado se distinguen por banderas, no por 0.
    expect(SQL_RESUMEN).toContain("case when e.tope_usuarios is null then 'true' else 'false' end as lugares_ilimitado");
    expect(SQL_RESUMEN).toContain("case when e.cuota_mcp is null then 'true' else 'false' end as ia_ilimitado");
    expect(SQL_RESUMEN).toContain("case when e.cuota_mcp = 0 then 'true' else 'false' end as ia_sin_ia");
  });

  test('los lugares son las membresías no dadas de baja y las invitaciones sin aceptar', () => {
    expect(SQL_RESUMEN).toContain('from seg.memberships_users mu');
    expect(SQL_RESUMEN).toContain('!= \'baja\'');
    expect(SQL_RESUMEN).toContain('as lugares_usados');
    expect(SQL_RESUMEN).toContain('from seg.membresias_estado me2');
    expect(SQL_RESUMEN).toContain("me2.estado = 'invitado'");
    expect(SQL_RESUMEN).toContain('as invitaciones_sin_aceptar');
  });

  test('el pedido pendiente es el último y viaja con el nombre del plan pedido', () => {
    expect(SQL_RESUMEN).toContain('from seg.pedidos_plan pp');
    expect(SQL_RESUMEN).toContain("where pp.estado = 'pendiente'");
    expect(SQL_RESUMEN).toContain('left join seg.planes pld on pld.plan_id = pp.plan_pedido_id');
    for (const clave of ['pedido_id', 'pedido_plan_id', 'pedido_plan', 'pedido_fecha']) {
      expect(SQL_RESUMEN).toContain(`as ${clave}`);
    }
  });

  test('la cuota sale del período en curso y no se inventa si REQ-011 no está', () => {
    expect(SQL_RESUMEN).toContain('from seg.cuota_periodos cp2');
    expect(SQL_RESUMEN).toContain("now() at time zone 'utc' &gt;= cp2.inicio");
    expect(SQL_RESUMEN).toContain("now() at time zone 'utc' &lt; cp2.fin");
    expect(SQL_RESUMEN).toContain('cp.cuota + cp.bonificacion');
    expect(SQL_RESUMEN).toContain('as cuota_total');
    expect(SQL_RESUMEN).toContain('as cuota_hay_periodo');
    // Sin período en curso, cuota_hay_periodo = "false" y el módulo muestra "—".
    expect(SQL_RESUMEN).toContain("case when cp.consumidas is not null then 'true' else 'false' end as cuota_hay_periodo");
  });

  test('los avisos de funcionalidad quitada son del plan actual y de los últimos 30 días', () => {
    expect(SQL_AVISOS).toContain("x.accion = 'plan.funcionalidad.quitar'");
    expect(SQL_AVISOS).toContain('x.empr_id is null');
    expect(SQL_AVISOS).toContain("(x.detalle-&gt;&gt;'plan_id') = cast(e.plan_id as varchar)");
    expect(SQL_AVISOS).toContain("x.fecha &gt;= (now() at time zone 'utc') - interval '30 days'");
    // El texto de la funcionalidad se resuelve con el catálogo de menús.
    expect(SQL_AVISOS).toContain('left join seg.menues m on (m.modulo || \'.\' || m.opcion) = x.identificador');
    expect(SQL_AVISOS).toContain("coalesce(nullif(m.texto, ''), x.identificador) as funcionalidad_texto");
  });

  test('los avisos de plan editado incluyen todas las ediciones del plan actual (F2)', () => {
    // F2 del impacto: la auditoría no guarda si la edición fue restrictiva ni el
    // tope/cuota anteriores. Se devuelven todas las ediciones del plan de hoy y el
    // módulo decide el texto con el tope/cuota actuales.
    expect(SQL_AVISOS).toContain("x.accion = 'plan.editar'");
    expect(SQL_AVISOS).toContain('x.identificador = e.plan_codigo');
    expect(SQL_AVISOS).toContain("x.fecha &gt;= (now() at time zone 'utc') - interval '30 days'");
    expect(SQL_AVISOS).toContain('as tope_usuarios');
    expect(SQL_AVISOS).toContain('as cuota_mcp');
  });

  test('las invitaciones sin aceptar traen nombre, envío y vencimiento', () => {
    expect(SQL_AVISOS).toContain('from seg.membresias_estado me');
    expect(SQL_AVISOS).toContain('me.estado = \'invitado\'');
    expect(SQL_AVISOS).toContain('from seg.tokens t2');
    expect(SQL_AVISOS).toContain("t2.tipo = 'invitacion'");
    expect(SQL_AVISOS).toContain('t2.usado is null');
    expect(SQL_AVISOS).toContain('t2.user_id = u.id');
    expect(SQL_AVISOS).toContain('order by t2.created desc limit 1');
    expect(SQL_AVISOS).toContain("t.created &gt;= (now() at time zone 'utc') - interval '30 days'");
    expect(SQL_AVISOS).toContain('as persona_nombre');
    expect(SQL_AVISOS).toContain('as invitacion_vence');
  });

  test('los avisos de estado no se duplican: se arman en el Contexto con el resumen', () => {
    // La Tarea 6 devuelve solo los avisos que salen de la actividad. Cuota,
    // vencimiento, plan vencido y tope salen del resumen (Tarea 10).
    for (const tipo of ['funcionalidad_quitada', 'plan_restringido', 'invitacion']) {
      expect(SQL_AVISOS).toContain(`'${tipo}'`);
    }
    for (const tipo of ['cuota_agotada', 'vence_pronto', 'plan_vencido', 'tope_alcanzado']) {
      expect(SQL_AVISOS).not.toContain(`'${tipo}'`);
    }
    expect(SQL_AVISOS).toContain('order by fecha desc');
  });

  test('los dos recursos son solo lectura', () => {
    for (const consultaSql of [SQL_RESUMEN_MIN, SQL_AVISOS_MIN]) {
      expect(consultaSql).not.toMatch(/\b(insert into|update|delete from|truncate|alter table|drop table)\b/);
    }
  });

  test('los casos de catálogo apuntan a esta prueba', () => {
    for (const caso of ['ADM-UC-215', 'ADM-UC-216']) {
      const catalogo = readFileSync(`${RAIZ}/doctest/catalogo/adm/${caso}.yaml`, 'utf8');
      expect(catalogo).toContain(
        'test_e2e: tests/e2e/specs/adm/ADM-UC-215-216.inicio-avisos.spec.ts',
      );
    }
  });
});

/**
 * Tarea 9 del plan REQ-013: la pantalla del Inicio del Portal (ADM-UC-215 y
 * ADM-UC-216) y el Contexto ampliado que la alimenta.
 *
 * Este bloque es de CONTRATO: lee el código y la vista, y corre sin sesión ni
 * pila (BPM + MI). Las pruebas funcionales van en el bloque de abajo.
 */
const TESTIDS_INICIO = [
  'adm-inicio',
  'adm-inicio-tablero',
  'adm-inicio-invitar',
  'adm-inicio-plan',
  'adm-inicio-ver-planes',
  'adm-inicio-pedido',
  'adm-inicio-lugares',
  'adm-inicio-ia',
  'adm-inicio-avisos',
  'adm-inicio-aviso',
  'adm-inicio-aviso-accion',
  'adm-inicio-accesos',
  'adm-inicio-acceso-usuarios',
  'adm-inicio-acceso-menus',
  'adm-inicio-acceso-funcionalidades',
  'adm-inicio-acceso-actividad',
];

test.describe('@adm @ADM-UC-215 @ADM-UC-216 Inicio del Portal (contrato de la pantalla)', () => {
  test('publica todos los data-testid del requerimiento', () => {
    for (const testid of TESTIDS_INICIO) {
      expect(VISTA_INICIO, `falta data-testid="${testid}"`).toContain(`data-testid="${testid}"`);
    }
    // Cada aviso lleva su tipo para que la prueba pueda distinguirlos.
    expect(VISTA_INICIO).toContain('data-tipo="<?php echo html_escape($tipo); ?>"');
    expect(VISTA_INICIO).toContain('data-testid="adm-inicio-error"');
    expect(VISTA_INICIO).toContain('data-testid="adm-inicio-sin-avisos"');
  });

  test('muestra los textos de la maqueta y no KPIs de operación', () => {
    for (const texto of [
      'Lo que tenés que controlar de',
      'Los indicadores de operación (KPIs) siguen en el tablero de Tools.',
      'Tablero de Tools',
      'Invitar usuario',
      'Requiere tu atención',
      'Nada más por ahora. Los avisos salen de la actividad de los últimos 30 días.',
      'No hay nada que requiera tu atención.',
      'No pudimos cargar los datos de tu plan. Probá de nuevo en un rato.',
      'Tope alcanzado',
      'Te quedan',
      'sin tope',
      'Tu plan no incluye IA',
      'Se renueva el',
    ]) {
      expect(VISTA_INICIO, `falta el texto "${texto}"`).toContain(texto);
    }

    // Nada de indicadores de operación en el Inicio: siguen en Tools.
    for (const kpi of ['Disponibilidad', 'MTTR', 'MTBF', 'Usuarios generados']) {
      expect(VISTA_INICIO).not.toContain(kpi);
    }
  });

  test('los accesos son los cuatro que ya existen (Cargas masivas es REQ-014)', () => {
    for (const seccion of ['usuarios', 'menus', 'funcionalidades', 'actividad']) {
      expect(VISTA_INICIO).toContain(`data-testid="adm-inicio-acceso-${seccion}"`);
    }
    // El quinto acceso de la maqueta no se inventa: aparece con REQ-014.
    expect(VISTA_INICIO).not.toContain('adm-inicio-acceso-cargas');
  });

  test('el Contexto completo usa la empresa de la sesión y los recursos del resumen y los avisos', () => {
    expect(CONTROLADOR_PORTAL).toContain("obtener('completo')");
    expect(CONTROLADOR_PORTAL).toContain("$this->session->userdata('empr_id')");
    // La empresa nunca se toma del navegador.
    expect(CONTROLADOR_PORTAL).not.toMatch(/input->(get|post)\('empr_id'\)/);

    expect(CONTEXTO).toContain('/resumen');
    expect(CONTEXTO).toContain('/avisos');
    expect(CONTEXTO).toContain("'datos_plan_ok'");
    // Solo para administradores: el modo completo no cambia la barra de Tools.
    // El tablero de Tools (Tarea 10) reusa la misma puerta con el modo "tablero".
    expect(CONTEXTO).toContain("$modo === 'completo' || $modo === 'tablero'");
    expect(CONTEXTO).toContain("$contexto['es_admin']");
  });

  test('el Contexto arma los siete avisos y no inventa la cuota sin REQ-011', () => {
    for (const tipo of [
      'funcionalidad_quitada',
      'plan_restringido',
      'invitacion',
      'cuota_agotada',
      'vence_pronto',
      'plan_vencido',
      'tope_alcanzado',
    ]) {
      expect(CONTEXTO, `falta el aviso ${tipo}`).toContain(`'${tipo}'`);
    }

    // La cuota depende de REQ-011: sin período en curso la pantalla muestra "—".
    expect(CONTEXTO).toContain('cuota_hay_periodo');
    expect(VISTA_INICIO).toContain('Todavía no hay un período de IA abierto.');

    // Plan vencido primero (regla de orden de ADM-UC-216).
    expect(CONTEXTO).toContain("$a['tipo'] === 'plan_vencido'");
  });

  test('"Reenviar" usa la misma alta de invitación de Usuarios y viaja con el código de la sesión', () => {
    expect(CONTROLADOR_PORTAL).toContain('function reenviar()');
    expect(CONTROLADOR_PORTAL).toContain('$this->membresias->reenviar($empr_id, $correo, $email)');
    expect(VISTA_INICIO).toContain("site_url(ADM.'portal/reenviar')");
    expect(VISTA_INICIO).toContain('name="adm_token"');
    expect(VISTA_INICIO).toContain('name="correo"');
  });
});

/**
 * Pruebas funcionales del Inicio (ADM-UC-215 y ADM-UC-216).
 *
 * Necesitan la pila local arriba (Apache + MI + BPM): el ingreso del Portal
 * valida contra el sistema de procesos.
 */
test.describe('@adm @ADM-UC-215 @ADM-UC-216 Portal → Inicio y avisos (pantalla)', () => {
  test('@smoke el administrador ve el Inicio de su empresa', async ({ paginaEmpresa1 }) => {
    const inicio = new InicioPortalPage(paginaEmpresa1);
    await inicio.abrir();

    await expect(inicio.raiz).toBeVisible();
    await expect(inicio.saludo).toContainText('Hola,');
    await expect(inicio.explicacion).toContainText('Lo que tenés que controlar de');
    await expect(inicio.explicacion).toContainText(credenciales('empresa1').empresa);
    await expect(inicio.tablero).toBeVisible();
    await expect(inicio.invitar).toBeVisible();
    await expect(inicio.plan).toBeVisible();
    await expect(inicio.lugares).toBeVisible();
    await expect(inicio.ia).toBeVisible();
    await expect(inicio.avisos).toBeVisible();
    await expect(inicio.accesos).toBeVisible();
    await expect(inicio.acceso('usuarios')).toBeVisible();
    await expect(inicio.acceso('menus')).toBeVisible();
    await expect(inicio.acceso('funcionalidades')).toBeVisible();
    await expect(inicio.acceso('actividad')).toBeVisible();

    // La pantalla es de control, no de indicadores de operación.
    await expect(paginaEmpresa1.locator('body')).not.toContainText('Disponibilidad');
    await expect(paginaEmpresa1.locator('body')).not.toContainText('MTTR');
  });

  test('la tarjeta Plan muestra el plan, el tope y "Ver planes"', async ({ paginaEmpresa1 }) => {
    const inicio = new InicioPortalPage(paginaEmpresa1);
    await inicio.abrir();

    if (await inicio.error.isVisible()) {
      test.skip(true, 'El resumen no responde en este entorno: se prueba la caída, no las tarjetas.');
      return;
    }

    const texto = await inicio.plan.innerText();
    if (texto.includes('todavía no tiene un plan asignado')) {
      test.skip(true, 'La empresa del fixture no tiene plan asignado.');
      return;
    }

    expect(texto).toContain('usuarios');
    expect(texto).toContain('consultas de IA');
    await expect(inicio.verPlanes).toHaveAttribute('href', /\/traz-comp-adm\/portal\/plan/);

    // El pedido pendiente, si existe, va debajo de la tarjeta Plan.
    if ((await inicio.pedido.count()) > 0) {
      await expect(inicio.pedido).toContainText('Pediste pasar al plan');
    }
  });

  test('la tarjeta Lugares dice el tope o cuántos quedan', async ({ paginaEmpresa1 }) => {
    const inicio = new InicioPortalPage(paginaEmpresa1);
    await inicio.abrir();

    if (await inicio.error.isVisible()) {
      test.skip(true, 'El resumen no responde en este entorno.');
      return;
    }

    await expect(inicio.lugares).toContainText(/\d+\s*(de\s*\d+|·\s*sin tope)/s);
    const texto = await inicio.lugares.innerText();
    expect(texto).toMatch(/Tope alcanzado|Te quedan|sin tope/);
  });

  test('la tarjeta de IA distingue cuota, sin tope, sin IA y sin período', async ({ paginaEmpresa1 }) => {
    const inicio = new InicioPortalPage(paginaEmpresa1);
    await inicio.abrir();

    if (await inicio.error.isVisible()) {
      test.skip(true, 'El resumen no responde en este entorno.');
      return;
    }

    const texto = await inicio.ia.innerText();
    expect(texto).toMatch(/de \d+|sin tope|no incluye IA|—/);
  });

  test('"Requiere tu atención" muestra los avisos con su tipo y el pie', async ({ paginaEmpresa1 }) => {
    const inicio = new InicioPortalPage(paginaEmpresa1);
    await inicio.abrir();

    if (await inicio.error.isVisible()) {
      test.skip(true, 'El resumen no responde en este entorno.');
      return;
    }

    const permitidos = [
      'funcionalidad_quitada',
      'plan_restringido',
      'invitacion',
      'cuota_agotada',
      'vence_pronto',
      'plan_vencido',
    ];
    const avisos = inicio.listaAvisos;
    const total = await avisos.count();

    for (let i = 0; i < total; i++) {
      const tipo = await inicio.tipoDeAviso(avisos.nth(i));
      expect(permitidos, `tipo de aviso inesperado: ${tipo}`).toContain(tipo);
      await expect(avisos.nth(i).locator('[data-testid="adm-inicio-aviso-accion"]')).toBeVisible();
    }

    // "Tope alcanzado" no se repite como aviso: ya lo dice la tarjeta Lugares.
    await expect(paginaEmpresa1.locator('[data-testid="adm-inicio-aviso"][data-tipo="tope_alcanzado"]')).toHaveCount(0);

    if (total === 0) {
      await expect(inicio.sinAvisos).toContainText('No hay nada que requiera tu atención.');
    }
    await expect(inicio.avisos).toContainText('Nada más por ahora.');
  });

  test('"Invitar usuario" abre Usuarios con el formulario', async ({ paginaEmpresa1 }) => {
    const inicio = new InicioPortalPage(paginaEmpresa1);
    await inicio.abrir();

    await inicio.invitar.click();
    await expect(paginaEmpresa1).toHaveURL(/\/traz-comp-adm\/portal\/usuarios/);
    await expect(paginaEmpresa1.locator('[data-testid="adm-usuarios"]')).toBeVisible();
  });

  test('un usuario que no es administrador no entra', async ({ browser }) => {
    const pagina = await sesionDeRol(browser, 'almacen');
    const inicio = new InicioPortalPage(pagina);

    await inicio.abrir();

    await expect(inicio.sinPermiso).toBeVisible();
    await expect(inicio.raiz).toHaveCount(0);

    await pagina.context().close();
  });
});
