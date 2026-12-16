# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-095.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-094-095-096.membresia.spec.ts

@adm @ADM-UC-095
Característica: Dar de baja a una persona de la empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Usuarios → Baja

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y La empresa tiene 5 de 5 lugares usados; Darío está invitado
    Y Bruno es Supervisor y también es miembro de otra empresa

  Escenario: Camino principal
    Cuando Toca 'Baja' en la fila de Darío
    Entonces Se abre 'Dar de baja a Darío Gómez' con 'Deja de ser parte de <empresa> y libera su lugar. Su usuario no se borra y lo podés volver a invitar.'
    Y cuando Toca 'Dar de baja'
    Entonces Darío desaparece de la tabla, ve '4 de 5 lugares usados' y vuelve '✉️ Invitar'
    Y cuando Revisa la auditoría
    Entonces Tiene miembro.baja con el correo de Darío

  Escenario: Miembro de otra empresa
    Cuando Da de baja a Bruno
    Entonces Bruno sale de esta empresa y sus roles de esta empresa se quitan en Bonita; sigue entrando a la otra empresa con sus roles de siempre

  Escenario: Con varios roles
    Cuando Da de baja a una persona que tiene dos roles en la empresa
    Entonces Se le quitan los dos roles y queda de baja

  Escenario: Falla Bonita a mitad
    Cuando Da de baja a una persona con dos roles y la quita del segundo falla en Bonita
    Entonces Ve 'No pudimos guardar. Probá de nuevo en un rato.' y la persona queda como estaba, con sus dos roles

  Escenario: A uno mismo
    Cuando Manda directo al servidor la baja de su propio correo
    Entonces El servidor la rechaza con 'Sos la única administradora: nombrá otra antes'

  Escenario: Volver a invitar
    Cuando Invita de nuevo a Darío
    Entonces Darío vuelve como 'Invitado' (ver ADM-UC-091)

  # Reglas que este caso verifica:
  #   - La baja libera el lugar; el usuario no se borra
  #   - Se quitan todos los roles de la persona en la empresa, en Bonita y en la tabla, con la operación existente de quitar rol
  #   - Si un paso falla, se vuelven a asignar los roles ya quitados
  #   - Las otras empresas de la persona no cambian
  #   - No se da de baja a uno mismo ni al último administrador activo
  #   - Queda en la auditoría

  # Datos de prueba:
  #   personas: Darío Gómez y Bruno Díaz, del fixture dnato_v3_base; Bruno con membresía en una segunda empresa de prueba
