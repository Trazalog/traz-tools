# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-212.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-212.uso-mensual.spec.ts

@adm @ADM-UC-212
Característica: Ver cuánto se usa la plataforma por empresa

  Quién lo hace: Superusuario
  Dónde: Consola → 📜 Auditoría y uso → Uso

  Antecedentes:
    Dado Usuario con sesión iniciada en Tools y la marca de superusuario
    Y En el mes actual, MinTest_SJ (Free, semanal) tiene 3 personas que entraron 96 veces en total y 21 consultas de IA de 30; Yudica (Business) tiene 17 personas y 412 accesos

  Escenario: Camino principal
    Cuando En Auditoría y uso toca la pestaña 'Uso'
    Entonces Ve 'Uso por empresa · <mes actual>' con una fila por empresa: Empresa, Plan, Usuarios activos, Accesos, IA usadas / cuota, Más usado
    Y cuando Mira la fila de MinTest_SJ
    Entonces Ve '🥉 Free', 3 usuarios activos, 96 accesos y '21 / 30 (semana)'
    Y cuando Elige el mes anterior
    Entonces Los números cambian a los de ese mes
    Y cuando Toca '⬇ CSV'
    Entonces Baja el uso del mes elegido

  Escenario: Empresa sin accesos en el mes
    Cuando Mira una empresa donde nadie entró en el mes
    Entonces Aparece con 0 usuarios activos y 0 accesos

  Escenario: Plan ilimitado
    Cuando Mira una empresa con IA sin tope
    Entonces La columna IA muestra solo las consultas usadas

  Escenario: Empresas dadas de baja
    Cuando Busca una empresa dada de baja
    Entonces No aparece en el uso

  # Reglas que este caso verifica:
  #   - Usuarios activos = personas distintas con al menos un acceso a la empresa en el mes
  #   - Accesos = accesos registrados a la empresa en el mes
  #   - IA = consultas ok del período en curso sobre cuota más bonificación, o solo las usadas si es ilimitado
  #   - Las empresas dadas de baja no aparecen

  # Datos de prueba:
  #   empresas: fixture dnato_v3_base con accesos y consumos cargados en la base de prueba
