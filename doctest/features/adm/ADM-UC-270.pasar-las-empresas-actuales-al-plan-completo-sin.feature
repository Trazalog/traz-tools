# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-270.yaml (versión 1.0, validado 2026-12-12).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-270-272.migracion-completa.spec.ts

@adm @ADM-UC-270
Característica: Pasar las empresas actuales al plan Completo sin que pierdan nada

  Quién lo hace: Administrador
  Dónde: Portal de la empresa → 🏠 Inicio y 📦 Plan · Consola → 🏢 Empresas · Tools → tablero y menú lateral

  Antecedentes:
    Dado Copia de DEMO con M-1, M-2, M-4, M-5, M-6 y M-7 corridos y ninguna empresa con plan
    Y ana@ es administradora de MinTest_SJ, que tiene 7 personas y funcionalidades de Mantenimiento, Almacenes y Herramientas activas; bruno@ es Supervisor
    Y Una empresa creada por el módulo con el registro copiado tiene ya el plan Free

  Escenario: Camino principal
    Cuando Se corre el script de M-3 en la copia
    Entonces La salida dice cuántas empresas pasó a 'Completo' y que no tocó las que ya tenían plan
    Y cuando ana@ entra al Portal
    Entonces La cabecera dice 'Plan Completo'; en Inicio, Lugares muestra '7 · sin tope' y la IA, sin tope
    Y cuando Abre Funcionalidades
    Entonces Todo lo que tenía activo sigue activo y nada aparece 'de otro plan'
    Y cuando bruno@ entra a Tools
    Entonces Ve el mismo menú que antes de M-3
    Y cuando El superusuario abre Consola → Empresas
    Entonces MinTest_SJ figura en 'Completo' y la empresa del registro copiado sigue en Free
    Y cuando Mira la Auditoría filtrada por MinTest_SJ
    Entonces Hay una fila de cambio de plan a 'Completo' con origen migración

  Escenario: Correrlo de nuevo
    Cuando Se corre M-3 otra vez en la misma copia
    Entonces No cambia nada y no agrega filas de auditoría

  Escenario: Empresa registrada por DNATO después
    Cuando Se registra una empresa nueva por el registro de DNATO y se vuelve a correr M-3
    Entonces Esa empresa pasa a 'Completo'; las demás no cambian

  Escenario: Sin correos
    Cuando Se revisa el correo de los administradores después de M-3
    Entonces No recibieron ningún aviso de cambio de plan

  Escenario: Plan base
    Cuando Se mira Consola → Planes
    Entonces Está 'Completo' (no se ofrece en la comparativa) y el plan base marcado como base
    Y cuando Una persona nueva se registra con el registro copiado
    Entonces Su empresa nace en el plan base, no en 'Completo'

  Escenario: Vuelta atrás
    Cuando Se corre la vuelta atrás de M-3
    Entonces Las empresas que pasó la migración vuelven a no tener plan; la empresa con Free sigue en Free

  # Reglas que este caso verifica:
  #   - Solo pasan a 'Completo' las empresas sin plan
  #   - Ninguna empresa pierde funcionalidades, lugares ni consultas de IA
  #   - El menú de Tools de cada usuario no cambia
  #   - Cada empresa pasada deja su auditoría con origen migración
  #   - Correrlo de nuevo no cambia nada
  #   - No se mandan correos
  #   - El plan base queda para las empresas nuevas
  #   - La vuelta atrás deshace solo lo que hizo la migración

  # Datos de prueba:
  #   ambiente: copia de DEMO (fixture dnato_v3_base), nunca producción para la prueba
