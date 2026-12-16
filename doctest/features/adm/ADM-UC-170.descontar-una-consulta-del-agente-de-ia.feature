# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-170.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-170-171-173.cuota-servicio.spec.ts

@adm @ADM-UC-170
Característica: Descontar una consulta del agente de IA

  Quién lo hace: Supervisor
  Dónde: Servicio ADMDataService POST /cuota/consumir (sin pantalla; lo llama el portero de WSO2)

  Antecedentes:
    Dado MinTest_SJ en Free (30 consultas por semana), período 26/10 → 2/11 con 21 consumidas
    Y bruno@ Supervisor activo; carla@ baneada en MinTest_SJ; dario@ invitado; Tierras de Capayán suspendida
    Y man_get_equipos y man_get_ots están en Free; man_crear_ot solo desde Team

  Escenario: Camino principal
    Cuando Se pide al servicio 9 veces consumir man_get_equipos para bruno@ de MinTest_SJ
    Entonces Responde ok las 9 veces, con restantes 8, 7 … 0 y el fin del período 2/11 00:00
    Y cuando Se pide una décima vez
    Entonces Responde sin_cuota con código 429 y 'Tu empresa usó las 30 consultas de IA de esta semana del plan Free. Se renueva el lunes 2/11 a las 00:00. Tu administrador puede pedir un cambio de plan desde Mi empresa → Uso de IA'
    Y cuando Se revisa el registro de consumos
    Entonces Hay 9 intentos ok y 1 sin_cuota de bruno@ con man_get_equipos; consumidas = 30

  Escenario: Veinte a la vez
    Cuando Con 29 de 30, llegan 20 pedidos al mismo tiempo
    Entonces Exactamente 1 responde ok y 19 sin_cuota; consumidas = 30

  Escenario: Herramienta de otro plan
    Cuando Se pide consumir man_crear_ot para bruno@
    Entonces Responde fuera_plan con código 403 y 'La herramienta man_crear_ot no está activa para tu empresa. Está incluida en el plan Team'; consumidas no cambia

  Escenario: Sin acceso
    Cuando Se pide consumir para carla@ (baneada), dario@ (invitado), una persona dada de baja y una de Tierras de Capayán (suspendida)
    Entonces Responde sin_acceso con código 401 y 'No tenés acceso a <empresa>. Comunicate con el administrador de tu empresa.' en los cuatro casos, sin descontar

  Escenario: Plan vencido
    Cuando Se pide consumir para una persona de Empresa Test con el plan de prueba vencido
    Entonces Responde plan_vencido con código 403 y 'El período de prueba de tu empresa terminó. Tu administrador puede pedir un plan desde Mi empresa → Plan', sin descontar

  Escenario: Sin IA e ilimitado
    Cuando Se pide consumir para alguien de Prueba SinIA (cuota 0)
    Entonces Responde sin_ia con código 403 y 'Tu plan no incluye IA'
    Y cuando Se pide consumir 5.000 veces para alguien de una empresa Enterprise
    Entonces Responde ok siempre y cuenta las 5.000

  Escenario: Sin período abierto
    Cuando Sin período en curso para MinTest_SJ (el proceso diario no corrió), se pide consumir para bruno@
    Entonces Se abre el período según el plan y responde ok

  Escenario: Herramienta que no está en el catálogo
    Cuando Se pide consumir una herramienta que no existe en el catálogo
    Entonces Responde fuera_plan sin descontar

  # Reglas que este caso verifica:
  #   - El orden es acceso, plan vencido, plan, IA y cuota, con un solo resultado
  #   - El descuento es atómico: con llamadas simultáneas no se pasa del tope
  #   - Cada intento queda registrado con su resultado; los rechazos no descuentan
  #   - Con cuota 0 responde sin_ia; con ilimitado siempre ok
  #   - Sin período abierto, lo abre al vuelo
  #   - Los mensajes son los de la especificación, legibles para la persona
  #   - Responde en menos de 50 ms en la copia de DEMO
  #   - Sin plan (hasta M-3): ilimitado, se registra igual
  #   - Herramienta en el plan pero sin activar o sin acceso para el rol: responde fuera_plan con 'La herramienta <tool> no está activa para tu empresa.' (sin el plan), registrado como fuera_plan
  #   - Sin correo de la persona en el token: sin_acceso

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados
  #   ambiente: pedidos directos al recurso en una copia de DEMO, nunca producción
