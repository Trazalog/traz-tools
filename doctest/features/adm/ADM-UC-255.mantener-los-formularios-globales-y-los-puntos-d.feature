# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-255.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts

@adm @ADM-UC-255
Característica: Mantener los formularios globales y los puntos de uso

  Quién lo hace: Superusuario
  Dónde: Consola → 📝 Formularios globales · Constructor de formularios (Consola)

  Antecedentes:
    Dado Usuario con sesión iniciada en Tools y la marca de superusuario
    Y G-1 lo usan por referencia 2 empresas y tiene 1 copia; G-2 lo usan 3 empresas en Salida y Recepción de pañol; G-3 está en borrador

  Escenario: Camino principal
    Cuando En la Consola toca '📝 Formularios globales'
    Entonces Ve 'Formularios globales' y la tabla con G-1 (Publicado, 2 empresas, 1 copia), G-2 y G-3 (Borrador)
    Y cuando Toca '＋ Nuevo global', arma 'Checklist de herramienta' con un campo de lista desde servicio y lo publica
    Entonces El global queda publicado; la paleta de la Consola ofrece los tipos avanzados
    Y cuando Toca 'Inactivar' en G-2
    Entonces Ve 'Lo usan por referencia 3 empresas en Salida y Recepción de pañol: esas pantallas quedarán sin formulario hasta que cada empresa elija otro. Las copias no se tocan.' con 'Cancelar' / 'Inactivar'
    Y cuando Confirma
    Entonces G-2 queda Inactivo, esas tres empresas quedan con 'Ninguno' en esos puntos y las copias de G-2 siguen igual
    Y cuando Abre la pestaña 'Puntos de uso' y elige G-1 como 'Global al alta' de formulario_entrega_materiales
    Entonces Se guarda y queda en la auditoría

  Escenario: Administrador que no es superusuario
    Cuando Un administrador entra a la dirección de Formularios globales
    Entonces Ve 'No tenés permiso para entrar a esta pantalla.'
    Y cuando Manda, a propósito, un formulario con empresa vacía (global) desde el Portal
    Entonces Se rechaza: desde el Portal solo se guardan formularios de su empresa

  Escenario: Nuevo punto de uso
    Cuando Toca '＋ Punto de uso' y carga clave, pantalla y módulo
    Entonces El punto aparece en 'Dónde se usan' de todas las empresas, en 'Ninguno'

  Escenario: El formulario del autorregistro
    Cuando Busca el formulario del registro de usuario
    Entonces Se ve con 'lo usa el autorregistro' y solo 'Vista previa', sin 'Editar' ni 'Inactivar'

  # Reglas que este caso verifica:
  #   - La Consola muestra los globales con estado, campos, empresas que lo usan y copias
  #   - Solo el superusuario crea y edita globales y usa los tipos avanzados
  #   - Inactivar un global en uso avisa cuántas empresas lo usan y deja esos puntos en 'Ninguno'
  #   - Las copias de un global no se tocan al inactivarlo
  #   - Los puntos de uso tienen su global al alta
  #   - El formulario del autorregistro no se puede editar desde acá

  # Datos de prueba:
  #   globales: G-1, G-2, G-3 del fixture de 03_CASOS_DE_PRUEBA.md, en la copia de DEMO
