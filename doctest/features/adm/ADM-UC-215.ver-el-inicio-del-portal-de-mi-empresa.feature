# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-215.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-215-216.inicio-avisos.spec.ts

@adm @ADM-UC-215
Característica: Ver el Inicio del Portal de mi empresa

  Quién lo hace: Administrador
  Dónde: Tools → barra superior → 🏢 Mi empresa · Portal de la empresa → 🏠 Inicio

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ, plan Free (tope 5 usuarios, 30 consultas de IA por semana) cargado a mano en la base de prueba
    Y MinTest_SJ usa 5 de 5 lugares, con 1 invitación sin aceptar, y lleva 21 consultas de 30 en la semana que se renueva el lunes 2/11
    Y MinTest_SJ no tiene pedido de cambio de plan pendiente

  Escenario: Camino principal
    Cuando En Tools toca '🏢 Mi empresa'
    Entonces Se abre el Inicio del Portal con 'Hola, Ana' y 'Lo que tenés que controlar de MinTest_SJ. Los indicadores de operación (KPIs) siguen en el tablero de Tools.'
    Y cuando Mira las tres tarjetas
    Entonces Plan: '🥉 Free', '5 usuarios · 30 consultas de IA por semana', 'Ver planes →'. Lugares del plan: '5 de 5', 'Tope alcanzado · 1 invitación sin aceptar'. Consultas de IA esta semana: '21 de 30', 'Se renueva el lunes 2/11 00:00'
    Y cuando Mira el resto de la pantalla
    Entonces Ve 'Requiere tu atención' con los avisos y los accesos 'Usuarios y accesos', 'Menús por rol o persona', 'Funcionalidades activas' y 'Actividad de la empresa'; no ve ningún indicador de operación
    Y cuando Toca '👥 Invitar usuario'
    Entonces Se abre Usuarios con el formulario de invitar
    Y cuando Vuelve al Inicio y toca '📊 Tablero de Tools'
    Entonces Vuelve al tablero de Tools con la misma sesión

  Escenario: Con pedido pendiente
    Cuando MinTest_SJ pidió pasar a Team y ana@ abre el Inicio
    Entonces Debajo de la tarjeta Plan ve '⏳ Pediste pasar al plan Team'

  Escenario: Plan ilimitado o sin IA
    Cuando La administradora de una empresa Enterprise abre el Inicio
    Entonces La tarjeta de IA muestra las consultas usadas y 'sin tope'
    Y cuando La administradora de una empresa con plan sin IA abre el Inicio
    Entonces La tarjeta de IA dice 'Tu plan no incluye IA'

  Escenario: Empresa sin plan asignado
    Cuando La administradora de una empresa sin plan (antes de la migración M-3) abre el Inicio
    Entonces La tarjeta Plan dice 'Tu empresa todavía no tiene un plan asignado', Lugares muestra los usados 'sin tope' y la IA, como ilimitada

  Escenario: Quedan lugares
    Cuando Una empresa con 3 de 5 lugares abre el Inicio
    Entonces La tarjeta Lugares dice '3 de 5' y 'Te quedan 2'

  Escenario: El resumen no responde
    Cuando Con el recurso de resumen detenido a propósito, ana@ abre el Inicio
    Entonces Las tarjetas muestran '—', ve 'No pudimos cargar los datos de tu plan. Probá de nuevo en un rato.' y los accesos funcionan

  Escenario: Usuario que no es administrador
    Cuando bruno@ entra a la dirección del Portal
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Las tres tarjetas muestran el plan, los lugares usados sobre el tope y la cuota de IA del período con su renovación
  #   - El pedido pendiente se ve debajo de la tarjeta Plan
  #   - Ilimitado y sin IA se muestran distinto
  #   - Una empresa sin plan ve que no tiene plan asignado, sin tope
  #   - La tarjeta Lugares dice si se llegó al tope o cuántos quedan
  #   - No se muestran indicadores de operación
  #   - Si el resumen falla, la pantalla lo dice y los accesos siguen andando
  #   - Solo el administrador de la empresa activa entra

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (CP-104), con nombres inventados; plan_id cargado a mano (M-3 es REQ-016)
