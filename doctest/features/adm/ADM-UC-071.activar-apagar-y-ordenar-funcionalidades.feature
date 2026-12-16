# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-071.yaml (versión 1.0, validado 2026-12-01).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-071.funcionalidades-activar.spec.ts

@adm @ADM-UC-071
Característica: Activar, apagar y ordenar funcionalidades

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Funcionalidades

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y La empresa está en Free; Equipos, Órdenes de trabajo y Stock activas en ese orden; Indicadores sin activar

  Escenario: Camino principal
    Cuando Enciende el interruptor de Indicadores
    Entonces Ve 'Guardado ✓'; Indicadores pasa a '✅ Activas', al final
    Y cuando Arrastra Stock al primer lugar de las activas
    Entonces Ve 'Guardado ✓'; el orden queda Stock, Equipos, Órdenes de trabajo, Indicadores, y se mantiene al recargar
    Y cuando Apaga el interruptor de Órdenes de trabajo
    Entonces Ve 'Guardado ✓'; Órdenes de trabajo pasa a '💤 Sin activar'; la auditoría registra quién la apagó

  Escenario: Sale del plan y vuelve
    Cuando El superusuario quita Equipos de Free en la matriz y confirma el aviso
    Entonces El administrador ve Equipos en '💎 De otros planes'
    Y cuando El superusuario vuelve a poner Equipos en Free
    Entonces El administrador ve Equipos otra vez en '✅ Activas', en el mismo lugar del orden que tenía, sin haber hecho nada

  Escenario: Lo nuevo del plan
    Cuando El superusuario agrega Ajustes de stock a Free
    Entonces El administrador la ve en '💤 Sin activar', nunca activa sola

  Escenario: Activar algo de otro plan
    Cuando Manda directo al servidor el pedido de activar Procesos, que es de Business
    Entonces El servidor lo rechaza con 'Esa funcionalidad no está en tu plan.' y no cambia nada

  Escenario: Otra empresa en el pedido
    Cuando Manda el pedido de apagar una funcionalidad agregando el número de otra empresa
    Entonces Se apaga en la empresa de su sesión; la otra empresa no cambia

  Escenario: Falla del servicio
    Cuando Con el servicio de datos caído, enciende un interruptor
    Entonces Ve 'No pudimos guardar. Probá de nuevo en un rato.' y el interruptor vuelve a como estaba

  # Reglas que este caso verifica:
  #   - Activar, apagar y ordenar se guarda solo
  #   - Una funcionalidad que se activa por primera vez va al final del orden
  #   - Salir del plan y volver conserva la activación y el orden
  #   - Lo que el plan suma aparece sin activar
  #   - Solo se activa lo que está en el plan; el servidor rechaza lo demás
  #   - La empresa sale de la sesión
  #   - Si el servicio falla, la pantalla lo dice y no queda a medias

  # Datos de prueba:
  #   empresa: empresa de prueba con plan_id de Free cargado a mano (el cambio de plan de una empresa es REQ-008)
