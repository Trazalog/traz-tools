# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-290.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-290-292.formularios-globales.spec.ts

@adm @ADM-UC-290
Característica: Elegir un formulario global para una tarea estándar, una subtarea o una etapa

  Quién lo hace: Planificador
  Dónde: Tools → Tareas estándar → Nueva tarea · Tools → Tareas estándar → Subtareas · Tools → Producción → Etapas

  Antecedentes:
    Dado El planificador trabaja en Empresa Test, que tiene sus formularios P-9 (publicado) y P-10 (en borrador)
    Y Hay globales G-1 y G-2 publicados, G-3 en borrador y G-4 inactivo
    Y MinTest_SJ tiene su formulario P-1 publicado

  Escenario: Camino principal
    Cuando Abre una tarea estándar nueva y despliega 'Formulario Asociado'
    Entonces Ve primero P-9 y después 'G-1 (global)' y 'G-2 (global)'
    Y cuando Elige 'G-1 (global)' y guarda la tarea
    Entonces La tarea queda guardada con G-1 como formulario asociado
    Y cuando Abre las subtareas de esa tarea y despliega 'Formulario Asociado'
    Entonces Ve la misma lista: P-9 y después los globales con '(global)'
    Y cuando Planifica la tarea en Tools
    Entonces La tarea planificada dibuja G-1, igual que dibujaría uno propio

  Escenario: Borradores e inactivos
    Cuando Busca P-10, G-3 y G-4 en el combo
    Entonces No aparecen: solo se ofrecen los publicados

  Escenario: Formulario de otra empresa
    Cuando Busca P-1 de MinTest_SJ en el combo
    Entonces No aparece

  Escenario: Etapas
    Cuando Abre el alta de una etapa productiva y despliega 'Formulario'
    Entonces Ve P-9 y después 'G-1 (global)' y 'G-2 (global)'

  Escenario: Empresa sin formularios propios
    Cuando En una empresa nueva despliega el combo
    Entonces Ve solo los globales publicados, con '(global)'

  # Reglas que este caso verifica:
  #   - Los combos muestran primero los formularios publicados de la empresa y después los globales publicados con '(global)'
  #   - Los formularios en borrador o inactivos no se ofrecen
  #   - Un formulario de otra empresa no se ofrece nunca
  #   - Las tres pantallas (tareas estándar, subtareas, etapas) muestran lo mismo
  #   - Elegir un global funciona igual que elegir uno propio

  # Datos de prueba:
  #   formularios: fixture de formularios de 03_CASOS_DE_PRUEBA.md (P-1, G-1, G-2, G-3) más P-9, P-10 y G-4 inventados, en la copia de DEMO
