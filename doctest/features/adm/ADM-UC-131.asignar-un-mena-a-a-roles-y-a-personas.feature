# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-131.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-131.menus-asignaciones.spec.ts

@adm @ADM-UC-131
Característica: Asignar un menÃƒÂº a roles y a personas

  Quién lo hace: Administrador
  Dónde: Portal de la empresa Ã¢â€ â€™ MenÃƒÂºs Ã¢â€ â€™ Asignaciones · Portal de la empresa Ã¢â€ â€™ MenÃƒÂºs Ã¢â€ â€™ Constructor (chips 'Lo ven')

  Antecedentes:
    Dado Usuario con sesiÃƒÂ³n iniciada, administrador de la empresa activa
    Y MenÃƒÂºs OperaciÃƒÂ³n (asignado al rol Mantenedor), Solo equipos (asignado a Carla, Mantenedor) y Taller (sin asignar)
    Y Mantenedores: Carla, DarÃƒÂ­o y Elena; Supervisor: Bruno, sin asignaciÃƒÂ³n

  Escenario: Camino principal
    Cuando Abre la pestaÃƒÂ±a 'Asignaciones', 'Por rol / persona'
    Entonces Ve el rol Mantenedor con 'OperaciÃƒÂ³n' asignado y resuelto; Carla con 'Solo equipos' y resuelto 'Solo equipos por persona'; Bruno con 'Ã¢â‚¬â€ por rol Ã¢â‚¬â€' y resuelto 'Predeterminado'
    Y cuando Cambia el menÃƒÂº del rol Mantenedor a Taller
    Entonces Ve 'El rol Mantenedor tenÃƒÂ­a OperaciÃƒÂ³n: se reemplaza' y confirma
    Y cuando Mira la fila del rol Mantenedor
    Entonces Tiene una sola asignaciÃƒÂ³n, Taller, con 'cambiÃƒÂ³ el <fecha de hoy>'; la auditorÃƒÂ­a tiene menu.asignar
    Y cuando Abre la pestaÃƒÂ±a 'Por menÃƒÂº'
    Entonces Ve por cada menÃƒÂº los roles, las personas directas y cuÃƒÂ¡ntos lo ven en total: Taller Ã¢â€ â€™ Mantenedor (2), Solo equipos Ã¢â€ â€™ Carla (1), Predeterminado Ã¢â€ â€™ los demÃƒÂ¡s roles

  Escenario: Asignar a una persona
    Cuando Toca 'Ã¯Â¼â€¹ Asignar a una persona', elige a Bruno y el menÃƒÂº Taller
    Entonces Bruno queda con 'Taller' y resuelto 'Taller por persona'

  Escenario: Quitar una asignaciÃƒÂ³n por persona
    Cuando Toca 'Quitar' en la fila de Carla
    Entonces Carla pasa a resuelto por su rol; la auditorÃƒÂ­a tiene menu.quitar_asignacion

  Escenario: Desde el constructor
    Cuando Abre el menÃƒÂº Taller en el Constructor
    Entonces Ve 'Lo ven: Ã°Å¸Å½Â­ Mantenedor Ã‚Â· Ã°Å¸â€˜Â¤ DarÃƒÂ­o (por rol) Ã‚Â· Ã°Å¸â€˜Â¤ Elena (por rol)'; Carla no figura porque tiene menÃƒÂº por persona
    Y cuando Toca 'Ã¯Â¼â€¹ Asignar' y elige a una persona que ya tenÃƒÂ­a otro menÃƒÂº
    Entonces Ve '<persona> tenÃƒÂ­a <menÃƒÂº>: se reemplaza' y confirma

  Escenario: Persona o rol de otra empresa
    Cuando Manda directo al servidor una asignaciÃƒÂ³n para un correo que no es de su empresa
    Entonces El servidor la rechaza y no guarda

  # Reglas que este caso verifica:
  #   - Un rol tiene a lo sumo un menÃƒÂº y una persona tambiÃƒÂ©n
  #   - Asignar sobre uno existente lo reemplaza con aviso
  #   - Se ve en las dos direcciones: quÃƒÂ© menÃƒÂº tiene cada rol o persona, y quiÃƒÂ©n ve cada menÃƒÂº
  #   - La columna Resuelto aplica persona, despuÃƒÂ©s rol, despuÃƒÂ©s predeterminado
  #   - Solo se asigna a roles y personas de la empresa de la sesiÃƒÂ³n
  #   - Cada asignaciÃƒÂ³n y cada quitada queda en la auditorÃƒÂ­a

  # Datos de prueba:
  #   personas: membresÃƒÂ­as de prueba con nombres inventados (Carla Ruiz, DarÃƒÂ­o GÃƒÂ³mez, Elena Soto, Bruno DÃƒÂ­az), del fixture dnato_v3_base
