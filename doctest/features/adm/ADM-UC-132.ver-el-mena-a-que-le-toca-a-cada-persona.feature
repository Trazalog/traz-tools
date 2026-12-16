# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-132.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-132.menus-ver-como.spec.ts

@adm @ADM-UC-132
Característica: Ver el menÃƒÂº que le toca a cada persona

  Quién lo hace: Administrador
  Dónde: Portal de la empresa Ã¢â€ â€™ MenÃƒÂºs Ã¢â€ â€™ Constructor Ã¢â€ â€™ Ver comoÃ¢â‚¬Â¦ · Servicio del mÃƒÂ³dulo traz-comp-adm/servicios/menu-resuelto (sin pantalla)

  Antecedentes:
    Dado Usuario con sesiÃƒÂ³n iniciada, administrador de la empresa activa
    Y La empresa estÃƒÂ¡ en Free; Team trae ademÃƒÂ¡s Ajustes de stock; Business trae ademÃƒÂ¡s Procesos y ProducciÃƒÂ³n
    Y MenÃƒÂº OperaciÃƒÂ³n (grupo 'Mi trabajo': Equipos con etiqueta 'Equipos del taller', Ãƒâ€œrdenes de trabajo; grupo 'Repuestos': Stock) asignado al rol Mantenedor; Solo equipos (Equipos) asignado a Carla
    Y El rol Supervisor no tiene acceso a Alta de equipo; Indicadores estÃƒÂ¡ sin activar

  Escenario: Camino principal
    Cuando En el Constructor elige 'Ver comoÃ¢â‚¬Â¦ Carla Ruiz'
    Entonces Ve 'Solo equipos' (por persona) con Equipos
    Y cuando Elige 'Ver comoÃ¢â‚¬Â¦ DarÃƒÂ­o GÃƒÂ³mez' (Mantenedor, sin menÃƒÂº por persona)
    Entonces Ve 'OperaciÃƒÂ³n' (por rol): 'Mi trabajo' con 'Equipos del taller' y Ãƒâ€œrdenes de trabajo, y 'Repuestos' con Stock
    Y cuando Elige 'Ver comoÃ¢â‚¬Â¦ Bruno DÃƒÂ­az' (Supervisor, sin asignaciÃƒÂ³n)
    Entonces Ve el predeterminado: los grupos en el orden del catÃƒÂ¡logo (Mantenimiento, Almacenes, Herramientas, Procesos, ProducciÃƒÂ³n); en Almacenes, Ajustes de stock sombreada, en cursiva y con 'Ã°Å¸Â¥Ë† Team' despuÃƒÂ©s de Stock; Procesos y ProducciÃƒÂ³n sombreadas con 'Ã°Å¸Â¥â€¡ Business'
    Y cuando Compara con lo que devuelve el servicio 'MenÃƒÂº resuelto' para Bruno
    Entonces Es exactamente lo mismo

  Escenario: Lo que no va en el menÃƒÂº
    Cuando Mira el predeterminado de Bruno
    Entonces No estÃƒÂ¡n Alta de equipo (sin acceso para Supervisor), Indicadores (sin activar), Preventivos (sin publicar) ni las herramientas de IA, ni opciones del Portal o de la Consola

  Escenario: Grupo vacÃƒÂ­o
    Cuando Ve como DarÃƒÂ­o con el grupo 'Repuestos' cuyo ÃƒÂºnico Stock quedÃƒÂ³ sin acceso para Mantenedor
    Entonces El grupo 'Repuestos' no aparece

  Escenario: El servicio para la persona de la sesiÃƒÂ³n
    Cuando DarÃƒÂ­o, con su propia sesiÃƒÂ³n, pide el servicio 'MenÃƒÂº resuelto'
    Entonces Recibe 'OperaciÃƒÂ³n' con origen rol y cada opciÃƒÂ³n con estado visible u otro_plan, ÃƒÂ­cono y direcciÃƒÂ³n

  Escenario: Persona de otra empresa
    Cuando El administrador pide 'Ver comoÃ¢â‚¬Â¦' con el correo de una persona de otra empresa
    Entonces Ve 'No tenÃƒÂ©s permiso para entrar a esta pantalla.' y no ve ningÃƒÂºn menÃƒÂº

  Escenario: Sin sesiÃƒÂ³n
    Cuando Sin haber iniciado sesiÃƒÂ³n, pide el servicio 'MenÃƒÂº resuelto'
    Entonces Responde 401

  # Reglas que este caso verifica:
  #   - La resoluciÃƒÂ³n es persona, despuÃƒÂ©s rol, despuÃƒÂ©s predeterminado
  #   - Lo visible va con estado visible; lo de otro plan queda en su lugar con estado otro_plan y el plan de menor orden
  #   - Lo sin activar, sin acceso, sin publicar o de IA no va; tampoco el Portal ni la Consola
  #   - Los grupos vacÃƒÂ­os no van
  #   - El predeterminado respeta la jerarquÃƒÂ­a y el orden del catÃƒÂ¡logo
  #   - 'Ver comoÃ¢â‚¬Â¦' muestra exactamente lo que devuelve el servicio
  #   - Solo se puede ver como roles y personas de la propia empresa
  #   - El servicio toma la persona de la sesiÃƒÂ³n y sin sesiÃƒÂ³n responde 401

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md Ã‚Â§1), MinTest_SJ, con nombres inventados
