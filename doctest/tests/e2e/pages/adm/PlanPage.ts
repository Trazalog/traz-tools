/**
 * Portal → Plan (REQ-010) y la ventana de resolución de la Consola.
 *
 * Los localizadores viven acá; los specs no usan selectores sueltos.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

export function urlPlan(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal/plan';
}

export function urlEmpresasConsola(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/consola/empresas';
}

export class PlanPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-plan"]');
  }

  get menuPlan(): Locator {
    return this.page.locator('[data-testid="adm-portal-menu-plan"]');
  }

  get comparativa(): Locator {
    return this.page.locator('[data-testid="adm-plan-comparativa"]');
  }

  get pedido(): Locator {
    return this.page.locator('[data-testid="adm-plan-pedido"]');
  }

  get cancelarPedido(): Locator {
    return this.page.locator('[data-testid="adm-plan-cancelar-pedido"]');
  }

  get vencido(): Locator {
    return this.page.locator('[data-testid="adm-plan-vencido"]');
  }

  get modal(): Locator {
    return this.page.locator('[data-testid="adm-plan-pedir-modal"]');
  }

  get motivo(): Locator {
    return this.page.locator('[data-testid="adm-plan-motivo"]');
  }

  get enviar(): Locator {
    return this.page.locator('[data-testid="adm-plan-enviar"]');
  }

  get ok(): Locator {
    return this.page.locator('[data-testid="adm-plan-ok"]');
  }

  get error(): Locator {
    return this.page.locator('[data-testid="adm-plan-error"]');
  }

  columna(codigo: string): Locator {
    return this.page.locator(`[data-testid="adm-plan-col-${codigo}"]`);
  }

  pedir(codigo: string): Locator {
    return this.page.locator(`[data-testid="adm-plan-pedir-${codigo}"]`);
  }

  async abrir(): Promise<void> {
    await this.page.goto(urlPlan());
  }
}

export class ResolverPage {
  constructor(private readonly page: Page) {}

  get modal(): Locator {
    return this.page.locator('[data-testid="adm-pedido-resolver"]');
  }

  get aprobar(): Locator {
    return this.page.locator('[data-testid="adm-pedido-aprobar"]');
  }

  get rechazar(): Locator {
    return this.page.locator('[data-testid="adm-pedido-rechazar"]');
  }

  get cerrar(): Locator {
    return this.page.locator('[data-testid="adm-pedido-cerrar"]');
  }

  async abrir(): Promise<void> {
    await this.page.goto(urlEmpresasConsola());
  }
}
