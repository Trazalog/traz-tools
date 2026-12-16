# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-118.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-117-119.consola-registros-usuarios.spec.ts

@adm @ADM-UC-118
Característica: Ver, filtrar y exportar las personas de la plataforma

  Quién lo hace: Superusuario
  Dónde: Consola → 👥 Usuarios · Consola → Empresas → 👥 Usuarios (llegada filtrada)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Personas de prueba en MinTest_SJ, Empresa Test y Yudica, con varios roles y estados

  Escenario: Camino principal
    Cuando Toca '👥 Usuarios' en la Consola
    Entonces Ve 'Usuarios de la plataforma', la explicación y una fila por persona con sus empresas y roles (una línea por membresía con su estado), Súper, Ban global, Último acceso y '📜 Ver actividad'
    Y cuando Elige empresa Yudica y rol Mantenedor
    Entonces Ve solo las personas con membresía Mantenedor en Yudica, y el pie 'N personas con el filtro aplicado · M en la plataforma'
    Y cuando Toca '⬇ Exportar CSV (filtrado)'
    Entonces Baja un CSV con las mismas personas del filtro
    Y cuando Va a Empresas y toca '👥 Usuarios' en la fila de MinTest_SJ
    Entonces Ve '🏢 Llegaste desde Empresas › MinTest_SJ: el filtro de empresa ya está aplicado.' y solo las personas de MinTest_SJ
    Y cuando Toca 'Quitar filtro'
    Entonces Ve todas las personas de la plataforma

  Escenario: Banear en una empresa
    Cuando En la línea 'MinTest_SJ · Supervisor · activo' de Bruno toca 'Banear' y confirma
    Entonces Bruno queda baneado solo en MinTest_SJ; su línea de otra empresa sigue activa; la auditoría tiene miembro.banear con el superusuario como autor

  Escenario: Reenviar una invitación
    Cuando En la línea 'invitado · vence <fecha>' de Darío toca 'Reenviar'
    Entonces Darío recibe un enlace nuevo, como en Usuarios de la empresa

  Escenario: Último acceso
    Cuando Elige 'Último acceso: Nunca'
    Entonces Ve solo las personas que nunca ingresaron

  Escenario: Último administrador de una empresa
    Cuando Toca 'Banear' en la membresía de la única persona que administra una empresa
    Entonces Ve 'Es la única persona que administra <empresa>: nombrá a otra antes' y no se banea

  # Reglas que este caso verifica:
  #   - Lista todas las personas de todas las empresas, con todas sus membresías
  #   - Filtros por texto, empresa, rol, estado, último acceso, súper y ban global, en el servidor y paginados
  #   - Exportar baja el listado con el filtro aplicado
  #   - Desde Empresas y desde la ficha se llega con la empresa filtrada
  #   - Las acciones por membresía usan la misma operación y las mismas reglas que Usuarios de la empresa
  #   - Ninguna pantalla administrativa tarda más de 2 segundos con 10.000 personas

  # Datos de prueba:
  #   personas: membresías de prueba del fixture dnato_v3_base y 20 personas de prueba en Yudica
