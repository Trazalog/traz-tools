# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-251.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts

@adm @ADM-UC-251
Característica: Armar un formulario con el constructor

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 📝 Formularios → ＋ Nuevo formulario · Constructor de formularios

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ, que tiene la lista de opciones 'obras' con Veladero y Gualcamayo
    Y P-1 de MinTest_SJ tiene 12 respuestas

  Escenario: Camino principal
    Cuando Toca '＋ Nuevo formulario' y escribe 'Inspección de equipo'
    Entonces Se abre el constructor en Borrador, con la paleta de tipos de campo y la lista de campos vacía
    Y cuando Arrastra un título, un texto corto 'Inspector' (obligatorio), un número 'Horas de uso', una fecha, una lista desplegable 'Obra', casillas 'Fallas', opciones excluyentes 'Resultado', un archivo y una imagen
    Entonces Aparecen nueve renglones; al escribir 'Horas de uso' el nombre interno sugerido es 'horas_de_uso' y lo puede cambiar
    Y cuando En 'Obra' toca 'Elegir una lista existente…'
    Entonces Ve 'obras (de tu empresa)' y la elige
    Y cuando En 'Fallas' toca '＋ Crear lista nueva', la llama 'fallas_inspeccion' y escribe 'Pérdida de aceite', 'Ruido' y 'Vibración', uno por línea
    Entonces El campo queda con la lista nueva
    Y cuando Arrastra 'Inspector' al primer lugar y toca 'Publicar'
    Entonces Ve 'Guardamos el formulario.'; queda Publicado con nueve ítems en ese orden, la lista fallas_inspeccion de MinTest_SJ tiene tres valores y en Actividad figura la publicación

  Escenario: Publicar sin campos
    Cuando Crea un formulario con solo un título y toca 'Publicar'
    Entonces Ve 'Agregá al menos un campo' y queda en Borrador

  Escenario: Nombre interno repetido
    Cuando Pone a dos campos el mismo nombre interno y guarda
    Entonces Ve 'Ya hay un campo con ese nombre' y no guarda

  Escenario: Nombre de formulario repetido
    Cuando Crea otro formulario llamado 'Inspección de equipo'
    Entonces Ve 'Ya hay un formulario con ese nombre' y no guarda

  Escenario: Formulario con respuestas
    Cuando Abre P-1 en el constructor
    Entonces Ve 'Este formulario ya tiene respuestas'; nombre interno y tipo de cada campo están bloqueados; puede cambiar etiqueta, orden, obligatorio y ancho
    Y cuando Da de baja el campo 'comprobante' y guarda
    Entonces Las cargas nuevas en Tools ya no lo muestran y las 12 respuestas viejas lo conservan
    Y cuando Manda, a propósito, un cambio de nombre interno de P-1 en el envío
    Entonces Se rechaza y P-1 no cambia

  Escenario: Tipos avanzados
    Cuando Busca en la paleta del Portal la lista desde servicio o URL
    Entonces No está; ve 'Los tipos avanzados (lista desde servicio / URL) solo los configura Trazalog.'
    Y cuando Manda, a propósito, un ítem de tipo avanzado en el envío
    Entonces Se rechaza

  # Reglas que este caso verifica:
  #   - Se puede armar un formulario con todos los tipos que dibuja Tools hoy
  #   - El nombre interno se sugiere de la etiqueta y se puede editar
  #   - Se elige una lista existente de la empresa o se crea una nueva en la empresa
  #   - No se publica sin al menos un campo con nombre
  #   - El nombre interno no se repite dentro del formulario
  #   - El nombre del formulario no se repite en la empresa
  #   - Con respuestas, nombre interno y tipo no cambian, tampoco por envío manipulado
  #   - Dar de baja un campo lo oculta en cargas nuevas y lo conserva en las viejas
  #   - Los tipos avanzados no están en el Portal, tampoco por envío manipulado

  # Datos de prueba:
  #   formulario: 'Inspección de equipo' (CP-121) en la copia de DEMO, con nombres inventados
