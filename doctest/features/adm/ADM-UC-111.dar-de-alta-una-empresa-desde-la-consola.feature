# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-111.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-110-112.consola-empresas.spec.ts

@adm @ADM-UC-111
Característica: Dar de alta una empresa desde la Consola

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas → ＋ Nueva empresa

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y El plan de prueba Team existe y está activo
    Y fede@ no es usuario de la plataforma

  Escenario: Camino principal
    Cuando Toca '＋ Nueva empresa'
    Entonces Se abre el formulario con Nombre, Descripción para soporte, País, CUIT, Plan, Moneda, Idioma, Fin del plan, Correo del primer administrador y Logo
    Y cuando Carga 'Nueva SA', plan Team, moneda ARS, el correo fede@ y un logo, y toca 'Crear'
    Entonces Ve 'Creamos Nueva SA y le mandamos la invitación a fede@.'
    Y cuando Mira la ficha de Nueva SA
    Entonces Tiene plan Team, el logo, todas las funcionalidades de Team activas en el orden del catálogo, y fede@ como Administrador 'Invitado · vence <fecha dentro de 7 días>'
    Y cuando Revisa Registros y la auditoría
    Entonces Hay una fila '🆕 Alta desde la Consola' de Nueva SA con el resultado de la notificación a infra, y la auditoría tiene empresa.crear
    Y cuando fede@ acepta la invitación y entra
    Entonces Entra a Tools con Nueva SA, ve '🏢 Mi empresa' y puede entrar a AssetPlanner, igual que una empresa creada por el registro

  Escenario: El administrador ya es usuario
    Cuando Da de alta 'Otra SA' con el correo de ana@, que ya es usuaria
    Entonces No se crea otro usuario: ana@ suma una membresía Administrador en Otra SA

  Escenario: El correo no sale
    Cuando Da de alta una empresa con el correo del servidor caído
    Entonces Ve 'No pudimos enviar el correo. Copiá este enlace y mandáselo: <enlace>'; la empresa queda creada

  Escenario: La orquestación falla a mitad
    Cuando Da de alta una empresa y falla la creación del establecimiento por defecto
    Entonces Ve 'No pudimos completar el alta: <lo que falló>. Revertimos lo creado. Podés reintentar.' con el botón 'Reintentar'; la empresa no queda activa
    Y cuando Toca 'Reintentar' cuando el servicio volvió
    Entonces Se vuelve a mandar el mismo formulario y la empresa se crea

  Escenario: Empresa repetida
    Cuando Da de alta una empresa con el mismo nombre, país y CUIT que una que ya existe
    Entonces Ve 'La empresa ya existe para el pais y CUIT indicados.' y no se crea nada

  Escenario: Plan de prueba con vencimiento
    Cuando Da de alta una empresa con el plan Prueba Business, que vence a los 30 días
    Entonces La ficha muestra 'vence <fecha dentro de 30 días>'

  # Reglas que este caso verifica:
  #   - El alta usa la misma orquestación que el autorregistro (API de empresa y los mismos pasos posteriores), sin una nueva
  #   - Si un paso falla, se revierte y se informa qué falló, con Reintentar; nunca redirige en silencio
  #   - El primer administrador queda invitado; si ya es usuario, solo se crea la membresía
  #   - Todas las funcionalidades del plan quedan activas en el orden del catálogo
  #   - Un plan con vencimiento deja la fecha de fin calculada
  #   - Se genera el evento en Registros y se llama a Notificar a infra, sin frenar el alta si falla
  #   - Queda en la auditoría

  # Datos de prueba:
  #   empresa: Nueva SA y Otra SA, nombres inventados, con CUIT de prueba
  #   administrador: fede@ con dominio de prueba del ambiente
  #   falla: en el ambiente de prueba se simula la falla apagando el recurso de establecimiento
