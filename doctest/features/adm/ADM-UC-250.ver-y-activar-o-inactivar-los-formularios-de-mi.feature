# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-250.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts

@adm @ADM-UC-250
Característica: Ver y activar o inactivar los formularios de mi empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 📝 Formularios → Formularios

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ
    Y MinTest_SJ tiene P-1 (publicado, 5 campos, en uso en Entrega de materiales, 12 respuestas) y P-2 (borrador)
    Y Hay globales G-1 y G-2 publicados y G-3 en borrador; Empresa Test tiene su propio formulario P-9

  Escenario: Camino principal
    Cuando En el Portal toca '📝 Formularios'
    Entonces Ve 'Mis formularios' con P-1 (Publicado, 5 campos, '📦 Entrega de materiales', 12 respuestas) y P-2 (Borrador), y 'Globales disponibles' con G-1 y G-2
    Y cuando Mira las acciones de los globales
    Entonces Cada global tiene 'Vista previa' y '⧉ Usar como base', y ninguno tiene 'Editar'
    Y cuando Toca 'Inactivar' en P-1
    Entonces Se abre 'Inactivar "P-1"' con 'Está en uso en Entrega de materiales: esa pantalla quedará sin formulario hasta que elijas otro en "Dónde se usan". Las 12 respuestas cargadas se siguen viendo.'
    Y cuando Toca 'Inactivar'
    Entonces P-1 queda 'Inactivo', 'Dónde se usan' muestra 'Ninguno' en Entrega de materiales y P-1 no se ofrece ahí
    Y cuando Abre en Tools un vale de entrega viejo que usó P-1
    Entonces Se ve completo, con lo que se cargó
    Y cuando Abre en Tools la pantalla de entrega de materiales
    Entonces Dice 'No se especificó un formulario', como hoy cuando no hay ninguno

  Escenario: Activar de nuevo
    Cuando Mira P-1 en 'Mis formularios' después de inactivarlo
    Entonces P-1 sigue en la lista, marcado 'Inactivo', con 'Activar' en vez de 'Inactivar'
    Y cuando Toca 'Activar' en P-1
    Entonces P-1 vuelve a 'Publicado' y se puede elegir otra vez en 'Dónde se usan' (no vuelve solo a la pantalla)

  Escenario: Inactivar uno que no está en uso
    Cuando Publica P-2 y lo inactiva
    Entonces Se inactiva sin la ventana de aviso

  Escenario: No se borra nada
    Cuando Se revisa la base después de inactivar P-1
    Entonces P-1 y sus ítems siguen ahí, con estado inactivo; no hay ninguna fila borrada

  Escenario: Formularios de otra empresa
    Cuando ana@ busca P-9 de Empresa Test en la lista
    Entonces No aparece
    Y cuando Escribe a mano la dirección del constructor de P-9
    Entonces Ve 'Esa página no existe.'

  Escenario: Usuario que no es administrador
    Cuando bruno@ entra a la dirección de Formularios
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Se ven los propios de la empresa de la sesión y los globales publicados; los globales en borrador no
  #   - Los formularios inactivos se ven en el ABM marcados 'Inactivo'
  #   - Los globales no se pueden editar desde el Portal
  #   - Inactivar uno en uso avisa dónde se usa y cuántas respuestas tiene, y pide confirmación
  #   - Al inactivar, los puntos donde se usaba quedan en 'Ninguno'
  #   - Inactivar es baja lógica y las respuestas viejas se siguen viendo
  #   - Un formulario de otra empresa no se ve ni se abre
  #   - Solo el administrador entra

  # Datos de prueba:
  #   formularios: fixture de formularios de 03_CASOS_DE_PRUEBA.md (P-1, P-2, G-1, G-2, G-3), cargado en la copia de DEMO
