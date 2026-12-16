# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-292.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-290-292.formularios-globales.spec.ts

@adm @ADM-UC-292
Característica: Pasar a global el formulario de la empresa plantilla que usa el alta de empresa

  Quién lo hace: Superusuario
  Dónde: Consola → 📝 Formularios globales

  Antecedentes:
    Dado Usuario con sesión iniciada en Tools y la marca de superusuario
    Y Copia de DEMO con el script de base de REQ-015 corrido y con 'Entrega Materiales' en la empresa plantilla 9000
    Y Empresa Test tiene su clon de 'Entrega Materiales' con respuestas cargadas

  Escenario: Camino principal
    Cuando Se corre el script del pase, junto con el cambio del disparador, en la copia de DEMO
    Entonces El informe del script dice qué número de formulario pasó a global
    Y cuando Abre Consola → '📝 Formularios globales'
    Entonces Ve 'Entrega Materiales' como global Publicado
    Y cuando Abre la pestaña 'Puntos de uso'
    Entonces formulario_entrega_materiales tiene 'Entrega Materiales' como 'Global al alta'
    Y cuando Abre en Tools un vale de entrega viejo de Empresa Test
    Entonces Se ve completo, con lo que se cargó

  Escenario: Solo ese formulario
    Cuando Se revisan los demás formularios de la 9000 (por ejemplo, el del registro)
    Entonces Siguen en la 9000, sin cambios
    Y cuando Se revisan las listas de opciones de la 9000
    Entonces Siguen en la 9000, sin cambios

  Escenario: Correrlo dos veces
    Cuando Se corre el script otra vez
    Entonces No cambia nada y lo informa

  Escenario: Volver atrás
    Cuando Se corre la vuelta atrás en la copia de DEMO
    Entonces 'Entrega Materiales' vuelve a la 9000, el disparador vuelve a la versión v2.8.1.3 y un alta nueva vuelve a copiar el formulario

  Escenario: Administrador de una empresa
    Cuando Un administrador abre Formularios en el Portal
    Entonces Ve 'Entrega Materiales' en 'Globales disponibles', con 'Vista previa' y '⧉ Usar como base', sin 'Editar'

  # Reglas que este caso verifica:
  #   - El formulario que usa el disparador queda global y publicado
  #   - Queda marcado como 'Global al alta' de la entrega de materiales
  #   - Ningún otro formulario ni lista de la 9000 cambia
  #   - Las respuestas y los clones de las empresas existentes no cambian
  #   - El script se puede correr dos veces sin efecto
  #   - Hay vuelta atrás probada, junto con el disparador
  #   - Un administrador ve el global pero no lo edita

  # Datos de prueba:
  #   plantilla: 'Entrega Materiales' de la 9000 en la copia de DEMO
