# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-051.yaml (versión 1.0, validado 2026-12-01).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-051.matriz-restriccion.spec.ts

@adm @ADM-UC-051
Característica: Definir qué trae cada plan

  Quién lo hace: Superusuario
  Dónde: Consola → Planes → matriz

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y Planes Free y Team; funcionalidades publicadas MAN.equipos, MAN.ot, ALM.stock y ALM.ajustes; MAN.preventivos sin publicar
    Y Una empresa de prueba en Free, con 5 lugares usados y un administrador con correo de prueba

  Escenario: Camino principal
    Cuando Abre Planes
    Entonces Ve una columna por funcionalidad publicada agrupada por módulo (incluidas las herramientas de IA bajo MCP); 'Preventivos ⏳' aparece atenuada y sin casillas
    Y cuando Marca la casilla de Team en 'Ajustes de stock'
    Entonces Ve 'Guardado ✓' sin recargar la página; Team trae Ajustes de stock y la auditoría tiene plan.funcionalidad.agregar
    Y cuando Sube la cuota de IA de Team de 1000 a 1500 en la fila
    Entonces Ve 'Guardado ✓', sin aviso, y queda en la auditoría

  Escenario: Quitar una funcionalidad de un plan con empresas
    Cuando Desmarca 'Órdenes de trabajo' en Free
    Entonces Ve 'Este cambio restringe el plan Free: afecta a 1 empresa (<empresa>)' y '"Órdenes de trabajo" dejará de verse en esa empresa (sus datos se conservan). Al confirmar se avisa por correo a sus administradores. ¿Continuar?'
    Y cuando Toca 'Confirmar y avisar'
    Entonces La casilla queda desmarcada; el administrador de la empresa recibe el correo 'Trazalog cambió tu plan Free'; la auditoría tiene plan.funcionalidad.quitar

  Escenario: Cancelar la restricción
    Cuando Desmarca otra funcionalidad de Free y toca 'Cancelar' en el aviso
    Entonces La casilla vuelve a quedar marcada y no se guarda nada

  Escenario: Bajar el tope por debajo de lo usado
    Cuando Cambia el tope de Free de 5 a 3
    Entonces Ve '1 empresa tiene más de 3 lugares usados (<empresa>: 5). Se aplicará y no podrán invitar hasta bajar del tope'
    Y cuando Confirma
    Entonces El tope queda en 3 y el administrador recibe el correo

  Escenario: Ampliar un plan con empresas
    Cuando Marca 'Ajustes de stock' en Free
    Entonces Se guarda sin aviso ni correo, y la auditoría tiene plan.funcionalidad.agregar

  Escenario: Restringir un plan sin empresas
    Cuando Desmarca una funcionalidad de Team, que no tiene empresas
    Entonces Se guarda sin aviso ni correo

  Escenario: El correo no sale
    Cuando Con el envío de correo caído, confirma una restricción de Free
    Entonces El cambio queda hecho y ve 'Guardamos el cambio, pero no pudimos mandar el correo a <empresa>. Avisale por otro medio.'

  Escenario: Funcionalidad sin publicar
    Cuando Intenta marcar 'Preventivos ⏳' o manda la marca directo al servidor
    Entonces No hay casilla, y el servidor rechaza la marca

  # Reglas que este caso verifica:
  #   - Cada casilla y cada cambio de tope o cuota se guarda solo y queda auditado
  #   - Restringir un plan con empresas avisa cuántas y cuáles, pide confirmación y manda correo a sus administradores
  #   - Cancelar el aviso no guarda nada
  #   - Ampliar un plan, o cambiar un plan sin empresas, no avisa ni manda correo
  #   - Si el correo falla el cambio queda y la pantalla lo dice
  #   - Solo se marcan funcionalidades publicadas

  # Datos de prueba:
  #   empresa: empresa de prueba con plan_id de Free cargado a mano (M-3 es REQ-016) y 5 membresías que no están de baja
  #   correo_admin: buzón de prueba del ambiente, nunca un correo real de cliente
