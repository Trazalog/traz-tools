# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-174.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-172-174-175.cuota.spec.ts

@adm @ADM-UC-174
Característica: Regalar consultas de IA a una empresa

  Quién lo hace: Superusuario
  Dónde: Consola → Ficha de empresa · Consola → Empresas y Usuarios de la plataforma (columnas de IA)

  Antecedentes:
    Dado Usuario con sesión iniciada y marca de superusuario
    Y MinTest_SJ en Free con 30 de 30 (bloqueada)

  Escenario: Camino principal
    Cuando Abre la ficha de MinTest_SJ
    Entonces Ve 'IA este período' '30 / 30' y 'renueva lunes 2/11 · 0 bonificadas', y 'Uso de IA · últimos 6 períodos'
    Y cuando En 'Otorgar consultas de IA extra' pone 5, el motivo 'demo' y toca 'Bonificar'
    Entonces Ve 'Sumamos 5 consultas a MinTest_SJ en este período.' y la tarjeta dice '30 / 35' y '5 bonificadas'
    Y cuando La administradora abre Uso de IA y se pide al servicio una consulta
    Entonces Uso de IA muestra 30 de 35 y la consulta responde ok
    Y cuando Se revisan la auditoría y el correo de la administradora
    Entonces La auditoría tiene cuota.bonificar con 5 y 'demo'; la administradora recibió el aviso

  Escenario: Cantidad inválida
    Cuando Pone 0 o un texto y toca 'Bonificar'
    Entonces Ve 'Ingresá una cantidad mayor que 0.' y no cambia nada

  Escenario: Uso en los listados
    Cuando Abre Empresas y Usuarios de la plataforma
    Entonces Ve la columna 'IA (período)' con '30 / 35' en MinTest_SJ y 'IA período' por persona

  Escenario: No es superusuario
    Cuando Un administrador manda directo una bonificación
    Entonces Recibe 'sin permiso' (403) y no cambia nada

  # Reglas que este caso verifica:
  #   - Solo el superusuario bonifica
  #   - La cantidad es un entero mayor que 0
  #   - Se suma al período en curso y la empresa bloqueada vuelve a tener consultas en el momento
  #   - Queda en la auditoría con cantidad y motivo, y se avisa a los administradores
  #   - La ficha y los listados de la Consola muestran el uso del período
  #   - No hay tope para la bonificación; si supera la cuota del plan, se pide confirmación
  #   - No se puede bonificar a una empresa con IA ilimitada ni sin IA (el formulario no aparece y el servidor lo rechaza)

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados
