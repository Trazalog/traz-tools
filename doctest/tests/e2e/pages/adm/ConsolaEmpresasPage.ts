/**
 * Consola â†’ Empresas (REQ-008) y alta de una empresa (REQ-017 / ADM-UC-291).
 *
 * Se usa desde las pruebas de alta de empresa para crear una empresa nueva por
 * el mismo camino que usa el superusuario y obtener su `empr_id` de la URL de
 * la ficha a la que redirige el alta.
 */

import { expect, type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

export interface DatosAltaEmpresa {
  nombre: string;
  cuit: string;
  descripcion?: string;
  administrador: string;
  dominio: string;
  pais?: string;
}

export class ConsolaEmpresasPage {
  constructor(private readonly page: Page) {}

  private base(): string {
    return requerirUrlDeApp('tools').replace(/\/$/, '');
  }

  async abrir(): Promise<void> {
    await this.page.goto(`${this.base()}/traz-comp-adm/consola/empresas`);
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-consola-empresas"]')).toBeVisible();
  }

  get formularioAlta(): Locator {
    return this.page.locator('[data-testid="adm-empresa-alta-form"]');
  }

  /**
   * Completa y envÃ­a el alta. Devuelve el `empr_id` que aparece en la URL de la
   * ficha cuando el alta terminÃ³ bien; si fallÃ³, lanza con el mensaje visible.
   */
  async crearEmpresa(datos: DatosAltaEmpresa): Promise<number> {
    await this.abrir();
    await this.page.locator('[data-testid="adm-empresa-nueva"]').click();
    const form = this.formularioAlta;
    await expect(form).toBeVisible();

    await form.locator('input[name="nombre"]').fill(datos.nombre);
    await form.locator('input[name="descripcion"]').fill(datos.descripcion ?? `DocTest REQ-017 ${datos.nombre}`);
    await form.locator('input[name="pais_id"]').fill(datos.pais ?? 'AR');
    await form.locator('input[name="cuit"]').fill(datos.cuit);
    await form.locator('select[name="plan_id"]').selectOption({ index: 1 });
    await form.locator('input[name="administrador"]').fill(datos.administrador);
    await form.locator('input[name="dominio"]').fill(datos.dominio);

    await form.locator('[data-testid="adm-empresa-crear"]').click({ noWaitAfter: true });
    await this.page
      .waitForURL(/\/consola\/empresa\/\d+/, { timeout: 180_000 })
      .catch(() => undefined);

    const error = this.page.locator('[data-testid="adm-empresa-alta-error"], [data-testid="adm-consola-mensaje"]');
    if (await error.count()) {
      const texto = ((await error.first().innerText().catch(() => '')) ?? '').replace(/\s+/g, ' ').trim();
      if (texto && !/Creamos/i.test(texto)) {
        throw new Error(`FallÃ³ el alta de empresa "${datos.nombre}": ${texto}`);
      }
    }

    const emprId = Number((this.page.url().match(/\/consola\/empresa\/(\d+)/) || [])[1] || 0);
    if (!emprId) {
      throw new Error(`El alta de "${datos.nombre}" no redirigiÃ³ a la ficha de empresa: ${this.page.url()}`);
    }
    return emprId;
  }
}

