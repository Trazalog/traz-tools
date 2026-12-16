# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-211.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-210-211-214.auditoria-actividad.spec.ts

@adm @ADM-UC-211
Característica: Comprobar que cada acción administrativa queda auditada

  Quién lo hace: Superusuario
  Dónde: Consola → 📜 Auditoría y uso → Auditoría

  Antecedentes:
    Dado Usuario con sesión iniciada en Tools y la marca de superusuario
    Y Están construidos los requerimientos que escriben cada acción (REQ-004 a REQ-012)
    Y Empresa de prueba con plan cargado a mano y una persona del agente con cuota

  Escenario: Camino principal
    Cuando Hace, en la empresa de prueba, una acción de cada grupo de RF-100: crea y edita un plan, cambia el plan de la empresa, la suspende y la reactiva, crea y aprueba un pedido, invita, banea, reactiva y cambia el rol de una persona, crea y asigna un menú, publica una opción del catálogo, marca 'Me interesa', bonifica consultas, cambia una variable y marca un superusuario
    Entonces Cada acción se guarda bien y la pantalla lo confirma
    Y cuando Abre Auditoría filtrada por la empresa de prueba y por el período de la prueba
    Entonces Hay una fila por cada acción, con quién (su correo), empresa (o '—' si no es de una empresa), acción, entidad y detalle

  Escenario: El consumo de IA no está
    Cuando Una persona de la empresa hace tres consultas al agente (contra el servicio 'Consumir cuota') y después se mira Auditoría
    Entonces No hay ninguna fila de esas consultas; están solo en el registro de consumos (Uso de IA)

  Escenario: Una acción que falla no deja fila
    Cuando Intenta invitar a una persona con el tope de lugares alcanzado
    Entonces La invitación se rechaza y en Auditoría no aparece ninguna fila de esa invitación

  Escenario: Quién sale de la sesión
    Cuando Repite una acción mandando, a propósito, otro correo como autor en el envío
    Entonces La fila de auditoría lleva el correo de la sesión, no el que se mandó

  # Reglas que este caso verifica:
  #   - Cada acción de RF-100 hecha con éxito tiene su fila con quién, empresa, acción, entidad y detalle
  #   - El consumo de IA no va a la auditoría
  #   - Una acción rechazada no deja fila
  #   - El autor sale siempre de la sesión

  # Datos de prueba:
  #   empresa: empresa DocTest de la base de prueba con plan_id cargado a mano (M-3 es REQ-016)
  #   acciones: lista de RF-100 con los códigos de REQ-004 a REQ-012 (por ejemplo plan.crear, empresa.cambiar_plan, empresa.suspender, pedido.crear, miembro.invitar, menu.asignar, catalogo.publicar, funcionalidad.interes, cuota.bonificar, superusuario.marcar)
