# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-113.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-113-116.consola-plan-estado.spec.ts

@adm @ADM-UC-113
Característica: Cambiar el plan de una empresa y su vencimiento

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas → Plan · Consola → Ficha de empresa → Cambiar plan / Extender vencimiento

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Yudica en Business con 20 personas activas; el plan Team permite 15
    Y Matheu nunca usó un plan de prueba; Empresa Test está en Prueba Business

  Escenario: Camino principal
    Cuando Toca 'Plan' en la fila de Yudica y elige Team
    Entonces Ve 'Yudica usa 20 lugares y Team permite 15: sobran 5. No podrá invitar hasta quedar bajo el tope'
    Y cuando Escribe un motivo y confirma
    Entonces Ve 'Yudica pasó al plan Team. Avisamos por correo a sus administradores.' y la fila muestra Team con '20 / 15'
    Y cuando Revisa la auditoría y el correo de la administradora de Yudica
    Entonces La auditoría tiene empresa.cambiar_plan con Business → Team y el motivo; la administradora recibió 'Trazalog cambió tu plan Team'
    Y cuando La administradora de Yudica intenta invitar a alguien
    Entonces Ve el aviso de tope y el servidor rechaza la invitación

  Escenario: Asignar un plan de prueba
    Cuando Cambia Matheu a Prueba Business (vence a los 30 días)
    Entonces Matheu queda con vencimiento a 30 días desde hoy y la ficha ofrece 'Extender vencimiento'

  Escenario: Plan de prueba ya usado
    Cuando Abre 'Plan' en Empresa Test, que ya tuvo un plan de prueba
    Entonces Los planes de prueba aparecen deshabilitados con 'Ya usó un plan de prueba'

  Escenario: Extender el vencimiento
    Cuando En la ficha de Empresa Test toca 'Extender vencimiento' y elige una fecha 15 días más adelante
    Entonces Ve 'El plan de Empresa Test vence ahora el <fecha>.' y la auditoría tiene empresa.vencimiento
    Y cuando Hace lo mismo con una empresa cuyo plan de prueba ya venció
    Entonces La empresa vuelve a tener el plan vigente hasta la fecha nueva

  Escenario: Plan sin vencimiento
    Cuando Abre la ficha de una empresa con un plan que no es gratuito ni de prueba
    Entonces No aparece 'Extender vencimiento'

  Escenario: Funcionalidades nuevas del plan
    Cuando Cambia MinTest_SJ de Free a Team
    Entonces La administradora de MinTest_SJ ve en Funcionalidades lo que suma Team como 'sin activar'

  # Reglas que este caso verifica:
  #   - Solo se ofrecen planes activos
  #   - Si el plan nuevo admite menos lugares, se avisa cuántos sobran y se aplica igual; después no se puede invitar hasta bajar del tope
  #   - Un plan gratuito o de prueba se usa una sola vez por empresa
  #   - Un plan con vencimiento deja la fecha de fin calculada; se puede extender, también si ya venció
  #   - Lo que suma el plan nuevo queda sin activar
  #   - Cada cambio queda en la auditoría y se avisa por correo a los administradores

  # Datos de prueba:
  #   empresas: Yudica, Matheu, Empresa Test y MinTest_SJ del fixture dnato_v3_base, con 20 membresías de prueba en Yudica
