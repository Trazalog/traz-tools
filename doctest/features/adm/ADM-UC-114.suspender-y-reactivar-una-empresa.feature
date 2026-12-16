# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-114.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-113-116.consola-plan-estado.spec.ts

@adm @ADM-UC-114
Característica: Suspender y reactivar una empresa

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas → Suspender / Reactivar · Ingreso copiado (traz-comp-adm/main/login)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Carla tiene sesión abierta en el módulo con MinTest_SJ, que está activa
    Y Variables texto_suspension_empresa y contacto_soporte cargadas

  Escenario: Camino principal
    Cuando Toca 'Suspender' en la fila de MinTest_SJ
    Entonces Se abre 'Suspender MinTest_SJ' con 'Motivo (opcional)'
    Y cuando Escribe 'falta de pago' y toca 'Suspender'
    Entonces Ve 'Suspendimos MinTest_SJ: nadie puede entrar hasta que la reactives.' y la fila dice 'Suspendida · <fecha de hoy>' con 'Reactivar'
    Y cuando Carla hace su próximo pedido en el módulo
    Entonces La sesión se cierra y ve 'Tu empresa está momentáneamente suspendida. Comunicate con soporte: <contacto_soporte>'
    Y cuando Carla intenta ingresar de nuevo por el ingreso del módulo
    Entonces MinTest_SJ no se le ofrece; si es su única empresa ve el mismo mensaje
    Y cuando Revisa la auditoría y Registros
    Entonces La auditoría tiene empresa.suspender con el motivo y Registros una fila '⛔ Suspensión' con el resultado de la notificación a infra
    Y cuando Toca 'Reactivar' en la fila de MinTest_SJ y confirma
    Entonces Ve 'Reactivamos MinTest_SJ.', Carla vuelve a entrar y la auditoría tiene empresa.reactivar

  Escenario: Los datos no se tocan
    Cuando Después de reactivar, la administradora revisa sus usuarios, equipos y órdenes
    Entonces Está todo igual que antes de suspender

  Escenario: Sesión abierta en Tools
    Cuando Con la empresa suspendida, una persona sigue en una pantalla de Tools fuera del módulo
    Entonces Sigue pudiendo usarla hasta que Tools tenga el chequeo central (derivación T-5)

  Escenario: Ingreso por DNATO
    Cuando Una persona de la empresa suspendida ingresa por el ingreso de DNATO antes de la redirección final
    Entonces Entra igual (DNATO no conoce el estado de la empresa)

  # Reglas que este caso verifica:
  #   - Suspender pide confirmación con motivo opcional; reactivar revierte
  #   - No se tocan datos
  #   - Una empresa suspendida no se ofrece en el ingreso del módulo y su sesión en el módulo se corta en el próximo pedido
  #   - El mensaje sale de la variable texto_suspension_empresa con el contacto de soporte
  #   - Queda en la auditoría y en Registros, y se llama a Notificar a infra

  # Datos de prueba:
  #   empresa: MinTest_SJ del fixture dnato_v3_base
  #   persona: Carla Ruiz, con dominio de prueba del ambiente
