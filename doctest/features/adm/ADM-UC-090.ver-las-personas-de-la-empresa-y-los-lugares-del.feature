# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-090.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-090-091-093.usuarios.spec.ts

@adm @ADM-UC-090
Característica: Ver las personas de la empresa y los lugares del plan

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Usuarios

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y La empresa tiene un plan con tope de 5 usuarios (cargado a mano en la base de prueba, porque la migración de planes es REQ-016)
    Y Personas: Ana (Administradora, activa), Bruno (Supervisor, activo), Carla (Mantenedor, activa), Darío (Mantenedor, invitado) y Elena (Mantenedor, baneada)

  Escenario: Camino principal
    Cuando Entra a Mi empresa y toca '👥 Usuarios'
    Entonces Ve 'Usuarios', '5 de 5 lugares usados' y 'en el plan 🥉 Free · los invitados ocupan lugar, los baneados también, los dados de baja no.'
    Y cuando Mira la tabla
    Entonces Ve una fila por persona con Usuario, Rol, Menú, Estado ('Activo', 'Invitado · vence <fecha>', 'Baneado · <fecha>'), Último acceso e IA esta semana ('—' hasta que exista la cuota); su propia fila dice '· vos' y 'sos vos', sin botones
    Y cuando Mira el pie
    Entonces Ve '5 lugares usados: 3 activos · 1 invitado · 1 baneado (los baneados ocupan lugar; los dados de baja no)'
    Y cuando Como está en el tope, mira dónde estaba 'Invitar'
    Entonces En lugar de '✉️ Invitar' ve 'Llegaste al tope de 5 usuarios del plan Free' y 'Para invitar a alguien más, dá de baja a un usuario o pedí un cambio de plan.' con el botón 'Pedir cambio de plan'

  Escenario: Buscar y filtrar
    Cuando Escribe 'carla' en '🔍 Buscar por nombre o correo'
    Entonces Ve solo a Carla
    Y cuando Borra la búsqueda y elige 'Invitado' en 'Todos los estados'
    Entonces Ve solo a Darío

  Escenario: Con lugares libres
    Cuando Con 4 de 5 lugares usados, entra a Usuarios
    Entonces Ve '4 de 5 lugares usados' y el botón '✉️ Invitar'

  Escenario: Empresa sin plan asignado
    Cuando En una empresa que todavía no tiene plan, entra a Usuarios
    Entonces Ve 'N lugares usados', sin tope, y el botón '✉️ Invitar'

  Escenario: Persona creada por DNATO en paralelo
    Cuando Alguien le asigna un rol a una persona nueva desde la pantalla de DNATO y el administrador vuelve a Usuarios
    Entonces La persona aparece como 'Activo' y ocupa un lugar

  Escenario: Usuario que no es administrador
    Cuando Un Supervisor de la empresa abre la dirección de Usuarios
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Lugares usados = personas en estado distinto de baja; los invitados y los baneados ocupan lugar
  #   - El tope sale del plan de la empresa; sin plan o con tope ilimitado no hay tope
  #   - Con el tope alcanzado no se ofrece 'Invitar' y se muestra el aviso con 'Pedir cambio de plan'
  #   - Una persona con rol en la empresa y sin estado cargado cuenta como activa
  #   - La propia fila no ofrece acciones
  #   - Solo entra el administrador de la empresa activa
  #   - El listado se pagina en el servidor

  # Datos de prueba:
  #   personas: membresías de prueba con nombres inventados (Ana Pérez, Bruno Díaz, Carla Ruiz, Darío Gómez, Elena Soto), del fixture dnato_v3_base
  #   plan: plan de prueba Free con tope 5, asignado a mano a la empresa de prueba
