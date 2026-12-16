# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-092.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-092.invitacion.spec.ts

@adm @ADM-UC-092
Característica: Aceptar la invitación con el enlace del correo

  Quién lo hace: Visitante
  Dónde: Correo de invitación → Aceptar la invitación (traz-comp-adm/invitacion/aceptar)

  Antecedentes:
    Dado fede@ fue invitado a la empresa de prueba como Mantenedor hace menos de 7 días
    Y fede@ no tiene usuario en otra empresa

  Escenario: Camino principal
    Cuando Abre el enlace del correo de invitación
    Entonces Ve 'Te invitaron a <empresa>' con los campos de contraseña nueva y repetir, y las reglas que se ponen en verde
    Y cuando Escribe una contraseña que cumple todas las reglas, la repite y toca 'Activar mi cuenta'
    Entonces Entra a Tools con esa empresa; en Usuarios del administrador figura como 'Activo'
    Y cuando El administrador revisa la auditoría
    Entonces Tiene miembro.activar con el correo de fede@

  Escenario: Enlace usado dos veces
    Cuando Vuelve a abrir el mismo enlace después de activar
    Entonces Ve 'Este enlace ya no sirve. Si ya activaste tu cuenta, ingresá con tu contraseña.'

  Escenario: Enlace vencido
    Cuando Abre el enlace 8 días después de la invitación
    Entonces Ve 'El enlace venció: pedile a tu administrador que lo reenvíe' y no puede activar

  Escenario: Enlace reemplazado por un reenvío
    Cuando Abre el primer enlace después de que el administrador reenvió la invitación
    Entonces Ve 'Este enlace ya no sirve. Si ya activaste tu cuenta, ingresá con tu contraseña.'

  Escenario: Contraseña que no cumple las reglas
    Cuando Escribe una contraseña de 8 caracteres
    Entonces La regla 'Al menos 10 caracteres' queda en rojo y el botón no se habilita; si se manda igual, el servidor la rechaza

  Escenario: Ya tenía usuario
    Cuando Una persona que ya era usuaria de otra empresa abre su enlace, pone su contraseña y toca 'Aceptar la invitación'
    Entonces Su membresía pasa a 'Activo' y al ingresar puede elegir la empresa nueva

  Escenario: Código inventado
    Cuando Abre la dirección de aceptar con un código inventado
    Entonces Ve 'Este enlace ya no sirve. Si ya activaste tu cuenta, ingresá con tu contraseña.'

  # Reglas que este caso verifica:
  #   - El enlace es de un solo uso
  #   - El enlace vence según la variable validez_invitacion_dias
  #   - Un reenvío invalida el enlace anterior
  #   - El código no se puede adivinar ni deducir del correo
  #   - La contraseña cumple las reglas de hoy (mínimo 10, mayúscula y minúscula, número, símbolo), también en el servidor
  #   - Al aceptar, la membresía pasa a activo y queda en la auditoría

  # Datos de prueba:
  #   invitado: fede@ con dominio de prueba del ambiente
  #   vencimiento: para el enlace vencido se cambia a mano la fecha de vencimiento en la base de prueba
