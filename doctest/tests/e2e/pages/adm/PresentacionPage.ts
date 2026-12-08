/**
 * Vista de presentación de una funcionalidad de otro plan (REQ-012).
 *
 * La dirección es la que ya devuelve el menú resuelto (REQ-009):
 *   `traz-comp-adm/presentacion/<modulo>/<opcion>`
 *
 * Dentro de Tools se pide por AJAX y devuelve solo el fragmento; desde el Portal
 * (fila 💎 de Funcionalidades) o por dirección directa devuelve la página completa.
 * El POST de "Me interesa" va a `traz-comp-adm/presentacion/interes`.
 */

import { type Locator, type Page } from '@playwright/test';

import { requerirUrlDeApp } from '../../config/apps.ts';
import { urlPortal } from './PortalPage.ts';

/** URL de la vista de presentación de una opción. */
export function urlPresentacion(modulo: string, opcion: string, origen?: string): string {
  const base = requerirUrlDeApp('tools').replace(/\/$/, '');
  const query = origen ? `?origen=${encodeURIComponent(origen)}` : '';

  return `${base}/traz-comp-adm/presentacion/${encodeURIComponent(modulo)}/${encodeURIComponent(opcion)}${query}`;
}

/** URL del POST de "Me interesa". */
export function urlInteres(): string {
  return requerirUrlDeApp('tools').replace(/\/$/, '') + '/traz-comp-adm/presentacion/interes';
}

export class PresentacionPage {
  constructor(private readonly page: Page) {}

  /** Raíz del fragmento; trae el estado en `data-estado`. */
  get raiz(): Locator {
    return this.page.locator('[data-testid="adm-presentacion"]');
  }

  /** Página completa (cuando se abre desde el Portal o por dirección directa). */
  get paginaCompleta(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-pagina"]');
  }

  /** Tarjeta sobre el fondo esfumado (funcionalidad de otro plan). */
  get tarjeta(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-tarjeta"]');
  }

  /** Fondo de relleno dibujado en el navegador. */
  get fondo(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-fondo"]');
  }

  /** Texto de presentación cargado en el catálogo (solo si existe). */
  get textoPresentacion(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-texto"]');
  }

  /** Botón "👍 Me interesa". */
  get interes(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-interes"]');
  }

  /** "Ya avisaste el <fecha>". */
  get yaAviso(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-ya-aviso"]');
  }

  /** Aviso de que el interés quedó guardado. */
  get ok(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-ok"]');
  }

  /** Aviso de que el correo no salió (el interés sí quedó). */
  get aviso(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-aviso"]');
  }

  /** Error al guardar. */
  get error(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-error"]');
  }

  /** Variante "ya está en tu plan". */
  get visible(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-visible"]');
  }

  /** Botón "Abrir" de la variante "ya está en tu plan". */
  get abrirBoton(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-abrir"]');
  }

  /** Botón "Ver planes" (administrador o vista desde el Portal). */
  get verPlanes(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-planes"]');
  }

  /** Variante "no disponible". */
  get noDisponible(): Locator {
    return this.page.locator('[data-testid="adm-presentacion-no-disponible"]');
  }

  /** Abre la vista como página (navegación normal). */
  async abrirVista(modulo: string, opcion: string, origen?: string): Promise<void> {
    await this.page.goto(urlPresentacion(modulo, opcion, origen));
  }

  /** Código de seguridad de la sesión, tal como lo publica la página. */
  async token(): Promise<string> {
    return (await this.page.locator('meta[name="adm-token"]').getAttribute('content')) ?? '';
  }

  /** Manda el POST de "Me interesa" con la sesión de la página. */
  async enviarInteres(
    modulo: string,
    opcion: string,
  ): Promise<{ status(): number; json(): Promise<Record<string, unknown>> }> {
    const token = await this.token();

    return this.page.request.post(urlInteres(), {
      form: { adm_token: token, modulo, opcion },
      headers: { 'X-ADM-Token': token },
    });
  }
}

/** Funcionalidad de otro plan que abre la tarjeta de presentación. */
export type VistaDeOtroPlan = {
  pagina: PresentacionPage;
  modulo: string;
  opcion: string;
};

/**
 * Busca una fila 💎 de Funcionalidades del Portal cuya vista de presentación
 * muestre la tarjeta. No todas las filas sirven: las opciones `tool_mcp` y las
 * que no tienen plan ni pantalla responden "no disponible". Se prueban las filas
 * con pedidos livianos (sin abrir el navegador en cada una) y se devuelve la
 * primera que cumple el filtro:
 *   - `libre`: el botón "Me interesa" todavía se puede tocar.
 *   - `avisada`: la persona ya avisó (botón apagado y fecha visible).
 */
export async function buscarVistaDeOtroPlan(
  page: Page,
  filtro: 'cualquiera' | 'libre' | 'avisada' = 'cualquiera',
  maximo = 200,
): Promise<VistaDeOtroPlan | null> {
  await page.goto(urlPortal('/funcionalidades'));
  const filas = page.locator('tbody[data-grupo="otros"] tr[data-href]');
  const total = Math.min(await filas.count(), maximo);

  const candidatas: Array<{ modulo: string; opcion: string }> = [];
  for (let i = 0; i < total; i++) {
    const fila = filas.nth(i);
    const modulo = (await fila.getAttribute('data-modulo')) ?? '';
    const opcion = (await fila.getAttribute('data-opcion')) ?? '';
    if (modulo === '' || opcion === '') {
      continue;
    }

    // La fila del Portal muestra el plan que incluye la funcionalidad. Si está
    // vacío, la opción no está en ningún plan y la vista de presentación no
    // puede dibujar la tarjeta: no vale la pena pedirla.
    const insignia = fila.locator(`[data-testid="adm-func-plan-${modulo}-${opcion}"]`);
    const plan = (await insignia.count()) > 0 ? (await insignia.innerText()).trim() : '';
    if (plan === '') {
      continue;
    }

    candidatas.push({ modulo, opcion });
  }

  for (const candidata of candidatas) {
    // Pedido liviano: el HTML dice si la tarjeta se dibuja y si el botón está apagado.
    const respuesta = await page.request.get(urlPresentacion(candidata.modulo, candidata.opcion, 'portal'));
    const html = await respuesta.text();
    if (!html.includes('adm-presentacion-tarjeta')) {
      continue;
    }

    // Solo el atributo del botón (el CSS de la vista también contiene "disabled").
    const botonApagado = /data-testid="adm-presentacion-interes"[^>]*\sdisabled\b/.test(html);
    if (filtro === 'libre' && botonApagado) {
      continue;
    }
    if (filtro === 'avisada' && !botonApagado) {
      continue;
    }

    const pagina = new PresentacionPage(page);
    await pagina.abrirVista(candidata.modulo, candidata.opcion, 'portal');

    return { pagina, modulo: candidata.modulo, opcion: candidata.opcion };
  }

  return null;
}
