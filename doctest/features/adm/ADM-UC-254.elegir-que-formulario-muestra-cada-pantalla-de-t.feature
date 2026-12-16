# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-254.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts

@adm @ADM-UC-254
Característica: Elegir qué formulario muestra cada pantalla de Tools

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 📝 Formularios → Dónde se usan · Tools → Almacenes → Entrega de materiales · Tools → Pañol → Checklist de herramienta

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ
    Y Entrega de materiales de MinTest_SJ usa P-1; G-1 es un global publicado; 'Inspección de equipo' está en borrador
    Y MinTest_SJ tiene un proceso y una tarea estándar con formulario elegido en su ABM

  Escenario: Camino principal
    Cuando En Formularios toca la pestaña 'Dónde se usan'
    Entonces Ve 'Qué formulario muestra cada pantalla de Tools en tu empresa.' y una fila por pantalla (Entrega de materiales, Salida de pañol, Recepción de pañol, Checklist de herramienta) con su módulo y el formulario elegido
    Y cuando En Entrega de materiales cambia P-1 por '🌐 G-1 (global)' y toca 'Guardar'
    Entonces Se guarda y queda en la Actividad de la empresa
    Y cuando Abre en Tools la entrega directa de materiales
    Entonces La pantalla dibuja G-1
    Y cuando Mira la parte 'Elegidos en su propio ABM (solo lectura)'
    Entonces Ve el proceso y la tarea estándar con su formulario y 'Ir a Procesos →', 'Ir a Tareas estándar →', sin poder cambiarlos desde acá

  Escenario: Ninguno
    Cuando En Checklist de herramienta elige 'Ninguno' y guarda
    Entonces Ve 'La pantalla quedará sin formulario' y, al confirmar, se guarda
    Y cuando Abre el checklist de una herramienta en Tools y guarda
    Entonces La pantalla dice 'No se especificó un formulario' y guarda sin formulario, como hoy

  Escenario: Un borrador no se puede elegir
    Cuando Abre el selector de Checklist de herramienta
    Entonces 'Inspección de equipo' aparece deshabilitado con '(propio · borrador, publicalo primero)'
    Y cuando Manda, a propósito, el número de 'Inspección de equipo' en el envío
    Entonces Se rechaza y la configuración no cambia

  Escenario: Formulario de otra empresa
    Cuando Manda, a propósito, el número de un formulario de Yudica en el envío
    Entonces Se rechaza y la configuración no cambia

  # Reglas que este caso verifica:
  #   - Por cada pantalla se elige un propio publicado, un global publicado o ninguno
  #   - Lo elegido se ve en la pantalla de Tools en la próxima carga
  #   - Elegir 'Ninguno' avisa y la pantalla de Tools queda sin formulario, como hoy
  #   - Los borradores e inactivos no se pueden elegir, tampoco por envío manipulado
  #   - No se puede elegir un formulario de otra empresa
  #   - Procesos, tareas estándar y etapas se muestran solo para leer, con enlace a su ABM

  # Datos de prueba:
  #   empresa: MinTest_SJ con la configuración de formularios de la copia de DEMO
