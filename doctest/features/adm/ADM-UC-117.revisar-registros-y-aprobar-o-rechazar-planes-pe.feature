# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-117.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-117-119.consola-registros-usuarios.spec.ts

@adm @ADM-UC-117
Característica: Revisar registros y aprobar o rechazar planes pendientes

  Quién lo hace: Superusuario
  Dónde: Consola → 📬 Registros

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Matheu se registró y quedó en Free con el plan Team pendiente de aprobación (cargado a mano en la base de prueba hasta REQ-010)
    Y Nueva SA se registró en Free, sin aprobación

  Escenario: Camino principal
    Cuando Toca '📬 Registros'
    Entonces Ve 'Registros', la explicación, las tarjetas 'Pendientes de aprobación', 'Altas este mes', 'Notificaciones a infra' y 'Canales', y la pestaña 'Pendientes (1)'
    Y cuando Mira la fila de Matheu
    Entonces Ve '🆕 Alta por registro', Matheu, el correo del administrador, 'Pedido: 🥈 Team · opera en Free mientras tanto', 'Pendiente de aprobación', el resultado de la notificación y los botones 'Aprobar' y 'Rechazar'
    Y cuando Toca 'Aprobar'
    Entonces Se abre 'Aprobar plan Team · Matheu' con la fecha y el correo del registro, el plan pedido con usuarios, IA y precio, 'Al aprobar, Matheu pasa a Team y el administrador recibe correo. El cobro se maneja aparte.' y 'Motivo (opcional)'
    Y cuando Toca 'Aprobar'
    Entonces Ve 'Matheu pasó a Team.', la fila queda 'Aprobada', el administrador recibe 'Aprobamos tu plan Team' y la auditoría tiene registro.aprobar y empresa.cambiar_plan

  Escenario: Rechazar
    Cuando En otra fila pendiente toca 'Rechazar', escribe un motivo y confirma
    Entonces La empresa sigue en Free, la fila queda 'Rechazada' con el motivo y el administrador recibe el correo

  Escenario: Ver todo y filtrar
    Cuando Toca 'Todos' y después 'Altas'
    Entonces Ve las altas por registro y desde la Consola, con plan y estado ('Activa · sin aprobación' para Nueva SA)
    Y cuando Toca '⬇ Exportar'
    Entonces Baja un CSV con lo filtrado

  Escenario: Notificación fallida
    Cuando Con el servicio de infraestructura caído, se registra una empresa nueva
    Entonces El alta termina bien; en Registros la fila dice 'fallida' en la notificación, con el número de reintento
    Y cuando Toca 'Reintentar' cuando el servicio volvió
    Entonces La notificación queda con resultado ok

  Escenario: Alta por el registro copiado
    Cuando Un visitante se registra por el registro del módulo
    Entonces Aparece una fila '🆕 Alta por registro' con la empresa, el administrador, el plan y el resultado de la notificación

  # Reglas que este caso verifica:
  #   - Cada alta, suspensión y vencimiento genera una fila; el envío a infraestructura queda registrado con canal, resultado y reintentos
  #   - Si la notificación falla, se reintenta y el alta no se bloquea
  #   - Aprobar es un cambio directo de plan con origen registro y avisa por correo al administrador
  #   - Rechazar deja la empresa en su plan, con el motivo, y avisa por correo
  #   - Filtros por pestaña y fecha; exportar respeta el filtro
  #   - Todo queda en la auditoría

  # Datos de prueba:
  #   empresas: Matheu y Nueva SA, nombres inventados; el plan pendiente se carga a mano
  #   infra: en el ambiente de prueba, un servicio de notificaciones simulado
