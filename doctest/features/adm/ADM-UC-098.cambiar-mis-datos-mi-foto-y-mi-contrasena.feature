# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-098.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-097-098.roles-perfil.spec.ts

@adm @ADM-UC-098
Característica: Cambiar mis datos, mi foto y mi contraseña

  Quién lo hace: Usuario
  Dónde: Tools → Perfil → Mi perfil (traz-comp-adm/perfil)

  Antecedentes:
    Dado Usuario con sesión iniciada y membresía activa en la empresa de la sesión

  Escenario: Camino principal
    Cuando Entra a 'Mi perfil'
    Entonces Ve 'Mi perfil', 'Tus datos, tu foto y tu contraseña.', su foto o sus iniciales, sus datos y la tabla 'Mis empresas' con empresa, rol, plan y estado
    Y cuando Carga el teléfono '264 555 1234' con el país +54 y toca 'Guardar'
    Entonces Ve 'Guardamos tus datos.' y el teléfono queda guardado
    Y cuando Toca '📁 Subir foto' y elige una imagen
    Entonces Ve la vista previa recortada a cuadrado antes de guardar
    Y cuando En Contraseña escribe la actual y una nueva que va completando
    Entonces Cada regla ('Al menos 10 caracteres', 'Una mayúscula y una minúscula', 'Un número', 'Un símbolo', 'Las dos coinciden') se pone en verde al cumplirse y 'Cambiar contraseña' se habilita solo con todo en verde
    Y cuando Toca 'Cambiar contraseña'
    Entonces Ve 'Cambiamos tu contraseña.'; la próxima vez ingresa con la nueva

  Escenario: Contraseña actual incorrecta
    Cuando Escribe una actual equivocada y una nueva válida
    Entonces Ve 'La contraseña actual no es correcta.' y la contraseña no cambia

  Escenario: Sin la actual, pedido directo
    Cuando Manda directo al servidor el cambio sin la contraseña actual
    Entonces El servidor lo rechaza

  Escenario: Sin cámara
    Cuando Toca '📷 Tomar foto' en un equipo sin cámara o sin permiso
    Entonces Ve 'No pudimos usar la cámara. Podés subir una foto o elegir un avatar.'

  Escenario: Elegir un avatar
    Cuando Elige uno de 'O elegí un avatar' y guarda
    Entonces El avatar queda como su foto; se carga del propio sistema, sin servicios de afuera

  Escenario: Quitar la foto
    Cuando Toca 'Quitar' y guarda
    Entonces Vuelven a verse sus iniciales

  Escenario: Teléfono inválido
    Cuando Carga '123' con el país +54 y guarda
    Entonces Ve 'Revisá el teléfono: no es válido para Argentina.'

  Escenario: Correo
    Cuando Intenta cambiar el correo
    Entonces El campo no se edita y dice 'Es tu usuario; no se cambia desde acá.'

  # Reglas que este caso verifica:
  #   - El cambio de contraseña exige la actual correcta, también en el servidor
  #   - La nueva cumple las reglas de hoy (mínimo 10, mayúscula y minúscula, número, símbolo) y coincide con la repetida, también en el servidor
  #   - El botón se habilita solo con todas las reglas en verde
  #   - El teléfono se valida por país, como en el registro
  #   - La foto muestra vista previa cuadrada; sin cámara se ofrece subir o avatar
  #   - Los avatares se sirven desde el sistema, sin servicios de afuera
  #   - Solo se cambian los datos de la persona de la sesión; el correo no se cambia

  # Datos de prueba:
  #   usuario: cualquier usuario de prueba de la empresa DocTest; contraseña de prueba generada en el momento
  #   foto: imagen de prueba sin datos personales
