/**
 * Portal → Uso de IA (REQ-011, ADM-UC-172).
 *
 * Los localizadores viven acá; los specs no usan selectores.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

/** URL de Uso de IA, con una ruta o query opcional. */
export function urlUsoIa(sufijo = ''): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');

  return `${base}/traz-comp-adm/portal/uso_ia${sufijo}`;
}

export class UsoIaPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia"]');
  }

  get menu(): Locator {
    return this.page.locator('[data-testid="adm-portal-menu-uso-ia"]');
  }

  get tarjeta(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-tarjeta"]');
  }

  get exportar(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-exportar"]');
  }

  get porDia(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-por-dia"]');
  }

  get porPersona(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-por-persona"]');
  }

  get porHerramienta(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-por-herramienta"]');
  }

  get periodos(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-periodos"]');
  }

  get mensajeAgente(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-mensaje-agente"]');
  }

  get pedirPlan(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-pedir-plan"]');
  }

  get error(): Locator {
    return this.page.locator('[data-testid="adm-uso-ia-error"]');
  }

  async abrir(sufijo = ''): Promise<void> {
    await this.page.goto(urlUsoIa(sufijo));
  }
}
