/**
 * Casos: ADM-UC-290 (combos con globales), ADM-UC-291 (alta apunta al global)
 *        y ADM-UC-292 (pase mínimo de "Entrega Materiales" de la 9000).
 * Catálogo: catalogo/adm/ADM-UC-290.yaml, ADM-UC-291.yaml y ADM-UC-292.yaml.
 *
 * Tareas 3 y 4 del plan REQ-017. Las pruebas estáticas (contrato) leen el
 * DataService, el disparador y los scripts SQL; las funcionales usan la pila
 * completa (Apache + MI + base) y las empresas de `doctest/entornos/local.json`
 * o del `.env`.
 *
 * Datos de prueba: P-9 (publicado) y P-10 (borrador) propios de la empresa 1;
 * P-1 de la empresa 2; G-1 y G-2 globales publicados, G-3 en borrador y G-4
 * inactivo; empresas "Nueva SA", "Otra SA" y "Tercera SA" con el sello de la
 * corrida. Los datos que se crean usan el prefijo `DOC-REQ017-` + sello.
 */

import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { expect, type Page } from '@playwright/test';

import { test } from '../../fixtures/auth.ts';
import { sesionSuperusuario, sesionSuperusuarioEnEmpresa } from '../../fixtures/auth-super.ts';
import { paginaDeRol } from '../../fixtures/roles-tar.ts';
import { FormulariosAdmPage } from '../../pages/adm/FormulariosAdmPage.ts';
import { ConsolaEmpresasPage } from '../../pages/adm/ConsolaEmpresasPage.ts';
import { TareasEstandarPage, type DatosTareaEstandar } from '../../pages/tar/TareasEstandarPage.ts';
import { EtapaAbmPage } from '../../pages/prod/EtapaAbmPage.ts';
import { EntregaDirectaPage } from '../../pages/alm/EntregaDirectaPage.ts';
import { LoginPage } from '../../pages/dnato/LoginPage.ts';
import { requerirUrlDeApp } from '../../config/apps.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const DBS_FRM = `${RAIZ}/_backend/api/ToolsAPIProject/ToolsAPIProject/src/main/wso2mi/artifacts/data-services/FRMDataService.dbs`;
const TRIGGER_SQL = `${RAIZ}/_backend/database/scripts/versiones/v2.8.1.8/configuracion_inicial_empresa_trg_func.sql`;
const PASE_SQL = `${RAIZ}/_backend/database/scripts/versiones/v2.8.1.8/formularios_globales_pase_minimo.sql`;
const ROLLBACK_SQL = `${RAIZ}/_backend/database/scripts/versiones/v2.8.1.8/formularios_globales_pase_minimo.rollback.sql`;

const SELLO = new Date().toISOString().replace(/\D/g, '').slice(8, 14);
const P9 = `P-9 ${SELLO}`;
const P10 = `P-10 ${SELLO}`;
const P1 = `P-1 ${SELLO}`;
const G1 = `G-1 ${SELLO}`;
const G2 = `G-2 ${SELLO}`;
const G3 = `G-3 ${SELLO}`;
const G4 = `G-4 ${SELLO}`;
const NUEVA_SA = `Nueva SA ${SELLO}`;
const OTRA_SA = `Otra SA ${SELLO}`;
const TERCERA_SA = `Tercera SA ${SELLO}`;
const PUNTO_REQ017 = `formulario_prueba_req017_${SELLO}`;
const TAREA = `DOC-REQ017-${SELLO}`;
const DOMINIO_NUEVA = `nueva-${SELLO}.com`;
const DOMINIO_OTRA = `otra-${SELLO}.com`;
const DOMINIO_TERCERA = `tercera-${SELLO}.com`;

let p9Id = 0;
let p10Id = 0;
let p1Id = 0;
let g1Id = 0;
let g2Id = 0;
let g3Id = 0;
let g4Id = 0;

test.describe.configure({ mode: 'serial' });

function escaparRegex(texto: string): string {
  return texto.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function bloqueQuery(xml: string, id: string): string {
  const bloque = xml.match(new RegExp(`<query id="${escaparRegex(id)}"[\\s\\S]*?</query>`));
  if (!bloque) throw new Error(`No encuentro la consulta "${id}"`);
  return bloque[0];
}

function sqlDeQuery(xml: string, id: string): string {
  const sql = bloqueQuery(xml, id).match(/<sql>([\s\S]*?)<\/sql>/);
  if (!sql) throw new Error(`La consulta "${id}" no tiene <sql>`);
  return sql[1].replace(/\s+/g, ' ').trim();
}

function recurso(xml: string, metodo: string, path: string): string {
  const bloque = xml.match(new RegExp(`<resource method="${metodo}" path="${escaparRegex(path)}">([\\s\\S]*?)</resource>`));
  if (!bloque) throw new Error(`No encuentro el recurso ${metodo} ${path}`);
  return bloque[1];
}

/** Textos del combo: propios primero, globales después y con el sufijo "(global)". */
function verificarCombo(
  opciones: Array<{ valor: string; texto: string }>,
  propios: string[],
  globales: string[],
  prohibidos: string[],
): void {
  const textos = opciones.map((o) => o.texto);
  for (const nombre of propios) {
    expect(textos, `el propio "${nombre}" tiene que estar en el combo`).toContain(nombre);
  }
  for (const nombre of globales) {
    expect(textos, `el global "${nombre}" tiene que estar como "${nombre} (global)"`).toContain(`${nombre} (global)`);
  }
  for (const nombre of prohibidos) {
    expect(
      textos.some((t) => t === nombre || t === `${nombre} (global)`),
      `"${nombre}" no tendría que ofrecerse en el combo`,
    ).toBe(false);
  }

  const primerGlobal = textos.findIndex((t) => t.endsWith(' (global)'));
  expect(primerGlobal, 'tiene que haber al menos un global publicado').toBeGreaterThanOrEqual(0);
  for (let i = 0; i < textos.length; i++) {
    if (i < primerGlobal) {
      expect(textos[i].endsWith(' (global)'), `"${textos[i]}" es global pero quedó antes de los propios`).toBe(false);
    } else {
      expect(textos[i].endsWith(' (global)'), `"${textos[i]}" quedó después de los globales sin serlo`).toBe(true);
    }
  }

  const i9 = textos.indexOf(P9);
  const iG1 = textos.indexOf(`${G1} (global)`);
  const iG2 = textos.indexOf(`${G2} (global)`);
  expect(i9, 'P-9 tiene que estar antes del primer global').toBeLessThan(iG1);
  expect(iG1, `"${G1}" tiene que ordenarse antes de "${G2}"`).toBeLessThan(iG2);
}

async function loginSuperEnEmpresa(browser: import('@playwright/test').Browser, empresa: string): Promise<Page> {
  return sesionSuperusuarioEnEmpresa(browser, empresa);
}

async function cerrarRequisitos(page: Page): Promise<void> {
  await page.context().close();
}

// ── Contrato estático (corre sin la pila) ────────────────────────────────────

test.describe('@adm @ADM-UC-290 Consulta getFormularios (contrato)', () => {
  // @ADM-UC-290
  const XML = readFileSync(DBS_FRM, 'utf8');

  test('GET /formularios/{empr_id} mantiene el recurso y las tres claves del contrato', () => {
    const recursoFormularios = recurso(XML, 'GET', '/formularios/{empr_id}');
    expect(recursoFormularios).toContain('href="getFormularios"');
    expect(recursoFormularios).toContain('<with-param name="empr_id" query-param="empr_id"/>');

    const consulta = bloqueQuery(XML, 'getFormularios');
    for (const clave of ['form_id', 'nombre', 'descripcion']) {
      expect(consulta, `falta la clave "${clave}" en el contrato JSON`).toContain(`"${clave}":"$${clave}"`);
    }
  });

  test('trae propios y globales publicados, con "(global)" y en el orden pedido', () => {
    const sql = sqlDeQuery(XML, 'getFormularios').toLowerCase();

    expect(sql).toContain('f.empr_id = cast(:empr_id as integer) or f.empr_id is null');
    expect(sql).toContain('f.eliminado != 1');
    expect(sql).toContain("coalesce(f.estado, 'publicado') = 'publicado'");
    expect(sql).toContain("when f.empr_id is null then f.nombre || ' (global)'");
    expect(sql).toContain('order by');
    expect(sql).toContain('case when f.empr_id is null then 1 else 0 end');
    expect(sql).toContain('f.nombre');
    expect(sql).toContain('f.descripcion');
  });
});

test.describe('@adm @ADM-UC-291 Disparador de alta (contrato)', () => {
  const SQL = readFileSync(TRIGGER_SQL, 'utf8');
  const SQL_MIN = SQL.toLowerCase();

  test('la función nueva apunta los puntos de uso al global, sin clonar formularios ni ítems', () => {
    expect(SQL).toContain('CREATE OR REPLACE FUNCTION core.configuracion_inicial_empresa_trg()');
    expect(SQL_MIN).toMatch(/insert into core\.tablas \(tabla, valor, descripcion, empr_id\)/);
    expect(SQL).toContain("'configuraciones'");
    expect(SQL).toContain('p.clave');
    expect(SQL).toContain('p.form_id_alta::text');
    expect(SQL).toContain('seg.formularios_puntos_uso p');
    expect(SQL).toContain('f.empr_id is null');
    expect(SQL).toContain("coalesce(f.eliminado, 0) <> 1");
    expect(SQL).toContain("coalesce(f.estado, 'publicado') = 'publicado'");
    expect(SQL).toContain('new.empr_id');

    expect(SQL_MIN).not.toMatch(/\binsert\s+into\s+frm\.formularios\b/);
    expect(SQL_MIN).not.toMatch(/\binsert\s+into\s+frm\.items\b/);
    expect(SQL_MIN).not.toMatch(/\bfrom\s+frm\.items\b/);
    expect(SQL_MIN).not.toContain("'formulario_entrega_materiales'");
  });

  test('conserva los demás bloques del alta y el aviso CONFINICEMP', () => {
    expect(SQL).toContain("'PROCESO-STANDAR'");
    expect(SQL).toContain("'unidades_medida'");
    expect(SQL).toContain('error generando menu de Mantenimiento');
    expect(SQL).toContain('CONFINICEMP: error apuntando formularios globales al alta');
    expect(SQL).toContain('exception');
  });
});

test.describe('@adm @ADM-UC-292 Pase mínimo de la 9000 (contrato)', () => {
  const PASE = readFileSync(PASE_SQL, 'utf8');
  const PASE_MIN = PASE.toLowerCase();
  const ROLLBACK = readFileSync(ROLLBACK_SQL, 'utf8');

  test('pasa a global solo "Entrega Materiales" de la 9000 y lo marca como Global al alta', () => {
    expect(PASE).toContain('f.empr_id = 9000');
    expect(PASE).toContain("f.nombre = 'Entrega Materiales'");
    expect(PASE_MIN).toContain('order by f.form_id desc');
    expect(PASE_MIN).toMatch(/update\s+frm\.formularios\s+set\s+empr_id\s*=\s*null/);
    expect(PASE.trim().toLowerCase()).toMatch(/estado\s*=\s*'publicado'/);
    expect(PASE_MIN).toMatch(/update\s+seg\.formularios_puntos_uso\s+set\s+form_id_alta\s*=\s*v_form_id/);
    expect(PASE).toContain("clave = 'formulario_entrega_materiales'");
    expect(PASE_MIN).not.toMatch(/\b(insert|delete)\b/);
    expect(PASE_MIN).not.toMatch(/\bupdate\s+(frm\.items|core\.tablas|frm\.instancias_formularios)\b/);
  });

  test('es repetible e informa', () => {
    expect(PASE).toContain('form_id_alta IS NOT NULL');
    expect(PASE).toContain('Nada que hacer');
    expect(PASE).toContain('pase mínimo aplicado');
  });

  test('la vuelta atrás devuelve la fila a la 9000 y vacía el form_id_alta', () => {
    expect(ROLLBACK.trim().toLowerCase()).toMatch(/set\s+empr_id\s*=\s*9000/);
    expect(ROLLBACK.trim().toLowerCase()).toMatch(/set\s+form_id_alta\s*=\s*null/);
    expect(ROLLBACK).toContain("clave = 'formulario_entrega_materiales'");
    expect(ROLLBACK).toContain("nombre = 'Entrega Materiales'");
  });
});

// ── Pruebas funcionales ──────────────────────────────────────────────────────

test.describe('@adm @ADM-UC-290 @ADM-UC-291 @ADM-UC-292 @REQ-017 Formularios globales en Tools', () => {
  test('@smoke preparación: formularios P-9, P-10, P-1, G-1..G-4 con sello de la corrida', async ({
    paginaEmpresa1,
    paginaEmpresa2,
    browser,
  }) => {
    test.setTimeout(240_000);

    const portal1 = new FormulariosAdmPage(paginaEmpresa1);
    p9Id = await portal1.crearFormulario(P9, 'publicado', false);
    p10Id = await portal1.crearFormulario(P10, 'borrador', false);

    const portal2 = new FormulariosAdmPage(paginaEmpresa2);
    p1Id = await portal2.crearFormulario(P1, 'publicado', false);
    expect(p1Id).not.toBe(p9Id);

    const superPage = await sesionSuperusuario(browser);
    try {
      const consola = new FormulariosAdmPage(superPage);
      g1Id = await consola.crearFormulario(G1, 'publicado', true);
      g2Id = await consola.crearFormulario(G2, 'publicado', true);
      g3Id = await consola.crearFormulario(G3, 'borrador', true);
      g4Id = await consola.crearFormulario(G4, 'publicado', true);
      await consola.inactivarGlobal(g4Id);
    } finally {
      await superPage.context().close();
    }

    expect(p9Id).toBeGreaterThan(0);
    expect(p10Id).toBeGreaterThan(0);
    expect(p1Id).toBeGreaterThan(0);
    expect(g1Id).toBeGreaterThan(0);
    expect(g2Id).toBeGreaterThan(0);
    expect(g3Id).toBeGreaterThan(0);
    expect(g4Id).toBeGreaterThan(0);
  });

  test('ADM-UC-291 el alta de Nueva SA apunta al global de entrega y no copia formularios', async ({ browser }) => {
    test.setTimeout(300_000);

    const superPage = await sesionSuperusuario(browser);
    let consola: FormulariosAdmPage;
    let entregaId: number;
    try {
      consola = new FormulariosAdmPage(superPage);
      entregaId = await consola.globalIdPorNombre('Entrega Materiales');
      const empresas = new ConsolaEmpresasPage(superPage);
      await empresas.crearEmpresa({
        nombre: NUEVA_SA,
        cuit: `30-${SELLO}${SELLO.slice(0, 2)}-9`,
        administrador: `admin-${SELLO}@doctest-empresa.com`,
        dominio: DOMINIO_NUEVA,
      });
    } finally {
      await superPage.context().close();
    }

    const nuevaPage = await loginSuperEnEmpresa(browser, NUEVA_SA);
    try {
      const portal = new FormulariosAdmPage(nuevaPage);

      const entrega = await portal.usoDeEmpresa('formulario_entrega_materiales');
      expect(entrega.valor, 'la entrega de materiales tiene que apuntar al global').toBe(String(entregaId));
      expect(entrega.texto).toContain('Entrega Materiales');

      const checklist = await portal.usoDeEmpresa('formulario_checklist_herramientas');
      expect(checklist.valor, 'un punto sin Global al alta queda sin formulario').toBe('0');

      await portal.abrirPortalListado();
      await expect(
        nuevaPage.locator('[data-testid="adm-formularios-propios"]'),
        'la empresa nueva no tiene que tener ningún formulario copiado',
      ).toHaveCount(0);

    } finally {
      await cerrarRequisitos(nuevaPage);
    }

    // ADM-UC-291: un responsable de almacén de Nueva SA (no el superusuario, que
    // lee la configuración sin empresa) abre la entrega directa y ve el global.
    const claveRoles = process.env.DOCTEST_PASSWORD_ROLES || '12345';
    const contextoAlmacen = await browser.newContext({ ignoreHTTPSErrors: true });
    const almacen = await contextoAlmacen.newPage();
    try {
      const login = new LoginPage(almacen);
      await login.abrir(requerirUrlDeApp('dnato'));
      await login.ingresar({ email: `almacen@${DOMINIO_NUEVA}`, password: claveRoles, empresa: NUEVA_SA });
      const directa = new EntregaDirectaPage(almacen);
      await directa.abrir();
      expect(await directa.formIdConfigurado(), 'la entrega directa dibuja el global').toBe(String(entregaId));
      await directa.esperarCamposDibujados();
    } finally {
      await contextoAlmacen.close();
    }
  });

  test('ADM-UC-290 los combos de tarea, subtarea y etapa muestran propios y globales publicados', async ({
    browser,
  }, testInfo) => {
    test.setTimeout(240_000);
    const page = await paginaDeRol(browser, 'planificador');
    try {
      const tst = new TareasEstandarPage(page);
      await tst.abrir('tareasEstandar', testInfo);

      const opcionesAlta = await tst.opcionesFormularioAlta();
      verificarCombo(opcionesAlta, [P9], [G1, G2], [P10, G3, G4, P1]);

      await tst.abrir('tareasEstandar', testInfo);
      const datos: DatosTareaEstandar = {
        nombre: TAREA,
        descripcion: 'DocTest REQ-017',
        duracion: '01:00',
        formId: String(g1Id),
      };
      await tst.crearTareaOk(datos);
      const guardada = await tst.datosTarea(TAREA);
      expect(guardada?.form_id, 'la tarea tiene que guardar el global elegido').toBe(String(g1Id));

      await tst.abrir('tareasEstandar', testInfo);
      await tst.abrirSubtareas(TAREA);
      const opcionesSubtarea = await tst.opcionesFormularioSubtareas();
      verificarCombo(opcionesSubtarea, [P9], [G1, G2], [P10, G3, G4, P1]);
      await tst.cerrarSubtareas();

      const etapa = new EtapaAbmPage(page);
      await etapa.abrir(testInfo);
      const opcionesEtapa = await etapa.opcionesFormulario();
      verificarCombo(opcionesEtapa, [P9], [G1, G2], [P10, G3, G4, P1]);
    } finally {
      await cerrarRequisitos(page);
    }
  });

  test('ADM-290 una empresa sin formularios propios ve solo los globales publicados', async ({ browser }, testInfo) => {
    const page = await loginSuperEnEmpresa(browser, NUEVA_SA);
    try {
      const tst = new TareasEstandarPage(page);
      await tst.abrir('tareasEstandar', testInfo);
      const opciones = await tst.opcionesFormularioAlta();

      expect(opciones.length).toBeGreaterThanOrEqual(2);
      for (const opcion of opciones) {
        expect(opcion.texto.endsWith(' (global)'), `"${opcion.texto}" no es global`).toBe(true);
      }
      const textos = opciones.map((o) => o.texto);
      expect(textos).toContain(`${G1} (global)`);
      expect(textos).toContain(`${G2} (global)`);
      expect(textos).not.toContain(`${G3} (global)`);
      expect(textos).not.toContain(`${G4} (global)`);
      expect(textos).not.toContain(P9);
    } finally {
      await cerrarRequisitos(page);
    }
  });

  test('ADM-UC-292 "Entrega Materiales" queda global publicado y como Global al alta; el administrador no lo edita', async ({
    paginaEmpresa1,
    browser,
  }) => {
    const superPage = await sesionSuperusuario(browser);
    let entregaId = 0;
    try {
      const consola = new FormulariosAdmPage(superPage);
      await consola.abrirConsolaListado();
      const fila = await consola.globalEnConsola('Entrega Materiales');
      await expect(fila, 'falta el global "Entrega Materiales" (pase mínimo de la 9000)').toBeVisible();
      await expect(fila).toContainText('Publicado');
      entregaId = Number((await fila.getAttribute('data-form-id')) || 0);
      expect(entregaId).toBeGreaterThan(0);

      const punto = await consola.globalAlAltaDePunto('formulario_entrega_materiales');
      expect(punto.valor).toBe(String(entregaId));
      expect(punto.texto).toContain('Entrega Materiales');
    } finally {
      await superPage.context().close();
    }

    const portal = new FormulariosAdmPage(paginaEmpresa1);
    await portal.abrirPortalListado();
    const global = portal.globalDisponible(entregaId);
    await expect(global).toBeVisible();
    await expect(global).toContainText('Vista previa');
    await expect(global).toContainText('Usar como base');
    await expect(global.getByRole('link', { name: 'Editar' })).toHaveCount(0);
    await expect(global.getByRole('button', { name: 'Editar' })).toHaveCount(0);
  });

  test('ADM-UC-291 un global al alta no publicado no se usa al dar de alta Otra SA', async ({ browser }) => {
    test.setTimeout(300_000);
    const superPage = await sesionSuperusuario(browser);
    try {
      const consola = new FormulariosAdmPage(superPage);
      await consola.abrirPuntosDeUso();
      if ((await (await consola.filaPuntoDeUso(PUNTO_REQ017)).count()) === 0) {
        await consola.crearPuntoDeUso({
          clave: PUNTO_REQ017,
          pantalla: 'Prueba REQ-017',
          modulo: 'Tools',
          formIdAlta: g2Id,
        });
      } else {
        await consola.asignarGlobalAlAlta(PUNTO_REQ017, g2Id);
      }
      await consola.asignarGlobalAlAlta(PUNTO_REQ017, g2Id);
      await consola.inactivarGlobal(g2Id);
      try {
        const empresas = new ConsolaEmpresasPage(superPage);
        await empresas.crearEmpresa({
          nombre: OTRA_SA,
          cuit: `30-${SELLO.slice(0, 8)}-8`,
          administrador: `admin-${SELLO}@otra-${SELLO}.com`,
          dominio: DOMINIO_OTRA,
        });

        const otraPage = await loginSuperEnEmpresa(browser, OTRA_SA);
        try {
          const portal = new FormulariosAdmPage(otraPage);
          const uso = await portal.usoDeEmpresa(PUNTO_REQ017);
          expect(uso.valor, 'el global inactivo no se tiene que usar al alta').toBe('0');
        } finally {
          await cerrarRequisitos(otraPage);
        }
      } finally {
        await consola.activarGlobal(g2Id);
        await consola.asignarGlobalAlAlta(PUNTO_REQ017, 0);
      }
    } finally {
      await superPage.context().close();
    }
  });

  test('ADM-UC-291 el punto de pañol también se configura si tiene Global al alta', async ({ browser }) => {
    test.setTimeout(300_000);
    const superPage = await sesionSuperusuario(browser);
    let original = '0';
    try {
      const consola = new FormulariosAdmPage(superPage);
      original = (await consola.globalAlAltaDePunto('formulario_salida_herramientas')).valor;
      await consola.asignarGlobalAlAlta('formulario_salida_herramientas', g1Id);
      try {
        const empresas = new ConsolaEmpresasPage(superPage);
        await empresas.crearEmpresa({
          nombre: TERCERA_SA,
          cuit: `30-${SELLO.slice(0, 8)}-7`,
          administrador: `admin-${SELLO}@tercera-${SELLO}.com`,
          dominio: DOMINIO_TERCERA,
        });

        const terceraPage = await loginSuperEnEmpresa(browser, TERCERA_SA);
        try {
          const portal = new FormulariosAdmPage(terceraPage);
          const salida = await portal.usoDeEmpresa('formulario_salida_herramientas');
          expect(salida.valor, 'la salida de pañol tiene que apuntar al global elegido').toBe(String(g1Id));
          expect(salida.texto).toContain(`${G1} (global)`);
        } finally {
          await cerrarRequisitos(terceraPage);
        }
      } finally {
        await consola.asignarGlobalAlAlta('formulario_salida_herramientas', Number(original));
      }
    } finally {
      await superPage.context().close();
    }
  });
});
