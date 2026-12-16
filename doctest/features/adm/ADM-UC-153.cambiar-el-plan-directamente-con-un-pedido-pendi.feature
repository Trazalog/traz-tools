# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-153.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-153.plan-cambio-directo.spec.ts

@adm @ADM-UC-153
Característica: Cambiar el plan directamente con un pedido pendiente

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas → Plan · Portal de la empresa → Plan

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Yudica en Business con pedido pendiente a Enterprise (29/10, 'cerramos minera nueva')

  Escenario: Camino principal
    Cuando Toca 'Plan' en la fila de Yudica, elige Enterprise y confirma
    Entonces Ve 'Yudica pasó al plan Enterprise. Avisamos por correo a sus administradores.' y la columna Pedido queda vacía
    Y cuando Abre Registros → Pedidos de plan
    Entonces El pedido de Yudica figura 'cancelado' con motivo 'resuelto por cambio directo'
    Y cuando Se revisan el correo de la administradora de Yudica y la auditoría
    Entonces Recibió el aviso del cambio de plan y de que su pedido quedó resuelto; la auditoría tiene empresa.cambiar_plan con origen consola y pedido.cancelar
    Y cuando La administradora abre Plan
    Entonces Ve Enterprise como 'Tu plan actual' y ningún pedido pendiente; puede pedir otro

  Escenario: Cambio directo a otro plan
    Cuando Con el pedido a Enterprise pendiente, cambia Yudica directamente a Team
    Entonces El pedido queda igual 'cancelado' con motivo 'resuelto por cambio directo' y Yudica queda en Team

  Escenario: Sin pedido pendiente
    Cuando Cambia directamente el plan de MinTest_SJ, que no tiene pedido
    Entonces Se cambia como en REQ-008 y no se crea ni cancela ningún pedido

  Escenario: Falla en el medio
    Cuando Cambia el plan con la base que rechaza la cancelación del pedido a propósito (ambiente de prueba)
    Entonces No cambia ni el plan ni el pedido, y ve 'No pudimos guardar. Probá de nuevo en un rato.'

  # Reglas que este caso verifica:
  #   - El cambio directo cancela el pedido pendiente con motivo 'resuelto por cambio directo', sea al plan pedido o a otro
  #   - Plan y pedido cambian en la misma operación: o los dos o ninguno
  #   - Los administradores reciben correo
  #   - Queda en la auditoría el cambio de plan y la cancelación

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), Yudica y MinTest_SJ, con nombres inventados
