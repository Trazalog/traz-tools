# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-097.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-097-098.roles-perfil.spec.ts

@adm @ADM-UC-097
Característica: Elegir a qué funcionalidades accede cada rol

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Roles y accesos

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y La empresa tiene 8 funcionalidades activas (equipos, alta de equipo, órdenes de trabajo, stock, herramientas, préstamos y dos de IA)
    Y El rol Supervisor accede a todas salvo 'Alta de equipo'; Bruno es Supervisor

  Escenario: Camino principal
    Cuando Toca '🎭 Roles y accesos'
    Entonces Ve 'Roles y accesos', la explicación, '🔒 Administrador · todo · no se edita' y cada rol con la cantidad de personas
    Y cuando Toca 'Supervisor'
    Entonces Ve 'Supervisor', '1 persona · Bruno Díaz · menú: Predeterminado' y una casilla por cada una de las 8 funcionalidades activas, todas marcadas menos 'Alta de equipo'; no hay opción de 'ver' u 'operar'
    Y cuando Desmarca 'Órdenes de trabajo' y toca 'Guardar'
    Entonces Ve 'Guardado ✓' y la auditoría tiene rol.accesos con Órdenes de trabajo desmarcada
    Y cuando Bruno abre Tools
    Entonces Ya no ve 'Órdenes de trabajo' en el menú; el resto de su menú sigue igual

  Escenario: Administrador
    Cuando Toca 'Administrador'
    Entonces Ve sus accesos sin casillas para cambiar
    Y cuando Manda directo al servidor un cambio de accesos del rol Administrador
    Entonces El servidor lo rechaza y no cambia nada

  Escenario: Rol con acceso solo por la opción padre
    Cuando En un rol que hoy tiene asignado solo el padre 'Mantenimiento' (y por eso ve todas sus hijas), desmarca 'Órdenes de trabajo' y guarda
    Entonces Las otras hijas de Mantenimiento siguen marcadas y en el menú de Tools de ese rol desaparece solo 'Órdenes de trabajo'

  Escenario: Sin cambios
    Cuando Toca 'Guardar' sin cambiar nada
    Entonces Ve 'No hay cambios para guardar.'

  Escenario: Funcionalidad sin activar o de otra empresa
    Cuando Manda directo al servidor el acceso del rol a una funcionalidad que la empresa no tiene activa
    Entonces El servidor lo rechaza y no cambia nada

  # Reglas que este caso verifica:
  #   - Solo se ofrecen funcionalidades activas de la empresa
  #   - Acceso sí o no, sin modo ver u operar
  #   - El rol Administrador no se edita
  #   - Guardar escribe solo lo que cambió, nunca pisa todas las opciones del rol
  #   - Desmarcar deja la fila con eliminado, como hoy; marcar agrega la fila o la vuelve a habilitar
  #   - Una hija con acceso solo por el padre se puede desmarcar sin que el rol pierda las demás
  #   - Los roles son los de Bonita de la empresa, con su nombre base
  #   - Cada guardado queda en la auditoría

  # Datos de prueba:
  #   empresa: empresa de prueba con las funcionalidades activas del fixture dnato_v3_base
  #   rol: Supervisor con Bruno Díaz
