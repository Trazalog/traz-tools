# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-116.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-113-116.consola-plan-estado.spec.ts

@adm @ADM-UC-116
Característica: Vencer los planes gratuitos o de prueba cada día

  Quién lo hace: Superusuario
  Dónde: Proceso diario (sin pantalla) → Consola → Empresas y Registros

  Antecedentes:
    Dado El proceso diario está programado en el servidor de prueba
    Y Empresa Test tiene Prueba Business con vencimiento dentro de 7 días; eva@ es su administradora
    Y Matheu tiene un plan de prueba que vence hoy

  Escenario: Camino principal
    Cuando Corre el proceso diario
    Entonces eva@ recibe 'Tu período de prueba de Prueba Business termina el <fecha>'; Matheu queda con el plan vencido y su administrador recibe 'Tu período de prueba terminó'
    Y cuando El superusuario abre Empresas
    Entonces Matheu figura con el plan vencido
    Y cuando Revisa Registros y la auditoría
    Entonces Hay una fila de vencimiento de Matheu con el resultado de la notificación a infra, y la auditoría tiene empresa.vencer_plan
    Y cuando Corre el proceso otra vez el mismo día
    Entonces No manda los correos de nuevo ni repite el vencimiento

  Escenario: Un día no corrió
    Cuando El proceso no corre el día del vencimiento de una empresa y corre al día siguiente
    Entonces Vence esa empresa igual y manda su correo

  Escenario: Plan sin vencimiento
    Cuando Corre el proceso con empresas en Free (sin vencimiento)
    Entonces No les pasa nada

  Escenario: Extender después de vencido
    Cuando El superusuario extiende el vencimiento de Matheu a una fecha futura
    Entonces Matheu vuelve a tener el plan vigente (ver ADM-UC-113)

  Escenario: Notificación a infra que falla
    Cuando Corre el proceso con el servicio de infraestructura caído
    Entonces El vencimiento se hace igual, la fila de Registros dice 'fallida' y se reintenta en la próxima corrida

  # Reglas que este caso verifica:
  #   - Avisa por correo a los administradores los días de la variable aviso_vencimiento_dias antes y el día del vencimiento
  #   - El día del vencimiento la empresa pasa a plan vencido; no se le cambia el plan
  #   - No repite avisos ni vencimientos
  #   - Recupera los días que no corrió
  #   - Genera evento en Registros, llama a Notificar a infra y queda en la auditoría
  #   - Las notificaciones fallidas se reintentan hasta 3 veces

  # Datos de prueba:
  #   empresas: Empresa Test y Matheu del fixture dnato_v3_base, con las fechas de vencimiento cargadas a mano
  #   correo: buzón de prueba del ambiente
