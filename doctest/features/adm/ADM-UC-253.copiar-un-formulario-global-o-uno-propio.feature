# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-253.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts

@adm @ADM-UC-253
Característica: Copiar un formulario global o uno propio

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 📝 Formularios · Constructor de formularios

  Antecedentes:
    Dado eva@ es administradora de Empresa Test
    Y El global G-2 'Salida de pañol' tiene 4 campos y usa la lista global 'motivos_salida'

  Escenario: Camino principal
    Cuando eva@ toca '⧉ Usar como base' en G-2
    Entonces Se abre 'Nombre de la copia' con el nombre del global propuesto
    Y cuando Escribe 'Salida de pañol Test' y toca 'Crear copia'
    Entonces Se abre el constructor con 'Salida de pañol Test' en Borrador, los mismos 4 campos y el aviso 'Esta copia no sigue los cambios del formulario global'
    Y cuando Vuelve a Formularios
    Entonces En 'Mis formularios' está 'Salida de pañol Test', 'copiado de "Salida de pañol" (global)'
    Y cuando Mira la lista de opciones del campo que usaba 'motivos_salida'
    Entonces Ahora usa una lista 'motivos_salida' de Empresa Test, con los mismos valores

  Escenario: El global cambia después
    Cuando El superusuario agrega un campo a G-2
    Entonces La copia de Empresa Test no cambia

  Escenario: Duplicar uno propio
    Cuando eva@ toca 'Duplicar' en 'Salida de pañol Test' y la llama 'Salida de pañol Test 2'
    Entonces Aparece la copia en Borrador, copiada de 'Salida de pañol Test'

  Escenario: Nombre repetido
    Cuando Usa G-2 como base otra vez con el nombre 'Salida de pañol Test'
    Entonces Ve 'Ya hay un formulario con ese nombre' y no se crea nada

  Escenario: La copia no se usa sola
    Cuando Mira 'Dónde se usan' después de copiar
    Entonces Nada cambió: la copia en borrador no está en ninguna pantalla

  # Reglas que este caso verifica:
  #   - Usar como base copia cabecera, campos y listas de opciones a la empresa, en borrador y con 'copiado de'
  #   - La copia no sigue los cambios del global
  #   - Duplicar hace lo mismo con un formulario propio
  #   - El nombre de la copia no se repite en la empresa
  #   - Copiar no cambia lo que muestran las pantallas de Tools

  # Datos de prueba:
  #   global: G-2 'Salida de pañol' con la lista global motivos_salida, en la copia de DEMO
