# REQ-009 · Corrida del script de base en DEV

- **Fecha:** 2026-12-03
- **Ambiente:** PostgreSQL 11.18, host `10.142.0.13`, base `tools_prod_t` (DEV)
- **Ejecutó:** DeepSeek, con aprobación del plan por Pablo
- **Scripts:** `REQ-009-menus.sql` + `REQ-009-M4-hijas.sql`
- **Vueltas atrás:** `REQ-009-menus-vuelta-atras.sql` + `REQ-009-M4-hijas-vuelta-atras.sql`

## Estado antes

- `seg.menus_custom`, `seg.menus_custom_items` y `seg.menus_asignaciones` ya existían
  (las creó REQ-004), vacías y sin `eliminado`, `fec_alta`, `usuario`, `padre_id` ni
  índices únicos.
- `seg.empresas_funcionalidades` tenía **964** filas cargadas por el M-4 de REQ-006,
  sin columna `origen`.
- No existían las funciones `seg.menu_*` ni `seg.menu_resuelto`, y no existía la
  variable `menu_resuelto_en_tools` en `core.tablas`.

## Qué se aplicó (dentro de una transacción)

1. Columnas aditivas: `seg.menus_custom.eliminado/fec_alta/usuario`,
   `seg.menus_custom_items.padre_id`, `seg.menus_asignaciones.usuario`,
   `seg.empresas_funcionalidades.origen`.
2. Índices: uno por menú/padre y dos únicos parciales (un menú por rol y por persona).
3. Variable `menu_resuelto_en_tools = 'no'` en `core.tablas` sin empresa.
4. Funciones: `menu_guardar`, `menu_copiar`, `menu_baja`, `menu_asignar`,
   `menu_quitar_asignacion` y `menu_resuelto` (R3, con modos persona, rol,
   predeterminado y "todos").
5. M-4 complemento: raíces asignadas que faltaban + hijas publicadas de toda raíz
   activa. **3.015 filas nuevas**, marcadas con `origen = 'M4-REQ009'`.
   Total de `seg.empresas_funcionalidades`: **3.979**.

## Resultado

- La variable quedó en `no`.
- R3 respondió con datos reales: 14 opciones para un usuario de la empresa 172,
  17 para uno de la empresa 223; los tres modos (persona/rol/predeterminado) devuelven
  lo mismo cuando no hay menús custom.
- Prueba de escritura en una transacción (y `ROLLBACK`): crear menú, asignarlo a un rol,
  verlo resuelto, duplicarlo y dar de baja. Todas las funciones devolvieron `ok` y la
  auditoría se escribió (`menu.crear`, `menu.asignar`, `menu.duplicar`, `menu.baja`).
- M-8: **43 diferencias, todas explicadas** (15 funcionalidades apagadas a mano en la
  empresa; 28 de otro plan que el menú nuevo muestra sombreadas). Ninguna diferencia
  sin explicar. **Corrió en DEV, no en una copia de DEMO.**

## Vuelta atrás

Se ejecutaron las dos vueltas atrás dentro de una transacción y se revirtió con
`ROLLBACK`:

- M-4: `3.015 → 0` filas `origen='M4-REQ009'`; después del `ROLLBACK`, quedaron las
  3.015.
- Base: desaparecieron las 3 columnas, la función R3 y la variable; después del
  `ROLLBACK` quedaron las columnas (`3`), la función (`1`) y la variable (`1`).

Las vueltas atrás **no quedaron aplicadas**.

## Estado final

- Scripts aplicados y estado de DEV con el modelo nuevo y la variable en `no`.
- **No se pudo desplegar el `.car` al MI local**: el aislamiento del entorno deniega
  escribir en `~/.m2` y en `~/.wso2-mi`. El `.car` se generó y se verificó que contiene
  el `ADMDataService.dbs` nuevo, pero el DataService **no está desplegado** en el MI.
- **No se pudo correr DocTest E2E**: no hay Apache local ni MI en `:8290`.
- No se modificaron datos de otras tablas.
