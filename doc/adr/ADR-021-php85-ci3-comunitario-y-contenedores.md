# ADR-021 — PHP 8.5 con CodeIgniter 3 de la comunidad, Micro Integrator y contenedores

## Objetivo

Registra la decisión de Rodolfo sobre cómo sale Tools de PHP 5.6 y de WSO2 EI 6.5, y en qué servidor queda. Para
quien toque PHP, el framework, WSO2, Bonita, las bases o los servidores. **No** cubre el detalle: el análisis está en
[`estrategia-migracion-php.md`](../v3/estrategia-migracion-php.md) y el trabajo, en los requerimientos
[REQ-021 a REQ-032](../../requerimientos/GUIA-MIGRACION-PHP85-PABLO.md).

- **Estado:** Aceptado (2026-12-23, Rodolfo, al validar la estrategia)
- **Reemplaza:** IDR-004 (PHP 5.6 se mantiene, destino 8.2) e IDR-002 (no usar contenedores todavía) de
  `TRAZALOG_v3_MCP_ARCHITECTURE.md`
- **No cambia:** ADR-011 (los servidores del conector MCP siguen sin Docker), IDR-001 (Rocky Linux 9)
- **Relacionado:** ADR-020 (DNATO sale; el ingreso pasa a Administración)

---

## Contexto

PHP 5.6 y WSO2 EI 6.5 no tienen soporte, CentOS 7 tampoco, y Bonita está sobre un PostgreSQL 9.4 sin parches. La
IDR-004 apuntaba a PHP 8.2, que se queda sin soporte de seguridad el 31/12/2026. Reescribir Tools en CodeIgniter 4 o
Laravel llevaría más de un año de una persona.

## Decisión

1. **PHP 8.5**, sin cambiar de framework: CodeIgniter 3 en la versión de la comunidad
   (`pocketarc/codeigniter` 3.4.9), copiada en el repo y tratada como código propio.
2. **El código anda en PHP 5.6 y en 8.5 a la vez** hasta que producción se migre.
3. **Todo lo del EI 6.5 pasa al Micro Integrator 4.5** antes de armar el servidor nuevo.
4. **Todo en contenedores**, bases incluidas, sobre Rocky Linux 9, en Google. El plan termina en un **DEMO nuevo**.
5. **Un motor PostgreSQL 16** para Tools y Bonita, **condicionado** a la prueba de REQ-029.
6. **Quedan afuera:** producción (segundo plan), otro proveedor, DNATO, y las implementaciones DDPE, Residuos y SEIN.

## Opciones descartadas

| Opción | Por qué no |
|---|---|
| Laravel o CodeIgniter 4 | Entre 250 y 360 días 🔶, sin ventaja para el usuario |
| Quedarse en PHP 5.6 | Sin soporte, y cada vez menos librerías lo aceptan |
| Migrar PHP y dejar el EI | Obliga a mantener dos integradores distintos, que ya causaron fallas |

## Consecuencias

- La regla «solo sintaxis de PHP 5.6» **sigue vigente**, y se suma que el código no puede romperse en 8.5.
- El framework pasa a ser responsabilidad nuestra si la comunidad lo abandona.
- Aparece Docker en la operación: hay guía, respaldo y vuelta atrás en REQ-030 y REQ-032.
- Reabrir la decisión de framework: condiciones en la sección 5.5 de la estrategia.
