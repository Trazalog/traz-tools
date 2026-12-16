# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-053.yaml (versión 1.0, validado 2026-12-01).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-053.estructura-menu.spec.ts

@adm @ADM-UC-053
Característica: Administrar la estructura del menú global

  Quién lo hace: Superusuario
  Dónde: Consola → Catálogo y menú global → Estructura del menú

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Módulo MAN con la opción raíz mantenimiento y sus opciones equipos, ot e indicadores
    Y Un usuario de prueba de una empresa con la opción raíz MAN / mantenimiento habilitada para su rol

  Escenario: Camino principal
    Cuando Abre la pestaña 'Estructura del menú'
    Entonces Ve el árbol por módulo (opción raíz y sus opciones) con estado y '✎' en cada una; el módulo MCP dice 'Herramientas de IA · no entran al menú'
    Y cuando Toca '＋ Nueva opción' y completa módulo MAN, opción preventivos, texto Preventivos, dirección mantenimiento/preventivos, padre mantenimiento, un ícono y tipo pantalla; toca 'Crear (queda sin publicar)'
    Entonces La opción aparece en el árbol bajo mantenimiento, 'sin publicar'; la auditoría tiene catalogo.opcion.crear
    Y cuando Arrastra preventivos entre equipos y ot y toca 'Guardar orden'
    Entonces Ve 'Guardamos el orden.' y el árbol queda equipos, preventivos, ot, indicadores; la auditoría tiene catalogo.orden
    Y cuando El usuario de prueba entra a Tools
    Entonces Su menú lateral es el mismo de antes: preventivos no aparece porque está sin publicar

  Escenario: Mover a otro módulo
    Cuando Intenta arrastrar preventivos al módulo ALM, o manda ese cambio directo al servidor
    Entonces Ve 'Una opción no se puede mover a otro módulo.' y la opción sigue en MAN

  Escenario: Clave repetida
    Cuando Crea otra opción MAN / equipos
    Entonces Ve 'Ya existe la opción equipos en el módulo MAN.' y no se crea

  Escenario: Padre de otro módulo
    Cuando Crea una opción del módulo MAN eligiendo un padre de ALM, o lo manda directo al servidor
    Entonces El formulario solo ofrece padres de MAN, y el servidor rechaza el padre de otro módulo

  Escenario: Editar una opción publicada
    Cuando Toca '✎' en ot, cambia la dirección y guarda
    Entonces Ve 'Guardado ✓'; en el próximo pedido el menú de Tools lleva a la dirección nueva; la auditoría tiene catalogo.opcion.editar

  Escenario: Orden de más de nueve opciones
    Cuando En un módulo con doce opciones, lleva la última al segundo lugar y guarda
    Entonces El menú de Tools del usuario de prueba muestra las doce en el orden nuevo (el orden de texto de Tools y el número coinciden)

  # Reglas que este caso verifica:
  #   - Solo el superusuario cambia la estructura del menú global
  #   - La clave es módulo + opción: no se repite
  #   - Una opción no se mueve a otro módulo y su padre es del mismo módulo
  #   - Una opción nueva queda sin publicar y no aparece en el menú de Tools
  #   - El orden guardado es el que muestra el menú de Tools, aunque haya más de nueve opciones
  #   - Cada alta, edición y cambio de orden queda en la auditoría

  # Datos de prueba:
  #   usuario_tools: uno de los usuarios por defecto de la empresa DocTest, con su rol
  #   ambiente: copia de DEMO, nunca producción: los cambios de estructura se ven en todas las empresas
