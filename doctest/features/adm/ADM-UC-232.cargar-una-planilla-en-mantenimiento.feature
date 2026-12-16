# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-232.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts

@adm @ADM-UC-232
Característica: Cargar una planilla en Mantenimiento

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 🗂️ Cargas masivas

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ, que tiene su vínculo con AssetPlanner (empr_id_mysql) cargado
    Y La administradora de 'Empresa sin Asset' es de una empresa sin ese vínculo
    Y Hay una planilla de equipos válida y otra igual con una fila con error

  Escenario: Camino principal
    Cuando ana@ elige 'Mantenimiento · Equipos (AssetPlanner)', adjunta la planilla válida y toca 'Procesar carga'
    Entonces Ve 'Listo: se cargaron <N> filas.' y la carga queda en el historial
    Y cuando Abre Mantenimiento en Tools
    Entonces Los equipos cargados están en su empresa

  Escenario: Planilla con una fila con error: no se carga ninguna
    Cuando ana@ carga la planilla con una fila con error
    Entonces Ve 'No se cargó ninguna fila: 1 con error. Corregí la planilla y volvé a cargarla.', el resultado dice qué fila y por qué, y en Mantenimiento no aparece ningún equipo nuevo

  Escenario: Empresa sin vínculo con AssetPlanner
    Cuando La administradora de 'Empresa sin Asset' carga la misma planilla
    Entonces Ve 'Tu empresa no está vinculada con Mantenimiento, así que cancelamos la carga para no cargar los datos en otra empresa. Pedile a soporte que complete el vínculo.' y no se carga nada en AssetPlanner

  Escenario: Carga anterior sin terminar
    Cuando La tabla de paso de equipos tiene 4 filas sin procesar de otra corrida y ana@ carga la planilla
    Entonces Ve 'Quedaron 4 filas sin procesar de una carga anterior de Mantenimiento · Equipos. Pedile a soporte que las revise antes de volver a cargar.', no se carga nada y las 4 filas siguen ahí

  Escenario: El procedimiento no viene del navegador
    Cuando Se manda, a propósito, el nombre de otro procedimiento de AssetPlanner en el envío
    Entonces Se ignora: se ejecuta el de la entidad elegida, o nada si la entidad no está en el catálogo

  # Reglas que este caso verifica:
  #   - La carga es todo o nada también en Mantenimiento: si una fila tiene error, no se carga ninguna
  #   - Las entidades de Mantenimiento se cargan en AssetPlanner con el id de empresa vinculado
  #   - Sin vínculo con AssetPlanner, la carga se cancela sin tocar nada
  #   - Con filas pendientes de otra carga, se cancela, se dice cuántas y no se borran
  #   - El procedimiento sale del catálogo por la entidad

  # Datos de prueba:
  #   empresas: MinTest_SJ con empr_id_mysql y una empresa de prueba sin empr_id_mysql, en la copia de DEMO
