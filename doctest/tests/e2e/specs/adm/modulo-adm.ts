/**
 * Acceso a los archivos del submódulo privado `traz-comp-adm`.
 *
 * El repositorio `traz-tools` no trae el contenido de los submódulos cuando el
 * workflow de GitHub Actions hace el checkout (el módulo es privado). Varias
 * pruebas de contrato leen archivos del módulo al cargarse, y eso rompía el
 * paso `test:list` con ENOENT antes de listar una sola prueba.
 *
 * `leerModulo()` devuelve el contenido si el módulo está presente y una cadena
 * vacía si no lo está. Las pruebas que dependen de ese contenido se saltean con
 * `test.skip(!HAY_MODULO_ADM, ...)`, así el listado y una corrida sin submódulo
 * no fallan por el entorno.
 */
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

export const RAIZ = fileURLToPath(new URL('../../../../../', import.meta.url));

export const MODULO_ADM = `${RAIZ}/application/modules/traz-comp-adm`;

export const HAY_MODULO_ADM = existsSync(`${MODULO_ADM}/controllers/Portal.php`);

/** Lee un archivo relativo a la raíz del módulo, o "" si el módulo no está. */
export function leerModulo(ruta: string): string {
  return HAY_MODULO_ADM ? readFileSync(`${MODULO_ADM}/${ruta}`, 'utf8') : '';
}
