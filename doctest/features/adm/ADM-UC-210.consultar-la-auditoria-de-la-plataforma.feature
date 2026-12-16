# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-210.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-210-211-214.auditoria-actividad.spec.ts

@adm @ADM-UC-210
Característica: Consultar la auditoría de la plataforma

  Quién lo hace: Superusuario
  Dónde: Consola → 📜 Auditoría y uso → Auditoría · Consola → 👥 Usuarios → 📜 Ver actividad · Consola → 🏢 Empresas → Ficha → Actividad

  Antecedentes:
    Dado Usuario con sesión iniciada en Tools y la marca de superusuario
    Y En la base de prueba hay filas de auditoría de varias empresas (pedido.crear de Yudica, miembro.invitar y miembro.banear de MinTest_SJ, plan.funcionalidad.quitar del plan Free)

  Escenario: Camino principal
    Cuando En la Consola toca '📜 Auditoría y uso'
    Entonces Ve 'Auditoría y uso', la pestaña 'Auditoría' abierta y la tabla con Fecha, Quién, Empresa, Acción, Entidad y Detalle, de la más nueva a la más vieja
    Y cuando Elige la empresa MinTest_SJ
    Entonces Solo quedan las filas de MinTest_SJ y el pie dice cuántos registros son, 'solo lectura, se conservan 5 años' y que el consumo de IA no está ahí
    Y cuando Elige la acción 'miembro.*'
    Entonces Quedan solo las invitaciones, baneos y demás cambios de membresía de MinTest_SJ
    Y cuando Escribe 'ana@' en '🔍 usuario'
    Entonces Quedan solo las filas que hizo ana@
    Y cuando Toca '⬇ CSV'
    Entonces Baja un archivo con exactamente las filas filtradas

  Escenario: Desde Usuarios de la plataforma
    Cuando En Consola → Usuarios toca '📜 Ver actividad' en la fila de bruno@
    Entonces Se abre Auditoría con el filtro de bruno@ puesto y 'Llegaste desde bruno@ · Quitar filtro'

  Escenario: Desde la ficha de la empresa
    Cuando En la ficha de Yudica toca 'Actividad'
    Entonces Se abre Auditoría con la empresa Yudica filtrada

  Escenario: Acción que no es de una empresa
    Cuando Mira la fila de 'plan.funcionalidad.quitar'
    Entonces La columna Empresa dice '—' y el detalle dice cuántas empresas afectó

  Escenario: Rango de fechas al revés
    Cuando Pone 'Desde' posterior a 'Hasta'
    Entonces Ve 'La fecha 'Desde' tiene que ser anterior a 'Hasta'.' y la tabla no cambia

  Escenario: Sin resultados
    Cuando Filtra por una persona que no hizo nada
    Entonces Ve 'No hay registros con esos filtros.'

  Escenario: No hay forma de cambiar nada
    Cuando Busca en la pantalla un botón para editar o borrar una fila
    Entonces No hay ninguno: la pantalla es solo de lectura

  Escenario: Administrador que no es superusuario
    Cuando Un administrador entra a la dirección de Auditoría y uso
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Los filtros por empresa, acción, persona y fecha se aplican en el servidor y se pueden combinar
  #   - Exportar baja exactamente el listado filtrado
  #   - 'Ver actividad' y 'Actividad' de la ficha abren la auditoría con el filtro puesto
  #   - Las acciones que no son de una empresa muestran '—' en Empresa
  #   - El rango de fechas tiene que ser válido
  #   - La pantalla no ofrece ninguna forma de cambiar o borrar filas
  #   - Solo el superusuario entra

  # Datos de prueba:
  #   empresas: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1): MinTest_SJ y Yudica, con nombres inventados
  #   filas_auditoria: las de la maqueta consola-auditoria.html, cargadas en la base de prueba
