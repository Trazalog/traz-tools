# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-172.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-172-174-175.cuota.spec.ts

@adm @ADM-UC-172
Característica: Ver el uso de IA de mi empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Uso de IA

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y MinTest_SJ en Free con 21 de 30: bruno@ 15 y carla@ 6; man_get_equipos 15, man_get_ots 6; 3 rechazos fuera del plan de bruno@ con man_crear_ot

  Escenario: Camino principal
    Cuando Abre Uso de IA desde el menú del Portal
    Entonces Ve 'Uso de IA', 'Consultas de IA de tu empresa en el período del plan 🥉 Free.' y '⬇ Exportar CSV'
    Y cuando Mira la tarjeta
    Entonces Ve '21 / 30 esta semana' con la barra normal y 'Se renueva el lunes 2/11 a las 00:00'
    Y cuando Mira por persona y por herramienta
    Entonces Ve Bruno Díaz 15, Carla Ruiz 6, Ana Pérez 0; Consultar equipos 15 ok, Consultar órdenes de trabajo 6 ok, Crear orden de trabajo con '🥈 Team', 0 ok y '3 fuera del plan'
    Y cuando Mira las consultas por día y los períodos anteriores
    Entonces Ve una barra por día de 26/10 a 1/11 y los últimos períodos con usadas y cuota, y 'bloqueado 2 días' en el que llegó al tope
    Y cuando Toca '⬇ Exportar CSV'
    Entonces Descarga el detalle del período con fecha, persona, herramienta y resultado

  Escenario: Aviso
    Cuando Con 24 de 30 abre Uso de IA
    Entonces Ve la barra ámbar y 'Te quedan 6 consultas · avisamos por correo'

  Escenario: Bloqueado
    Cuando Con 30 de 30 abre Uso de IA
    Entonces Ve el cartel rojo 'Sin consultas hasta el lunes 2/11 00:00', 'Pedir cambio de plan' y lo que ve el usuario en Claude
    Y cuando Toca 'Pedir cambio de plan'
    Entonces Se abre Plan con la comparativa

  Escenario: Sin IA
    Cuando La administradora de Prueba SinIA abre Uso de IA
    Entonces Ve 'Tu plan no incluye IA' y el botón 'Ver qué trae cada plan', que lleva a Plan

  Escenario: Ilimitado
    Cuando La administradora de una empresa Enterprise abre Uso de IA
    Entonces Ve lo consumido sin barra ni tope

  Escenario: Con bonificación
    Cuando Con 30 de 30 y 5 bonificadas abre Uso de IA
    Entonces Ve '30 / 35' y la barra en estado aviso

  Escenario: No es administrador
    Cuando Un usuario sin rol Administrador entra a la dirección de Uso de IA
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - La tarjeta muestra un solo estado: normal, aviso, bloqueado, sin IA o ilimitado
  #   - El aviso empieza en el porcentaje de la variable aviso_cuota_porcentaje
  #   - El total es la cuota más la bonificación del período
  #   - Por persona cuenta las consultas ok; por herramienta, ok y rechazadas con su motivo
  #   - Exportar respeta el período mostrado
  #   - Solo el administrador de la empresa activa entra; la empresa sale de la sesión
  #   - 'bloqueado <N> días' en Períodos anteriores son los días enteros entre que se llegó al tope y el fin del período, redondeado hacia arriba; si nunca llegó, no se muestra

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados
