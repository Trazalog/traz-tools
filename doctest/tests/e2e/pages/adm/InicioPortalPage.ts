/**
 * Portal → Inicio de la empresa — módulo Administración (`traz-comp-adm`).
 *
 * REQ-013, pantalla construida en la Tarea 9 (ADM-UC-215 y ADM-UC-216):
 * saludo, tres tarjetas (Plan, Lugares, IA), pedido pendiente, avisos y accesos.
 *
 * Maqueta: doc/v3/dnato/mockups/inicio-admin.html.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

/** URL del Inicio del Portal, con una query opcional. */
export function urlInicioPortal(query = ''): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');

  return `${base}/traz-comp-adm/portal${query}`;
}

export class InicioPortalPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-portal"]');
  }

  get saludo(): Locator {
    return this.page.locator('[data-testid="adm-portal-saludo"]');
  }

  /** "Lo que tenés que controlar de <empresa>…". */
  get explicacion(): Locator {
    return this.page.locator('[data-testid="adm-inicio"]');
  }

  get tablero(): Locator {
    return this.page.locator('[data-testid="adm-inicio-tablero"]');
  }

  get invitar(): Locator {
    return this.page.locator('[data-testid="adm-inicio-invitar"]');
  }

  get plan(): Locator {
    return this.page.locator('[data-testid="adm-inicio-plan"]');
  }

  get verPlanes(): Locator {
    return this.page.locator('[data-testid="adm-inicio-ver-planes"]');
  }

  get pedido(): Locator {
    return this.page.locator('[data-testid="adm-inicio-pedido"]');
  }

  get lugares(): Locator {
    return this.page.locator('[data-testid="adm-inicio-lugares"]');
  }

  get ia(): Locator {
    return this.page.locator('[data-testid="adm-inicio-ia"]');
  }

  get avisos(): Locator {
    return this.page.locator('[data-testid="adm-inicio-avisos"]');
  }

  get listaAvisos(): Locator {
    return this.page.locator('[data-testid="adm-inicio-aviso"]');
  }

  get sinAvisos(): Locator {
    return this.page.locator('[data-testid="adm-inicio-sin-avisos"]');
  }

  get error(): Locator {
    return this.page.locator('[data-testid="adm-inicio-error"]');
  }

  get accesos(): Locator {
    return this.page.locator('[data-testid="adm-inicio-accesos"]');
  }

  get sinPermiso(): Locator {
    return this.page.locator('[data-testid="adm-sin-permiso"]');
  }

  /** Un acceso por sección: `usuarios`, `menus`, `funcionalidades`, `actividad`. */
  acceso(seccion: string): Locator {
    return this.page.locator(`[data-testid="adm-inicio-acceso-${seccion}"]`);
  }

  /** Abre el Inicio con una query opcional. */
  async abrir(query = ''): Promise<void> {
    await this.page.goto(urlInicioPortal(query));
  }

  /** Tipo de un aviso (`data-tipo`). */
  async tipoDeAviso(aviso: Locator): Promise<string> {
    return (await aviso.getAttribute('data-tipo')) ?? '';
  }
}
