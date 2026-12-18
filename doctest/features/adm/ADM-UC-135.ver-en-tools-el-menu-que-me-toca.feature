# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-135.yaml (versión 1.0, validado 2026-12-17).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-135.tools-menu.spec.ts

@adm @ADM-UC-135
Característica: Ver en Tools el menú que me toca

  Quién lo hace: Supervisor
  Dónde: Ingreso → tablero de Tools → menú lateral · Consola → Variables de sistema (menu_resuelto_en_tools)

  Antecedentes:
    Dado Copia de DEMO con M-4 corrido (ADM-UC-134) y la comparación M-8 sin diferencias sin explicar
    Y Empresa MinTest_SJ en Free; Team trae además Ajustes de stock; Business trae además Procesos y Producción
    Y Bruno Díaz (Supervisor) sin menú asignado; menú Operación asignado al rol Mantenedor; Solo equipos asignado a Carla Ruiz
    Y El superusuario puso la variable menu_resuelto_en_tools en 'si'

  Escenario: Camino principal
    Cuando Bruno ingresa a Tools
    Entonces El menú lateral muestra Mantenimiento, Almacenes, Herramientas, Procesos y Producción en ese orden
    Y cuando Despliega Almacenes
    Entonces Ve Stock y, a continuación, Ajustes de stock sombreada, en cursiva y con '🥈'
    Y cuando Pasa el puntero sobre Ajustes de stock y le hace clic
    Entonces Ve 'Incluido en el plan Team' y no se abre ninguna pantalla
    Y cuando Hace clic en Stock
    Entonces Se abre la pantalla de stock como siempre
    Y cuando Compara el menú con lo que devuelve el servicio 'Menú resuelto' para Bruno
    Entonces Es exactamente lo mismo: no aparecen Alta de equipo (sin acceso), Indicadores (sin activar) ni las herramientas de IA, ni opciones del Portal o de la Consola

  Escenario: Menú por rol y por persona
    Cuando Darío (Mantenedor) ingresa a Tools
    Entonces Ve el menú Operación: 'Mi trabajo' con 'Equipos del taller' y Órdenes de trabajo, y 'Repuestos' con Stock
    Y cuando Carla ingresa a Tools
    Entonces Ve el menú Solo equipos con Equipos

  Escenario: Sin la regla de todos los hijos
    Cuando El administrador apaga Equipos en Funcionalidades y Darío vuelve a ingresar
    Entonces En 'Mi trabajo' ya no está 'Equipos del taller'; no aparecen otras opciones de Mantenimiento en su lugar

  Escenario: Etiqueta con código
    Cuando El administrador pone a una opción la etiqueta '<b>Equipos</b>' y Darío vuelve a ingresar
    Entonces Ve el texto '<b>Equipos</b>' tal cual, sin formato

  Escenario: El servicio no responde
    Cuando Con el recurso del menú resuelto detenido a propósito, Bruno ingresa a Tools
    Entonces Ve el menú de siempre, con las opciones de hoy, y puede trabajar; el log dice que se usó el respaldo

  Escenario: Variable apagada
    Cuando El superusuario pone menu_resuelto_en_tools en 'no' y Bruno vuelve a ingresar
    Entonces Ve el menú de siempre, sin opciones sombreadas

  Escenario: Comparación antes de encender
    Cuando Antes de encender la variable, se corre la comparación M-8 en la copia de DEMO
    Entonces Para cada usuario, la lista de opciones que faltan o sobran en el menú nuevo está vacía, o cada diferencia tiene su explicación

  # Reglas que este caso verifica:
  #   - Con la variable en 'si', el menú lateral es exactamente el que devuelve el servicio 'Menú resuelto'
  #   - Lo de otro plan queda sombreado en su lugar y no navega hasta REQ-012
  #   - No se aplica la regla 'si ningún hijo está habilitado se muestran todos'
  #   - Las etiquetas se muestran como texto, sin interpretar código
  #   - Si el servicio no responde, falla o devuelve un menú sin opciones, se ve el menú de hoy
  #   - Con la variable en 'no' (por defecto), el menú es el de hoy
  #   - La variable se enciende solo con M-4 corrido y la comparación M-8 sin diferencias sin explicar

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), MinTest_SJ, con nombres inventados
  #   ambiente: copia de DEMO, nunca producción
