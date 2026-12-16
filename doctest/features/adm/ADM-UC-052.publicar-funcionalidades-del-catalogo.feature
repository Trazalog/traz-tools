# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-052.yaml (versión 1.0, validado 2026-12-01).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-052.catalogo-publicar.spec.ts

@adm @ADM-UC-052
Característica: Publicar funcionalidades del catálogo

  Quién lo hace: Superusuario
  Dónde: Consola → Catálogo y menú global → Catálogo (dirección traz-comp-adm/consola/catalogo)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Catálogo de prueba: MAN.equipos y BPM.procesos publicadas, MAN.preventivos sin publicar, RES.residuos despublicada

  Escenario: Camino principal
    Cuando Abre 'Catálogo y menú global'
    Entonces Ve la tabla con Módulo / opción, Nombre, Tipo, En planes, Me interesa y Estado, y los filtros 'Todas', 'Sin publicar', 'Publicadas' y 'Despublicadas' con su cantidad
    Y cuando Toca 'Sin publicar (1)' y elige MAN / preventivos
    Entonces Se abre la ficha con módulo, opción, dirección y padre fijos, y Nombre, Ícono, Tipo, Texto de presentación y Ayuda para completar
    Y cuando Completa nombre 'Preventivos', ícono, tipo pantalla, texto de presentación y ayuda, y toca 'Guardar'
    Entonces Ve 'Guardado ✓'; sigue sin publicar
    Y cuando Toca 'Publicar'
    Entonces Ve 'Publicada. Ya podés sumarla a los planes.'; en Planes aparece la columna Preventivos con casillas; la auditoría tiene catalogo.publicar

  Escenario: Faltan datos para publicar
    Cuando En una opción sin publicar sin texto de presentación, toca 'Publicar'
    Entonces Ve 'Para publicar completá nombre, ícono, tipo, texto de presentación y ayuda.' y sigue sin publicar

  Escenario: Despublicar
    Cuando En la ficha de BPM / procesos toca 'Despublicar' y confirma
    Entonces Ve 'Despublicada: no se ve en ninguna empresa. Podés volver a publicarla.'; la opción deja de aparecer en el menú de Tools de las empresas que la tenían; la auditoría tiene catalogo.despublicar

  Escenario: Volver a publicar
    Cuando En RES / residuos, despublicada, toca 'Publicar'
    Entonces Vuelve a publicada con los mismos textos y los mismos planes que tenía

  Escenario: Contador de Me interesa
    Cuando Con 4 avisos de una empresa y 3 de otra sobre BPM / procesos, abre su ficha
    Entonces Ve 'Me interesa (7)' desglosado por empresa, y 7 en la columna 'Me interesa' de la tabla

  Escenario: Buscar
    Cuando Escribe 'proc' en '🔍 Buscar'
    Entonces La tabla muestra solo las opciones cuyo módulo, opción o nombre contienen 'proc'

  Escenario: Administrador de empresa
    Cuando Un administrador de empresa entra a la dirección del Catálogo o manda directo un cambio de textos o de publicación
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.' y el servidor responde 403 sin cambiar nada

  # Reglas que este caso verifica:
  #   - Solo el superusuario ve y cambia el catálogo
  #   - Publicar exige nombre, ícono, tipo, texto de presentación y ayuda
  #   - Al publicar, la funcionalidad aparece en la matriz de Planes
  #   - Despublicar la saca de todas las empresas (también del menú de Tools) sin borrarla
  #   - Volver a publicar conserva textos y planes
  #   - El contador de Me interesa suma los avisos y los desglosa por empresa
  #   - Cada cambio de textos y de publicación queda en la auditoría

  # Datos de prueba:
  #   catalogo: opciones del fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), cargadas en la base de prueba
  #   intereses: filas en seg.intereses cargadas a mano hasta que REQ-012 haga el botón 'Me interesa'
  #   administrador_no_super: el administrador de la empresa DocTest del ambiente
