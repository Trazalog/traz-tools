/**
 * Portal → Funcionalidades de la empresa (REQ-006, pantalla del Portal).
 *
 * ADM-UC-270 la recorre después de M-3: todo lo que la empresa ya tenía activo
 * sigue activo y nada aparece "de otros planes" porque el plan "Completo" trae
 * todas las funcionalidades publicadas.
 *
 * Selectores: la fila es `adm-func-<modulo>-<opcion>` y cada casilla tiene su
 * interruptor y la etiqueta del plan que la habilita.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

export function urlFuncionalidades(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal/funcionalidades';
}

export class FuncionalidadesPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-funcionalidades"]');
  }

  /** Funcionalidades activas de la empresa. */
  get activas(): Locator {
    return this.page.locator('[data-testid="adm-func-activas"]');
  }

  /** Funcionalidades del plan que la empresa apagó. */
  get sinActivar(): Locator {
    return this.page.locator('[data-testid="adm-func-sin-activar"]');
  }

  /** Funcionalidades que el plan actual no incluye ("de otros planes"). */
  get otrosPlanes(): Locator {
    return this.page.locator('[data-testid="adm-func-otros-planes"]');
  }

  /** Aviso de que el período de prueba terminó. */
  get planVencido(): Locator {
    return this.page.locator('[data-testid="adm-func-plan-vencido"]');
  }

  /** Aviso de que el cambio necesita que se resuelva el menú. */
  get avisoMenus(): Locator {
    return this.page.locator('[data-testid="adm-func-aviso-menus"]');
  }

  /** Confirmación "Guardado". */
  get guardado(): Locator {
    return this.page.locator('[data-testid="adm-guardado"]');
  }

  /** Fila de una funcionalidad (`man`, `alm`, `her`, …). */
  fila(modulo: string, opcion: string): Locator {
    return this.page.locator(`[data-testid="adm-func-${modulo}-${opcion}"]`);
  }

  /** Plan que habilita una funcionalidad, tal como lo muestra la fila. */
  planDe(modulo: string, opcion: string): Locator {
    return this.page.locator(`[data-testid="adm-func-plan-${modulo}-${opcion}"]`);
  }

  /** Interruptor de una funcionalidad. */
  interruptor(modulo: string, opcion: string): Locator {
    return this.page.locator(`[data-testid="adm-func-interruptor-${modulo}-${opcion}"]`);
  }

  /** Abre la pantalla de Funcionalidades. */
  async abrir(): Promise<void> {
    await this.page.goto(urlFuncionalidades());
  }

  /** ¿La funcionalidad está encendida? Lee el `aria-checked` del interruptor. */
  async estaActiva(modulo: string, opcion: string): Promise<boolean> {
    return (await this.interruptor(modulo, opcion).getAttribute('aria-checked')) === 'true';
  }
}
