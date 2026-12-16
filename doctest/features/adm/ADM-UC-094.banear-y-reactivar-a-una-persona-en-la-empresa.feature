# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-094.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-094-095-096.membresia.spec.ts

@adm @ADM-UC-094
Característica: Banear y reactivar a una persona en la empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Usuarios → Banear / Reactivar · Ingreso copiado (traz-comp-adm/main/login)

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y Carla (Mantenedor) está activa en la empresa y tiene sesión abierta en el Portal o en el módulo
    Y Elena (Mantenedor) está baneada y solo es miembro de esta empresa

  Escenario: Camino principal
    Cuando Toca 'Banear' en la fila de Carla
    Entonces Se abre 'Banear a Carla Ruiz' con el texto 'Carla no va a poder entrar a <empresa>, ni desde la web ni desde la IA, hasta que lo reactives. Conserva su lugar en el plan y sigue pudiendo usar otras empresas donde esté activo.' y 'Motivo (opcional)'
    Y cuando Escribe 'licencia' y toca 'Banear'
    Entonces Carla queda 'Baneado · <fecha de hoy>', los lugares usados no cambian y la auditoría tiene miembro.banear con el motivo
    Y cuando Carla hace su próximo pedido en el módulo con su sesión abierta
    Entonces La sesión se cierra y la lleva al ingreso
    Y cuando Carla vuelve a ingresar por el ingreso del módulo
    Entonces Si es su única empresa ve 'Tu acceso a <empresa> está suspendido. Comunicate con el administrador de tu empresa: <correo>'; si tiene otra empresa activa, entra a esa y no se le ofrece esta
    Y cuando El administrador toca 'Reactivar' en la fila de Carla y confirma
    Entonces Carla queda 'Activo', puede volver a entrar y la auditoría tiene miembro.reactivar

  Escenario: Baneada en su única empresa
    Cuando Elena ingresa por el ingreso del módulo
    Entonces Ve 'Tu acceso a <empresa> está suspendido. Comunicate con el administrador de tu empresa: <correo>' y no se crea sesión

  Escenario: A uno mismo
    Cuando Mira su propia fila
    Entonces Dice 'sos vos' y no ofrece 'Banear' ni 'Baja'
    Y cuando Manda directo al servidor el baneo de su propio correo
    Entonces El servidor lo rechaza con 'Sos la única administradora: nombrá otra antes' y no cambia nada

  Escenario: Sesión abierta en Tools
    Cuando Carla, ya baneada, sigue usando una pantalla de Tools fuera del módulo
    Entonces Sigue pudiendo usarla hasta que Tools tenga el chequeo central (derivación T-5)

  Escenario: Persona de otra empresa
    Cuando Manda directo al servidor el baneo de un correo que no es de su empresa
    Entonces El servidor responde que no existe y no cambia nada

  # Reglas que este caso verifica:
  #   - Banear conserva el lugar y los roles; reactivar los devuelve tal cual
  #   - El motivo es opcional y queda en la auditoría
  #   - Un baneado no usa el módulo: su sesión se corta en el próximo pedido
  #   - Un baneado no puede elegir esa empresa en el ingreso del módulo; si es su única empresa ve el texto de suspensión con el correo de un administrador
  #   - No se banea a uno mismo ni al último administrador activo, aunque el pedido llegue directo
  #   - Solo se banea a personas de la empresa de la sesión

  # Datos de prueba:
  #   personas: Carla Ruiz y Elena Soto, del fixture dnato_v3_base, con dominio de prueba del ambiente
  #   texto: variable texto_suspension_miembro con el texto de RF-03
