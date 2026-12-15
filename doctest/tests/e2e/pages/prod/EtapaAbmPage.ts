/**
 * Producción → Etapas productivas → ABM (`traz-prod-trazasoft/general/Etapa/abmEtapa`).
 *
 * La vista es un fragmento que se abre desde el shell de Tools con `linkTo()`.
 * El combo de formularios usa `Forms::listarFormularios()` → `GET /formularios/{empr_id}`
 * (el mismo que Tareas estándar y subtareas).
 */

import { expect, type Locator, type Page, type TestInfo } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

export const RUTA_ETAPA_ABM = 'traz-prod-trazasoft/general/Etapa/abmEtapa';

export class EtapaAbmPage {
  constructor(readonly page: Page) {}

  async enElShell(): Promise<void> {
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
    await this.page
      .waitForFunction(() => (document.querySelector('#content')?.childElementCount ?? 0) > 0, undefined, {
        timeout: 30_000,
      })
      .catch(() => {});
  }

  async abrir(testInfo?: TestInfo): Promise<void> {
    await this.enElShell();
    const carga = this.page
      .waitForResponse((r) => r.url().toLowerCase().includes('etapa/abmetapa'), { timeout: 60_000 })
      .catch(() => null);
    await this.page.evaluate((r) => {
      (window as unknown as { linkTo: (x: string) => void }).linkTo(r);
    }, RUTA_ETAPA_ABM);
    testInfo?.annotations.push({ type: 'pantalla', description: `Etapa ABM abierta con linkTo('${RUTA_ETAPA_ABM}')` });
    await (await carga)?.finished().catch(() => null);
    // El alta ("Nueva Etapa Productiva") está oculta hasta tocar "Agregar".
    const botonAgregar = this.page.locator('#botonAgregar');
    if (await botonAgregar.isVisible().catch(() => false)) {
      await botonAgregar.click();
    }
    await expect(this.page.locator('#form_id')).toBeVisible({ timeout: 30_000 });
    await this.page.waitForTimeout(500);
  }

  /** Opciones del combo "Formulario" del alta de etapa (sin la opción vacía). */
  async opcionesFormulario(): Promise<Array<{ valor: string; texto: string }>> {
    await expect(this.page.locator('#form_id')).toBeVisible();
    const opciones = await this.page.locator('#form_id option').evaluateAll((nodos) =>
      nodos
        .map((n) => ({ valor: (n as HTMLOptionElement).value, texto: (n.textContent ?? '').trim() }))
        .filter((o) => o.texto && !/seleccione opci/i.test(o.texto)),
    );
    return opciones;
  }

  /** Opciones del combo de edición (segundo selector del ABM). */
  async opcionesFormularioEdicion(): Promise<Array<{ valor: string; texto: string }>> {
    return this.page.locator('#form_id_edit option').evaluateAll((nodos) =>
      nodos
        .map((n) => ({ valor: (n as HTMLOptionElement).value, texto: (n.textContent ?? '').trim() }))
        .filter((o) => o.texto && !/seleccione opci/i.test(o.texto)),
    );
  }

  get comboAlta(): Locator {
    return this.page.locator('#form_id');
  }
}
