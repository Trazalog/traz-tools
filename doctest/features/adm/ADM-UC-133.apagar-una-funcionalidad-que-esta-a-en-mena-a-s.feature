# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-133.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-133.funcionalidades-aviso.spec.ts

@adm @ADM-UC-133
Característica: Apagar una funcionalidad que estÃƒÂ¡ en menÃƒÂºs

  Quién lo hace: Administrador
  Dónde: Portal de la empresa Ã¢â€ â€™ Funcionalidades · Portal de la empresa Ã¢â€ â€™ MenÃƒÂºs Ã¢â€ â€™ Constructor

  Antecedentes:
    Dado Usuario con sesiÃƒÂ³n iniciada, administrador de la empresa activa
    Y Ãƒâ€œrdenes de trabajo estÃƒÂ¡ activa y en el menÃƒÂº OperaciÃƒÂ³n, asignado al rol Mantenedor

  Escenario: Camino principal
    Cuando En Funcionalidades apaga Ãƒâ€œrdenes de trabajo
    Entonces Antes de guardar ve '"Ãƒâ€œrdenes de trabajo" estÃƒÂ¡ en 1 menÃƒÂº: dejarÃƒÂ¡ de verse en ÃƒÂ©l' y 'El menÃƒÂº "OperaciÃƒÂ³n" la oculta mientras estÃƒÂ© apagada; si la volvÃƒÂ©s a encender, reaparece. Ã‚Â¿Continuar?'
    Y cuando Toca 'Apagar'
    Entonces Ãƒâ€œrdenes de trabajo pasa a 'Sin activar'
    Y cuando En MenÃƒÂºs, elige 'Ver comoÃ¢â‚¬Â¦ DarÃƒÂ­o GÃƒÂ³mez' (Mantenedor)
    Entonces El grupo 'Mi trabajo' ya no muestra Ãƒâ€œrdenes de trabajo
    Y cuando Abre el menÃƒÂº OperaciÃƒÂ³n en el Constructor
    Entonces Ãƒâ€œrdenes de trabajo sigue en el ÃƒÂ¡rbol, marcada como oculta
    Y cuando Vuelve a Funcionalidades y la enciende
    Entonces 'Ver comoÃ¢â‚¬Â¦ DarÃƒÂ­o GÃƒÂ³mez' vuelve a mostrarla en su lugar

  Escenario: Cancelar
    Cuando Apaga Ãƒâ€œrdenes de trabajo y toca 'Cancelar' en el aviso
    Entonces El interruptor sigue encendido y no se guarda nada

  Escenario: Sin menÃƒÂºs
    Cuando Apaga una funcionalidad que no estÃƒÂ¡ en ningÃƒÂºn menÃƒÂº
    Entonces Se apaga sin aviso

  Escenario: Sale del plan y vuelve
    Cuando El superusuario quita Ãƒâ€œrdenes de trabajo de Free y confirma
    Entonces 'Ver comoÃ¢â‚¬Â¦ DarÃƒÂ­o GÃƒÂ³mez' la muestra en su lugar dentro de 'Mi trabajo', sombreada y con el ÃƒÂ­cono de Team
    Y cuando El superusuario la vuelve a poner en Free
    Entonces 'Ver comoÃ¢â‚¬Â¦ DarÃƒÂ­o GÃƒÂ³mez' la muestra otra vez normal, en el mismo lugar, sin que el administrador haga nada

  # Reglas que este caso verifica:
  #   - Apagar algo que estÃƒÂ¡ en menÃƒÂºs avisa cuÃƒÂ¡ntos y cuÃƒÂ¡les antes de guardar
  #   - Cancelar no cambia nada
  #   - Lo apagado se oculta en los menÃƒÂºs, no se borra, y reaparece al encenderlo
  #   - Lo que sale del plan queda en su lugar como de otro plan y vuelve igual al volver al plan

  # Datos de prueba:
  #   empresa: empresa de prueba con plan_id de Free cargado a mano y el menÃƒÂº OperaciÃƒÂ³n del fixture dnato_v3_base
