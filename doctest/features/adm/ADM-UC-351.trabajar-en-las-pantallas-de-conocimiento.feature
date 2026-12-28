# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-351.yaml (versión 1.0, validado 2026-12-28).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-350-351.conocimiento.spec.ts

@adm @ADM-UC-351
Característica: Trabajar en las pantallas de Conocimiento

  Quién lo hace: Usuario
  Dónde: Conocimiento → Temas · Conocimiento → Curaduría

  Antecedentes:
    Dado Usuario con el rol 'Curador Trazalog' en la empresa de Trazalog
    Y El motor de los agentes prendido

  Escenario: Camino principal
    Cuando En Temas, completa Nombre y toca 'Agregar tema'
    Entonces Ve 'Tema agregado a la agenda.' y el tema aparece en la lista
    Y cuando Toca 'Archivar' en ese tema
    Entonces Ve que quedó archivado y el tema sale de la lista
    Y cuando En Curaduría, toca las pestañas 'Documentos' y 'Aprendido en los clientes'
    Entonces Cada pestaña muestra lo suyo y queda marcada en rojo

  Escenario: Tamaño de letra
    Cuando Toca 'A+'
    Entonces El contenido de la pantalla se agranda y el tamaño se recuerda al cambiar de pantalla

  # Reglas que este caso verifica:
  #   - Las pantallas usan el dibujo del módulo (sin Bootstrap)
  #   - Los cambios en Temas llegan al motor de los agentes
  #   - Nada aprobado se toca en esta prueba: no llama a la IA

  # Datos de prueba:
  #   curador: DOCTEST_<ENTORNO>_CONOCIMIENTO_CURADOR_USER / _PASS en doctest/.env
  #   tema: uno nuevo, con nombre 'DocTest REQ-020 <fecha y hora>', que la prueba deja archivado
