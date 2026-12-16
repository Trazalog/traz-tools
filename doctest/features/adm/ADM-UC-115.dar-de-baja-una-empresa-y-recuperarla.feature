# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-115.yaml (versión 1.0, validado 2026-12-02).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-113-116.consola-plan-estado.spec.ts

@adm @ADM-UC-115
Característica: Dar de baja una empresa y recuperarla

  Quién lo hace: Superusuario
  Dónde: Consola → Ficha de empresa → Dar de baja / Recuperar · Consola → Empresas (filtro Dadas de baja)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Empresa de prueba 'Baja SA' sin personas activas (todas de baja)
    Y MinTest_SJ con personas activas

  Escenario: Camino principal
    Cuando Abre la ficha de Baja SA y toca 'Dar de baja'
    Entonces Se abre una confirmación con motivo opcional
    Y cuando Confirma
    Entonces Ve 'Dimos de baja Baja SA. La podés recuperar desde Empresas → Dadas de baja.' y Baja SA ya no aparece en 'Todas'
    Y cuando Elige el filtro 'Dadas de baja' en Empresas
    Entonces Ve Baja SA con el botón 'Recuperar'
    Y cuando Toca 'Recuperar' y confirma
    Entonces Baja SA vuelve a 'Todas' con sus datos, su plan y sus funcionalidades como estaban; la auditoría tiene empresa.baja y empresa.recuperar

  Escenario: Con personas activas
    Cuando Intenta dar de baja MinTest_SJ
    Entonces Ve 'MinTest_SJ tiene N personas activas. Para cortar el acceso sin darla de baja, suspendela.' y no se da de baja

  Escenario: Nada se borra
    Cuando Después de dar de baja Baja SA, se revisa la base de prueba
    Entonces La empresa sigue en la base con la marca de baja; sus datos, roles y membresías siguen ahí

  # Reglas que este caso verifica:
  #   - La baja es siempre lógica (marca de eliminado), nunca un borrado
  #   - La baja se puede revertir con Recuperar
  #   - Solo se da de baja una empresa sin personas activas
  #   - Las dadas de baja no aparecen en el listado salvo con su filtro
  #   - Queda en la auditoría, con el motivo

  # Datos de prueba:
  #   empresa: Baja SA, empresa de prueba con nombre inventado creada para el caso
