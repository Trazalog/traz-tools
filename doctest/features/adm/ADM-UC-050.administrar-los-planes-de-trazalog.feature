# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-050.yaml (versión 1.0, validado 2026-12-01).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-050.planes-administrar.spec.ts

@adm @ADM-UC-050
Característica: Administrar los planes de Trazalog

  Quién lo hace: Superusuario
  Dónde: Consola → Planes (dirección traz-comp-adm/consola/planes)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Existen los planes de prueba Free (base, gratuito sin vencimiento, orden 1) y Team (orden 2)

  Escenario: Camino principal
    Cuando Abre 'Planes' en el menú de la Consola
    Entonces Ve la matriz con un plan por fila, por orden, con las columnas 'Gratuito / de prueba', 'Tope usuarios' y 'Cuota IA · período · renovación'
    Y cuando Toca '＋ Nuevo plan', completa código starter, nombre Starter, orden entre Free y Team, tope 8, cuota 50 por semana con renovación los lunes, y toca 'Guardar'
    Entonces Ve 'Guardado ✓' y Starter aparece entre Free y Team, sin ninguna funcionalidad marcada
    Y cuando Toca '✎' en Starter, cambia el precio a 'Consultar' y guarda
    Entonces El precio queda en 'Consultar'
    Y cuando Toca '⧉' en Starter y le pone el código starter_plus
    Entonces Aparece 'Starter (copia)' con los mismos datos y las mismas casillas, sin la marca de plan base
    Y cuando Toca '🗑' en 'Starter (copia)', que ninguna empresa tiene, y confirma
    Entonces El plan deja de aparecer en la matriz

  Escenario: Plan en uso
    Cuando Intenta dar de baja Free, que tiene una empresa
    Entonces Ve 'Este plan lo usa 1 empresa: cambiala de plan antes de darlo de baja' y el plan sigue

  Escenario: Otro plan base
    Cuando Edita Team, marca 'Plan base' y guarda
    Entonces Ve 'Free dejó de ser el plan base'; Team queda como único plan base

  Escenario: Gratuito / de prueba con vencimiento
    Cuando Crea Prueba Business, marca 'Gratuito / de prueba' y elige 'Vence a los…' 30 días
    Entonces En la columna 'Gratuito / de prueba' ve Free 'Sí · sin vencimiento', Prueba Business 'Sí · 30 días' y Team 'No'

  Escenario: Vencimiento en un plan pago
    Cuando Edita Team, que no es gratuito / de prueba
    Entonces El campo 'Vencimiento' no está disponible

  Escenario: Código repetido
    Cuando Crea otro plan con el código free
    Entonces Ve 'Ya hay un plan con ese código.' y no se crea

  Escenario: Tope inválido
    Cuando Pone 0 en el tope de usuarios de un plan y guarda
    Entonces Ve 'El tope tiene que ser mayor que 0, o ilimitado.' y no guarda

  Escenario: Ilimitado
    Cuando Marca 'Ilimitado' en el tope y en la cuota de un plan
    Entonces La fila muestra '∞' en tope y en cuota

  Escenario: Administrador de empresa
    Cuando Un administrador de empresa, sin marca de superusuario, entra a la dirección de Planes o manda un cambio de plan directo
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.' y no cambia nada

  # Reglas que este caso verifica:
  #   - Solo el superusuario entra a Planes y cambia planes
  #   - El código de plan es único
  #   - Tope mayor que 0 o ilimitado; cuota 0 o más, o ilimitada
  #   - Hay un solo plan base; marcar otro transfiere la marca con aviso
  #   - No se da de baja un plan que tenga empresas; la baja es lógica
  #   - El vencimiento solo se puede poner en un plan gratuito / de prueba
  #   - Cada alta, cambio, copia, baja y cambio de plan base queda en la auditoría

  # Datos de prueba:
  #   planes: Free, Team, Starter, Prueba Business (fixture dnato_v3_base de 03_CASOS_DE_PRUEBA.md)
  #   empresa_en_free: una empresa de prueba con plan_id de Free cargado a mano en la base de prueba (M-3 es REQ-016)
  #   administrador_no_super: el administrador de la empresa DocTest del ambiente
