# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-134.yaml (versión 1.0, validado 2026-12-17).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-134.m4.spec.ts

@adm @ADM-UC-134
Característica: Cargar lo que usa hoy cada empresa sin cambiar su menú

  Quién lo hace: Usuario
  Dónde: Ingreso → tablero de Tools → menú lateral · Portal de la empresa → Funcionalidades

  Antecedentes:
    Dado El script de M-4 corrió en el ambiente de prueba (copia de DEMO)
    Y Usuario de la empresa DocTest con roles de operación, y su administrador

  Escenario: Camino principal
    Cuando Ingresa a Tools con el mismo usuario que antes del script
    Entonces Entra igual que antes, a la misma empresa
    Y cuando Mira el menú lateral de Tools
    Entonces Tiene exactamente las mismas opciones, en el mismo orden, que antes del script
    Y cuando El administrador de la empresa abre Funcionalidades
    Entonces Ve como activas las funcionalidades que hoy usan los roles de su empresa, incluidas las opciones de los módulos que hoy tiene asignados completos

  Escenario: Empresas que no se unen
    Cuando Se revisa el listado que deja el script
    Entonces Están los nombres de grupo de 'Menú por rol' que no coinciden con ninguna empresa, y para ellos no se cargó nada

  Escenario: Correr dos veces
    Cuando Se corre el script de nuevo en el mismo ambiente
    Entonces No duplica ni cambia lo que ya estaba cargado

  Escenario: DNATO sigue igual
    Cuando Un administrador abre 'Menu por Rol' de DNATO
    Entonces Ve las mismas asignaciones que antes

  Escenario: Vuelta atrás
    Cuando En el ambiente de prueba se corre el script de vuelta atrás
    Entonces Desaparece solo lo que cargó M-4, y Tools y DNATO siguen funcionando

  # Reglas que este caso verifica:
  #   - M-4 solo agrega: el menú de Tools de cada usuario es el mismo antes y después
  #   - Cada empresa queda con activas las funcionalidades que hoy tienen asignadas sus roles
  #   - Las asignadas como opción raíz activan sus hijas publicadas
  #   - Los grupos sin empresa se listan y no se cargan
  #   - El script se puede correr dos veces sin duplicar
  #   - DNATO funciona igual
  #   - El script tiene vuelta atrás que borra solo lo cargado

  # Datos de prueba:
  #   usuario: uno de los usuarios por defecto de la empresa DocTest
  #   ambiente: copia de DEMO, nunca producción
