# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-175.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-172-174-175.cuota.spec.ts

@adm @ADM-UC-175
Característica: Ver cuánta IA queda desde la barra

  Quién lo hace: Administrador
  Dónde: Tools → barra superior · Portal de la empresa → barra superior y Usuarios

  Antecedentes:
    Dado MinTest_SJ en Free con 21 de 30; ana@ administradora, bruno@ Supervisor

  Escenario: Camino principal
    Cuando ana@ entra a Tools
    Entonces Ve '🤖 21/30' al lado de '🏢 Mi empresa'
    Y cuando Toca el indicador
    Entonces Se abre Uso de IA en el Portal
    Y cuando Mira la barra del Portal y Usuarios
    Entonces Ve '🤖 21/30 esta semana' arriba y, en Usuarios, la columna 'IA esta semana' con Bruno 15 y Carla 6

  Escenario: No es administrador
    Cuando bruno@ entra a Tools
    Entonces No ve el indicador ni '🏢 Mi empresa'

  Escenario: El Contexto no responde
    Cuando Con el servicio Contexto detenido a propósito, ana@ entra a Tools
    Entonces La barra se ve como hoy, sin indicador ni botones, y puede trabajar

  Escenario: Ilimitado y mensual
    Cuando La administradora de una empresa Enterprise entra a Tools
    Entonces Ve '🤖 <consumidas>' sin tope
    Y cuando La administradora de una empresa Team entra al Portal
    Entonces Ve '🤖 <N>/1.000 este mes'

  # Reglas que este caso verifica:
  #   - El indicador lo ve solo el administrador de la empresa activa
  #   - Muestra consumidas sobre cuota más bonificación del período, o solo consumidas si es ilimitado
  #   - Con cuota 0 (sin IA), el indicador no se muestra
  #   - El indicador se muestra ámbar en aviso y rojo en bloqueado, con el mismo umbral de la variable
  #   - Si el Contexto falla, la barra de Tools queda como hoy
  #   - La columna de Usuarios cuenta las consultas ok de cada persona en el período

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados
