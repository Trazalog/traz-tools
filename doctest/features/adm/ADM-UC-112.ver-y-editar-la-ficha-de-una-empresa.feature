# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-112.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-110-112.consola-empresas.spec.ts

@adm @ADM-UC-112
Característica: Ver y editar la ficha de una empresa

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas → Ficha · Portal de la empresa (marco con el logo)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y MinTest_SJ con plan Free, 5 de 5 lugares, sin logo
    Y Matheu sin logo y con el administrador sin aceptar la invitación

  Escenario: Camino principal
    Cuando Toca 'Ficha' en la fila de MinTest_SJ
    Entonces Ve la inicial 'M', el nombre, '<descripción> · moneda ARS · idioma es · alta <fecha> · contacto <correo>', el estado y las tarjetas Plan ('🥉 Free · gratuito · sin vencimiento'), Usuarios ('5 / 5 · tope alcanzado') y Pedido pendiente ('Ninguno')
    Y cuando Mira 'Historial de planes y auditoría reciente'
    Entonces Ve las filas de la auditoría de la empresa con Fecha, Quién, Acción y Detalle, incluidos los cambios de plan
    Y cuando Toca '✎ Editar', cambia la descripción y el contacto, sube un logo y toca 'Guardar'
    Entonces Ve 'Guardado ✓', el logo en la ficha y en la fila de Empresas, y la auditoría tiene empresa.editar
    Y cuando La administradora de MinTest_SJ abre su Portal
    Entonces Ve el logo nuevo en lugar de la inicial

  Escenario: Sin logo
    Cuando Abre la ficha de Matheu
    Entonces Ve la inicial 'M' como sustituto del logo

  Escenario: Quitar el logo
    Cuando En Editar toca 'Quitar' y guarda
    Entonces Vuelve a verse la inicial en la ficha, en Empresas y en el Portal

  Escenario: Logo inválido
    Cuando Sube un archivo de texto como logo
    Entonces Ve 'El logo tiene que ser JPG o PNG de hasta 1 MB.' y no se guarda

  Escenario: Reenviar la invitación
    Cuando En la ficha de Matheu toca 'Reenviar invitación'
    Entonces El administrador recibe un enlace nuevo; si el correo falla, ve el enlace para copiar

  Escenario: Miembros
    Cuando Toca la pestaña 'Miembros (N)' o '👥 Usuarios'
    Entonces Abre Usuarios de la plataforma con la empresa filtrada

  # Reglas que este caso verifica:
  #   - La ficha muestra logo o inicial, datos, plan, estado, lugares y pedido
  #   - El historial de planes sale de la auditoría
  #   - Nombre, descripción, contacto, moneda, idioma y logo se pueden editar y quedan en la auditoría
  #   - El logo se ve en la ficha, en el listado y en el Portal; sin logo, la inicial
  #   - Reenviar la invitación usa la misma operación que en Usuarios de la empresa

  # Datos de prueba:
  #   empresas: MinTest_SJ y Matheu del fixture dnato_v3_base
  #   logo: imagen de prueba sin marcas reales
