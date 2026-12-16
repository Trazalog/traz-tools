# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-231.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts

@adm @ADM-UC-231
Característica: Cargar una planilla y ver el resultado en el historial

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 🗂️ Cargas masivas

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ
    Y Tiene una planilla de artículos de 120 filas sin errores
    Y Tiene otra planilla de artículos de 123 filas, 3 con errores (unidad de medida 'KGS' que no existe, código 'ART-0099' repetido, familia 'Lubricantes 2' que no existe)

  Escenario: Camino principal
    Cuando Elige 'Artículos', adjunta la planilla de 120 filas y toca 'Procesar carga'
    Entonces Ve 'Listo: se cargaron 120 filas.' y el resultado 'Resultado · Artículos · <fecha>'
    Y cuando Mira el 'Historial de cargas'
    Entonces La carga aparece arriba con la fecha, 'ana@', 'Artículos', 120 ok y 0 con error
    Y cuando Cierra sesión, vuelve a entrar y abre Cargas masivas
    Entonces La carga sigue en el historial; al tocarla ve el mismo resultado

  Escenario: Planilla con filas con error: no se carga ninguna
    Cuando Elige 'Artículos', adjunta la planilla de 123 filas con 3 errores y toca 'Procesar carga'
    Entonces Ve 'No se cargó ninguna fila: 3 con error. Corregí la planilla y volvé a cargarla.' y el resultado con una fila por error: Fila, Nivel y Mensaje
    Y cuando Toca '⬇ CSV' del resultado
    Entonces Baja el detalle de los errores
    Y cuando Busca en Tools los artículos de las 120 filas buenas
    Entonces No está ninguno: no se cargó nada
    Y cuando Mira el 'Historial de cargas'
    Entonces La carga figura con 'Artículos', 0 ok y 3 con error

  Escenario: Sin entidad
    Cuando Adjunta la planilla sin elegir entidad y toca 'Procesar carga'
    Entonces Ve 'Elegí qué vas a cargar.' y no se procesa nada

  Escenario: Sin archivo
    Cuando Elige la entidad y toca 'Procesar carga' sin adjuntar nada
    Entonces Ve 'Elegí el archivo que vas a cargar.'

  Escenario: Archivo que no es planilla
    Cuando Adjunta un .pdf
    Entonces Ve 'Formato de archivo no válido. Solo se permiten archivos Excel (.xlsx, .xls)' y no se procesa nada

  Escenario: Los datos van a la empresa de la sesión
    Cuando Procesa la carga mandando, a propósito, el número de otra empresa en el envío
    Entonces Los artículos quedan en MinTest_SJ

  Escenario: Solo el historial de mi empresa
    Cuando La administradora de Yudica abre Cargas masivas
    Entonces No ve la carga de MinTest_SJ

  Escenario: Una carga no se borra
    Cuando Busca cómo borrar o deshacer una carga del historial
    Entonces No hay forma: el historial es solo de lectura

  # Reglas que este caso verifica:
  #   - La carga es todo o nada: si una fila tiene error, no se carga ninguna
  #   - La entidad y el archivo son obligatorios
  #   - Solo se aceptan .xlsx y .xls
  #   - Los datos se cargan en la empresa de la sesión
  #   - Cada carga queda en el historial con quién, cuándo, entidad, filas ok, filas con error y el detalle
  #   - El historial muestra solo las cargas de la empresa de la sesión
  #   - Una carga no se borra ni se deshace

  # Datos de prueba:
  #   planilla: artículos de prueba con prefijo ART-TEST-, en la base de prueba
