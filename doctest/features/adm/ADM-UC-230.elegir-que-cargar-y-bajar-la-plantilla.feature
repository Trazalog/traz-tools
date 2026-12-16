# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-230.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts

@adm @ADM-UC-230
Característica: Elegir qué cargar y bajar la plantilla

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 🗂️ Cargas masivas

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ
    Y El catálogo de entidades del ambiente tiene Artículos, Herramientas, Stock / lotes, Etapas de artículos, Solicitantes de transporte y Mantenimiento · Equipos

  Escenario: Camino principal
    Cuando En el Portal toca '🗂️ Cargas masivas'
    Entonces Ve 'Cargas masivas', el bloque 'Nueva carga' y el 'Historial de cargas'
    Y cuando Abre 'Entidad'
    Entonces Ve las entidades del catálogo, las de Mantenimiento marcadas '(AssetPlanner)', y 'Usuarios'
    Y cuando Elige 'Artículos' y toca '⬇ Descargar plantilla artículos.xlsx'
    Entonces Baja la planilla de artículos con las columnas que se esperan
    Y cuando Elige 'Usuarios' y descarga su plantilla
    Entonces Baja una planilla con Correo, Nombre, Apellido y Rol, y aparece el aviso del tope de su plan

  Escenario: El servicio de entidades no responde
    Cuando Con el servicio detenido a propósito, abre Cargas masivas
    Entonces Ve 'No pudimos cargar las entidades. Probá de nuevo en un rato.' y no puede procesar; no aparece ninguna lista de prueba

  Escenario: Entidad nueva en el catálogo
    Cuando Soporte agrega una entidad al catálogo y ana@ vuelve a abrir la pantalla
    Entonces La entidad nueva aparece sin cambiar nada del módulo

  Escenario: Usuario que no es administrador
    Cuando bruno@ entra a la dirección de Cargas masivas
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Las entidades salen del catálogo, más 'Usuarios'
  #   - La plantilla corresponde a la entidad elegida
  #   - Si el servicio no responde, no se muestra una lista de prueba ni se deja procesar
  #   - Una entidad nueva del catálogo aparece sola
  #   - Solo el administrador entra

  # Datos de prueba:
  #   empresa: MinTest_SJ del fixture dnato_v3_base, con nombres inventados
