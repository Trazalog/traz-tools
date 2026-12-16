# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-150.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-150.plan-comparativa.spec.ts

@adm @ADM-UC-150
Característica: Comparar los planes y ver lo que gano

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Plan

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y MinTest_SJ en Free (gratuito, ya usado), sin pedido pendiente
    Y Planes activos Free, Team (USD 79 / mes), Business (USD 179 / mes), Enterprise (Consultar) y Prueba Business (gratuito, 30 días)

  Escenario: Camino principal
    Cuando Abre Plan desde el menú del Portal
    Entonces Ve 'Plan' y 'Los cambios de plan los aprueba Trazalog. El cobro se maneja aparte. Si bajás de plan, tus datos se conservan.'
    Y cuando Mira la tabla 'Qué incluye'
    Entonces Ve una columna por plan con ícono, nombre y precio; Free dice 'Tu plan actual'; filas Usuarios ('hasta 5', 'hasta 15', 'hasta 40', 'sin límite'), Consultas de IA ('30 por semana', '1.000 por mes', '4.000 por mes', 'sin límite') y las funcionalidades agrupadas por Mantenimiento, Almacenes, Herramientas (Pañol), Procesos y producción e IA (herramientas MCP)
    Y cuando Mira la columna de Team
    Entonces Ve en verde lo que suma respecto de Free: 'hasta 15', '1.000 por mes', Ajustes de stock y Crear orden de trabajo
    Y cuando Mira el pie de las columnas
    Entonces Free dice 'Tu plan actual' sin botón; Prueba Business dice 'gratuito · ya usado' sin botón; Team y Business tienen 'Pedir cambio a Team' y 'Pedir cambio a Business'; Enterprise tiene 'Consultar'

  Escenario: Plan vencido
    Cuando La administradora de Empresa Test, con el plan de prueba vencido el 31/10, abre el Portal
    Entonces Se abre en Plan con '⏰ Tu período de prueba terminó el 31/10' y el texto de que sus usuarios pueden entrar pero todo está fuera de plan
    Y cuando Mira la comparativa
    Entonces Solo están Team, Business y Enterprise con su botón; Free y Prueba Business figuran 'ya usado'

  Escenario: Lo que no es una funcionalidad
    Cuando Busca en las filas las opciones del catálogo sin publicar y las raíces sin dirección
    Entonces No están Preventivos (sin publicar) ni 'Mantenimiento' como fila: aparece solo como título del grupo

  Escenario: No es administrador
    Cuando Un usuario sin rol Administrador entra a la dirección de Plan
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Las columnas son los planes activos en su orden, con su precio o 'Consultar'
  #   - Las filas son las funcionalidades publicadas agrupadas por módulo, sin las raíces sin dirección
  #   - Lo que suma respecto del plan actual va en verde
  #   - El plan actual no tiene botón; un gratuito ya usado dice 'ya usado' sin botón
  #   - Con el plan vencido, el Portal abre en Plan y solo se ofrecen planes no gratuitos
  #   - Solo el administrador de la empresa activa entra

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), MinTest_SJ y Empresa Test, con nombres inventados
