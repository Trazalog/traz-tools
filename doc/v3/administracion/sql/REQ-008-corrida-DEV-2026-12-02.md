# REQ-008 · Corrida del script de base en DEV

- **Fecha:** 2026-12-02
- **Ambiente:** PostgreSQL 11.18, host `10.142.0.13`, base `tools_prod_t` (DEV)
- **Ejecutó:** DeepSeek, con aprobación de Pablo (desarrollador)
- **Script:** `REQ-008-consola-empresas.sql`
- **Vuelta atrás:** `REQ-008-consola-empresas-vuelta-atras.sql`

## Estado antes

- `seg.eventos_registro` tenía: `evento_id`, `fecha`, `tipo`, `empr_id`, `administrador`,
  `plan_id`, `origen`, `aprobacion`, `canal`, `resultado`, `reintentos`.
- Ya existían `core.empresas.moneda`, `core.empresas.idioma`, las variables
  `aviso_vencimiento_dias` y `notificacion_infra_url`, y la función
  `seg.superusuario_cambiar`.

## Resultado

La corrida se hizo dentro de una transacción y agregó a `seg.eventos_registro` las cinco columnas
que faltaban: `plan_pedido_id`, `motivo_resolucion`, `resuelto_por`, `resuelto_en` y
`detalle_envio`. Las columnas, variables y función que ya existían no se modificaron.

## Vuelta atrás

Se ejecutó la vuelta atrás dentro de una transacción y se revirtió con `ROLLBACK`: se comprobó que
borra las cinco columnas, las dos variables y la función, y después se restauró el estado. La
vuelta atrás **no quedó aplicada**.

## Estado final

`seg.eventos_registro` tiene las columnas originales más `plan_pedido_id`, `motivo_resolucion`,
`resuelto_por`, `resuelto_en` y `detalle_envio`. Las dos variables y la función siguen presentes.
No se modificaron datos de ninguna tabla.
