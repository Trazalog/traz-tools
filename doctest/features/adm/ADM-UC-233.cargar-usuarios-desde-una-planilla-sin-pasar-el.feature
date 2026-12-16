# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-233.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-230-234.cargas-masivas.spec.ts

@adm @ADM-UC-233
Característica: Cargar usuarios desde una planilla sin pasar el tope del plan

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 🗂️ Cargas masivas · Portal de la empresa → 👥 Usuarios

  Antecedentes:
    Dado MinTest_SJ tiene un plan con tope de 5 usuarios (cargado a mano en la base de prueba, porque M-3 es REQ-016) y usa 3 de 5 lugares
    Y ana@ tiene una planilla de 2 usuarios nuevos y otra de 4 usuarios nuevos, todos con rol Mantenedor

  Escenario: Camino principal
    Cuando ana@ elige 'Usuarios'
    Entonces Ve 'ℹ️ Si la planilla crea usuarios, se respeta el tope de tu plan (3 de 5 hoy): si no entran todos, no se carga ninguno.'
    Y cuando Adjunta la planilla de 2 usuarios y toca 'Procesar carga'
    Entonces Ve 'Listo: se cargaron 2 filas.'
    Y cuando Mira el historial
    Entonces La carga figura con 'Usuarios', 2 ok y 0 con error
    Y cuando Abre Usuarios
    Entonces Las dos personas aparecen como 'Invitado · vence <fecha>', recibieron su invitación y el contador dice 5 de 5

  Escenario: No entran todos en el tope: no se carga ninguno
    Cuando Con 3 de 5 lugares, adjunta la planilla de 4 usuarios y toca 'Procesar carga'
    Entonces Ve 'No se cargó ninguna fila: 2 con error. Corregí la planilla y volvé a cargarla.'; el resultado dice, para las dos últimas filas, 'Tope del plan: no hay lugar para <correo>.'
    Y cuando Mira el historial y abre Usuarios
    Entonces La carga figura con 'Usuarios', 0 ok y 2 con error, marcada 'tope'; en Usuarios no hay nadie nuevo, nadie recibió invitación y el contador sigue en 3 de 5

  Escenario: Fila inválida
    Cuando Carga una planilla con un correo mal escrito, un correo repetido y un rol que no existe, junto con filas válidas
    Entonces Esas filas quedan con error y su motivo, y no se invita a nadie, tampoco a las filas válidas

  Escenario: Ya es miembro
    Cuando Una fila tiene el correo de alguien que ya es miembro de la empresa
    Entonces Esa fila queda con error con el mismo mensaje que da Usuarios al invitarlo, y no se invita a nadie

  Escenario: Falla a mitad de la carga
    Cuando Con todas las filas válidas, el servicio de alta deja de responder después de invitar a la primera
    Entonces Ve 'No pudimos procesar la carga. Probá de nuevo en un rato.'; la primera invitación se deshace, nadie recibe correo y en Usuarios no hay nadie nuevo

  Escenario: Tope ya alcanzado
    Cuando Con 5 de 5 lugares, carga una planilla de 2 usuarios
    Entonces Las dos filas quedan con error por tope y no se crea nada

  Escenario: Empresa sin tope
    Cuando La administradora de una empresa sin plan carga 4 usuarios
    Entonces Se invitan los 4 y no aparece el aviso del tope

  # Reglas que este caso verifica:
  #   - Cada fila se invita con la misma operación de Usuarios del Portal
  #   - La carga es todo o nada: si una fila tiene error, no se invita a nadie
  #   - Si las filas no entran todas en el tope, no se carga ninguna y las que sobran figuran con 'tope del plan'
  #   - Las filas inválidas se rechazan con su motivo
  #   - Lo que ya es miembro se rechaza como en Usuarios
  #   - Si una invitación falla a mitad de la carga, se deshacen las anteriores y no sale ningún correo
  #   - Sin tope, se invitan todos

  # Datos de prueba:
  #   planilla: 4 correos inventados del dominio de prueba (por ejemplo carga1@doctest.invalid a carga4@doctest.invalid)
