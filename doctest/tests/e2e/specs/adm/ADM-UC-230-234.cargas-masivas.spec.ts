/**
 * Casos: ADM-UC-230, ADM-UC-231, ADM-UC-232, ADM-UC-233 y ADM-UC-234.
 * Catálogo: catalogo/adm/ADM-UC-230.yaml a ADM-UC-234.yaml
 *
 * Tarea 10 del plan REQ-014: la prueba FUNCIONAL de la pantalla Cargas masivas
 * contra la pila real (Apache + DataService + base), más los flujos alternativos
 * que se pueden verificar sin escribir datos.
 *
 * Reglas de la prueba:
 *   - Los datos llevan los prefijos de `datos_prueba` (ART-TEST- para artículos
 *     y cargaNN@doctest.invalid para usuarios) más un sello de tiempo de la
 *     corrida, para que dos corridas no choquen.
 *   - No se hace una carga válida que no se pueda deshacer sin necesidad: la
 *     carga de artículos válida se prueba en una corrida con el DataService
 *     desplegado, y las cargas de Usuarios/AssetPlanner quedan frenadas por los
 *     frenos del propio caso (tope, vínculo, filas pendientes).
 *   - Si el DataService nuevo no está desplegado, la pantalla muestra el aviso
 *     de catálogo y los flujos que dependen de él se saltean con el motivo. Es
 *     el mismo criterio que usaron las Tareas 8 y 9 mientras la pila no estaba
 *     completa; no se inventa una lista de entidades para que la prueba pase.
 *
 * Maqueta: doc/v3/dnato/mockups/empresa-cargas.html.
 */

import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { expect } from '@playwright/test';

import { test } from '../../fixtures/auth.ts';
import { sesionDeRol } from '../../fixtures/roles-alm.ts';
import { CargasPage, urlCargaProcesar } from '../../pages/adm/CargasPage.ts';

const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));
const GENERADOR_XLSX = `${RAIZ}/doctest/scripts/adm-uc-230-234-xlsx.php`;
const HARNESS_PANTALLA = `${RAIZ}/doctest/scripts/adm-uc-230-233-pantalla.php`;
const HARNESS_CONVERSION = `${RAIZ}/doctest/scripts/adm-uc-231-conversion.php`;
const HARNESS_USUARIOS = `${RAIZ}/doctest/scripts/adm-uc-233-carga-usuarios.php`;
const LIB_ASSET = `${RAIZ}/application/modules/traz-comp-adm/libraries/Carga_asset.php`;

/** Sello de la corrida: distinto en cada ejecución. */
const SELLO = new Date().toISOString().replace(/\D/g, '').slice(0, 14);
const PREFIJO_ARTICULO = `ART-TEST-${SELLO}`;

const COLUMNAS_ARTICULOS = ['Codigo', 'Descripcion', 'U. Medida', 'Tipo', 'Punto de Pedido'];

/** ¿La pantalla pudo leer el catálogo del DataService? */
async function catalogoDisponible(cargas: CargasPage): Promise<boolean> {
  const opciones = await cargas.entidad.locator('option').count();

  return opciones > 1;
}

/** Saltea el flujo cuando el DataService nuevo no está desplegado. */
async function requerirCatalogo(cargas: CargasPage): Promise<void> {
  if (!(await catalogoDisponible(cargas))) {
    test.skip(
      true,
      'El ADMDataService nuevo no está desplegado: la pantalla muestra el aviso de catálogo. ' +
        'La corrida real de este flujo queda para el ambiente con la pila completa.',
    );
  }
}

/** Arma un .xlsx real con las filas indicadas y devuelve su ruta temporal. */
function crearXlsx(filas: string[][]): string {
  const carpeta = mkdtempSync(join(tmpdir(), 'adm-uc-230-'));
  const ruta = join(carpeta, `planilla-${SELLO}.xlsx`);
  const php = process.env.PHP_BIN ?? 'php';
  const r = spawnSync(php, [GENERADOR_XLSX, ruta], {
    input: JSON.stringify({ filas, hoja: 'Hoja1' }),
    encoding: 'utf8',
    timeout: 30_000,
  });

  if (r.error && (r.error as NodeJS.ErrnoException).code === 'ENOENT') {
    rmSync(carpeta, { recursive: true, force: true });
    test.skip(true, 'PHP CLI no está disponible en esta máquina');
  }

  if (r.status !== 0) {
    rmSync(carpeta, { recursive: true, force: true });
    throw new Error(`No se pudo armar el .xlsx de prueba: ${r.stderr || r.stdout}`);
  }

  return ruta;
}

/** Filas de artículos con el prefijo y el sello de esta corrida. */
function filasArticulos(cantidad: number, desde = 1): string[][] {
  const filas: string[][] = [];

  for (let i = 0; i < cantidad; i += 1) {
    const numero = String(desde + i).padStart(4, '0');
    // Valores reales del catálogo de la empresa de prueba: "unidad" está en
    // core.tablas (unidades_medida) y "Materia prima" en 223-tipo_articulo.
    filas.push([`${PREFIJO_ARTICULO}-${numero}`, `Artículo de prueba ${numero}`, 'unidad', 'Materia prima', '0']);
  }

  return filas;
}

function limpiar(ruta: string): void {
  rmSync(dirname(ruta), { recursive: true, force: true });
}

/** Ejecuta un apoyo PHP y devuelve su JSON, o null si no hay PHP CLI. */
function correrHarness(script: string): Record<string, any> | null {
  const php = process.env.PHP_BIN ?? 'php';
  const r = spawnSync(php, ['-d', 'display_errors=stderr', script], {
    encoding: 'utf8',
    timeout: 60_000,
  });

  if (r.error && (r.error as NodeJS.ErrnoException).code === 'ENOENT') {
    return null;
  }

  if (r.status !== 0) {
    throw new Error(`El apoyo PHP ${script} falló (código ${r.status}): ${r.stderr || r.stdout}`);
  }

  return JSON.parse(r.stdout);
}

test.describe('@adm @ADM-UC-230 @ADM-UC-231 @ADM-UC-232 @ADM-UC-233 Flujo completo sin la pila', () => {
  test('la pantalla arma catálogo, historial y resultado con datos de la corrida', () => {
    const salida = correrHarness(HARNESS_PANTALLA);

    if (salida === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const html = String(salida.html ?? '');
    expect(html).toContain('data-testid="adm-cargas"');
    expect(html).toContain('Mantenimiento · Equipos (AssetPlanner)');
    expect(html).toContain('data-testid="adm-carga-12"');
    expect(html).toContain('Tope del plan: no hay lugar para carga3@doctest.invalid.');
    expect(salida.xlsx_ok).toBe(true);
    expect(salida.xlsx_encabezado).toEqual(['Correo', 'Nombre', 'Apellido', 'Rol']);
  });

  test('una entidad nueva del catálogo aparece sin cambiar el módulo', () => {
    const salida = correrHarness(HARNESS_PANTALLA);

    if (salida === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    expect(String(salida.html ?? '')).toContain('Etapas de Artículos');
  });

  test('la conversión real de la planilla y el paso de solicitantes funcionan', () => {
    const salida = correrHarness(HARNESS_CONVERSION);

    if (salida === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const c = salida.casos;

    expect(c.xlsx_ok).toBe(true);
    expect(c.pdf_mensaje).toBe(
      'Formato de archivo no válido. Solo se permiten archivos Excel (.xlsx, .xls)',
    );
    expect(c.xlsx_limpiado).toBe(true);
    expect(c.solicitantes.ok).toBe(true);
    expect(c.solicitantes.creadas).toBe(2);
  });

  test('AssetPlanner mapea el encabezado y arma el lote con el vínculo de la empresa', () => {
    const salida = correrHarness(HARNESS_PANTALLA);

    if (salida === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const asset = salida.asset as Record<string, any>;
    expect(asset.ok).toBe(true);
    expect(asset.filas_bien).toBe(2);
    expect(asset.empr_id_mysql).toBe(17);
    expect(asset.lote).toContain(String.fromCharCode(30));
  });

  test('la carga de usuarios válida invita, respeta el tope y compensa a mitad de camino', () => {
    const salida = correrHarness(HARNESS_USUARIOS);

    if (salida === null) {
      test.skip(true, 'PHP CLI no está disponible en esta máquina');
      return;
    }

    const casos = salida.casos as Record<string, any>;

    expect(casos.sin_tope.mensaje).toBe('Listo: se cargaron 4 filas.');
    expect(casos.tope.filas_bien).toBe(0);
    expect(casos.tope.filas_error).toBe(2);
    expect(casos.mitad.mensaje).toBe('No pudimos procesar la carga. Probá de nuevo en un rato.');
    expect(casos.mitad_correos).toBe(0);
  });
});

test.describe('@adm @ADM-UC-230 Elegir qué cargar y bajar la plantilla', () => {
  test('sin el servicio de entidades no hay lista de prueba y no se puede procesar', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();

    if (await catalogoDisponible(cargas)) {
      test.skip(true, 'El catálogo está desplegado: el caso sin servicio se prueba con el servicio detenido');
    }

    await expect(cargas.error).toContainText('No pudimos cargar las entidades. Probá de nuevo en un rato.');
    await expect(cargas.procesar).toBeDisabled();
    await expect(cargas.entidad.locator('option')).toHaveCount(1);
    await expect(cargas.entidad.locator('option').first()).toHaveText('Elegí una entidad');
    await expect(cargas.plantilla).toHaveAttribute('href', '#');
  });

  test('con el servicio arriba el catálogo sale de la base y suma Usuarios', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    const opciones = (await cargas.entidad.locator('option').allTextContents()).map((o) => o.trim());
    expect(opciones).toContain('Artículos');
    expect(opciones).toContain('Usuarios');

    // Las de Mantenimiento vienen marcadas con el motor en el nombre visible.
    const mantenimiento = opciones.filter((o) => /^Mantenimiento/.test(o));
    for (const opcion of mantenimiento) {
      expect(opcion).toContain('(AssetPlanner)');
    }
  });

  test('la plantilla cambia con la entidad elegida', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    await cargas.elegirEntidad('Usuarios');
    await expect(cargas.plantilla).toContainText('Descargar plantilla Usuarios.xlsx');
    await expect(cargas.plantilla).toHaveAttribute('href', /carga_plantilla\?entidad=Usuarios/);

    await cargas.elegirEntidad('Artículos');
    await expect(cargas.plantilla).toContainText('Descargar plantilla Artículos.xlsx');
  });

  test('la plantilla de Usuarios baja un .xlsx real', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    await cargas.elegirEntidad('Usuarios');
    const descarga = await cargas.descargarPlantilla();

    expect(descarga.suggestedFilename()).toMatch(/usuarios\.xlsx$/i);
    const ruta = await descarga.path();
    const bytes = readFileSync(ruta);
    expect(bytes.subarray(0, 2).toString('latin1')).toBe('PK');
    expect(bytes.length).toBeGreaterThan(1000);
  });
});

test.describe('@adm @ADM-UC-231 Cargar una planilla y ver el resultado en el historial', () => {
  test('sin entidad no se procesa nada', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();

    const respuesta = await cargas.enviar(
      { adm_token: await cargas.token(), entidad: '' },
      false,
    );

    expect([302, 303]).toContain(respuesta.status());
    await cargas.abrir();
    await expect(cargas.error.filter({ hasText: 'Elegí qué vas a cargar.' })).toBeVisible();
  });

  test('sin archivo avisa y no procesa', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    await cargas.elegirEntidad('Usuarios');
    await cargas.procesarCarga();

    await expect(cargas.error).toContainText('Elegí el archivo que vas a cargar.');
    await expect(cargas.resultado).toHaveCount(0);
  });

  test('un archivo que no es planilla se rechaza con el mensaje del requerimiento', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    await cargas.elegirEntidad('Usuarios');
    await cargas.adjuntarContenido('planilla.pdf', '%PDF-1.4\n', 'application/pdf');
    await cargas.procesarCarga();

    await expect(cargas.error).toContainText(
      'Formato de archivo no válido. Solo se permiten archivos Excel (.xlsx, .xls)',
    );
    await expect(cargas.resultado).toHaveCount(0);
  });

  test('una planilla válida carga las filas, deja el historial y abre el resultado', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    const ruta = crearXlsx([COLUMNAS_ARTICULOS, ...filasArticulos(120)]);

    try {
      await cargas.elegirEntidad('Artículos');
      await cargas.adjuntar(ruta);
      await cargas.procesarCarga();

      await expect(cargas.ok).toContainText('Listo: se cargaron 120 filas.');
      await expect(cargas.resultado).toBeVisible();

      const fila = cargas.filasHistorial.filter({ hasText: PREFIJO_ARTICULO }).first();
      await expect(fila).toBeVisible();
      await expect(fila).toContainText('Artículos');
      const cargaId = Number(await fila.getAttribute('data-carga-id'));
      expect(cargaId).toBeGreaterThan(0);

      // Al volver a entrar, la carga sigue y se abre el mismo resultado.
      await cargas.abrir(`?carga=${cargaId}`);
      await expect(cargas.resultado).toContainText('Resultado · Artículos');
      await expect(cargas.exportarResultado).toHaveAttribute('href', new RegExp(`carga=${cargaId}`));
    } finally {
      limpiar(ruta);
    }
  });

  test('si una fila tiene error no se carga ninguna y el resultado dice cuáles', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    // 120 filas buenas + 3 malas: código vacío, código repetido y unidad inexistente.
    const filas = [
      COLUMNAS_ARTICULOS,
      ...filasArticulos(120),
      ['', 'Sin código', 'unidad', 'Materia prima', '0'],
      [`${PREFIJO_ARTICULO}-0001`, 'Código repetido', 'unidad', 'Materia prima', '0'],
      [`${PREFIJO_ARTICULO}-0121`, 'Unidad inexistente', 'NO-EXISTE', 'Materia prima', '0'],
    ];
    const ruta = crearXlsx(filas);

    try {
      await cargas.elegirEntidad('Artículos');
      await cargas.adjuntar(ruta);
      await cargas.procesarCarga();

      await expect(cargas.error).toContainText(
        'No se cargó ninguna fila: 3 con error. Corregí la planilla y volvé a cargarla.',
      );
      await expect(cargas.resultado).toBeVisible();
      await expect(cargas.filasResultado).toHaveCount(3);

      const fila = cargas.filasHistorial.first();
      await expect(fila).toContainText('Artículos');
      await expect(fila).toContainText('0');
      await expect(fila).toContainText('3');

      const descarga = await Promise.all([
        paginaEmpresa1.waitForEvent('download'),
        cargas.exportarResultado.click(),
      ]).then(([d]) => d);
      expect(descarga.suggestedFilename()).toMatch(/^carga-\d+\.csv$/);
      const contenido = readFileSync(await descarga.path(), 'utf8');
      expect(contenido).toContain('Fila,Nivel,Mensaje');
    } finally {
      limpiar(ruta);
    }
  });

  test('el historial no se borra ni se deshace', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();

    await expect(cargas.historial.getByRole('button', { name: /borrar|eliminar|deshacer/i })).toHaveCount(0);
    await expect(cargas.historial.getByRole('link', { name: /borrar|eliminar|deshacer/i })).toHaveCount(0);
  });

  test('los datos van a la empresa de la sesión, no a la que manda el envío', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();

    // El controlador no lee `empr_id` del POST: la empresa sale de la sesión.
    const respuesta = await paginaEmpresa1.request.post(urlCargaProcesar(), {
      form: {
        adm_token: await cargas.token(),
        entidad: 'Usuarios',
        empr_id: '999999',
      },
      maxRedirects: 0,
    });

    expect([302, 303]).toContain(respuesta.status());
    expect(respuesta.headers()['location']).not.toContain('999999');
  });

  test('solo se ve el historial de la empresa de la sesión', async ({ browser, paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    if (!(await catalogoDisponible(cargas))) {
      test.skip(true, 'El ADMDataService nuevo no está desplegado: no hay historial que aislar');
    }

    const pagina2 = await sesionDeRol(browser, 'almacen');
    try {
      const cargas2 = new CargasPage(pagina2);
      await cargas2.abrir();

      // Si la segunda empresa no es administradora no entra; si entra, no ve las cargas de la primera.
      if ((await cargas2.sinPermiso.count()) > 0) {
        await expect(cargas2.sinPermiso).toContainText('No tenés permiso para entrar a esta pantalla.');
      } else {
        await expect(cargas2.filasHistorial.filter({ hasText: PREFIJO_ARTICULO })).toHaveCount(0);
      }
    } finally {
      await pagina2.context().close();
    }
  });
});

test.describe('@adm @ADM-UC-232 Cargar una planilla en Mantenimiento', () => {
  test('los dos frenos de AssetPlanner tienen el mensaje del requerimiento', () => {
    const codigo = readFileSync(LIB_ASSET, 'utf8').replace(/\s+/g, ' ');

    expect(codigo).toContain('Tu empresa no está vinculada con Mantenimiento');
    expect(codigo).toContain('Pedile a soporte que complete el vínculo.');
    expect(codigo).toContain('Quedaron ');
    expect(codigo).toContain('filas sin procesar de una carga anterior');
    expect(codigo).toContain('Pedile a soporte que las revise antes de volver a cargar.');
  });

  test('el procedimiento sale del catálogo y nunca de un campo del envío', () => {
    const codigo = readFileSync(LIB_ASSET, 'utf8').toLowerCase();

    expect(codigo).not.toContain("input->post('procedimiento')");
    expect(codigo).not.toContain("input->get('procedimiento')");
    expect(codigo).toContain('empr_id_mysql');
  });

  test('las entidades de Mantenimiento se ofrecen marcadas (AssetPlanner)', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    const opciones = (await cargas.entidad.locator('option').allTextContents()).map((o) => o.trim());
    const equipos = opciones.find((o) => /Mantenimiento.*Equipos/.test(o));

    expect(equipos, 'el catálogo tiene que ofrecer Mantenimiento · Equipos').toBeTruthy();
    expect(equipos).toContain('(AssetPlanner)');
  });

  test('elegir Mantenimiento cambia la plantilla y no expone el procedimiento', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    const opciones = await cargas.entidad.locator('option').allTextContents();
    const equipos = opciones.map((o) => o.trim()).find((o) => /Mantenimiento.*Equipos/.test(o));
    if (!equipos) {
      test.skip(true, 'El catálogo de este ambiente no tiene Mantenimiento · Equipos');
      return;
    }

    await cargas.elegirEntidad(equipos);
    await expect(cargas.plantilla).toContainText(/Mantenimiento.*Equipos\.xlsx/);
    await expect(cargas.raiz).not.toContainText('bulkload_');
    await expect(cargas.raiz).not.toContainText('stored_procedure');
  });
});

test.describe('@adm @ADM-UC-233 Cargar usuarios sin pasar el tope del plan', () => {
  test('el aviso del tope aparece solo con Usuarios', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    await cargas.elegirEntidad('Artículos');
    // El aviso se dibuja una sola vez (con tope del plan) y queda oculto
    // hasta que la entidad elegida es Usuarios.
    await expect(cargas.avisoTope).toBeHidden();

    await cargas.elegirEntidad('Usuarios');
    const aviso = cargas.avisoTope;
    if ((await aviso.count()) > 0) {
      await expect(aviso).toBeVisible();
      await expect(aviso).toContainText('si no entran todos, no se carga ninguno.');
    }
  });

  test('la planilla de Usuarios se descarga con Correo, Nombre, Apellido y Rol', async ({
    paginaEmpresa1,
  }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    await cargas.elegirEntidad('Usuarios');
    const descarga = await cargas.descargarPlantilla();
    const bytes = readFileSync(await descarga.path());

    expect(descarga.suggestedFilename()).toMatch(/usuarios\.xlsx$/i);
    expect(bytes.subarray(0, 2).toString('latin1')).toBe('PK');
  });
});

test.describe('@adm @ADM-UC-234 Rechazar una carga con un procedimiento que no está en el catálogo', () => {
  test('una persona que no es administradora no entra', async ({ browser }) => {
    const pagina = await sesionDeRol(browser, 'almacen');
    const cargas = new CargasPage(pagina);

    try {
      const respuesta = await cargas.abrir();

      expect(respuesta?.status()).toBe(403);
      await expect(cargas.sinPermiso).toContainText('No tenés permiso para entrar a esta pantalla.');
      await expect(cargas.raiz).toHaveCount(0);
    } finally {
      await pagina.context().close();
    }
  });

  test('sin el código de seguridad no se procesa nada', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();

    const respuesta = await paginaEmpresa1.request.post(urlCargaProcesar(), {
      form: { entidad: 'Usuarios' },
    });

    expect(respuesta.status()).toBe(403);
    const cuerpo = await respuesta.text();
    expect(cuerpo).toContain('La página venció. Volvé a cargarla e intentá de nuevo.');
    expect(cuerpo).toContain('adm-envio-rechazado');
  });

  test('un procedimiento inventado se rechaza sin ejecutar nada', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    const filasAntes = await cargas.filasHistorial.count();
    const respuesta = await cargas.enviar(
      { adm_token: await cargas.token(), entidad: 'sta.cualquier_cosa' },
      false,
    );

    // El envío es POST: el controlador responde 303 (redirección después del envío).
    expect([302, 303]).toContain(respuesta.status());
    await cargas.abrir();
    await expect(cargas.error).toContainText('Esa entidad no se puede cargar.');
    expect(await cargas.filasHistorial.count()).toBe(filasAntes);
    await expect(cargas.ok).toHaveCount(0);
  });

  test('el campo procedimiento del envío se ignora', async ({ paginaEmpresa1 }) => {
    const cargas = new CargasPage(paginaEmpresa1);
    await cargas.abrir();
    await requerirCatalogo(cargas);

    // Con una entidad válida y sin archivo: si el módulo aceptara el procedimiento,
    // el mensaje sería otro. Tiene que caer en la validación normal del archivo.
    const respuesta = await cargas.enviar(
      {
        adm_token: await cargas.token(),
        entidad: 'Usuarios',
        procedimiento: 'sta.ejecutar_carga_masiva',
      },
      false,
    );

    // El envío es POST: el controlador responde 303 (redirección después del envío).
    expect([302, 303]).toContain(respuesta.status());
    await cargas.abrir();
    await expect(cargas.error).toContainText('Elegí el archivo que vas a cargar.');
    await expect(cargas.error).not.toContainText('sta.ejecutar_carga_masiva');
  });
});
