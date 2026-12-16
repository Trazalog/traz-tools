# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-190.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-190.presentacion.spec.ts

@adm @ADM-UC-190
Característica: Ver qué trae una funcionalidad de otro plan

  Quién lo hace: Supervisor
  Dónde: Tools → menú lateral → opción sombreada · Vista de presentación (traz-comp-adm/presentacion/<módulo>/<opción>)

  Antecedentes:
    Dado MinTest_SJ en Free; Procesos está en Business; la variable menu_resuelto_en_tools está encendida (REQ-009)
    Y bruno@ Supervisor con sesión iniciada en Tools
    Y Procesos tiene el texto de presentación 'Diseñá y ejecutá tus procesos (permisos de trabajo, inspecciones, reportes de incidentes) con aprobaciones y trazabilidad.'

  Escenario: Camino principal
    Cuando En el menú lateral toca 'Procesos', sombreada con '🥇'
    Entonces Se abre la vista de presentación dentro de Tools
    Y cuando Mira la tarjeta
    Entonces Ve el ícono 🥇, 'Procesos', 'No está en tu plan Free · está incluido en el plan Business', el texto de presentación y '👍 Me interesa'
    Y cuando Mira el fondo
    Entonces Ve tarjetas y una tabla esfumadas con datos de relleno, sin ningún proceso real de su empresa
    Y cuando Se revisa lo que bajó el navegador
    Entonces No contiene datos de procesos ni de la empresa: solo nombre, textos, íconos y planes

  Escenario: Plan vencido
    Cuando Una persona de Empresa Test (plan de prueba vencido) toca cualquier opción del menú, todas sombreadas
    Entonces Ve 'El período de prueba de tu empresa terminó' y 'Pedile a tu administrador que elija un plan', con el ícono del plan no gratuito de menor orden que trae esa opción y 'Me interesa'

  Escenario: Ya está en su plan
    Cuando bruno@ escribe la dirección de la vista de presentación de Stock
    Entonces Ve 'Esta funcionalidad ya está en tu plan.' con 'Abrir'

  Escenario: No corresponde
    Cuando bruno@ escribe la dirección de la vista de Indicadores (sin activar), de Alta de equipo (sin acceso para Supervisor) o de una opción que no existe
    Entonces Ve 'Esta página no está disponible.' sin ningún dato de la funcionalidad

  Escenario: Texto con código
    Cuando El superusuario pone en el texto de presentación '<b>Procesos</b>' y bruno@ abre la vista
    Entonces Ve el texto tal cual, sin formato

  Escenario: Sin sesión
    Cuando Sin haber iniciado sesión, se pide la dirección de la vista
    Entonces Lleva al ingreso, como el resto del módulo

  # Reglas que este caso verifica:
  #   - La vista se muestra solo para funcionalidades de otro plan para la persona, o con el plan vencido
  #   - El servidor no envía datos de la empresa; el fondo es de relleno
  #   - El plan mostrado es el de menor orden que la trae; con el plan vencido, el no gratuito de menor orden
  #   - Lo que ya está en el plan dice 'ya está en tu plan'; lo sin activar, sin acceso o inexistente, 'no disponible'
  #   - El texto de presentación se muestra escapado
  #   - Desde el menú de Tools se abre dentro de Tools

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), MinTest_SJ y Empresa Test, con nombres inventados
