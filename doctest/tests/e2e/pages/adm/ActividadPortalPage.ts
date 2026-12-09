/**
 * Portal → Actividad de la empresa — módulo Administración (`traz-comp-adm`).
 *
 * REQ-013, pantalla construida en la Tarea 8: la auditoría de la empresa de la
 * sesión, con textos en lenguaje de usuario, filtros, paginado y CSV.
 *
 * Maqueta: doc/v3/dnato/mockups/empresa-auditoria.html.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

/** URL de Actividad del Portal, con una query opcional. */
export function urlActividadPortal(query = ''): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');

  return `${base}/traz-comp-adm/portal/actividad${query}`;
}

export class ActividadPortalPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-actividad"]');
  }

  get titulo(): Locator {
    return this.page.locator('h1', { hasText: 'Actividad' });
  }

  /** "Quién hizo qué en <empresa>…". */
  get descripcion(): Locator {
    return this.page.locator('.page-head .sub');
  }

  get exportar(): Locator {
    return this.page.locator('[data-testid="adm-actividad-exportar"]');
  }

  get menuActividad(): Locator {
    return this.page.locator('[data-testid="adm-portal-menu-actividad"]');
  }

  get filtroAcciones(): Locator {
    return this.page.locator('[data-testid="adm-actividad-filtro-acciones"]');
  }

  get filtroDesde(): Locator {
    return this.page.locator('[data-testid="adm-actividad-filtro-desde"]');
  }

  get filtroHasta(): Locator {
    return this.page.locator('[data-testid="adm-actividad-filtro-hasta"]');
  }

  get tabla(): Locator {
    return this.page.locator('[data-testid="adm-actividad-tabla"]');
  }

  get filas(): Locator {
    return this.page.locator('[data-testid="adm-actividad-fila"]');
  }

  get pie(): Locator {
    return this.page.locator('[data-testid="adm-actividad-pie"]');
  }

  get paginas(): Locator {
    return this.page.locator('[data-testid="adm-actividad-paginas"]');
  }

  get vacio(): Locator {
    return this.page.locator('[data-testid="adm-actividad-vacio"]');
  }

  get error(): Locator {
    return this.page.locator('[data-testid="adm-actividad-error"]');
  }

  get sinPermiso(): Locator {
    return this.page.locator('[data-testid="adm-sin-permiso"]');
  }

  /** Abre la pantalla con una query opcional. */
  async abrir(query = ''): Promise<void> {
    await this.page.goto(urlActividadPortal(query));
  }

  /** Elige un filtro de acciones y espera la recarga con ese parámetro. */
  async filtrarPor(filtro: string): Promise<void> {
    await Promise.all([
      this.page.waitForURL((u) => u.searchParams.get('filtro') === filtro),
      this.filtroAcciones.selectOption(filtro),
    ]);
  }

  /** Texto de la columna "Qué hizo" de una fila. */
  async textoDeFila(fila: Locator): Promise<string> {
    return (await fila.locator('td:nth-child(3)').innerText()).trim();
  }
}
