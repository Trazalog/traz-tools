# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-093.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-090-091-093.usuarios.spec.ts

@adm @ADM-UC-093
Característica: Crear un usuario con contraseña inicial

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → Usuarios → ✉️ Invitar → Crear con contraseña inicial · Ingreso copiado → Cambiá tu contraseña

  Antecedentes:
    Dado Usuario con sesión iniciada, administrador de la empresa activa
    Y La empresa tiene lugares libres
    Y gina@ no es usuaria de la plataforma

  Escenario: Camino principal
    Cuando Toca '✉️ Invitar', carga gina@, nombre, apellido y rol Supervisor, y marca 'Crear con contraseña inicial'
    Entonces Aparecen Contraseña y Repetir con las reglas en vivo, y el botón 'Crear'
    Y cuando Escribe una contraseña que cumple las reglas y toca 'Crear'
    Entonces Ve 'Listo. Pasale la contraseña a <nombre>: la va a tener que cambiar al entrar.' y Gina aparece como 'Activo'; no se manda correo
    Y cuando Gina ingresa por el ingreso del módulo con esa contraseña
    Entonces Ve 'Cambiá tu contraseña' y no puede seguir sin cambiarla
    Y cuando Escribe una contraseña nueva que cumple las reglas y toca 'Cambiar y entrar'
    Entonces Entra a Tools con la empresa; la próxima vez ya no se le pide cambiarla

  Escenario: El correo ya es usuario
    Cuando Marca 'Crear con contraseña inicial' con el correo de alguien que ya tiene usuario
    Entonces Ve que esa persona ya tiene usuario y que se la puede invitar; no se le cambia la contraseña

  Escenario: Tope alcanzado
    Cuando Con el tope alcanzado se manda directo al servidor un alta con contraseña
    Entonces El servidor la rechaza con el mensaje del tope y no crea nada

  Escenario: Pedido por correo de otra empresa
    Cuando El administrador de otra empresa manda directo al servidor un pedido de la ficha o del baneo de carla@, que no es de su empresa
    Entonces El servidor responde que no existe y no cambia nada

  Escenario: Ingresa por DNATO
    Cuando Gina ingresa por el ingreso de DNATO antes de la redirección final
    Entonces Entra sin que se le pida cambiar la contraseña (DNATO no conoce la marca)

  # Reglas que este caso verifica:
  #   - El alta usa la misma operación de alta de usuario que la invitación
  #   - Queda activa, sin correo, y marcada para cambiar la contraseña
  #   - El ingreso del módulo no deja pasar sin cambiar la contraseña; al cambiarla la marca se borra
  #   - Solo para correos que no son usuarios
  #   - Respeta el tope en el servidor
  #   - Ninguna operación acepta un correo de otra empresa

  # Datos de prueba:
  #   nueva: gina@ con dominio de prueba del ambiente; contraseña de prueba generada en el momento, nunca escrita en el caso
  #   otra_empresa: administrador de una segunda empresa de prueba
