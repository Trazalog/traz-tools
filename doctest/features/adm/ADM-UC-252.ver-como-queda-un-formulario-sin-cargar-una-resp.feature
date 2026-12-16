# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-252.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts

@adm @ADM-UC-252
Característica: Ver cómo queda un formulario sin cargar una respuesta

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 📝 Formularios → Vista previa · Constructor de formularios → Vista previa

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ, que tiene la lista 'obras' con Veladero y Gualcamayo
    Y eva@ es administradora de Empresa Test, que no tiene lista 'obras' propia; existe la lista global 'obras' con Obra A y Obra B
    Y P-2 de MinTest_SJ y el global G-1 usan la lista 'obras'

  Escenario: Camino principal
    Cuando ana@ toca 'Vista previa' en P-2
    Entonces Ve 'Vista previa · así se ve en Tools · con las listas de tu empresa (o globales) · no crea ninguna respuesta' y el formulario dibujado igual que en Tools, con los obligatorios marcados con *
    Y cuando Abre la lista 'Obra'
    Entonces Ve '-Seleccionar-', Veladero y Gualcamayo
    Y cuando Se cuenta cuántas respuestas hay guardadas antes y después de abrir la vista previa varias veces
    Entonces La cantidad no cambia: no se creó ninguna respuesta

  Escenario: Lista global
    Cuando eva@ abre la vista previa de G-1
    Entonces La lista 'Obra' muestra Obra A y Obra B, marcada como global

  Escenario: Desde el constructor
    Cuando ana@ cambia el orden de dos campos en el constructor sin guardar y toca 'Vista previa'
    Entonces Ve el orden nuevo, sin que se haya guardado ni creado nada

  Escenario: Lista que no existe
    Cuando Un campo usa una lista que no existe ni en la empresa ni global
    Entonces La vista previa muestra la lista vacía y avisa que no tiene opciones

  # Reglas que este caso verifica:
  #   - La vista previa dibuja con el mismo dibujo que usa Tools
  #   - No crea ninguna respuesta
  #   - Las listas se buscan primero en la empresa y después en las globales
  #   - Muestra los cambios sin guardar del constructor
  #   - Una lista inexistente se ve vacía con aviso

  # Datos de prueba:
  #   listas: obras de MinTest_SJ y obras global, en la copia de DEMO
