# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-217.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-217-218.tablero-tools.spec.ts

@adm @ADM-UC-217
Característica: Ver mi plan y uso en el tablero de Tools

  Quién lo hace: Administrador
  Dónde: Tools → tablero del Administrador (al entrar)

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ, plan Free cargado a mano, 5 de 5 lugares y 21 de 30 consultas de IA en la semana
    Y bruno@ es Supervisor de MinTest_SJ

  Escenario: Camino principal
    Cuando ana@ entra a Tools
    Entonces Cae en el tablero de siempre y ve, debajo del saludo y la empresa, la tarjeta de plan y uso: '🥉 Free', 'Lugares 5 de 5', 'IA 21 de 30 esta semana' con su barra y 'Se renueva el lunes 2/11'
    Y cuando Mira los avisos de la tarjeta
    Entonces Ve 'Llegaste al tope de 5 usuarios de tu plan'
    Y cuando Toca 'Ir a Mi empresa →'
    Entonces Se abre el Inicio del Portal
    Y cuando Vuelve al tablero y mira los indicadores de operación
    Entonces Las cajas de indicadores se ven y se ordenan igual que antes

  Escenario: Pedido pendiente
    Cuando MinTest_SJ pidió pasar a Team y ana@ entra a Tools
    Entonces La tarjeta muestra '⏳ Pedido pendiente: Team'

  Escenario: Vencimiento próximo y plan vencido
    Cuando La administradora de una empresa con plan de prueba que vence en 5 días entra a Tools
    Entonces La tarjeta avisa que su plan vence en esa fecha
    Y cuando La administradora de una empresa con plan vencido entra a Tools
    Entonces La tarjeta dice 'El período de prueba de tu empresa terminó'

  Escenario: No es administrador
    Cuando bruno@ entra a Tools
    Entonces Cae donde caía siempre y no ve ninguna tarjeta de plan
    Y cuando bruno@ escribe a mano la dirección del tablero
    Entonces No ve la tarjeta de plan y uso

  Escenario: La tarjeta no se refresca sola
    Cuando ana@ deja el tablero abierto mientras una persona hace consultas al agente
    Entonces La tarjeta no cambia hasta que vuelve a entrar al tablero

  # Reglas que este caso verifica:
  #   - La tarjeta muestra plan e ícono, lugares sobre tope, IA del período con barra y renovación, pedido pendiente y avisos críticos
  #   - Los avisos críticos son vencimiento próximo, plan vencido y tope alcanzado
  #   - La tarjeta lleva al Portal
  #   - Los indicadores de operación no cambian
  #   - Quien no es administrador no ve la tarjeta, ni entrando por la dirección
  #   - La tarjeta se dibuja una sola vez al abrir el tablero

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base con plan_id cargado a mano en la base de prueba
