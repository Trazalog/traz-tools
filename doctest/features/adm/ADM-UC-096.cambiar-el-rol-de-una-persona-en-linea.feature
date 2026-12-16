# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-096.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-094-095-096.membresia.spec.ts

@adm @ADM-UC-096
Característica: Cambiar el rol de una persona en línea

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Usuarios (rol en la fila)

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y Bruno es Supervisor en la empresa

  Escenario: Camino principal
    Cuando En la fila de Bruno, cambia el rol de Supervisor a Planificador
    Entonces Ve 'Guardado ✓' y la fila muestra Planificador
    Y cuando Bruno vuelve a ingresar
    Entonces Entra con el rol Planificador; en Bonita tiene la membresía de Planificador y ya no la de Supervisor
    Y cuando Revisa la auditoría
    Entonces Tiene miembro.rol con Supervisor como anterior y Planificador como nuevo

  Escenario: Falla Bonita al asignar el nuevo
    Cuando Cambia el rol de Bruno y la asignación de Planificador falla en Bonita
    Entonces Ve 'No pudimos cambiar el rol; quedó como estaba. Probá de nuevo en un rato.' y Bruno sigue Supervisor en la tabla y en Bonita

  Escenario: Agregar un rol a quien ya tiene uno
    Cuando Le agrega a Bruno el rol Mantenedor además de Supervisor
    Entonces Bruno queda con los dos roles; se pidió asignar solo Mantenedor y no se reenvió Supervisor

  Escenario: Agregar un rol que ya tiene
    Cuando Manda directo al servidor asignarle a Bruno el rol Supervisor, que ya tiene
    Entonces Ve 'Ya tiene ese rol.' y no se llama a Bonita

  Escenario: Quitar el único rol
    Cuando Intenta quitarle a una persona su único rol
    Entonces Se le ofrece darla de baja (ADM-UC-095) en lugar de dejarla sin rol

  Escenario: Último administrador
    Cuando Manda directo al servidor cambiar su propio rol de Administrador a Supervisor
    Entonces El servidor lo rechaza con 'Sos la única administradora: nombrá otra antes'

  # Reglas que este caso verifica:
  #   - Cambiar un rol = quitar el viejo y asignar el nuevo con las operaciones existentes
  #   - Si falla asignar el nuevo, se vuelve a asignar el viejo
  #   - Se manda solo el cambio: nunca se reenvían los roles que ya tiene
  #   - Un rol repetido no se vuelve a asignar
  #   - Nadie queda sin rol: quitar el último es una baja
  #   - No se le quita el rol Administrador al último administrador activo
  #   - Cada cambio queda en la auditoría con el rol anterior y el nuevo

  # Datos de prueba:
  #   persona: Bruno Díaz, del fixture dnato_v3_base
  #   falla_bonita: en el ambiente de prueba se simula la falla con un rol inexistente en Bonita
