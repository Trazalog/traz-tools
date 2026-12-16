# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-272.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-270-272.migracion-completa.spec.ts

@adm @ADM-UC-272
Característica: Verificar que el ambiente quedó listo antes del cambio

  Quién lo hace: Superusuario
  Dónde: Terminal con acceso a la base del ambiente (informe de verificación)

  Antecedentes:
    Dado La copia del ambiente tiene corrido el orden completo (ADM-UC-271)
    Y Bruno (Supervisor de MinTest_SJ) hoy ve en Tools Mantenimiento, Almacenes y Herramientas

  Escenario: Camino principal
    Cuando Corre el script de verificación en la copia
    Entonces Sale el informe con cada verificación: menú, plan, membresías, funcionalidades, superusuario, variables y herramientas del agente
    Y cuando Lee la parte del menú
    Entonces Para cada usuario compara lo que hoy ve en Tools con el menú nuevo y lista 0 diferencias sin justificar
    Y cuando Lee las diferencias justificadas
    Entonces Cada una dice su motivo: regla 'todos los hijos', opción despublicada o membresía sin empresa
    Y cuando Lee el final del informe
    Entonces Dice 'Ambiente listo'

  Escenario: Una diferencia sin justificar
    Cuando En la copia se saca a mano una funcionalidad del plan 'Completo' y se corre la verificación
    Entonces El informe lista, por usuario, la opción que 'falta en el nuevo' y termina con 'Ambiente no listo'

  Escenario: Empresa sin plan
    Cuando Se registra una empresa por DNATO después de M-3 y se corre la verificación
    Entonces El informe la lista en 'Plan' y dice 'Ambiente no listo' hasta correr M-3 de nuevo

  Escenario: Sin superusuario
    Cuando En una copia sin M-6 se corre la verificación
    Entonces El informe dice que no hay ningún superusuario y 'Ambiente no listo'

  Escenario: Solo lectura
    Cuando Se compara la base antes y después de correr la verificación
    Entonces No cambió nada

  # Reglas que este caso verifica:
  #   - El menú de cada usuario es el mismo en v2 y en v3, salvo diferencias justificadas con su motivo
  #   - Toda empresa tiene plan
  #   - Toda membresía tiene estado y se listan las que no resuelven empresa
  #   - Hay al menos un superusuario
  #   - Están todas las variables de sistema
  #   - El informe dice 'Ambiente listo' solo si pasa todo
  #   - La verificación no cambia ningún dato

  # Datos de prueba:
  #   ambiente: copia de DEMO con el orden completo corrido
