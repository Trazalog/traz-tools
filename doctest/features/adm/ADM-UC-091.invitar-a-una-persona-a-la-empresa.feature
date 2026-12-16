# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-091.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-090-091-093.usuarios.spec.ts

@adm @ADM-UC-091
Característica: Invitar a una persona a la empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Usuarios → ✉️ Invitar

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y La empresa tiene 4 de 5 lugares usados
    Y fede@ no es usuario de la plataforma

  Escenario: Camino principal
    Cuando Toca '✉️ Invitar'
    Entonces Se abre el formulario con Correo, Nombre, Apellido, Rol (los roles de la empresa, por ejemplo Supervisor, Planificador, Mantenedor, Solicitante) y Menú (opcional)
    Y cuando Carga fede@, 'Federico', 'Luna', elige Mantenedor y toca 'Invitar'
    Entonces Ve 'Le mandamos la invitación a fede@. Vence el <fecha dentro de 7 días>.'
    Y cuando Mira la tabla
    Entonces Federico aparece como 'Invitado · vence <fecha>' con rol Mantenedor, '5 de 5 lugares usados' y el aviso de tope en lugar de 'Invitar'
    Y cuando Revisa el correo de fede@ en el ambiente de prueba
    Entonces Tiene el correo con el enlace para activar la cuenta; la auditoría tiene miembro.invitar

  Escenario: Ya es usuario de otra empresa
    Cuando Invita a una persona que ya tiene usuario en otra empresa
    Entonces No se crea otro usuario: solo queda invitada en esta empresa y recibe el enlace para aceptar

  Escenario: Estaba de baja en la empresa
    Cuando Invita a Darío, que había sido dado de baja
    Entonces Darío vuelve a aparecer como 'Invitado' con el rol elegido

  Escenario: Ya es miembro
    Cuando Invita a Elena, que está baneada
    Entonces Ve 'Ya es miembro (estado: baneado)' con el botón 'Reactivar'
    Y cuando Invita a una persona que ya está invitada
    Entonces Ve 'Ya es miembro (estado: invitado)' con el botón 'Reenviar invitación'

  Escenario: Reenviar la invitación
    Cuando Toca 'Reenviar invitación' en la fila de Darío
    Entonces Darío recibe un enlace nuevo con vencimiento nuevo; el enlace anterior deja de servir; la auditoría tiene miembro.reenviar

  Escenario: Tope alcanzado y pedido directo
    Cuando Con 5 de 5, se manda directo al servidor una invitación
    Entonces El servidor la rechaza con 'Llegaste al tope de 5 usuarios del plan Free. Para invitar a alguien más, dá de baja a un usuario o pedí un cambio de plan' y no crea nada

  Escenario: El correo no sale
    Cuando Invita a alguien con el correo del servidor caído
    Entonces Ve 'La invitación quedó hecha, pero no pudimos mandar el correo. Copiá este enlace y mandáselo vos: <enlace>'

  Escenario: Falla la asignación del rol
    Cuando Invita a una persona nueva y la asignación del rol en Bonita falla
    Entonces Ve 'No pudimos guardar. Probá de nuevo en un rato.', la persona no queda en la tabla y no ocupa lugar

  # Reglas que este caso verifica:
  #   - El usuario se crea siempre con la operación existente de alta de usuario; el rol, con la operación existente de asignar rol
  #   - Si el correo ya es usuario, solo se crea la membresía
  #   - Una persona de baja se reutiliza y pasa a invitada
  #   - Ya es miembro: no se crea nada y se ofrece la acción que corresponde
  #   - Con el tope alcanzado el servidor rechaza aunque el pedido llegue directo
  #   - Reenviar invalida el enlace anterior
  #   - Si el correo falla, la invitación queda y se muestra el enlace para copiar
  #   - Si un paso falla, se deshacen los anteriores
  #   - Cada invitación y reenvío queda en la auditoría

  # Datos de prueba:
  #   invitado_nuevo: fede@ con dominio de prueba del ambiente, nombre inventado Federico Luna
  #   correo: buzón de prueba del ambiente; nunca correos reales
