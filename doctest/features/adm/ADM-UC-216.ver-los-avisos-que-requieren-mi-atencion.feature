# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-216.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-215-216.inicio-avisos.spec.ts

@adm @ADM-UC-216
Característica: Ver los avisos que requieren mi atención

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 🏠 Inicio → Requiere tu atención

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ, plan Free cargado a mano
    Y El 28/10 el superusuario quitó 'Órdenes de trabajo' del plan Free
    Y El 24/10 ana@ invitó a Darío Gómez, que no aceptó; la invitación vence el 31/10
    Y Hoy es 30/10

  Escenario: Camino principal
    Cuando ana@ abre el Inicio
    Entonces En 'Requiere tu atención' ve '⚠️ Se quitó "Órdenes de trabajo" del plan Free' con 'Pasó a mostrarse sombreada en el menú de tus usuarios (28/10).' y 'Ver funcionalidades'
    Y cuando Mira el segundo aviso
    Entonces Ve '✉️ Darío Gómez todavía no aceptó la invitación', 'Enviada el 24/10, vence el 31/10.' y 'Reenviar'
    Y cuando Toca 'Reenviar'
    Entonces Se reenvía la invitación como en Usuarios (REQ-007) y el aviso muestra la nueva fecha de vencimiento
    Y cuando Mira el pie
    Entonces Ve 'Nada más por ahora. Los avisos salen de la actividad de los últimos 30 días.'

  Escenario: Cuota agotada
    Cuando MinTest_SJ usó las 30 consultas de la semana y ana@ abre el Inicio
    Entonces Ve '🤖 Tu empresa usó las 30 consultas de IA de esta semana', 'Se renueva el lunes 2/11 00:00.' y 'Ver uso de IA'

  Escenario: El plan bajó el tope
    Cuando El superusuario bajó el tope del plan Free de 5 a 3 hace 5 días
    Entonces Ve un aviso de que el plan Free ahora permite 3 usuarios, con 'Ver plan'

  Escenario: Vencimiento próximo y plan vencido
    Cuando Una empresa con plan de prueba que vence en 5 días abre el Inicio
    Entonces Ve el aviso de que su plan vence en esa fecha, con 'Ver planes'
    Y cuando Una empresa con el plan vencido abre el Inicio
    Entonces Ve primero 'El período de prueba de tu empresa terminó', con 'Ver planes'

  Escenario: Pasaron más de 30 días
    Cuando Con fecha 1/12, ana@ abre el Inicio
    Entonces Ya no ve el aviso de 'Órdenes de trabajo'

  Escenario: Se resolvió
    Cuando Darío acepta la invitación y ana@ vuelve al Inicio
    Entonces El aviso de la invitación ya no aparece

  Escenario: Restricción de otro plan
    Cuando El superusuario quitó una funcionalidad del plan Business y ana@ (plan Free) abre el Inicio
    Entonces No ve ese aviso

  Escenario: Sin avisos
    Cuando La administradora de una empresa sin novedades abre el Inicio
    Entonces Ve 'No hay nada que requiera tu atención.'

  # Reglas que este caso verifica:
  #   - Las restricciones del plan actual de la empresa de los últimos 30 días generan un aviso
  #   - Las invitaciones sin aceptar generan un aviso con fecha de envío y vencimiento, y se pueden reenviar desde ahí
  #   - La cuota agotada genera un aviso con la renovación
  #   - El vencimiento próximo y el plan vencido generan un aviso, y el plan vencido va primero
  #   - Lo de más de 30 días no aparece
  #   - Lo que se resolvió deja de aparecer
  #   - Las restricciones de otros planes no aparecen
  #   - Sin avisos, la pantalla lo dice

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (CP-104), con filas de auditoría cargadas con las fechas del escenario
