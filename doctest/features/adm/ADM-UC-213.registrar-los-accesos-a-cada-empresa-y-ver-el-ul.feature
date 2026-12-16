# ⚠️ Generado por generators/catalog-to-feature.ts — no editar a mano.
# Fuente: catalogo/adm/ADM-UC-213.yaml (versión 1.0, validado 2026-12-08).
# Si algo está mal, se corrige el caso y se regenera con `npm run features`.
# Test que lo implementa: tests/e2e/specs/adm/ADM-UC-213.base-accesos.spec.ts

@adm @ADM-UC-213
Característica: Registrar los accesos a cada empresa y ver el último acceso

  Quién lo hace: Administrador
  Dónde: Ingreso a Tools y cambio de empresa · Portal de la empresa → 👥 Usuarios

  Antecedentes:
    Dado ana@ es administradora de MinTest_SJ; bruno@ es Supervisor de MinTest_SJ y de Yudica
    Y bruno@ entró por última vez a la plataforma hoy, pero a MinTest_SJ hace 10 días

  Escenario: Camino principal
    Cuando bruno@ entra a Tools con MinTest_SJ como empresa activa
    Entonces Trabaja como siempre; queda registrado un acceso de bruno@ a MinTest_SJ
    Y cuando bruno@ recarga la página tres veces
    Entonces No se suman accesos: sigue habiendo uno solo de esta sesión
    Y cuando bruno@ cambia a Yudica desde el selector de empresa
    Entonces Queda registrado un acceso de bruno@ a Yudica
    Y cuando ana@ abre Usuarios en el Portal de MinTest_SJ
    Entonces En la fila de Bruno, 'Último acceso' muestra la fecha y hora de su acceso a MinTest_SJ de hoy

  Escenario: Último acceso a esta empresa, no a la plataforma
    Cuando bruno@ entra solo a Yudica durante una semana; ana@ mira Usuarios de MinTest_SJ
    Entonces El último acceso de Bruno sigue siendo el de MinTest_SJ, no el de Yudica

  Escenario: Persona sin accesos registrados todavía
    Cuando ana@ mira la fila de alguien que no entró desde que existe el registro
    Entonces Ve su último ingreso a la plataforma, como antes de este cambio

  Escenario: El registro no responde
    Cuando Con el recurso de accesos detenido a propósito, bruno@ entra a Tools
    Entonces Entra y trabaja igual; ese acceso no queda registrado y no ve ningún error

  Escenario: Usuarios de la plataforma no cambia
    Cuando El superusuario mira 'Último acceso' en Consola → Usuarios
    Entonces Sigue viendo el último ingreso a la plataforma, sin importar la empresa

  # Reglas que este caso verifica:
  #   - Se registra un acceso por sesión y por empresa, al entrar y al cambiar de empresa
  #   - Recargar la página no suma accesos
  #   - 'Último acceso' del Portal es el de esa empresa
  #   - Sin accesos registrados, se muestra el último ingreso a la plataforma
  #   - Si el registro falla, Tools funciona igual y no muestra error
  #   - En la Consola, 'Último acceso' sigue siendo de toda la plataforma

  # Datos de prueba:
  #   personas: fixture dnato_v3_base, con nombres inventados
