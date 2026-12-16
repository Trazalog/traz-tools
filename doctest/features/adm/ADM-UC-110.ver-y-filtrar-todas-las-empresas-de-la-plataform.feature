# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-110.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-110-112.consola-empresas.spec.ts

@adm @ADM-UC-110
Característica: Ver y filtrar todas las empresas de la plataforma

  Quién lo hace: Superusuario
  Dónde: Consola → Empresas

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Empresas de prueba: MinTest_SJ (Free, activa, 5 de 5), Empresa Test (Prueba Business, vence en 2 días), Yudica (Business, con logo), Tierras de Capayán (Team, suspendida) y Matheu (Free, plan Team pendiente de aprobación, administrador sin aceptar)

  Escenario: Camino principal
    Cuando Entra a la Consola y toca '🏢 Empresas'
    Entonces Ve 'Empresas', 'Todas las empresas de la plataforma, su plan y lo que requiere acción.' y una fila por empresa con logo o inicial, plan, usuarios 'N / M', estado y pedido
    Y cuando Toca el filtro 'Suspendidas (1)'
    Entonces Ve solo Tierras de Capayán, con 'Suspendida · <fecha>' y el botón 'Reactivar'
    Y cuando Toca 'Por vencer (1)'
    Entonces Ve solo Empresa Test, con 'vence <fecha>'
    Y cuando Toca 'Admin sin aceptar (1)'
    Entonces Ve solo Matheu, con 'admin sin aceptar' y el botón 'Reenviar invitación'
    Y cuando Vuelve a 'Todas' y toca '⬇ Exportar'
    Entonces Baja un archivo CSV con todas las empresas y las mismas columnas

  Escenario: Buscar
    Cuando Escribe 'yud' en '🔍 Nombre o detalle'
    Entonces Ve solo Yudica, con su logo

  Escenario: Ir a los usuarios de una empresa
    Cuando Toca '👥 Usuarios' en la fila de MinTest_SJ
    Entonces Abre Usuarios de la plataforma con el filtro de empresa MinTest_SJ ya aplicado

  Escenario: Plan pendiente de aprobación
    Cuando Toca 'Plan pendiente de aprobación (1)' y después 'Revisar' en Matheu
    Entonces Abre Registros con la fila pendiente de Matheu

  Escenario: Administrador que no es superusuario
    Cuando Un administrador de empresa abre la dirección de Empresas
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Solo el superusuario ve el listado
  #   - Logo de la empresa o su inicial
  #   - Filtros en el servidor; exportar baja lo filtrado
  #   - Las dadas de baja no aparecen salvo con su filtro
  #   - Las acciones de cada fila llevan a la pantalla con la empresa ya elegida
  #   - Usar la Consola no cambia la empresa de la sesión del superusuario

  # Datos de prueba:
  #   empresas: empresas de prueba del fixture dnato_v3_base; los planes y estados se cargan a mano en la base de prueba
