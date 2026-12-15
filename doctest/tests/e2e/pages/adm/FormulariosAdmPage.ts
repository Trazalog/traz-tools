/**
 * Portal y Consola del módulo Administración → Formularios (REQ-015 / REQ-017).
 *
 * Reúne las pantallas de formularios que usan las pruebas de REQ-015 y REQ-017:
 *   - Portal → Formularios → listado, globales disponibles y "Dónde se usan"
 *   - Consola → Formularios globales → listado y "Puntos de uso"
 *   - Constructor (Portal y Consola) → alta de un formulario propio o global
 *
 * Los selectores viven acá; los specs no usan `data-testid` sueltos.
 */

import { expect, type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';

export type EstadoFormulario = 'publicado' | 'borrador';

export class FormulariosAdmPage {
  constructor(private readonly page: Page) {}

  private base(): string {
    return requerirUrlDeApp('tools').replace(/\/$/, '');
  }

  // ── Navegación ─────────────────────────────────────────────────────────────

  async abrirPortalListado(): Promise<void> {
    await this.page.goto(`${this.base()}/traz-comp-adm/portal/formularios`);
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-formularios"]')).toBeVisible();
  }

  async abrirConsolaListado(): Promise<void> {
    await this.page.goto(`${this.base()}/traz-comp-adm/consola/formularios`);
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-consola-formularios"]')).toBeVisible();
  }

  async abrirConstructor(consola: boolean): Promise<void> {
    const ruta = consola ? 'consola/formulario/nuevo' : 'portal/formulario/nuevo';
    await this.page.goto(`${this.base()}/traz-comp-adm/${ruta}`);
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-constructor"]')).toBeVisible();
  }

  // ── Constructor: alta de un formulario ─────────────────────────────────────

  /**
   * Crea un formulario con un único campo de texto.
   *
   * `consola = true` crea un global (sin empresa); `consola = false` crea uno
   * propio de la empresa de la sesión (empresa1/empresa2 en DocTest).
   */
  async crearFormulario(
    nombre: string,
    estado: EstadoFormulario,
    consola: boolean,
  ): Promise<number> {
    await this.abrirConstructor(consola);

    await this.page.locator('[data-testid="adm-constructor-nombre"]').fill(nombre);
    await this.page.locator('[data-testid="adm-tipo-input"]').click();
    await this.page.locator('[data-testid="adm-campo-etiqueta"]').fill('Nombre completo');
    await expect(this.page.locator('[data-testid="adm-campo-nombre"]')).toHaveValue('nombre_completo');

    const boton = estado === 'publicado' ? 'adm-constructor-publicar' : 'adm-constructor-guardar';
    await this.page.locator(`[data-testid="${boton}"]`).click();
    await this.page.waitForLoadState('domcontentloaded');
    await this.page.waitForTimeout(900);
    await expect(this.page.locator('[data-testid="adm-constructor-ok"]')).toContainText('Guardamos');

    const formId = Number((this.page.url().match(/formulario\/(\d+)/) || [])[1] || 0);
    expect(formId, 'el constructor tiene que redirigir al formulario guardado').toBeGreaterThan(0);
    return formId;
  }

  // ── Consola: globales y puntos de uso ──────────────────────────────────────

  async globalEnConsola(nombre: string): Promise<Locator> {
    return this.page.locator(`[data-testid^="adm-global-"][data-nombre="${nombre}"]`).first();
  }

  async globalIdPorNombre(nombre: string): Promise<number> {
    await this.abrirConsolaListado();
    const fila = await this.globalEnConsola(nombre);
    await expect(fila, `tiene que existir el formulario global "${nombre}"`).toBeVisible();
    return Number((await fila.getAttribute('data-form-id')) || 0);
  }

  async inactivarGlobal(formId: number): Promise<void> {
    await this.abrirConsolaListado();
    const fila = this.page.locator(`[data-testid="adm-global-${formId}"]`);
    await expect(fila).toBeVisible();
    await fila.locator('[data-testid="adm-global-inactivar"]').click();
    await expect(this.page.locator('[data-testid="adm-global-inactivar-modal"]')).toHaveClass(/open/);
    await this.page.locator('[data-testid="adm-global-inactivar-confirmar"]').click();
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-consola-formularios-aviso"]')).toContainText('Inactivamos');
  }

  async activarGlobal(formId: number): Promise<void> {
    await this.abrirConsolaListado();
    const fila = this.page.locator(`[data-testid="adm-global-${formId}"]`);
    await expect(fila).toBeVisible();
    await fila.locator('[data-testid="adm-global-publicar"]').click();
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-consola-formularios-aviso"]')).toContainText(
      'quedó publicado',
    );
  }

  async abrirPuntosDeUso(): Promise<void> {
    await this.abrirConsolaListado();
    await this.page.locator('[data-testid="adm-puntos-uso-tab"]').click();
    await expect(this.page.locator('[data-testid="adm-puntos-uso"]')).toBeVisible();
  }

  async filaPuntoDeUso(clave: string): Promise<Locator> {
    return this.page.locator(`[data-testid="adm-punto-${clave}"]`);
  }

  /** Crea un punto de uso nuevo en la Consola (clave única por prueba). */
  async crearPuntoDeUso(datos: {
    clave: string;
    pantalla: string;
    modulo: string;
    formIdAlta: number;
  }): Promise<void> {
    await this.abrirPuntosDeUso();
    await this.page.locator('[data-testid="adm-puntos-uso-nuevo"]').click();
    const modal = this.page.locator('#modal-punto');
    await expect(modal).toHaveClass(/open/);
    await modal.locator('#punto-clave').fill(datos.clave);
    await modal.locator('input[name="pantalla"]').fill(datos.pantalla);
    await modal.locator('input[name="modulo"]').fill(datos.modulo);
    await modal.locator('select[name="form_id_alta"]').selectOption(String(datos.formIdAlta));
    await modal.locator('input[name="orden"]').fill('99');
    await modal.locator('button[type="submit"]').click();
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-consola-formularios-aviso"]')).toContainText(
      'Guardamos el punto de uso',
    );
  }

  /** Elige (o limpia con 0) el "Global al alta" de un punto de uso. */
  async asignarGlobalAlAlta(clave: string, formId: number): Promise<void> {
    await this.abrirPuntosDeUso();
    const fila = await this.filaPuntoDeUso(clave);
    await expect(fila, `tiene que existir el punto de uso "${clave}"`).toBeVisible();
    await fila.locator('select[name="form_id_alta"]').selectOption(String(formId));
    await fila.locator('form button[type="submit"]').click();
    await this.page.waitForLoadState('domcontentloaded');
    await expect(this.page.locator('[data-testid="adm-consola-formularios-aviso"]')).toContainText(
      'Guardamos el punto de uso',
    );
  }

  async globalAlAltaDePunto(clave: string): Promise<{ valor: string; texto: string }> {
    await this.abrirPuntosDeUso();
    const fila = await this.filaPuntoDeUso(clave);
    await expect(fila, `tiene que existir el punto de uso "${clave}"`).toBeVisible();
    const select = fila.locator('select[name="form_id_alta"]');
    const valor = await select.inputValue();
    const texto = ((await select.locator('option:checked').textContent()) ?? '').trim();
    return { valor, texto };
  }

  // ── Portal: propios, globales y "Dónde se usan" ─────────────────────────────

  async abrirUsoDePortal(): Promise<void> {
    await this.abrirPortalListado();
    await this.page.locator('[data-testid="adm-formularios-tab-uso"]').click();
    await expect(this.page.locator('[data-testid="adm-formularios-uso"]')).toBeVisible();
  }

  /** Valor del selector "Formulario que se muestra" para un punto de uso del Portal. */
  async usoDeEmpresa(clave: string): Promise<{ valor: string; texto: string }> {
    await this.abrirUsoDePortal();
    const fila = this.page.locator(`[data-testid="adm-uso-${clave}"]`);
    await expect(fila, `tiene que existir el punto "${clave}"`).toBeVisible();
    const selector = fila.locator(`[data-testid="adm-uso-selector-${clave}"]`);
    const valor = await selector.inputValue();
    const texto = ((await selector.locator('option:checked').textContent()) ?? '').trim();
    return { valor, texto };
  }

  /** Filas de "Mis formularios" del Portal (formularios propios de la empresa). */
  get formulariosPropios(): Locator {
    return this.page.locator('[data-testid^="adm-formulario-"][data-form-id]');
  }

  /** Fila de un global en "Globales disponibles" del Portal. */
  globalDisponible(formId: number): Locator {
    return this.page.locator(`[data-testid="adm-global-disponible-${formId}"]`);
  }

  /** ¿La empresa de la sesión tiene un formulario propio con ese nombre? */
  async tienePropio(nombre: string): Promise<boolean> {
    await this.abrirPortalListado();
    return (await this.page.locator(`[data-testid^="adm-formulario-"][data-nombre="${nombre}"]`).count()) > 0;
  }
}
