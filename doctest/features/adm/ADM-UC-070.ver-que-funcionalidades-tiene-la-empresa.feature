# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-070.yaml (versión 1.0, validado 2026-12-01).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-070.funcionalidades-ver.spec.ts

@adm @ADM-UC-070
Característica: Ver qué funcionalidades tiene la empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Funcionalidades (dirección traz-comp-adm/portal/funcionalidades)

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y La empresa de prueba está en el plan Free (orden 1); Team (orden 2) trae además Ajustes de stock y la herramienta 'IA: crear orden de trabajo'; Business (orden 3) trae además Procesos y Producción
    Y La empresa tiene activas Equipos, Órdenes de trabajo, Stock, Herramientas e 'IA: consultar equipos', y apagada Indicadores; Preventivos está sin publicar

  Escenario: Camino principal
    Cuando Abre 'Funcionalidades' en el menú del Portal
    Entonces Ve '🥉 Plan Free' en la cabecera y el texto 'Elegí qué usa tu empresa dentro del plan 🥉 Free y ordenalas arrastrando…'
    Y cuando Mira el grupo '✅ Activas'
    Entonces Ve las cinco activas en su orden, con su módulo e interruptor encendido; 'IA: consultar equipos' está bajo el rótulo '🤖 IA'
    Y cuando Mira el grupo '💤 Sin activar'
    Entonces Ve Indicadores con el interruptor apagado
    Y cuando Mira el grupo '💎 De otros planes'
    Entonces Ve Ajustes de stock e 'IA: crear orden de trabajo' con '🥈 Team', y Procesos y Producción con '🥇 Business', sin interruptor

  Escenario: Sin publicar
    Cuando Busca Preventivos en los tres grupos
    Entonces No aparece en ninguno

  Escenario: Plan más bajo
    Cuando El superusuario agrega Procesos también a Team; el administrador vuelve a abrir Funcionalidades
    Entonces Procesos figura ahora con '🥈 Team', el plan de menor orden que la trae

  Escenario: Plan vencido
    Cuando Con la empresa en estado plan vencido, abre Funcionalidades
    Entonces Ve 'Tu período de prueba terminó.' y todas las funcionalidades en '💎 De otros planes', cada una con el plan no gratuito de menor orden que la trae

  Escenario: Empresa sin plan
    Cuando Con una empresa que todavía no tiene plan asignado, abre Funcionalidades
    Entonces Ve todo lo publicado como 'Activas' o 'Sin activar', y nada en 'De otros planes'

  Escenario: Usuario que no es administrador
    Cuando Un usuario sin rol de administrador entra a la dirección de Funcionalidades
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Solo el administrador de la empresa activa ve sus funcionalidades
  #   - Tres grupos según R1: en el plan y activa, en el plan y apagada, fuera del plan
  #   - Lo sin publicar no aparece en ningún grupo
  #   - Lo de otro plan muestra el plan de menor orden que lo trae y no tiene interruptor
  #   - Con plan vencido todo es de otro plan, con el plan no gratuito de menor orden
  #   - Las herramientas de IA aparecen bajo 'IA'

  # Datos de prueba:
  #   empresa: empresa de prueba con plan_id de Free y filas en seg.empresas_funcionalidades cargadas a mano
  #   planes: Free, Team y Business del fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1)
