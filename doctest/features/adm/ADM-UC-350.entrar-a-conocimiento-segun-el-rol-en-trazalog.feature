# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-350.yaml (versión 1.0, validado 2026-12-28).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-350-351.conocimiento.spec.ts

@adm @ADM-UC-350
Característica: Entrar a Conocimiento según el rol en Trazalog

  Quién lo hace: Usuario
  Dónde: Conocimiento (dirección traz-comp-adm/conocimiento) · Conocimiento → Entrevistas, Documentos, Temas, Validación cruzada · Conocimiento → Curaduría, Conocimiento, Opiniones de los usuarios, Entrevista inicial (solo curador)

  Antecedentes:
    Dado Usuarios de prueba con membresía en la empresa de Trazalog: uno con el rol 'Experto Trazalog' y otro con 'Curador Trazalog'
    Y Un usuario de una empresa cliente, sin rol en Trazalog
    Y El motor de los agentes prendido

  Escenario: Camino principal
    Cuando La curadora entra a la dirección de Conocimiento
    Entonces Ve el Inicio con las 8 tarjetas y la barra lateral con las 8 pantallas; abajo dice 'Curador Trazalog'
    Y cuando Abre cada una de las 8 pantallas
    Entonces Cada una muestra su título y sus datos, sin carteles de error

  Escenario: Experto
    Cuando El experto entra a Conocimiento
    Entonces La barra lateral muestra solo Entrevistas, Documentos, Temas y Validación cruzada; abajo dice 'Experto Trazalog'
    Y cuando Escribe la dirección de Curaduría
    Entonces Ve 'No tenés acceso' y no ve nada de Curaduría

  Escenario: Usuario de un cliente
    Cuando Un usuario de una empresa cliente entra a la dirección de Conocimiento
    Entonces Ve 'No tenés acceso'

  Escenario: Sin sesión
    Cuando Sin haber iniciado sesión, entra a la dirección de Conocimiento
    Entonces Lo lleva a la pantalla de ingreso

  Escenario: Envío sin el código de seguridad
    Cuando Con sesión de curadora, se manda un pedido al motor sin el código de seguridad de la página
    Entonces Se rechaza (403) y no cambia nada

  # Reglas que este caso verifica:
  #   - A Conocimiento entran solo expertos y curadores de Trazalog, y el súper usuario como curador
  #   - Las pantallas del curador no se abren con el rol de experto, ni escribiendo la dirección
  #   - El motor responde con el mismo permiso que las pantallas
  #   - Todo envío lleva el código de seguridad de la página

  # Datos de prueba:
  #   experto: DOCTEST_<ENTORNO>_CONOCIMIENTO_EXPERTO_USER / _PASS en doctest/.env
  #   curador: DOCTEST_<ENTORNO>_CONOCIMIENTO_CURADOR_USER / _PASS en doctest/.env
  #   cliente: DOCTEST_<ENTORNO>_CONOCIMIENTO_CLIENTE_USER / _PASS en doctest/.env
