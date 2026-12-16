# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-119.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-117-119.consola-registros-usuarios.spec.ts

@adm @ADM-UC-119
Característica: Marcar superusuarios y aplicar el ban global

  Quién lo hace: Superusuario
  Dónde: Consola → 👥 Usuarios (columnas Súper y Ban global)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y root@ es el único superusuario
    Y Bruno es miembro activo de dos empresas

  Escenario: Camino principal
    Cuando En la fila de Rodolfo (root@) mira la columna Súper
    Entonces Dice 'único'
    Y cuando Intenta desmarcarse como superusuario
    Entonces Ve 'Tiene que quedar al menos un súper usuario' y la marca queda puesta
    Y cuando Marca a Ana como superusuaria
    Entonces Ana queda marcada, el filtro 'Súper usuarios (2)' la muestra y la auditoría tiene superusuario.marcar
    Y cuando Aplica el ban global a Bruno y confirma
    Entonces Bruno queda con ban global y la auditoría tiene usuario.ban_global
    Y cuando Bruno intenta ingresar
    Entonces No entra a ninguna empresa, ni por el ingreso del módulo ni por el de DNATO, y ve el mensaje de soporte

  Escenario: Quitar el ban global
    Cuando Quita el ban global de Bruno
    Entonces Bruno vuelve a entrar a sus empresas; la auditoría tiene usuario.quitar_ban_global

  Escenario: Dos superusuarios desmarcándose a la vez
    Cuando Con dos superusuarios, los dos se desmarcan mutuamente al mismo tiempo
    Entonces Uno de los dos cambios se rechaza con 'Tiene que quedar al menos un súper usuario'

  Escenario: Ban global a un superusuario o a uno mismo
    Cuando Intenta aplicar el ban global a Ana, que es superusuaria
    Entonces Se rechaza: primero hay que sacarle la marca

  Escenario: Nueva superusuaria
    Cuando Ana entra a Tools
    Entonces Ve '🔑 Consola' y puede entrar

  # Reglas que este caso verifica:
  #   - Tiene que quedar al menos un superusuario; la base lo garantiza aunque haya dos cambios a la vez
  #   - Solo el superusuario marca, desmarca y aplica el ban global
  #   - El ban global vale en todas las empresas, también en el ingreso de DNATO
  #   - No se aplica el ban global a un superusuario ni a uno mismo
  #   - Cada cambio queda en la auditoría

  # Datos de prueba:
  #   superusuario: root@ de prueba del ambiente (marca cargada por M-6, REQ-004)
  #   personas: Ana Pérez y Bruno Díaz del fixture dnato_v3_base
