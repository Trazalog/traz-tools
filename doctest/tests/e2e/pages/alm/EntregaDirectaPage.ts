/**
 * Almacenes → Entrega de materiales → Entrega Materiales Directa (ADM-UC-291).
 *
 * La pantalla se abre como fragmento desde el shell de Tools (`linkTo`). El
 * formulario dinámico vive en `#form-dinamico` y su atributo `data-form` es el
 * `form_id` que la empresa tiene configurado en
 * `core.tablas (configuraciones / formulario_entrega_materiales)`. El shell
 * luego carga los campos con `GET /formularios/...` y `initForm()`.
 */

import { expect, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

export const RUTA_ENTREGA_DIRECTA = 'traz-comp-almacenes/new/Entrega_Material/entregaMaterialesDirecto';

export class EntregaDirectaPage {
  constructor(readonly page: Page) {}

  async abrir(): Promise<void> {
    const listo = () =>
      this.page.evaluate(() => typeof (window as unknown as { linkTo?: unknown }).linkTo === 'function');
    if (!(await listo().catch(() => false))) {
      await this.page.goto(requerirUrlDeApp('tools'), { waitUntil: 'domcontentloaded' });
    }
    await this.page.waitForFunction(
      () => typeof (window as unknown as { linkTo?: unknown }).linkTo === 'function',
      undefined,
      { timeout: 60_000 },
    );
    await this.page.evaluate((r) => {
      (window as unknown as { linkTo: (x: string) => void }).linkTo(r);
    }, RUTA_ENTREGA_DIRECTA);
    await expect(this.page.locator('#form-dinamico')).toBeVisible({ timeout: 30_000 });
  }

  /** `form_id` que la pantalla va a dibujar (vacío si no tiene configuración). */
  async formIdConfigurado(): Promise<string> {
    return ((await this.page.locator('#form-dinamico').getAttribute('data-form')) ?? '').trim();
  }

  /**
   * Espera a que el formulario dinámico termine de pedir sus campos y dibuje
   * al menos un control. Devuelve el texto visible del bloque dinámico.
   */
  async esperarCamposDibujados(): Promise<string> {
    const contenedor = this.page.locator('#form-dinamico');
    await expect
      .poll(async () => await contenedor.locator('input, select, textarea').count(), { timeout: 30_000 })
      .toBeGreaterThan(0);
    return ((await contenedor.innerText()) ?? '').replace(/\s+/g, ' ').trim();
  }
}
