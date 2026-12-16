# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-214.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-210-211-214.auditoria-actividad.spec.ts

@adm @ADM-UC-214
Característica: Ver la actividad de mi empresa

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 📜 Actividad

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ (plan Free); bruno@ es Supervisor
    Y En octubre: Trazalog quitó Órdenes de trabajo del plan Free (28/10), bruno@ marcó 'Me interesa' en Procesos (27/10), ana@ asignó el menú Operación al rol Mantenedor (27/10), invitó a Darío Gómez como Mantenedor (24/10) y baneó a Elena Soto con motivo 'licencia' (20/10)
    Y Yudica tiene su propia actividad en el mismo mes

  Escenario: Camino principal
    Cuando En el Portal toca '📜 Actividad'
    Entonces Ve 'Actividad' y 'Quién hizo qué en MinTest_SJ…', con la tabla Fecha, Quién, Qué hizo
    Y cuando Lee las filas
    Entonces Ve, de la más nueva a la más vieja: 'Trazalog · Quitó Órdenes de trabajo del plan Free', 'Bruno Díaz · Marcó "Me interesa" en Procesos (plan Business)', 'Ana Pérez · Asignó el menú Operación al rol Mantenedor', 'Ana Pérez · Invitó a Darío Gómez como Mantenedor', 'Ana Pérez · Baneó a Elena Soto · "licencia"'
    Y cuando Toca el filtro 'Usuarios'
    Entonces Quedan solo la invitación y el baneo
    Y cuando Toca '⬇ CSV'
    Entonces Baja las filas del filtro con los mismos textos

  Escenario: Solo mi empresa
    Cuando Busca alguna fila de Yudica
    Entonces No hay ninguna

  Escenario: Empresa del navegador
    Cuando Pide la actividad mandando, a propósito, el número de Yudica en la dirección
    Entonces Ve igual la actividad de MinTest_SJ, la de su sesión

  Escenario: Lo que hizo un superusuario
    Cuando Mira una fila hecha por root@trazalog
    Entonces En Quién dice 'Trazalog', sin el correo

  Escenario: El consumo de IA no está
    Cuando Bruno hace consultas al agente y ana@ vuelve a Actividad
    Entonces No aparece ninguna fila de esas consultas

  Escenario: Sin actividad
    Cuando La administradora de una empresa recién creada abre Actividad
    Entonces Ve 'Todavía no hay actividad registrada.'

  Escenario: Usuario que no es administrador
    Cuando bruno@ entra a la dirección de Actividad
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'

  # Reglas que este caso verifica:
  #   - Muestra solo la actividad de la empresa de la sesión, más las restricciones de su plan
  #   - Una empresa que llega del navegador se ignora
  #   - Las acciones de un superusuario figuran como 'Trazalog'
  #   - Cada acción se muestra con una frase en lenguaje de usuario
  #   - Los filtros y la exportación respetan la empresa y el filtro elegido
  #   - El consumo de IA no aparece
  #   - Solo el administrador entra

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (MinTest_SJ y Yudica), con nombres inventados
