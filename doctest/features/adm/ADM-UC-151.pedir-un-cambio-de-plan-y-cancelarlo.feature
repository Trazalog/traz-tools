# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-151.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-151.plan-pedir.spec.ts

@adm @ADM-UC-151
Característica: Pedir un cambio de plan y cancelarlo

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Plan → Pedir cambio a … · Portal de la empresa → Usuarios (botón 'Pedir cambio de plan' del tope)

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y MinTest_SJ en Free, sin pedido pendiente; Yudica ya tiene un pedido pendiente a Enterprise
    Y root@trazalog es el único superusuario

  Escenario: Camino principal
    Cuando En Plan toca 'Pedir cambio a Team'
    Entonces Se abre 'Pedir cambio al plan 🥈 Team' con 'Ganás: hasta 15 usuarios, 1.000 consultas de IA por mes (hoy 30 por semana), Ajustes de stock y Crear orden de trabajo por IA.', 'Motivo (opcional)' y el texto de aprobación y cobro
    Y cuando Escribe el motivo 'crear OT por IA' y toca 'Enviar pedido'
    Entonces Ve '⏳ Pediste pasar al plan Team' y 'Trazalog lo está revisando; te avisamos por correo.' con 'Cancelar pedido', y todos los botones de pedir deshabilitados
    Y cuando Se revisa el correo del superusuario y la Consola
    Entonces root@trazalog recibió el correo del pedido con empresa, planes y motivo; '📬 Registros' de la Consola muestra 2 (Yudica y MinTest_SJ) y el pedido figura en 'Pedidos de plan'
    Y cuando Toca 'Cancelar pedido' y confirma
    Entonces Ve que se canceló y vuelven a estar los botones 'Pedir cambio a …'

  Escenario: Otro pedido con uno pendiente
    Cuando Con el pedido a Team pendiente, manda directo un pedido a Business
    Entonces Recibe 409 'Ya hay un pedido pendiente' y no se crea nada

  Escenario: Plan que no se puede pedir
    Cuando Manda directo un pedido por Free (su plan actual) o por Prueba Business (gratuito, ya usó uno)
    Entonces Recibe 'Ese plan no se puede pedir.' y no se crea nada

  Escenario: Desde el tope de usuarios
    Cuando En Usuarios, con el tope alcanzado, toca 'Pedir cambio de plan'
    Entonces Se abre Plan con la comparativa

  Escenario: Falla la notificación
    Cuando Pide con el sistema de notificaciones de infraestructura caído
    Entonces El pedido queda creado y en Registros figura la notificación 'fallida', para reintentar

  Escenario: Dos pedidos a la vez
    Cuando Dos administradores de la misma empresa envían un pedido en el mismo momento
    Entonces Uno queda pendiente y el otro recibe 'Ya hay un pedido pendiente'

  # Reglas que este caso verifica:
  #   - Un solo pedido pendiente por empresa, también con dos pedidos simultáneos
  #   - No se puede pedir el plan actual, un plan inactivo ni un gratuito ya usado
  #   - Crear un pedido avisa por correo a los superusuarios, deja el evento en Registros y llama a la notificación de infraestructura
  #   - Si la notificación o el correo fallan, el pedido queda igual
  #   - El administrador puede cancelar su pedido pendiente y pedir de nuevo
  #   - Cada pedido y cancelación queda en la auditoría

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), MinTest_SJ y Yudica, con nombres inventados
