/**
 * Portal → Menús (REQ-009).
 *
 * Los localizadores viven acá; los specs no usan selectores sueltos.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

export function urlMenus(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/portal/menus';
}

export class MenusPage {
  constructor(private readonly page: Page) {}

  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-menus"]');
  }

  get menuPortal(): Locator {
    return this.page.locator('[data-testid="adm-portal-menu-menus"]');
  }

  get lista(): Locator {
    return this.page.locator('[data-testid="adm-menus-lista"]');
  }

  get predeterminado(): Locator {
    return this.page.locator('[data-testid="adm-menu-predeterminado"]');
  }

  get tabConstructor(): Locator {
    return this.page.locator('[data-testid="adm-menus-tab-constructor"]');
  }

  get tabAsignaciones(): Locator {
    return this.page.locator('[data-testid="adm-menus-tab-asignaciones"]');
  }

  get nuevo(): Locator {
    return this.page.locator('[data-testid="adm-menus-nuevo"]');
  }

  get duplicar(): Locator {
    return this.page.locator('[data-testid="adm-menus-duplicar"]');
  }

  get nombre(): Locator {
    return this.page.locator('[data-testid="adm-menu-nombre"]');
  }

  get descripcion(): Locator {
    return this.page.locator('[data-testid="adm-menu-descripcion"]');
  }

  get guardar(): Locator {
    return this.page.locator('[data-testid="adm-menu-guardar"]');
  }

  get arbol(): Locator {
    return this.page.locator('[data-testid="adm-menu-arbol"]');
  }

  get nuevoGrupo(): Locator {
    return this.page.locator('[data-testid="adm-menu-nuevo-grupo"]');
  }

  get panel(): Locator {
    return this.page.locator('[data-testid="adm-menu-panel"]');
  }

  get panelBuscar(): Locator {
    return this.page.locator('[data-testid="adm-menu-panel-buscar"]');
  }

  get loVen(): Locator {
    return this.page.locator('[data-testid="adm-menu-lo-ven"]');
  }

  get borrar(): Locator {
    return this.page.locator('[data-testid="adm-menu-borrar"]');
  }

  get error(): Locator {
    return this.page.locator('[data-testid="adm-menu-error"]');
  }

  get verComo(): Locator {
    return this.page.locator('[data-testid="adm-menu-ver-como"]');
  }

  get vistaComo(): Locator {
    return this.page.locator('[data-testid="adm-menu-vista-como"]');
  }

  get asignaciones(): Locator {
    return this.page.locator('[data-testid="adm-asig-por-rol"]');
  }

  get porMenu(): Locator {
    return this.page.locator('[data-testid="adm-asig-por-menu"]');
  }

  get agregarPersona(): Locator {
    return this.page.locator('[data-testid="adm-asig-agregar-persona"]');
  }

  get avisoFuncionalidades(): Locator {
    return this.page.locator('[data-testid="adm-func-aviso-menus"]');
  }

  get avisoCancelar(): Locator {
    return this.page.locator('[data-testid="adm-func-aviso-cancelar"]');
  }

  async abrir(): Promise<void> {
    await this.page.goto(urlMenus());
  }

  async elegirMenu(nombre: string): Promise<void> {
    await this.lista.getByText(nombre, { exact: false }).first().click();
  }

  async verPredeterminado(): Promise<void> {
    await this.verComo.selectOption('predeterminado');
  }
}
