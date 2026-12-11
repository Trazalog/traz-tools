# Pasaje de REQ-015 (Formularios de la empresa) a DEMO — runbook y pruebas

**Qué es:** el paso a paso para desplegar REQ-015 en DEMO y la lista de pruebas que quedan para
después del pasaje. **Para quién:** Pablo (despliega y verifica) y Rodolfo (consulta qué se prueba).
**Cuándo:** en el próximo pasaje a DEMO. **Qué NO cubre:** el diseño (está en
[`REQ-015-administracion-formularios.md`](../../requerimientos/REQ-015-administracion-formularios.md) y
su plan), ni REQ-017 (combos, disparador de alta y pase de la 9000), que va aparte.

> **Estado al escribir esto (2026-12-12):** el código está **mergeado en `develop`** (módulo
> `traz-comp-adm` PR #18; Tools PR #716) y el puntero del submódulo apunta al `develop` del módulo.
> **No está desplegado en DEMO** y **DEMO/producción no se probaron** (freno F-01 del
> [`REQ-015-SEGUIMIENTO.md`](../v3/administracion/REQ-015-SEGUIMIENTO.md)). Lo de abajo es lo que falta.

---

## 1. Qué se despliega

| # | Componente | Dónde vive | Cómo se despliega |
|---|---|---|---|
| 1 | **Base de DEMO** (solo agrega): columnas `estado` y `copiado_de` en `frm.formularios`, tabla `seg.formularios_puntos_uso` con 3 filas y 5 funciones en `seg` | `doc/v3/administracion/sql/REQ-015-formularios.sql` | `psql` con `ON_ERROR_STOP=1` (**antes** del DataService) |
| 2 | **`ADMDataService.dbs`** con 16 recursos nuevos (listado, constructor, copia, estados, listas, puntos de uso, usos de ABM) | proyecto Maven → `artifacts/data-services/` | `deploytools.sh` con `origin/develop` |
| 3 | **Código del módulo** `traz-comp-adm` (pantallas, constructor, vista previa, menús) | submódulo de Tools | el mismo `deploytools.sh` (`git submodule update`) |
| 4 | **Pruebas** de `ADM-UC-250` a `255` | `doctest/tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts` | no se despliega: se corre después |

- **No agrega APIs** ni artefactos Synapse: alcanza con el DataService y el código.
- **No agrega un `data-source`**: usa el `ToolsDataSource` que ya está en DEMO (por eso
  `deploytools.sh` no lo pisa; los data-sources se tocan a mano).
- **No se toca** `traz-comp-formularios`, `FRMDataService.dbs` ni el disparador
  `configuracion_inicial_empresa_trg` (siguen igual que hoy; los cambios de REQ-017 van aparte).

### Si el mismo pasaje lleva REQ-013 y REQ-014

`develop` también trae lo de REQ-013 (actividad/auditoría) y REQ-014 (cargas masivas), que usan el
**mismo** `ADMDataService.dbs`. Si no se aplican sus scripts de base, esas pantallas van a fallar
aunque REQ-015 ande. Aplicar, **antes** del DataService y en este orden:

1. `doc/v3/administracion/sql/REQ-013-actividad-auditoria.sql`
2. `doc/v3/administracion/sql/REQ-014-ejecutar-carga.sql`
3. `doc/v3/administracion/sql/REQ-014-solicitantes-todo-o-nada.sql`

Los dos de REQ-014 y el de REQ-013 son aditivos y tienen su vuelta atrás al lado. **[SUPUESTO]**:
verificar en el pasaje si REQ-012 (visibilidad) también necesita algo de base; su documento de cierre
no registra un script.

---

## 2. Puertas antes de tocar DEMO

Ninguna de estas consultas escribe: están en
[`scripts/dev/req015-chequeos-demo.sql`](../../scripts/dev/req015-chequeos-demo.sql).

- [ ] **B1 — formularios sin empresa (verificación §8.5 del relevamiento).** Tiene que dar **cero
      filas**. Si devuelve filas, son formularios que el ABM nuevo mostraría como **globales para
      todas** las empresas: antes de desplegar hay que decidir a qué empresa pertenece cada uno (o si
      se puede dejar fuera). El **B11** del script ayuda a decidir (quién lo creó, campos, respuestas,
      si alguna pantalla lo usa).
- [ ] **B8 — qué pantalla usa qué formulario en cada empresa.** Revisar que no haya referencias rotas
      ni formularios de una empresa apuntados desde otra. Es lo que el ABM va a mostrar en "Dónde se
      usan".
- [ ] **Q0 — estructura de `frm.*`.** Sacar el DDL de `frm` en DEMO (`pg_dump --schema-only -n frm`,
      solo lectura) y compararlo con el retrato de TEST
      [`frm-schema-test-2026-12-12.sql`](../v3/administracion/sql/frm-schema-test-2026-12-12.sql). En
      particular, que exista `frm.items.multiple`. Si la estructura no coincide, **parar** y avisar:
      el script asume la estructura real relevada.
- [ ] **Respaldo del ambiente** (el de siempre) y copia de las filas que toca el script (paso 1 de la
      sección 3).

---

## 3. Orden del pasaje

### Paso 1 — Respaldo puntual (además del respaldo completo del ambiente)

```bash
psql -h <host> -p 5432 -U <usuario> -d <base> \
  -c "\copy (select * from frm.formularios) to 'req015-formularios-antes.csv' csv header"
psql -h <host> -p 5432 -U <usuario> -d <base> \
  -c "\copy (select * from frm.items) to 'req015-items-antes.csv' csv header"
psql -h <host> -p 5432 -U <usuario> -d <base> \
  -c "\copy (select * from core.tablas where tabla like '%configuraciones' and valor ilike '%form%') \
      to 'req015-configuraciones-antes.csv' csv header"
```

### Paso 2 — Base: script aditivo (antes del DataService)

```bash
psql -h <host> -p 5432 -U <usuario> -d <base> \
  -v ON_ERROR_STOP=1 -f doc/v3/administracion/sql/REQ-015-formularios.sql
```

Es **idempotente** (se puede correr dos veces). Al terminar, confirmar con los bloques **P1 a P3** del
script de chequeos:

- `frm.formularios` tiene `estado` (default `publicado`) y `copiado_de`;
- `seg.formularios_puntos_uso` tiene **3** filas: `formulario_entrega_materiales`,
  `formulario_salida_herramientas` y `formulario_checklist_herramientas` (no la de recepción, que no
  la lee nadie);
- existen las 5 funciones `seg.guardar_formulario`, `seg.cambiar_estado_formulario`,
  `seg.copiar_formulario`, `seg.guardar_uso_formulario` y `seg.guardar_punto_uso`.

### Paso 3 — Código + DataService (en el servidor, parado en el htdocs)

```bash
cd /var/www/html
sh traz-tools/scripts/deploy/deploytools.sh origin/develop traz-tools
```

Ese script actualiza el código y los submódulos (`git reset --hard` + `git submodule update --init`),
y despliega los `.dbs` y los artefactos Synapse que salen del proyecto Maven. **No** despliega
`data-sources/` ni el registry (van a mano, a propósito).

### Paso 4 — Verificación técnica (con `Accept: application/json`)

```bash
curl -s -H "Accept: application/json" \
  "http://<host-wso2>/services/ADMDataService?wsdl" | grep -c "getEmpresaFormularios"
# esperado: 1 o más (el recurso está desplegado)

curl -s -H "Accept: application/json" \
  "http://<host-wso2>/services/ADMDataService/formularios/puntos-uso"
# esperado: JSON con los 3 puntos de uso, sin la clave de recepción

curl -s -H "Accept: application/json" \
  "http://<host-wso2>/services/ADMDataService/empresa/<empr_id>/formularios"
# esperado: JSON con los formularios de esa empresa (form_id, nombre, estado, campos, respuestas, usos)
```

Si el WSDL no trae los recursos, el `.car` no se desplegó o quedó el `ADMDataService` viejo: revisar el
log de `deploytools.sh` antes de seguir.

### Paso 5 — DocTest contra DEMO

```bash
cd doctest
npm run typecheck
node scripts/pw.mjs tests/e2e/specs/adm/ADM-UC-250-255.formularios.spec.ts --project demo
```

Y, según la metodología de DocTest:

```bash
npm run doctest -- casi-full --entorno demo      # la primera vez en un ambiente
npm run doctest -- regresion --entorno demo --base <versión anterior>
```

> `casi-full` **crea dos empresas de prueba** en DEMO y las deja anotadas; se corre solo la primera vez
> en el ambiente (o si esas empresas quedaron inservibles).

La regresión incluye `ALM-UC-010` (entrega de materiales, que usa el formulario configurado), que ya
dio **5/5** en local. **PAN no tiene pruebas automatizadas** (test-gap): ese módulo se revisa a mano.

---

## 4. Pruebas a mano en DEMO (lo que queda después del pasaje)

Cada fila se prueba con un usuario **administrador de una empresa** y, donde dice Consola, con el
**superusuario**. Los textos entre comillas son los que tienen que aparecer.

| Caso | Qué hacer | Qué tiene que pasar |
|---|---|---|
| **ADM-UC-250** | Portal → menú **📝 Formularios** | Se ven "Mis formularios" (los de la empresa de la sesión) y "Globales disponibles". Las columnas: Formulario, Estado, Campos, Dónde se usa, Respuestas. Los globales **no** tienen "Editar" |
| 250 | Pedir por dirección un formulario de **otra** empresa (`/portal/formulario/<id>`) | "Esa página no existe." (404) |
| 250 | Inactivar un formulario **en uso** | Ventana que avisa en qué pantalla se usa y cuántas respuestas hay; al confirmar, esos puntos quedan en "Ninguno" y la pantalla de Tools dice "No se especificó un formulario" en la próxima carga |
| 250 | Activar un formulario inactivo | Vuelve a "publicado" y se puede elegir en "Dónde se usan" |
| **ADM-UC-251** | "＋ Nuevo formulario": nombre, un campo de cada tipo de la paleta, arrastrar para ordenar, "Guardar borrador" | Se guarda en **borrador**; el nombre interno se sugiere solo de la etiqueta (minúsculas, sin acentos, con `_`); los tipos avanzados **no** aparecen en el Portal |
| 251 | "Publicar" con un formulario sin ningún campo con nombre | "Agregá al menos un campo" |
| 251 | Repetir nombre de formulario / nombre interno | "Ya hay un formulario con ese nombre" / "Ya hay un campo con ese nombre" |
| 251 | Editar un formulario **con respuestas**: intentar cambiar nombre interno y tipo | Los dos están bloqueados con "Este formulario ya tiene respuestas"; etiqueta, orden, obligatorio y ancho sí se pueden cambiar |
| **ADM-UC-252** | "Vista previa" desde el listado y desde el constructor | Se ve igual que en Tools, con las listas de la empresa (o globales), y **no crea ninguna respuesta**: correr **R1** del script de chequeos antes y después, tiene que dar lo mismo |
| **ADM-UC-253** | "⧉ Usar como base" sobre un global y "Duplicar" sobre un propio | Pide el nombre de la copia; la copia queda en **borrador** con "copiado de …" y el aviso "Esta copia no sigue los cambios del formulario global" |
| **ADM-UC-254** | Pestaña **Dónde se usan** | Una fila por punto de uso real (entrega, salida de pañol y checklist; **no** hay fila de recepción separada). El selector ofrece los propios publicados, los globales publicados "(global)" y "Ninguno"; los borradores aparecen deshabilitados |
| 254 | Elegir un formulario y "Guardar"; después abrir la pantalla de Tools (Almacenes → Entrega de materiales) | Tools muestra el formulario elegido **sin cambiar código**: lee la configuración de la empresa |
| 254 | Elegir "Ninguno" | Avisa "La pantalla quedará sin formulario"; en Tools aparece "No se especificó un formulario" |
| 254 | Mirar "Elegidos en su propio ABM (solo lectura)" | Procesos, tareas estándar y etapas con su formulario y su enlace "Ir a …" |
| **ADM-UC-255** | Consola → **📝 Formularios globales** | Lista de globales con Estado, Campos, "Empresas que lo usan", "Copias" y "Al alta de empresa"; "＋ Nuevo global" y el **mismo constructor con los tipos avanzados** (lista desde servicio / URL) |
| 255 | Entrar con un usuario **no** superusuario e intentar crear un global o usar un tipo avanzado | La pantalla no lo ofrece y el servidor también lo rechaza |
| 255 | Pestaña **Puntos de uso**: ver las claves, editar "Global al alta", "＋ Punto de uso" | Se guardan; la leyenda aclara que el alta de empresa todavía clona desde la plantilla (eso cambia en REQ-017) |
| 255 | Inactivar un global **en uso** | Avisa cuántas empresas y en qué puntos lo usan; al confirmar, esas configuraciones quedan en "Ninguno"; las copias **no** se tocan |
| Auditoría | Portal → Actividad y Consola → Auditoría, después de las pruebas | Aparecen los movimientos `formulario.crear`, `.editar`, `.publicar`, `.inactivar`, `.activar`, `.duplicar`, `.copiar`, `.punto_uso` y `lista.crear`, con el usuario de la sesión |

**Orden sugerido para probar:** 250 (listado y 404) → 253 (copiar) → 251 (constructor y publicar) →
252 (vista previa y R1) → 254 (dónde se usan y reflejo en Tools) → 255 (Consola y globales) → auditoría.

---

## 5. Vuelta atrás

Si algo sale mal **después** del pasaje:

1. **Primero el código**: volver a desplegar el tag anterior con
   `sh traz-tools/scripts/deploy/deploytools.sh <tag-anterior> traz-tools`. El código viejo no conoce
   las funciones nuevas, así que la base agregada no molesta.
2. **El script de base se puede dejar aplicado**: es aditivo y no cambia nada de lo que usa v2. Si hay
   que deshacerlo igual, correr
   [`REQ-015-formularios-vuelta-atras.sql`](../v3/administracion/sql/REQ-015-formularios-vuelta-atras.sql)
   con la base **sin uso** (mantenimiento). Borra las columnas, la tabla y las funciones, **no** los
   formularios/ítems/listas que se hayan creado o editado con el ABM (son datos de negocio) ni la
   auditoría.
3. Si además hay que restaurar datos de formularios, usar el respaldo del paso 1.

---

## 6. Pendientes conocidos que no frenan el pasaje

- **"Dónde se usan" no es atómico entre puntos** (F-11): el controlador guarda un punto por llamada; si
  una falla, las anteriores ya quedaron. Se informa el error y se puede reintentar. Para una
  transacción única haría falta un recurso nuevo que reciba el mapa completo (no se hizo).
- **PAN sin pruebas automatizadas**: la regresión de pañol se hace a mano (el checklist está en la
  tabla de arriba, caso 254).
- **Formularios viejos con nombres repetidos**: no se corrigen; la unicidad se valida al guardar.
- **REQ-017** (combos de tareas con globales, disparador de alta y pase de la 9000) **no** entra acá:
  sigue en borrador con su propio análisis de impacto.

---

## 7. Después de verificar: dejar constancia

- Actualizar [`doc/v3/STATE.md`](../v3/STATE.md) y el
  [`REQ-015-SEGUIMIENTO.md`](../v3/administracion/REQ-015-SEGUIMIENTO.md) con la fecha, el resultado de
  DocTest en DEMO y cualquier desvío.
- Si aparecieron formularios sin empresa (B1), anotar qué se decidió con cada uno.
- Si se aplicaron también los scripts de REQ-013/014, anotarlo en sus seguimientos.
