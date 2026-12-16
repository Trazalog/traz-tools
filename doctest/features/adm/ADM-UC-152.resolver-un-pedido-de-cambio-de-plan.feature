# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-152.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-152.plan-resolver.spec.ts

@adm @ADM-UC-152
Característica: Resolver un pedido de cambio de plan

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas → Resolver · Consola → Ficha de empresa → Pedido pendiente · Consola → Registros → Pedidos de plan

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y MinTest_SJ en Free con pedido pendiente a Team (motivo 'crear OT por IA'), 4 lugares usados
    Y Team trae además Ajustes de stock y Crear orden de trabajo, que MinTest_SJ no tenía

  Escenario: Camino principal
    Cuando En Empresas, en la fila de MinTest_SJ con 'Free → Team pendiente', toca 'Resolver'
    Entonces Se abre 'Pedido de cambio de plan · MinTest_SJ' con plan actual Free y plan pedido Team (usuarios, IA), 'Pedido por Ana Pérez el <fecha> · motivo: "crear OT por IA"', 4 lugares usados que caben en 15, 'Motivo (opcional)' y 'Cerrar', 'Rechazar', 'Aprobar'
    Y cuando Escribe 'venta cerrada' y toca 'Aprobar'
    Entonces Ve 'MinTest_SJ pasó a Team.' y la fila muestra Team sin pedido
    Y cuando La administradora abre Funcionalidades y revisa su correo
    Entonces Ajustes de stock y Crear orden de trabajo aparecen 'sin activar'; recibió 'Tu pedido fue aprobado'
    Y cuando Se revisa la auditoría
    Entonces Están pedido.aprobar y empresa.cambiar_plan con origen pedido

  Escenario: Rechazar
    Cuando Abre el pedido desde Registros → Pedidos de plan, escribe 'sin pago' y toca 'Rechazar'
    Entonces MinTest_SJ sigue en Free; la administradora recibe el motivo por correo y puede pedir de nuevo; la auditoría tiene pedido.rechazar

  Escenario: Plan pendiente del registro
    Cuando Aprueba desde Registros el alta de Matheu con 'Pedido: Team'
    Entonces Matheu pasa a Team, deja de figurar 'Plan pendiente de aprobación' y el pedido queda aprobado

  Escenario: Menos lugares que los usados
    Cuando Aprueba un pedido de Yudica (20 lugares) a un plan de 15
    Entonces Ve el aviso 'Yudica usa 20 lugares y <plan> permite 15: sobran 5. No podrá invitar hasta quedar bajo el tope' y se aplica igual al confirmar

  Escenario: Salir del plan vencido
    Cuando Aprueba el pedido de Empresa Test (plan vencido) a Business
    Entonces Empresa Test vuelve a plan vigente en Business, con las funcionalidades y menús que tenía

  Escenario: Pedido ya resuelto
    Cuando Aprueba un pedido que la administradora canceló un momento antes
    Entonces Ve 'Ese pedido ya fue resuelto' y no cambia nada

  Escenario: No es superusuario
    Cuando Un administrador manda directo la resolución de un pedido
    Entonces Recibe 'sin permiso' (403) y no cambia nada

  # Reglas que este caso verifica:
  #   - Aprobar es el mismo cambio de plan de la Consola, con origen pedido
  #   - Lo que trae el plan nuevo y la empresa no tenía queda sin activar
  #   - Rechazar deja el plan como estaba y la empresa puede pedir de nuevo
  #   - Aprobar el plan pendiente del registro saca a la empresa de 'pendiente de aprobación'
  #   - Aprobar un plan no gratuito saca a la empresa del plan vencido
  #   - Un pedido que ya no está pendiente no se resuelve
  #   - Solo el superusuario resuelve
  #   - Correo a los administradores y auditoría en los dos casos

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), MinTest_SJ, Yudica, Matheu y Empresa Test, con nombres inventados
