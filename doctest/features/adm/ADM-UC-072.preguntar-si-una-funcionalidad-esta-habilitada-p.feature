# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-072.yaml (versión 1.0, validado 2026-12-01).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-072.funcionalidad-visible.spec.ts

@adm @ADM-UC-072
Característica: Preguntar si una funcionalidad está habilitada para mí

  Quién lo hace: Supervisor
  Dónde: Servicio del módulo traz-comp-adm/servicios/funcionalidad-visible/{modulo}/{opcion} (sin pantalla: lo usan otras pantallas)

  Antecedentes:
    Dado Usuario con sesión iniciada en la empresa de prueba, con rol Supervisor y membresía activa
    Y La empresa está en Free con Equipos activa e Indicadores sin activar; Procesos es de Business; el rol Supervisor tiene acceso a Equipos e Indicadores, y no a 'Alta de equipo'

  Escenario: Camino principal
    Cuando Con su sesión, pide el servicio para MAN / equipos
    Entonces Responde 200, visible
    Y cuando Pide el servicio para BPM / procesos
    Entonces Responde 403, motivo fuera_plan, 'Esa funcionalidad no está activa para tu empresa.'

  Escenario: Sin activar
    Cuando Pide el servicio para MAN / indicadores
    Entonces Responde 403, motivo sin_activar, 'Esa funcionalidad no está activa para tu empresa.'

  Escenario: Sin permiso del rol
    Cuando Pide el servicio para MAN / equipo_alta, activa en la empresa pero sin acceso para Supervisor
    Entonces Responde 403, motivo sin_permiso, 'Tu rol no tiene acceso a esa funcionalidad.'

  Escenario: No existe o sin publicar
    Cuando Pide el servicio para una opción que no existe y para MAN / preventivos, sin publicar
    Entonces Las dos responden 404, 'Esa página no existe.', distinto del 403

  Escenario: Membresía baneada
    Cuando Con su membresía en la empresa en estado baneado, pide el servicio para MAN / equipos
    Entonces Responde 403, motivo sin_acceso, con el texto de suspensión del miembro

  Escenario: Empresa suspendida
    Cuando Con la empresa suspendida, pide el servicio para MAN / equipos
    Entonces Responde 403, motivo sin_acceso, con el texto de suspensión de la empresa

  Escenario: Otra empresa u otra persona en el pedido
    Cuando Pide el servicio agregando el número de otra empresa y el correo de otra persona
    Entonces La respuesta es la de su propia sesión; lo agregado se ignora

  Escenario: Sin sesión
    Cuando Sin haber iniciado sesión, pide el servicio
    Entonces Responde 401

  # Reglas que este caso verifica:
  #   - Visible = membresía activa, empresa no suspendida, activa en el plan de la empresa y con acceso para el rol
  #   - No visible responde 403 con el primer motivo que falla: sin_acceso, fuera_plan, sin_activar, sin_permiso
  #   - Lo inexistente o sin publicar responde 404, no 403
  #   - Persona y empresa salen de la sesión
  #   - Sin sesión responde 401

  # Datos de prueba:
  #   usuario: usuario Supervisor de prueba de la empresa DocTest, sin datos reales
  #   estados: estado de membresía y de empresa cambiados a mano en la base de prueba (las pantallas que los cambian son REQ-007 y REQ-008)
