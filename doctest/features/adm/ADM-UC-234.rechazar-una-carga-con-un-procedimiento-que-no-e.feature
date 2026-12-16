# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-234.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts

@adm @ADM-UC-234
Característica: Rechazar una carga con un procedimiento que no está en el catálogo

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 🗂️ Cargas masivas

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ; bruno@ es Supervisor

  Escenario: Camino principal
    Cuando Se manda el envío de 'Procesar carga' con 'sta.bulkload_articulos' en el lugar de la entidad
    Entonces Ve 'Esa entidad no se puede cargar.', no se ejecuta ningún procedimiento y no queda nada cargado
    Y cuando Se manda el envío con el nombre de una función de base cualquiera
    Entonces Mismo rechazo, sin ejecutar nada

  Escenario: Usuario que no es administrador
    Cuando bruno@ manda el envío de 'Procesar carga' con una entidad válida
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.' y no se carga nada

  Escenario: Envío falsificado
    Cuando ana@ manda el envío sin el código de seguridad de la página
    Entonces Ve 'La página venció. Volvé a cargarla e intentá de nuevo.' y no se carga nada

  # Reglas que este caso verifica:
  #   - Una entidad que no está en el catálogo se rechaza sin ejecutar nada
  #   - Solo el administrador puede cargar, aunque mande el envío a mano
  #   - Sin el código de seguridad no se carga nada
