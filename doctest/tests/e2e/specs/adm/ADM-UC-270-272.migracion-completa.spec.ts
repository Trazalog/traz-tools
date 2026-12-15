/**
 * Casos: ADM-UC-270, ADM-UC-271 y ADM-UC-272 — Tarea 7 de REQ-016.
 *
 * Catálogo:
 *   - catalogo/adm/ADM-UC-270.yaml  (M-3: empresas al plan "Completo")
 *   - catalogo/adm/ADM-UC-271.yaml  (orden único de ejecución por ambiente)
 *   - catalogo/adm/ADM-UC-272.yaml  (verificación final e informe "Ambiente listo")
 *
 * Qué prueba este spec:
 *   - ADM-UC-270: el estado que deja M-3 en una copia de DEMO (plan "Completo",
 *     plan base Free, empresas migradas, auditoría) y el recorrido del Portal,
 *     la Consola y Tools cuando esa copia tiene UI (`DOCTEST_MIGRACION_UI=1`).
 *   - ADM-UC-271: el registro de la ejecución en `seg.migracion_scripts` y las
 *     reglas del orden, más los guardas que impiden apuntar a producción.
 *   - ADM-UC-272: la corrida del informe de verificación (solo lectura) y su
 *     resultado "Ambiente listo".
 *
 * Por qué hay pruebas salteadas: el 2026-12-12 esta máquina no tiene `psql` ni
 * acceso a una copia de DEMO, así que las pruebas contra la copia se saltean con
 * el motivo escrito (helper `helpers/copia-postgres.ts`). No se finge la corrida:
 * el día que exista la copia se configuran las variables y corren solas. Es el
 * mismo criterio que usó REQ-014 para los flujos que esperaban el DataService.
 *
 * ⚠️ Estas pruebas son de LECTURA. No corren M-3, no dan de baja empresas y no
 * encienden `menu_resuelto_en_tools`: la migración la corre una persona con el
 * documento de orden y la aprobación 🔴 de Rodolfo (Tarea 3 del plan).
 */

import { expect, test } from '../../fixtures/auth.ts';
import { sesionSuperusuario } from '../../fixtures/auth-super.ts';
import {
  type ConfigCopia,
  consultarFilas,
  consultarValor,
  ejecutarScript,
  esCopiaSegura,
  esSi,
  estadoCopiaPostgres,
} from '../../helpers/copia-postgres.ts';
import { AuditoriaConsolaPage } from '../../pages/adm/AuditoriaConsolaPage.ts';
import { ConsolaPage } from '../../pages/adm/ConsolaPage.ts';
import { FuncionalidadesPage } from '../../pages/adm/FuncionalidadesPage.ts';
import { InicioPortalPage } from '../../pages/adm/InicioPortalPage.ts';
import { PlanPage } from '../../pages/adm/PlanPage.ts';
import { PortalPage } from '../../pages/adm/PortalPage.ts';
import { TableroToolsPage } from '../../pages/adm/TableroToolsPage.ts';

/** Estado del acceso a la copia, calculado una vez por corrida. */
const copia = estadoCopiaPostgres();
const motivoSinCopia = copia.disponible
  ? ''
  : `Se saltea: ${copia.motivo}`;

/** La UI de este entorno es la de la misma copia donde se corrió M-3. */
const HAY_UI = process.env.DOCTEST_MIGRACION_UI?.trim() === '1';
const motivoSinUi =
  'Se saltea: la copia configurada es solo de base. Si la UI del entorno apunta a ' +
  'la copia con M-3 corrido, poné DOCTEST_MIGRACION_UI=1.';

/** Nombre de la empresa de test 1, el que usa el catálogo (por ejemplo MinTest_SJ). */
const EMPRESA1 = process.env.DOCTEST_EMPRESA1_NOMBRE?.trim() ?? '';

/**
 * Los 23 scripts del orden que tienen que quedar en `ok` en la copia: el paso 0
 * más los 22 pasos numerados. REQ-011 y REQ-015 ya están terminados y unidos a
 * `develop`; ya no hay scripts pendientes.
 */
const SCRIPTS_CORRIDOS = [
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

/** Pide la copia o saltea la prueba con el motivo. Devuelve una configuración usable. */
function requiereCopia(): ConfigCopia {
  test.skip(!copia.disponible, motivoSinCopia);
  if (!copia.disponible) throw new Error(motivoSinCopia);

  return copia.config;
}

/** Pide la UI de la copia (no alcanza con la base). */
function requiereUi(): void {
  test.skip(!HAY_UI, motivoSinUi);
  test.skip(EMPRESA1 === '', 'Falta DOCTEST_EMPRESA1_NOMBRE para saber qué empresa mirar.');
}

/** Una consulta de conteo, para las aserciones que esperan 0. */
function contar(sql: string, config: ConfigCopia): number {
  return Number(consultarValor(sql, config) || '0');
}

// =============================================================================
// ADM-UC-270 — M-3: empresas al plan "Completo"
// =============================================================================

test.describe('@adm @ADM-UC-270 M-3 después de la migración (datos)', () => {
  test('el plan Completo existe con usuarios e IA ilimitados, pago y sin vencimiento', () => {
    const config = requiereCopia();
    const filas = consultarFilas(
      `SELECT nombre,
              tope_usuarios IS NULL,
              cuota_mcp IS NULL,
              base,
              gratuito,
              vencimiento_dias IS NULL,
              activo
         FROM seg.planes
        WHERE codigo = 'completo'`,
      config,
    );

    expect(filas, 'M-3 tiene que dejar el plan "Completo"').toHaveLength(1);
    const [, usuariosIlimitados, iaIlimitada, base, gratuito, sinVencimiento, activo] = filas[0];
    expect(similar(filas[0][0]), 'el nombre del plan es "Completo"').toMatch(/completo/i);
    expect(esSi(usuariosIlimitados), 'usuarios ilimitados').toBe(true);
    expect(esSi(iaIlimitada), 'cuota de IA ilimitada').toBe(true);
    expect(esSi(base), 'el plan "Completo" no es el base').toBe(false);
    expect(esSi(gratuito), 'el plan "Completo" no es gratuito').toBe(false);
    expect(esSi(sinVencimiento), 'sin vencimiento').toBe(true);
    expect(esSi(activo), 'el plan tiene que estar activo').toBe(true);
  });

  test('no falta ninguna funcionalidad publicada en el plan Completo', () => {
    const config = requiereCopia();
    // Mismo criterio que el script: publicada, no eliminada y con URL o tool_mcp.
    const faltan = consultarFilas(
      `SELECT m.modulo || '.' || m.opcion
         FROM seg.menues m
        WHERE m.publicacion = 'publicada'
          AND m.eliminado = 0
          AND (coalesce(m.url, '') <> '' OR m.tipo = 'tool_mcp')
          AND NOT EXISTS (
                SELECT 1
                  FROM seg.planes p
                  JOIN seg.planes_funcionalidades pf ON pf.plan_id = p.plan_id
                 WHERE p.codigo = 'completo'
                   AND pf.modulo = m.modulo
                   AND pf.opcion = m.opcion)
        ORDER BY 1`,
      config,
    );

    expect(
      faltan,
      'si falta una funcionalidad, las empresas la verían "de otro plan" al encender el menú',
    ).toEqual([]);
  });

  test('no queda ninguna empresa sin plan (también las dadas de baja)', () => {
    const config = requiereCopia();
    expect(
      contar('SELECT count(*) FROM core.empresas WHERE plan_id IS NULL', config),
      'M-3 migra todas las empresas con plan_id nulo, incluidas las dadas de baja',
    ).toBe(0);
  });

  test('cada empresa migrada tiene una sola auditoría con origen migración', () => {
    const config = requiereCopia();
    // Correr M-3 dos veces no agrega filas: la segunda no encuentra plan_id nulo.
    expect(
      contar(
        `SELECT count(*)
           FROM (SELECT empr_id
                   FROM seg.auditoria
                  WHERE accion = 'empresa.cambiar_plan'
                    AND detalle->>'origen' = 'migracion'
                  GROUP BY empr_id
                 HAVING count(*) > 1) repetidas`,
        config,
      ),
      'una empresa no puede tener dos auditorías de la misma migración',
    ).toBe(0);

    expect(
      contar(
        `SELECT count(*)
           FROM seg.auditoria
          WHERE accion = 'empresa.cambiar_plan'
            AND detalle->>'origen' = 'migracion'
            AND detalle->>'plan_nuevo' = 'completo'`,
        config,
      ),
      'la migración tiene que dejar al menos una fila de auditoría',
    ).toBeGreaterThan(0);
  });

  test('las empresas que ya tenían plan no aparecen en la auditoría de migración', () => {
    const config = requiereCopia();
    expect(
      contar(
        `SELECT count(*)
           FROM seg.auditoria a
           JOIN core.empresas e ON e.empr_id = a.empr_id
           JOIN seg.planes p ON p.plan_id = e.plan_id
          WHERE a.accion = 'empresa.cambiar_plan'
            AND a.detalle->>'origen' = 'migracion'
            AND p.codigo <> 'completo'`,
        config,
      ),
      'M-3 solo toca plan_id nulo: una empresa que ya tenía plan no se audita como migrada',
    ).toBe(0);
  });

  test('el plan base quedó en Free: 5 usuarios, 30 de IA por semana y marcado base', () => {
    const config = requiereCopia();
    const filas = consultarFilas(
      `SELECT codigo, tope_usuarios, cuota_mcp, periodo, base, gratuito
         FROM seg.planes
        WHERE base = true`,
      config,
    );

    expect(filas, 'tiene que haber un único plan base').toHaveLength(1);
    const [codigo, tope, cuota, periodo, base, gratuito] = filas[0];
    expect(codigo).toBe('free');
    expect(Number(tope)).toBe(5);
    expect(Number(cuota)).toBe(30);
    expect(periodo).toBe('semana');
    expect(esSi(base)).toBe(true);
    expect(esSi(gratuito)).toBe(true);
  });

  test('la empresa que nació con el registro copiado sigue en Free, no en Completo', () => {
    const config = requiereCopia();
    expect(
      contar(
        `SELECT count(*)
           FROM core.empresas e
           JOIN seg.planes p ON p.plan_id = e.plan_id
          WHERE p.codigo = 'free'`,
        config,
      ),
      'el plan base queda para las empresas nuevas (por ejemplo la del registro copiado)',
    ).toBeGreaterThan(0);
  });

  test('el plan Completo no se duplica al correr M-3 de nuevo', () => {
    const config = requiereCopia();
    expect(
      contar('SELECT count(*) FROM seg.planes WHERE codigo = \'completo\'', config),
      'hay un solo plan "Completo"',
    ).toBe(1);
    expect(
      contar(
        `SELECT count(*)
           FROM (SELECT plan_id, modulo, opcion
                   FROM seg.planes_funcionalidades
                  GROUP BY 1, 2, 3
                 HAVING count(*) > 1) duplicadas`,
        config,
      ),
      'las funcionalidades del plan no se duplican',
    ).toBe(0);
  });
});

test.describe('@adm @ADM-UC-270 Portal, Consola y Tools después de M-3 (UI de la copia)', () => {
  test('el Portal muestra "Plan Completo" en la cabecera', async ({ paginaEmpresa1 }) => {
    requiereUi();
    const portal = new PortalPage(paginaEmpresa1);
    await portal.abrir();

    await expect(portal.plan).toContainText(/plan\s+completo/i);
  });

  test('Inicio muestra lugares e IA sin tope', async ({ paginaEmpresa1 }) => {
    requiereUi();
    const inicio = new InicioPortalPage(paginaEmpresa1);
    await inicio.abrir();

    await expect(inicio.plan).toContainText(/completo/i);
    await expect(inicio.lugares).toContainText(/sin tope/i);
    await expect(inicio.ia).toContainText(/sin tope/i);
  });

  test('Funcionalidades: nada queda "de otros planes"', async ({ paginaEmpresa1 }) => {
    requiereUi();
    const funcionalidades = new FuncionalidadesPage(paginaEmpresa1);
    await funcionalidades.abrir();

    await expect(funcionalidades.raiz).toBeVisible();
    await expect(funcionalidades.otrosPlanes).toContainText(
      /No hay funcionalidades de otros planes/i,
    );
  });

  test('Tools sigue mostrando el tablero con sus módulos', async ({ paginaEmpresa1 }) => {
    requiereUi();
    const tablero = new TableroToolsPage(paginaEmpresa1);
    await tablero.abrir();

    await expect(tablero.modulos).toBeVisible();
    await expect(tablero.modulo('man')).toBeVisible();
    await expect(tablero.modulo('alm')).toBeVisible();
  });

  test('la Consola muestra la empresa en Completo y las nuevas en Free', async ({ browser }) => {
    requiereUi();
    const pagina = await sesionSuperusuario(browser);
    try {
      const consola = new ConsolaPage(pagina);
      await consola.abrirEmpresas();

      await expect(consola.tablaEmpresas).toBeVisible();
      await expect(consola.planEmpresa(EMPRESA1)).toContainText(/completo/i);
      await expect(consola.tablaEmpresas).toContainText(/free/i);
    } finally {
      await pagina.context().close();
    }
  });

  test('la Auditoría de la empresa lista el cambio de plan con origen migración', async ({
    browser,
  }) => {
    requiereUi();
    const pagina = await sesionSuperusuario(browser);
    try {
      const auditoria = new AuditoriaConsolaPage(pagina);
      await auditoria.abrir();
      await expect(auditoria.raiz).toBeVisible();

      await auditoria.filtrarPorEmpresa(EMPRESA1);
      const cambio = auditoria.filas.filter({ hasText: 'empresa.cambiar_plan' }).first();
      await expect(cambio).toBeVisible();
      await expect(cambio).toContainText(/origen\s+migracion/i);
    } finally {
      await pagina.context().close();
    }
  });

  test('el plan Completo no se ofrece en la comparativa de Plan', async ({ paginaEmpresa1 }) => {
    requiereUi();
    const plan = new PlanPage(paginaEmpresa1);
    await plan.abrir();

    await expect(plan.comparativa).toBeVisible();
    await expect(plan.comparativa).not.toContainText(/\bcompleto\b/i);
  });
});

// =============================================================================
// ADM-UC-271 — orden único de ejecución y registro de la corrida
// =============================================================================

test.describe('@adm @ADM-UC-271 Orden único: registro de la corrida', () => {
  test('el guardián rechaza hosts y bases de producción', () => {
    // La suite de REQ-016 nunca corre contra producción: si alguien configura
    // una base de producción por error, el helper no se conecta y la prueba
    // se saltea con el motivo.
    expect(esCopiaSegura('demo.cloudtrazalog.com', 'tools_copia')).toBe(false);
    expect(esCopiaSegura('10.142.0.13', 'tools_prod_t')).toBe(false);
    expect(esCopiaSegura('10.142.0.13', 'tools_produccion')).toBe(false);
    expect(esCopiaSegura('10.142.0.13', 'master_tools')).toBe(false);
  });

  test('una base nombrada como copia sí se acepta', () => {
    expect(esCopiaSegura('localhost', 'tools_copia_demo')).toBe(true);
    expect(esCopiaSegura('10.142.0.13', 'demo_test')).toBe(true);
    expect(esCopiaSegura('localhost', 'tools_local')).toBe(true);
  });

  test('sin la marca explícita de copia no se habilita nada', () => {
    const estado = estadoCopiaPostgres({});
    expect(estado.disponible).toBe(false);
    if (!estado.disponible) {
      expect(estado.motivo).toContain('DOCTEST_MIGRACION_COPIA=1');
      expect(estado.motivo).toMatch(/no hay copia de demo/i);
    }
  });

  test('con una base de producción configurada tampoco se habilita', () => {
    const estado = estadoCopiaPostgres({
      DOCTEST_MIGRACION_COPIA: '1',
      DOCTEST_MIGRACION_HOST: 'demo.cloudtrazalog.com',
      DOCTEST_MIGRACION_USER: 'consulta',
      DOCTEST_MIGRACION_PASSWORD: 'no-se-usa',
      DOCTEST_MIGRACION_DATABASE: 'tools_copia',
    });

    expect(estado.disponible).toBe(false);
    if (!estado.disponible) expect(estado.motivo).toMatch(/no parece una copia/i);
  });

  test('el registro de la ejecución tiene una fila por script, con resultado válido', () => {
    const config = requiereCopia();
    const filas = consultarFilas(
      `SELECT count(*)::text,
              count(DISTINCT script)::text,
              count(*) FILTER (WHERE resultado NOT IN ('ok', 'error'))::text,
              count(*) FILTER (WHERE usuario IS NULL OR btrim(usuario) = '')::text
         FROM seg.migracion_scripts`,
      config,
    );

    expect(filas).toHaveLength(1);
    const [total, distintos, invalidos, sinUsuario] = filas[0].map(Number);
    expect(total, 'el orden tiene que haber dejado sus filas de control').toBeGreaterThan(0);
    expect(distintos, 'no puede haber dos filas del mismo script').toBe(total);
    expect(invalidos, 'resultado solo admite ok o error').toBe(0);
    expect(sinUsuario, 'cada fila registra quién la corrió').toBe(0);
  });

  test('los 23 scripts del orden quedaron en ok', () => {
    const config = requiereCopia();
    const filas = consultarFilas(
      'SELECT script, resultado FROM seg.migracion_scripts ORDER BY script',
      config,
    );
    const resultado = new Map(filas.map(([script, estado]) => [script, estado]));

    for (const script of SCRIPTS_CORRIDOS) {
      expect(resultado.get(script), `el paso ${script} no quedó registrado en ok`).toBe('ok');
    }
    expect(contar('SELECT count(*) FROM seg.migracion_scripts', config)).toBeGreaterThanOrEqual(
      SCRIPTS_CORRIDOS.length,
    );
  });

  test('REQ-015 quedó registrado en ok y la corrida no tiene errores', () => {
    const config = requiereCopia();
    const rows = consultarFilas(
      `SELECT script, resultado
         FROM seg.migracion_scripts
        WHERE script = 'REQ-015-formularios.sql'`,
      config,
    );
    expect(rows, 'falta el registro del script de REQ-015').not.toEqual([]);
    expect(rows[0][1]).toBe('ok');
    expect(
      contar("SELECT count(*) FROM seg.migracion_scripts WHERE resultado = 'error'", config),
      'no puede quedar ningún paso en error al terminar la corrida',
    ).toBe(0);
  });

  test('la corrida completa no duplica filas al repetirse', () => {
    const config = requiereCopia();
    expect(
      contar(
        `SELECT count(*)
           FROM (SELECT script
                   FROM seg.migracion_scripts
                  GROUP BY script
                 HAVING count(*) > 1) repetidos`,
        config,
      ),
      'la clave primaria por script y el ON CONFLICT evitan duplicados al reintentar',
    ).toBe(0);
  });
});

// =============================================================================
// ADM-UC-272 — verificación final e informe "Ambiente listo"
// =============================================================================

test.describe('@adm @ADM-UC-272 Informe de verificación (solo lectura)', () => {
  test('el informe termina en "Ambiente listo" y no en "Ambiente no listo"', () => {
    const config = requiereCopia();
    const resultado = ejecutarScript('REQ-016-verificacion.sql', config);
    expect(resultado.codigo, `psql falló: ${resultado.error.trim()}`).toBe(0);

    const salida = resultado.salida;
    expect(salida).toMatch(/ambiente listo/i);
    expect(salida).not.toMatch(/ambiente no listo/i);
  });

  test('el informe trae las siete verificaciones y el resultado final', () => {
    const config = requiereCopia();
    const salida = ejecutarScript('REQ-016-verificacion.sql', config).salida;

    for (const seccion of [
      'INFORME',
      'MENU',
      'PLAN',
      'MEMBRESIAS',
      'FUNCIONALIDADES',
      'SUPERUSUARIO',
      'VARIABLES',
      'HERRAMIENTAS',
      'RESULTADO',
    ]) {
      expect(salida, `el informe no trae la sección ${seccion}`).toContain(seccion);
    }
  });

  test('no queda ninguna diferencia de menú sin justificar', () => {
    const config = requiereCopia();
    const salida = ejecutarScript('REQ-016-verificacion.sql', config).salida;

    expect(salida).not.toMatch(/sin_justificar/i);

    // Solo las filas de detalle ("… — motivo: <código>"); el resumen del menú
    // también dice "justificadas", pero no es una diferencia.
    const justificadas = salida
      .split(/\r?\n/)
      .filter((linea) => /motivo:/i.test(linea) && !/sin_justificar/i.test(linea));
    for (const linea of justificadas) {
      expect(linea, `motivo no previsto en CP-M1: ${linea}`).toMatch(
        /regla_todos_los_hijos|opcion_despublicada|membresia_sin_empresa/i,
      );
    }
  });

  test('la verificación no cambia ningún dato', () => {
    const config = requiereCopia();

    const foto = (): string => {
      const filas = consultarFilas(
        `SELECT 'empresas', count(*)::text, coalesce(sum(coalesce(plan_id, 0)), 0)::text
           FROM core.empresas
         UNION ALL
         SELECT 'planes', count(*)::text, '0'
           FROM seg.planes
         UNION ALL
         SELECT 'funcionalidades', count(*)::text, '0'
           FROM seg.planes_funcionalidades
         UNION ALL
         SELECT 'auditoria', count(*)::text, '0'
           FROM seg.auditoria
         UNION ALL
         SELECT 'control', count(*)::text, '0'
           FROM seg.migracion_scripts
         ORDER BY 1`,
        config,
      );

      return filas.map((fila) => fila.join(':')).join('|');
    };

    const antes = foto();
    const menuAntes = consultarValor(
      `SELECT coalesce(valor, '')
         FROM core.tablas
        WHERE tabla = 'menu_resuelto_en_tools'
          AND empr_id IS NULL`,
      config,
    );

    const resultado = ejecutarScript('REQ-016-verificacion.sql', config);
    expect(resultado.codigo, `psql falló: ${resultado.error.trim()}`).toBe(0);

    expect(foto(), 'la verificación tiene que ser de solo lectura').toBe(antes);
    expect(
      consultarValor(
        `SELECT coalesce(valor, '')
           FROM core.tablas
          WHERE tabla = 'menu_resuelto_en_tools'
            AND empr_id IS NULL`,
        config,
      ),
      'la verificación no enciende menu_resuelto_en_tools',
    ).toBe(menuAntes);
  });
});

/** Comodidad para comparar nombres con tildes o mayúsculas sin pelear con el texto. */
function similar(texto: string): string {
  return texto.normalize('NFD').replace(/[\u0300-\u036f]/g, '');
}
