# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-130.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-130.menus-constructor.spec.ts

@adm @ADM-UC-130
Característica: Armar un menÃƒÂº para la empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa Ã¢â€ â€™ MenÃƒÂºs Ã¢â€ â€™ Constructor (direcciÃƒÂ³n traz-comp-adm/portal/menus)

  Antecedentes:
    Dado Usuario con sesiÃƒÂ³n iniciada, administrador de la empresa activa
    Y La empresa tiene activas Equipos, Alta de equipo, Ãƒâ€œrdenes de trabajo, Stock, Herramientas e 'IA: consultar equipos'; Indicadores sin activar; Ajustes de stock y Procesos son de otros planes; Preventivos sin publicar
    Y Ya existe el menÃƒÂº 'OperaciÃƒÂ³n'

  Escenario: Camino principal
    Cuando Abre 'MenÃƒÂºs' en el menÃƒÂº del Portal
    Entonces Ve 'Mis menÃƒÂºs' con 'Predeterminado' (automÃƒÂ¡tico, con quiÃƒÂ©n lo ve) y 'OperaciÃƒÂ³n'
    Y cuando Toca 'Ã¯Â¼â€¹ Nuevo menÃƒÂº', escribe el nombre Taller y la descripciÃƒÂ³n
    Entonces Ve el ÃƒÂ¡rbol vacÃƒÂ­o con 'Ã¯Â¼â€¹ Nuevo grupo' y el panel 'Funcionalidades activas' agrupado por mÃƒÂ³dulo
    Y cuando Agrega el grupo 'Mi trabajo' y arrastra Equipos y Ãƒâ€œrdenes de trabajo desde el panel
    Entonces El grupo tiene las dos opciones en ese orden
    Y cuando Toca 'Ã¢Å“Å½' en Equipos y le pone la etiqueta 'Equipos del taller'
    Entonces La opciÃƒÂ³n muestra 'Ã‚Â· etiqueta: Equipos del taller'
    Y cuando Toca 'Guardar'
    Entonces Ve 'Guardado Ã¢Å“â€œ'; Taller aparece en 'Mis menÃƒÂºs' y la auditorÃƒÂ­a tiene menu.crear

  Escenario: El panel solo ofrece lo que se puede usar
    Cuando Mira el panel de funcionalidades
    Entonces No estÃƒÂ¡n Ajustes de stock, Procesos, Indicadores, Preventivos ni 'IA: consultar equipos'; el pie dice 'Solo lo activo de tu plan, de tipo pantalla o acciÃƒÂ³n. Las herramientas de IA no entran en menÃƒÂºs.' con 'Lo que trae tu plan Ã¢â€ â€™'

  Escenario: Agregar algo que no se puede (pedido directo)
    Cuando Manda directo al servidor un menÃƒÂº con Procesos o con 'IA: consultar equipos'
    Entonces El servidor lo rechaza con 'Esa funcionalidad no se puede agregar a un menÃƒÂº.' y no guarda

  Escenario: MenÃƒÂº vacÃƒÂ­o
    Cuando Crea un menÃƒÂº sin ninguna opciÃƒÂ³n y toca 'Guardar'
    Entonces Ve 'AgregÃƒÂ¡ al menos una opciÃƒÂ³n' y no se guarda

  Escenario: Nombre repetido
    Cuando Crea otro menÃƒÂº con el nombre OperaciÃƒÂ³n
    Entonces Ve 'Ya tenÃƒÂ©s un menÃƒÂº con ese nombre' y no se guarda

  Escenario: Duplicar
    Cuando Elige OperaciÃƒÂ³n y toca 'Ã¢Â§â€° Duplicar'
    Entonces Aparece 'OperaciÃƒÂ³n (copia)' con el mismo ÃƒÂ¡rbol y sin nadie que lo vea

  Escenario: Predeterminado
    Cuando Elige 'Predeterminado'
    Entonces Lo ve sin poder editarlo ni borrarlo: es lo activo agrupado por mÃƒÂ³dulo, en el orden de Funcionalidades

  Escenario: Borrar un menÃƒÂº
    Cuando Elige 'OperaciÃƒÂ³n (copia)', toca 'Ã°Å¸â€”â€˜ Borrar menÃƒÂº' y confirma
    Entonces Desaparece de 'Mis menÃƒÂºs'; la auditorÃƒÂ­a tiene menu.baja

  Escenario: MenÃƒÂº de otra empresa
    Cuando Pide editar un menÃƒÂº poniendo en la direcciÃƒÂ³n el nÃƒÂºmero de un menÃƒÂº de otra empresa
    Entonces Ve 'Esa pÃƒÂ¡gina no existe.' y no ve nada de ese menÃƒÂº

  Escenario: Usuario que no es administrador
    Cuando Un usuario sin rol de administrador entra a la direcciÃƒÂ³n de MenÃƒÂºs
    Entonces Ve 'No tenÃƒÂ©s permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Solo el administrador de la empresa activa arma menÃƒÂºs
  #   - El panel ofrece solo funcionalidades activas, del plan y de tipo pantalla o acciÃƒÂ³n; el servidor rechaza lo demÃƒÂ¡s
  #   - Un menÃƒÂº tiene al menos una opciÃƒÂ³n
  #   - El nombre es ÃƒÂºnico en la empresa
  #   - Duplicar copia el ÃƒÂ¡rbol sin asignaciones
  #   - El predeterminado no se edita ni se borra
  #   - Un menÃƒÂº de otra empresa responde 'no existe'
  #   - Cada alta, cambio, copia y baja queda en la auditorÃƒÂ­a

  # Datos de prueba:
  #   empresa: empresa de prueba con funcionalidades activas cargadas (M-4 o a mano) y planes de REQ-005
