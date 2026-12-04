/**
 * Caso de uso: ADM-UC-134 — Cargar lo que usa hoy cada empresa sin cambiar su menú
 * Catálogo: catalogo/adm/ADM-UC-134.yaml (estado: borrador)
 *
 * Es una tarea operativa (M-4) que se corre en una copia de DEMO, no contra local.
 * El script y su vuelta atrás están en doc/v3/administracion/sql/.
 */

import { test } from '../../fixtures/auth.ts';

test.describe('@adm @ADM-UC-134 Carga M-4', () => {
  test.fixme('M-4 no cambia el menú de Tools y se puede correr dos veces', async () => {
    // Requiere una copia de DEMO con M-4 corrido; no se ejecuta en el entorno local.
  });
});
