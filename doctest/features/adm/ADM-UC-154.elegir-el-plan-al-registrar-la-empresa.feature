# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-154.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-154.registro-plan.spec.ts

@adm @ADM-UC-154
Característica: Elegir el plan al registrar la empresa

  Quién lo hace: Visitante
  Dónde: Registro del módulo → Elegí tu plan (traz-comp-adm/register/elegirPlan) · Registro del módulo → Datos de la empresa · Portal de la empresa → Plan

  Antecedentes:
    Dado Un visitante activó su cuenta en la registración del módulo y completó el formulario de registro
    Y Planes activos Free (plan base, gratuito, sin vencimiento), Team, Business y Enterprise

  Escenario: Camino principal
    Cuando Llega al paso del plan
    Entonces Ve 'Registro · paso 3 de 4 · Tu plan', 'Elegí cómo arrancar' y las tarjetas de los planes; Freemium está preseleccionado con 'Recomendado para empezar', 'Hasta 5 usuarios', Mantenimiento, Almacenes, Herramientas y '30 consultas de IA por semana'
    Y cuando Toca '✔ Seguir con Freemium' y completa los datos de la empresa
    Entonces Termina el registro como siempre y llega a la página de bienvenida
    Y cuando Entra al Portal de su empresa nueva
    Entonces Plan muestra Free como 'Tu plan actual' y Funcionalidades tiene activas las del plan Free en el orden del catálogo
    Y cuando El superusuario abre Registros
    Entonces Ve '🆕 Alta por registro' con Free 'Activa · sin aprobación' y el resultado de la notificación a infraestructura

  Escenario: Plan pago
    Cuando Otro visitante toca 'Pedir Team' y completa los datos de la empresa
    Entonces La empresa se crea en Free; no se le piden datos de pago
    Y cuando Entra al Portal de su empresa y abre Plan
    Entonces Ve 'Tu plan Team está pendiente de aprobación por Trazalog' con 'Cancelar pedido'
    Y cuando El superusuario revisa su correo y Registros
    Entonces Recibió el correo; en Registros está el alta con 'Pedido: 🥈 Team · opera en Free mientras tanto' y 'Pendiente de aprobación', y el pedido Free → Team con origen registro

  Escenario: Volver
    Cuando En el paso del plan toca '← Volver'
    Entonces Vuelve al paso anterior del registro sin perder lo cargado

  Escenario: Plan manipulado
    Cuando Manda el paso con el número de un plan dado de baja
    Entonces Vuelve al paso con 'Elegí un plan de la lista.'

  Escenario: Falla el paso del plan
    Cuando Termina los datos de la empresa con el recurso de plan detenido a propósito (ambiente de prueba)
    Entonces Ve el mensaje de error del registro y la empresa no queda creada a medias

  Escenario: El registro de DNATO no cambia
    Cuando Un visitante se registra por la registración de DNATO
    Entonces No ve ningún paso de plan y el registro funciona como hoy

  # Reglas que este caso verifica:
  #   - El plan base está preseleccionado
  #   - Un plan gratuito o de prueba se activa al crear la empresa, con su vencimiento si lo tiene
  #   - Otro plan deja la empresa en el plan base con un pedido pendiente de origen registro, sin datos de pago
  #   - Las funcionalidades del plan con que arranca quedan activas en el orden del catálogo
  #   - Cada alta deja un evento en Registros y avisa a infraestructura sin frenar el registro
  #   - El servidor solo acepta planes activos
  #   - Si el paso del plan falla, la empresa no queda a medias
  #   - El registro de DNATO no cambia

  # Datos de prueba:
  #   visitante: correo de prueba inventado (por ejemplo visitante.plan@example.com), nunca de un cliente real
  #   ambiente: registración del módulo en una copia de DEMO
