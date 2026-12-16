# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-271.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-270-272.migracion-completa.spec.ts

@adm @ADM-UC-271
Característica: Correr toda la migración en un ambiente, en orden y sin romper nada

  Quién lo hace: Superusuario
  Dónde: Terminal con acceso a la base del ambiente

  Antecedentes:
    Dado Una copia nueva de la base de producción v2, sin ningún script del módulo corrido
    Y Los scripts de REQ-004, 005, 006, 007, 008, 009, 010, 011, 012, 013 y 014 listos, más el de control de REQ-016; el de REQ-015, cuando se una su rama. El script de M-3 lo aprueba Rodolfo antes de correrlo; las cargas M-2 y M-6 de REQ-004 ya tienen su aprobación del 2026-11-24; de M-7, Rodolfo corrige los valores
    Y El correo del superusuario de ese ambiente, que se pasa como parámetro y no queda escrito en el repositorio

  Escenario: Camino principal
    Cuando Sigue el documento de ejecución: crea el control, corre REQ-004 entero, después la estructura de 005 a 014, M-4 y M-3
    Entonces Cada script termina bien y deja en su salida qué hizo
    Y cuando Revisa el registro de la ejecución
    Entonces Dice qué scripts corrieron, cuándo y con qué resultado
    Y cuando Entra a Tools con un usuario de prueba de cada perfil
    Entonces Todo funciona como antes (DocTest 'regresion' en verde)

  Escenario: Correr todo dos veces
    Cuando Vuelve a correr el orden completo en la misma copia
    Entonces Ningún script duplica filas ni da error; la segunda vez no cambia nada

  Escenario: Ambiente con parte ya corrida
    Cuando Corre el orden completo en una copia de DEMO, donde ya se corrieron algunos scripts de a uno
    Entonces Los ya corridos no cambian nada y los que faltan se aplican

  Escenario: Un script falla
    Cuando Un script falla a mitad del orden
    Entonces La ejecución se detiene ahí, dice cuál falló y los siguientes no corren

  Escenario: Sin el correo del superusuario
    Cuando Corre M-6 sin pasar el correo
    Entonces El script se niega a correr y lo pide

  # Reglas que este caso verifica:
  #   - El orden es único y está escrito, con dónde se corre cada paso y su vuelta atrás
  #   - Cada script se puede correr de nuevo sin efecto
  #   - Funciona sobre un ambiente con parte ya corrida
  #   - Se corta en el primer error
  #   - El correo del superusuario es un parámetro, no queda en el repositorio
  #   - Después de correr, Tools funciona igual

  # Datos de prueba:
  #   ambiente: copia de la base de producción v2 en un servidor de prueba, con los datos de clientes protegidos según la política de copias
