# REQ-014 · Corrida de Solicitantes de Transporte todo o nada (2026-12-12)

> **Ambiente:** PostgreSQL 11.18, `tools_prod_t` en `10.142.0.13` (TEST; nunca producción).
> **Script:** `doc/v3/administracion/sql/REQ-014-solicitantes-todo-o-nada.sql` (vuelta atrás en el
> archivo terminado en `-vuelta-atras.sql`).
> **Decisión:** Pablo, 2026-12-12: la entidad deja de cargar fila por fila y pasa a todo o nada.

## Qué se probó

Primero se aplicó el `CREATE OR REPLACE FUNCTION` dentro de una transacción, se armaron dos CSV del
lado de la base (con `COPY ... TO`) y se llamó a `seg.ejecutar_carga('Solicitantes de Transporte', …)`
con la empresa 223. Al final se hizo `ROLLBACK`, así que ninguna fila de prueba quedó guardada.

| Caso | CSV | Resultado esperado | Resultado real |
|---|---|---|---|
| **Falla una fila** | fila 1 buena (evaluador `12234433`) + fila 2 con evaluador `ABC` | `estado = error`, 0 filas cargadas | `estado=error`, `filas_bien=0`, `filas_error=1`; **0** filas en `log.solicitantes_transporte` y **0** en el staging |
| **Todo bien** | dos filas buenas (evaluadores `12234433` y `30987789`) | `estado = ok`, 2 filas cargadas | `estado=ok`, `filas_bien=2`; **2** filas en `log.solicitantes_transporte` y **2** en el staging |
| **Vuelta atrás** | — | la transacción no deja nada | `ROLLBACK` confirmado |

## Salida real

```text
migracion aplicada en la transaccion
FALLA => estado=error bien=0 error=1
FALLA detalle=[{"fila":1,"nivel":"INFO","mensaje":"Iniciando carga masiva: ..."},
               {"fila":2,"nivel":"ERROR","mensaje":"invalid input syntax for integer: \"ABC\""}]
FALLA filas persistidas (deberia 0/0) => log=0 staging=0
OK => estado=ok bien=2 error=0
OK filas persistidas (deberia 2/2) => log=2 staging=2
rollback: no se persistio nada
```

## Cómo quedó aplicado

- La función nueva se aplicó y se confirmó en `tools_prod_t` (`md5 c0eb74d4c16b8f99e806047c54b60e04`).
- El texto de la función ya no tiene el `BEGIN … EXCEPTION WHEN OTHERS` por fila; conserva solo el
  bloque externo que registra el error y hace `RAISE`.
- `ADMDataService.dbs` se desplegó en el WSO2 de TEST `10.142.0.13` después de aplicar la función.
  El WSDL expone los recursos nuevos de carga.
- DocTest de contrato de la función: **12/12** en verde
  (`ADM-UC-231-234.funcion-carga.spec.ts`).
