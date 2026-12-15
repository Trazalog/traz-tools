/**
 * Portal → Cargas masivas — módulo Administración (`traz-comp-adm`).
 *
 * REQ-014, pantalla de la Tarea 8: catálogo de entidades, plantilla, archivo,
 * aviso del tope de usuarios, historial y resultado.
 *
 * Maqueta: doc/v3/dnato/mockups/empresa-cargas.html.
 */

import {
  type APIResponse,
  type Download,
  type Locator,
  type Page,
  type Response,
} from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

/** URL de Cargas masivas, con una query opcional. */
export function urlCargas(query = ''): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');

  return `${base}/traz-comp-adm/portal/cargas${query}`;
}

/** URL del procesamiento de una planilla (POST con el código de seguridad). */
export function urlCargaProcesar(): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');

  return `${base}/traz-comp-adm/portal/carga_procesar`;
}

export class CargasPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-cargas"]');
  }

  get titulo(): Locator {
    return this.page.locator('h1', { hasText: 'Cargas masivas' });
  }

  get descripcion(): Locator {
    return this.page.locator('.page-head .sub');
  }

  get menuCargas(): Locator {
    return this.page.locator('[data-testid="adm-portal-menu-cargas"]');
  }

  get entidad(): Locator {
    return this.page.locator('[data-testid="adm-cargas-entidad"]');
  }

  get plantilla(): Locator {
    return this.page.locator('[data-testid="adm-cargas-plantilla"]');
  }

  get archivo(): Locator {
    return this.page.locator('[data-testid="adm-cargas-archivo"]');
  }

  get avisoTope(): Locator {
    return this.page.locator('[data-testid="adm-cargas-aviso-tope"]');
  }

  get procesar(): Locator {
    return this.page.locator('[data-testid="adm-cargas-procesar"]');
  }

  get historial(): Locator {
    return this.page.locator('[data-testid="adm-cargas-historial"]');
  }

  get filasHistorial(): Locator {
    return this.page.locator('[data-testid^="adm-carga-"]').filter({
      has: this.page.locator('td'),
    });
  }

  get historialVacio(): Locator {
    return this.page.locator('[data-testid="adm-cargas-historial-vacio"]');
  }

  get resultado(): Locator {
    return this.page.locator('[data-testid="adm-cargas-resultado"]');
  }

  get filasResultado(): Locator {
    return this.page.locator('[data-testid="adm-cargas-resultado-fila"]');
  }

  get exportarResultado(): Locator {
    return this.page.locator('[data-testid="adm-cargas-resultado-exportar"]');
  }

  /** La franja de aviso general de la pantalla (error u ok). */
  get aviso(): Locator {
    return this.page.locator('[data-testid="adm-cargas-error"], [data-testid="adm-cargas-ok"]');
  }

  get error(): Locator {
    return this.page.locator('[data-testid="adm-cargas-error"]');
  }

  get ok(): Locator {
    return this.page.locator('[data-testid="adm-cargas-ok"]');
  }

  get sinPermiso(): Locator {
    return this.page.locator('[data-testid="adm-sin-permiso"]');
  }

  /** Abre la pantalla con una query opcional. */
  async abrir(query = ''): Promise<Response | null> {
    return this.page.goto(urlCargas(query));
  }

  /** Código de seguridad de la sesión, tal como lo publica la página. */
  async token(): Promise<string> {
    return (await this.page.locator('meta[name="adm-token"]').getAttribute('content')) ?? '';
  }

  /**
   * Manda un envío (POST) al procesamiento con los campos indicados.
   *
   * Usa el contexto de la página, así que viaja con la sesión de esa persona.
   * Sin `followRedirects` se puede mirar el 302 y después abrir la pantalla
   * para leer el mensaje que dejó el controlador.
   */
  async enviar(
    campos: Record<string, string> = {},
    seguirRedireccion = true,
  ): Promise<APIResponse> {
    return this.page.request.post(urlCargaProcesar(), {
      form: campos,
      maxRedirects: seguirRedireccion ? 20 : 0,
    });
  }

  /** Elige una entidad del catálogo y espera el cambio de la plantilla. */
  async elegirEntidad(nombre: string): Promise<void> {
    await this.entidad.selectOption(nombre);
  }

  /** Adjunta una planilla al selector de archivo. */
  async adjuntar(ruta: string): Promise<void> {
    await this.archivo.setInputFiles(ruta);
  }

  /** Adjunta un archivo armado en memoria (por ejemplo, un .pdf de prueba). */
  async adjuntarContenido(
    nombre: string,
    contenido: string,
    mimeType = 'application/octet-stream',
  ): Promise<void> {
    await this.archivo.setInputFiles({
      name: nombre,
      mimeType,
      buffer: Buffer.from(contenido),
    });
  }

  /** Baja la plantilla de la entidad elegida y devuelve la descarga. */
  async descargarPlantilla(): Promise<Download> {
    const [descarga] = await Promise.all([
      this.page.waitForEvent('download'),
      this.plantilla.click(),
    ]);

    return descarga;
  }

  /** Toca "Procesar carga" y espera la recarga. */
  async procesarCarga(): Promise<void> {
    await Promise.all([
      this.page.waitForURL((u) => u.pathname.includes('/traz-comp-adm/portal/cargas')),
      this.procesar.click(),
    ]);
  }

  /** Abre una carga del historial. */
  async abrirCarga(cargaId: number): Promise<void> {
    await this.page.goto(urlCargas(`?carga=${cargaId}`));
  }
}
