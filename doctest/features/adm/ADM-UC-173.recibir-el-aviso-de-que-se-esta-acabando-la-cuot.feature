# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-173.yaml (versión 1.0, validado 2026-12-04).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-170-171-173.cuota-servicio.spec.ts

@adm @ADM-UC-173
Característica: Recibir el aviso de que se está acabando la cuota de IA

  Quién lo hace: Administrador
  Dónde: Correo del administrador · Proceso de avisos (sin pantalla)

  Antecedentes:
    Dado MinTest_SJ en Free con 23 de 30; aviso_cuota_porcentaje = 80; ana@ es la administradora
    Y El proceso de avisos está programado en el servidor de prueba

  Escenario: Camino principal
    Cuando Una consulta del agente pasa a MinTest_SJ de 23 a 24 y corre el proceso de avisos
    Entonces ana@ recibe 'Usaste el 80 % de tu cuota de IA'
    Y cuando Otra consulta pasa de 24 a 25 y corre el proceso
    Entonces No llega ningún correo
    Y cuando Las consultas llegan a 30 y corre el proceso
    Entonces ana@ recibe 'Usaste toda tu cuota de IA'
    Y cuando El proceso corre otra vez
    Entonces No repite ninguno de los dos correos

  Escenario: Período nuevo
    Cuando Se renueva el período y la empresa vuelve a pasar el 80 %
    Entonces ana@ recibe el aviso de nuevo, una vez en el período nuevo

  Escenario: Varios administradores
    Cuando La empresa tiene dos administradores y pasa el 80 %
    Entonces Los dos reciben el aviso

  Escenario: Falla el correo
    Cuando El envío falla
    Entonces El aviso queda pendiente y se vuelve a intentar en la próxima corrida; las consultas siguen descontándose

  Escenario: Ilimitado o sin IA
    Cuando Una empresa Enterprise hace 5.000 consultas
    Entonces No se manda ningún aviso

  # Reglas que este caso verifica:
  #   - El aviso del umbral se manda al cruzar el porcentaje de la variable; el del total al llegar a cuota más bonificación
  #   - Cada aviso se manda una sola vez por período, a todos los administradores
  #   - Un correo fallido se reintenta y no frena el consumo
  #   - Las empresas con IA ilimitada o sin IA no reciben avisos
  #   - Si una bonificación sube el total después de mandar 'Usaste toda tu cuota de IA', no se vuelve a avisar: un aviso de cada tipo por período
  #   - Se avisa solo a los administradores, no a la persona que consultó

  # Datos de prueba:
  #   empresa: fixture dnato_v3_base (03_CASOS_DE_PRUEBA.md §1), con nombres inventados
