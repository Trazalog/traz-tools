# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-191.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-191.interes.spec.ts

@adm @ADM-UC-191
Característica: Avisarle al administrador que me interesa una funcionalidad

  Quién lo hace: Supervisor
  Dónde: Vista de presentación · Correo del administrador

  Antecedentes:
    Dado bruno@ Supervisor de MinTest_SJ, en la vista de presentación de Procesos; nunca tocó 'Me interesa' en Procesos
    Y ana@ es la administradora de MinTest_SJ

  Escenario: Camino principal
    Cuando Toca '👍 Me interesa'
    Entonces Ve 'Listo: le avisamos a tu administrador' y el botón queda deshabilitado
    Y cuando Se revisan el correo de ana@ y la auditoría
    Entonces ana@ recibió 'A Bruno le interesa Procesos. Podés pedir el cambio desde Mi empresa → Plan' con el enlace a Plan; la auditoría tiene funcionalidad.interes con bruno@ y Procesos
    Y cuando Al otro día vuelve a la vista de Procesos
    Entonces Ve 'Ya avisaste el 29/10' y el botón deshabilitado

  Escenario: Pedido repetido
    Cuando Manda directo otro 'Me interesa' por Procesos
    Entonces Ve 'Ya avisaste el 29/10'; no se crea otra fila ni se manda otro correo

  Escenario: Dos toques a la vez
    Cuando Toca dos veces muy rápido
    Entonces Queda un solo interés y llega un solo correo

  Escenario: Otra funcionalidad u otra persona
    Cuando bruno@ toca 'Me interesa' en Producción y carla@ en Procesos
    Entonces Los dos avisos se guardan y llegan

  Escenario: Falla el correo
    Cuando Toca 'Me interesa' con el correo fallando
    Entonces Ve 'Guardamos tu aviso, pero no pudimos mandar el correo. Tu administrador lo va a ver en el catálogo de intereses.' y el interés queda

  Escenario: Funcionalidad que no corresponde
    Cuando Manda directo 'Me interesa' por Stock (ya está en su plan)
    Entonces Se rechaza y no se guarda nada

  # Reglas que este caso verifica:
  #   - Un 'Me interesa' por persona, empresa y funcionalidad, también con toques simultáneos
  #   - Cada 'Me interesa' manda correo a los administradores y queda en la auditoría
  #   - La segunda vez muestra 'Ya avisaste el <fecha>'
  #   - Si el correo falla, el interés queda guardado
  #   - Solo se acepta para funcionalidades que la vista mostraría

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados; fecha de hoy jueves 29/10/2026
