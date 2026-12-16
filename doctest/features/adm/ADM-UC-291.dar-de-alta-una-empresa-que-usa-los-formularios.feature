# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-291.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-290-292.formularios-globales.spec.ts

@adm @ADM-UC-291
Característica: Dar de alta una empresa que usa los formularios globales sin copiarlos

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas → Nueva empresa · Tools → Almacenes → Entrega Materiales → Entrega Materiales Directa

  Antecedentes:
    Dado Usuario con sesión iniciada en Tools y la marca de superusuario
    Y 'Entrega Materiales' ya es global y publicado y está como 'Global al alta' de formulario_entrega_materiales (ADM-UC-292)
    Y El punto de uso formulario_checklist_herramientas no tiene 'Global al alta'
    Y Empresa Test existe desde antes, con su clon de 'Entrega Materiales' y su configuración apuntando a él

  Escenario: Camino principal
    Cuando Da de alta la empresa 'Nueva SA'
    Entonces La empresa se crea como siempre
    Y cuando Se revisa la configuración de formularios de Nueva SA
    Entonces Entrega de materiales apunta al global 'Entrega Materiales', por referencia
    Y cuando Se revisan los formularios de Nueva SA
    Entonces No tiene ningún formulario propio: no se copió nada
    Y cuando Un responsable de almacén de Nueva SA abre la entrega directa de materiales
    Entonces La pantalla dibuja el formulario global 'Entrega Materiales', con los mismos campos que antes tenía el clon

  Escenario: Punto sin global al alta
    Cuando Se revisa la configuración de Checklist de herramienta de Nueva SA
    Entonces No tiene: esa pantalla dice 'No se especificó un formulario', como hoy

  Escenario: Global al alta no publicado
    Cuando El superusuario inactiva el global marcado para un punto y da de alta 'Otra SA'
    Entonces Otra SA queda sin configuración para ese punto y el alta termina bien

  Escenario: Global al alta en pañol
    Cuando El superusuario elige un global como 'Global al alta' de formulario_salida_herramientas y da de alta 'Tercera SA'
    Entonces Tercera SA queda con la salida de pañol apuntando a ese global

  Escenario: Autorregistro
    Cuando Una persona se registra y crea su empresa por el autorregistro
    Entonces La empresa queda igual que Nueva SA: apunta al global y no tiene formularios copiados

  Escenario: Las empresas existentes no cambian
    Cuando Se compara la configuración y el clon de Empresa Test antes y después del cambio
    Entonces Son iguales; su entrega de materiales sigue dibujando su clon

  Escenario: Campos de lista del global
    Cuando Un responsable de almacén de Nueva SA mira un campo de lista del formulario en la entrega directa
    Entonces Se ve igual que hoy con el clon: muestra lo que Nueva SA tenga configurado en sus listas de valores; si no tiene esa lista, el campo no muestra nada
    Y cuando Se revisan las listas de valores antes y después del alta
    Entonces El alta no copió ni creó ninguna lista para Nueva SA; las demás listas están igual que antes

  Escenario: Falla en el bloque de formularios
    Cuando En la copia de DEMO se fuerza una falla al escribir la configuración y se da de alta una empresa
    Entonces La empresa se crea igual y queda un aviso 'CONFINICEMP:' en el registro de la base, como hoy

  # Reglas que este caso verifica:
  #   - El alta escribe la configuración apuntando al global marcado 'al alta' de cada punto
  #   - El alta no crea ningún formulario con la empresa nueva
  #   - Un punto sin global al alta queda sin configuración
  #   - Un global al alta que no está publicado no se usa
  #   - Los puntos de pañol también se configuran si tienen global al alta
  #   - Todos los canales de alta hacen lo mismo
  #   - Las empresas existentes no cambian
  #   - Una falla en ese bloque no frena el alta
  #   - El alta no copia ni crea listas de opciones: los campos de lista muestran lo que la empresa tenga configurado, como hoy

  # Datos de prueba:
  #   empresas: Nueva SA, Otra SA y Tercera SA inventadas, en la copia de DEMO; Empresa Test existente
