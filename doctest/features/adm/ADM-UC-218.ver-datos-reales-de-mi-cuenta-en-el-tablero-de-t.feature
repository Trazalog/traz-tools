# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-218.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-217-218.tablero-tools.spec.ts

@adm @ADM-UC-218
Característica: Ver datos reales de mi cuenta en el tablero de Tools

  Quién lo hace: Administrador
  Dónde: Tools → tablero del Administrador (al entrar)

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ, plan Free cargado a mano
    Y MinTest_SJ tiene activas funcionalidades de Mantenimiento y Almacenes, y ninguna de Herramientas
    Y MinTest_SJ tiene actividad reciente (invitación, baneo, menú asignado)

  Escenario: Camino principal
    Cuando ana@ entra a Tools
    Entonces La píldora de la empresa y la caja 'Suscripción' dicen '🥉 Free' en vez de 'Freemium'
    Y cuando Mira 'Módulos habilitados'
    Entonces Ve solo Mantenimiento y Almacenes, cada uno con cuántas funcionalidades activas tiene
    Y cuando Mira 'Últimos movimientos de tu cuenta'
    Entonces Ve las cinco últimas acciones de su empresa con los mismos textos de Actividad y 'Ver toda la actividad →'
    Y cuando Toca 'Ver toda la actividad →'
    Entonces Se abre la Actividad de la empresa en el Portal

  Escenario: El Contexto no responde
    Cuando Con el servicio Contexto detenido a propósito, ana@ entra a Tools
    Entonces El tablero se ve exactamente como antes de este cambio: 'Freemium', Mantenimiento, Almacenes y Herramientas, sin tarjeta de plan ni últimos movimientos, y los indicadores de operación andan

  Escenario: Módulo sin montar
    Cuando En un ambiente sin el módulo Administración, ana@ entra a Tools
    Entonces El tablero se ve como antes de este cambio

  Escenario: Empresa sin funcionalidades activas registradas
    Cuando La administradora de una empresa sin ninguna funcionalidad activa en el módulo entra a Tools
    Entonces Ve los tres módulos de siempre

  Escenario: Empresa sin plan
    Cuando La administradora de una empresa sin plan asignado entra a Tools
    Entonces La caja 'Suscripción' dice que la empresa todavía no tiene un plan asignado

  Escenario: Sin actividad
    Cuando La administradora de una empresa recién creada entra a Tools
    Entonces 'Últimos movimientos de tu cuenta' dice 'Todavía no hay actividad registrada.'

  # Reglas que este caso verifica:
  #   - La suscripción muestra el plan real de la empresa
  #   - Los módulos habilitados son los que tienen funcionalidades activas en la empresa
  #   - Los últimos movimientos son la actividad real de la empresa
  #   - Si el Contexto falla o el módulo no está, el tablero queda como hoy
  #   - Sin funcionalidades activas registradas se muestran los módulos de siempre
  #   - Una empresa sin plan ve que no tiene plan asignado
  #   - Sin actividad, la lista lo dice

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base con funcionalidades activadas en seg.empresas_funcionalidades (REQ-006 / M-4)
