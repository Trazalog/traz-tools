/**
 * Consola → Auditoría y uso — módulo Administración (`traz-comp-adm`).
 *
 * REQ-013, pantalla construida en la Tarea 7: dos pestañas (Auditoría y Uso),
 * filtros en el servidor, paginado y exportación CSV.
 *
 * Maqueta: doc/v3/dnato/mockups/consola-auditoria.html.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

/** URL de Auditoría y uso, con una query opcional (por ejemplo `?tab=uso`). */
export function urlAuditoriaYuso(query = ''): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');

  return `${base}/traz-comp-adm/consola/auditoria${query}`;
}

export class AuditoriaConsolaPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-auditoria"]');
  }

  get titulo(): Locator {
    return this.page.locator('h1', { hasText: 'Auditoría y uso' });
  }

  get menuAuditoria(): Locator {
    return this.page.locator('[data-testid="adm-consola-menu-auditoria"]');
  }

  get tabAuditoria(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-tab-auditoria"]');
  }

  get tabUso(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-tab-uso"]');
  }

  get exportar(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-exportar"]');
  }

  get llegaste(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-llegaste"]');
  }

  get quitarFiltro(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-quitar-filtro"]');
  }

  get filtroEmpresa(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-filtro-empresa"]');
  }

  get filtroAccion(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-filtro-accion"]');
  }

  get filtroPersona(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-filtro-persona"]');
  }

  get filtroDesde(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-filtro-desde"]');
  }

  get filtroHasta(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-filtro-hasta"]');
  }

  get tabla(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-tabla"]');
  }

  get filas(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-fila"]');
  }

  get pie(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-pie"]');
  }

  get paginas(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-paginas"]');
  }

  get vacio(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-vacio"]');
  }

  get error(): Locator {
    return this.page.locator('[data-testid="adm-auditoria-error"]');
  }

  get uso(): Locator {
    return this.page.locator('[data-testid="adm-uso"]');
  }

  get usoMes(): Locator {
    return this.page.locator('[data-testid="adm-uso-mes"]');
  }

  get usoTabla(): Locator {
    return this.page.locator('[data-testid="adm-uso-tabla"]');
  }

  get usoFilas(): Locator {
    return this.page.locator('[data-testid="adm-uso-tabla"] tbody tr[data-empresa]');
  }

  get usoError(): Locator {
    return this.page.locator('[data-testid="adm-uso-error"]');
  }

  /** Abre la pantalla con una query opcional. */
  async abrir(query = ''): Promise<void> {
    await this.page.goto(urlAuditoriaYuso(query));
  }

  /** Aplica los filtros y espera la recarga. */
  async filtrar(): Promise<void> {
    await this.page.locator('[data-testid="adm-auditoria-filtros"] button[type="submit"]').click();
    await this.page.waitForLoadState('domcontentloaded');
  }

  /**
   * Filtra por empresa. El `<select>` se envía solo al cambiar, así que se espera
   * la recarga del listado después de elegir la opción.
   */
  async filtrarPorEmpresa(nombre: string): Promise<void> {
    await this.filtroEmpresa.selectOption({ label: nombre });
    // El formulario es GET: esperar el parámetro evita leer la tabla vieja.
    await this.page.waitForURL((url) => url.searchParams.has('empresa'));
  }
}
