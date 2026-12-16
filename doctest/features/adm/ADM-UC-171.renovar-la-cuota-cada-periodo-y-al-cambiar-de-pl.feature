# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-171.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-170-171-173.cuota-servicio.spec.ts

@adm @ADM-UC-171
Característica: Renovar la cuota cada período y al cambiar de plan

  Quién lo hace: Superusuario
  Dónde: Proceso diario (sin pantalla) → Portal → Uso de IA · Consola → Empresas → Plan

  Antecedentes:
    Dado El proceso de renovación está programado en el servidor de prueba
    Y MinTest_SJ en Free (30 por semana, renovación lunes), período 26/10 → 2/11 con 21 consumidas

  Escenario: Camino principal
    Cuando Corre el proceso el lunes 2/11 a las 00:05
    Entonces Existe el período 2/11 → 9/11 con cuota 30 y 0 consumidas; el anterior quedó con 21
    Y cuando La administradora abre Uso de IA
    Entonces Ve '0 / 30 esta semana' y 'Se renueva el lunes 9/11 a las 00:00', y en Períodos anteriores '26/10 → 1/11 · 21 · 30'
    Y cuando Corre el proceso otra vez el mismo día
    Entonces No abre otro período ni cambia nada

  Escenario: Cambio de plan a mitad de período
    Cuando Con 21 de 30, el superusuario pasa MinTest_SJ a Team (1.000 por mes, día 1)
    Entonces El período en curso tiene cuota 1.000, consumidas 21 y fin el 1/12 00:00

  Escenario: Pedido aprobado
    Cuando El superusuario aprueba un pedido de MinTest_SJ a Team
    Entonces El período en curso se recalcula igual que en el cambio directo

  Escenario: El proceso no corrió
    Cuando El proceso no corre el lunes y corre el martes
    Entonces Abre el período 2/11 → 9/11, sin perder consumos hechos el lunes al vuelo

  Escenario: Bonificación no pasa al período siguiente
    Cuando MinTest_SJ tenía 5 bonificadas y corre la renovación
    Entonces El período nuevo arranca con 0 bonificadas

  Escenario: Plan mensual
    Cuando Corre el proceso el 1/12 con Yudica en Business (4.000 por mes, día 1)
    Entonces Se abre el período 1/12 → 1/1 con cuota 4.000

  # Reglas que este caso verifica:
  #   - El período sigue el plan: semana desde el día de renovación, mes desde el día N, a las 00:00 de la zona horaria de la variable
  #   - El proceso abre lo que falta; correrlo dos veces o saltear días no duplica ni pierde
  #   - Al cambiar de plan, el período en curso toma cuota y fin del plan nuevo y no descuenta lo consumido; si el período queda más largo (semanal → mensual), lo ya consumido cuenta para el período largo
  #   - Si el plan pasa a cuota 0 a mitad de período, el período queda con cuota 0 y el servicio responde sin_ia desde ese momento
  #   - El recálculo vale para el cambio directo, el pedido aprobado y el registro
  #   - La bonificación es del período en curso

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados; fecha de hoy jueves 29/10/2026
