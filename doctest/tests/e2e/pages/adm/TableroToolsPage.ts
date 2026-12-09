/**
 * Tools → tablero del Administrador (`Dash/dashboard`) — REQ-013, Tarea 10.
 *
 * ADM-UC-217 y ADM-UC-218: tarjeta "Tu plan y uso", plan real en la píldora y
 * en "Suscripción", módulos con funcionalidades activas y últimos movimientos.
 *
 * La vista vive en traz-tools (`application/views/dashboard/admin_dashboard.php`)
 * y se carga como fragmento dentro de `#content` al entrar a Tools.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

/** URL del tablero (fragmento; se usa para probar la caída sin layout). */
export function urlTableroDashboard(): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');

  return `${base}/Dash/dashboard`;
}

export class TableroToolsPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('.tzdash');
  }

  get plan(): Locator {
    return this.page.locator('[data-testid="adm-tablero-plan"]');
  }

  get planNombre(): Locator {
    return this.page.locator('[data-testid="adm-tablero-plan-nombre"]');
  }

  get lugares(): Locator {
    return this.page.locator('[data-testid="adm-tablero-lugares"]');
  }

  get ia(): Locator {
    return this.page.locator('[data-testid="adm-tablero-ia"]');
  }

  get pedido(): Locator {
    return this.page.locator('[data-testid="adm-tablero-pedido"]');
  }

  get avisos(): Locator {
    return this.page.locator('[data-testid="adm-tablero-aviso"]');
  }

  get irPortal(): Locator {
    return this.page.locator('[data-testid="adm-tablero-ir-portal"]');
  }

  get suscripcion(): Locator {
    return this.page.locator('[data-testid="adm-tablero-suscripcion"]');
  }

  get modulos(): Locator {
    return this.page.locator('[data-testid="adm-tablero-modulos"]');
  }

  get actividad(): Locator {
    return this.page.locator('[data-testid="adm-tablero-actividad"]');
  }

  get verActividad(): Locator {
    return this.page.locator('[data-testid="adm-tablero-ver-actividad"]');
  }

  get kpis(): Locator {
    return this.page.locator('#tz-kpis-wrap');
  }

  /** Un módulo por código de la configuración (MAN, ALM, HER, …). */
  modulo(codigo: string): Locator {
    return this.page.locator(`[data-testid="adm-tablero-modulo-${codigo.toLowerCase()}"]`);
  }

  /** Entra a Tools como en el uso real: el administrador aterriza en el tablero. */
  async abrir(): Promise<void> {
    await this.page.goto(requerirUrlDeApp('tools'));
    await this.page.locator('.tzdash').waitFor({ state: 'visible', timeout: 60_000 });
  }

  /** Abre el fragmento del tablero por dirección (sin pasar por el layout). */
  async abrirDirecto(): Promise<void> {
    await this.page.goto(urlTableroDashboard());
    await this.page.waitForLoadState('domcontentloaded');
  }

  /** Tipo de un aviso crítico (`data-tipo`). */
  async tipoDeAviso(aviso: Locator): Promise<string> {
    return (await aviso.getAttribute('data-tipo')) ?? '';
  }
}
