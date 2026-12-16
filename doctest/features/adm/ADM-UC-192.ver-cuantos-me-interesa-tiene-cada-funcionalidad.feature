# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-192.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-192.contador-intereses.spec.ts

@adm @ADM-UC-192
Característica: Ver cuántos "Me interesa" tiene cada funcionalidad

  Quién lo hace: Superusuario
  Dónde: Consola → Catálogo

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y 4 personas de MinTest_SJ y 3 de Yudica tocaron 'Me interesa' en Procesos con el botón de la vista de presentación

  Escenario: Camino principal
    Cuando Abre Catálogo
    Entonces La fila de Procesos muestra 7 en 'Me interesa'
    Y cuando Abre la ficha de Procesos
    Entonces Ve 'Me interesa (7): MinTest_SJ ×4, Yudica ×3'

  Escenario: Uno más
    Cuando Otra persona de Yudica toca 'Me interesa' en Procesos y el superusuario vuelve a abrir la ficha
    Entonces Ve 'Me interesa (8): MinTest_SJ ×4, Yudica ×4'

  Escenario: Repetido no suma
    Cuando Una persona que ya avisó vuelve a tocar el botón y el superusuario abre la ficha
    Entonces El contador no cambia

  Escenario: No es superusuario
    Cuando Un administrador pide el contador directo
    Entonces Recibe 'sin permiso' (403)

  # Reglas que este caso verifica:
  #   - El contador cuenta un 'Me interesa' por persona, empresa y funcionalidad
  #   - Se desglosa por empresa
  #   - Solo lo ve el superusuario

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados
