# REQ-016 · Orden único de ejecución por ambiente

> **Estado:** redactado el 2026-12-12, **sin commit** (lo decide Pablo). Corresponde a la Tarea 5 del
> plan ([`REQ-016-administracion-migracion-completa.plan.md`](../../../requerimientos/REQ-016-administracion-migracion-completa.plan.md))
> y cubre **ADM-UC-271**.
>
> **Para quién:** quien corre las migraciones en un ambiente (Rodolfo o el especialista de
> infraestructura en producción). **Qué NO es:** no reemplaza al requerimiento
> ([`REQ-016-administracion-migracion-completa.md`](../../../requerimientos/REQ-016-administracion-migracion-completa.md)),
> no crea ni edita scripts y no ejecuta nada por sí solo.
>
> Este documento deja escritas las **decisiones menores** que tomó el agente, para que Pablo y Rodolfo
> las revisen (ver el final).

## 1. Para qué sirve

Las migraciones de DNATO v3 quedaron repartidas en REQ-004 a REQ-015. Para correrlas en otro ambiente
(una copia nueva, DEMO, producción) hace falta **un solo orden**, que sea:

- **único:** siempre el mismo, en cualquier ambiente;
- **repetible:** se puede volver a correr sin duplicar ni romper nada;
- **controlado:** cada paso deja su resultado en `seg.migracion_scripts` y se saltea si ya está `ok`;
- **cortado:** se para en el primer error y dice cuál; si falta un script, también se para.

El resultado es un ambiente con todas las tablas, funciones, variables, planes y empresas migradas
(M-1 a M-7) y con la verificación final (M-8 y el informe "Ambiente listo") lista para que Rodolfo
decida encender `menu_resuelto_en_tools` y, más adelante, el corte final de REQ-018.

## 2. Antes de empezar (lista de control)

- [ ] Estoy en una **copia** del ambiente, no en el ambiente. Primero se prueba ahí.
- [ ] Hay un **respaldo de la base** tomado justo antes (obligatorio en producción).
- [ ] Tengo `psql` y acceso a la base del ambiente (terminal; **no** se corre desde Tools ni desde el
      DataService).
- [ ] Están todos los archivos de la lista. REQ-011 y REQ-015 ya están terminados y cada uno en su
      paso. Si falta alguno, el orden se para y se avisa (no se saltea en silencio).
- [ ] Para REQ-004 tengo el **correo del superusuario** del ambiente y los **valores de M-7** revisados
      por Rodolfo. Van en una copia temporal, **nunca** en el repositorio.
- [ ] Si voy a producción, tengo la **ventana** que fijó Rodolfo, el respaldo y su **aprobación del
      script de M-3** (`REQ-016-plan-completo.sql`).
- [ ] Tengo una carpeta para guardar la salida de cada paso y el informe de verificación.

## 3. Dónde y cómo se corre

Todos los pasos se corren en una **terminal con `psql`**, contra la base del ambiente, como el refresco
de indicadores de [`doc/infra/kpi-cron-refresh.md`](../../infra/kpi-cron-refresh.md). El comando base es:

```bash
psql -h <host> -p <puerto> -U <usuario> -d <base> \
  -v ON_ERROR_STOP=1 \
  -f <script.sql> \
  > <salida-del-paso>.log 2>&1
```

- `ON_ERROR_STOP=1` es obligatorio: hace que `psql` corte en el primer error en vez de seguir con la
  sentencia siguiente. Sin eso, la regla "se para en el primer error" no se cumple.
- La salida se guarda en un archivo por paso. En el registro de `seg.migracion_scripts` va un resumen
  corto, no el archivo entero.
- **Hosts de producción y DEMO:** hoy son PostgreSQL 11 en el puerto **5434**; el `psql` del PATH es la
  versión 9.2 y conecta al puerto equivocado. Usar `/usr/pgsql-11/bin/psql -p 5434` (ver la nota de
  [`kpi-cron-refresh.md`](../../infra/kpi-cron-refresh.md)). En una **copia** se usa el cliente y el
  puerto de esa copia.
- El orden es el mismo en todos los ambientes. Lo único que cambia es el **correo de M-6** y los
  **valores de M-7**, que se pasan al correr.

### 3.1 El correo de M-6 y los valores de M-7

`REQ-004-base-y-atributos.sql` trae el texto `<CORREO_TOOLS_ADMIN>` en la sección M-6. Antes de correrlo:

```bash
cp doc/v3/administracion/sql/REQ-004-base-y-atributos.sql /tmp/REQ-004-<ambiente>.sql
# editar /tmp/REQ-004-<ambiente>.sql: reemplazar <CORREO_TOOLS_ADMIN> y corregir los valores de M-7
psql -h <host> -p <puerto> -U <usuario> -d <base> -v ON_ERROR_STOP=1 \
  -f /tmp/REQ-004-<ambiente>.sql > paso-01.log 2>&1
rm -f /tmp/REQ-004-<ambiente>.sql
```

La copia temporal se borra al terminar. **El correo real y los valores de M-7 no se commitean**: el
script del repositorio conserva el texto `<CORREO_TOOLS_ADMIN>`. Si alguien corre el script sin
reemplazarlo, M-6 corta con una excepción (no marca a nadie por error).

## 4. El control de la ejecución (`seg.migracion_scripts`)

El **paso 0** crea la tabla de control en `seg` ([`sql/REQ-016-control.sql`](sql/REQ-016-control.sql);
sus decisiones están en [`REQ-016-T1-CONTROL.md`](REQ-016-T1-CONTROL.md)). Tiene una fila por script:
`script`, `requerimiento`, `fecha`, `resultado` (`ok` / `error`), `detalle`, `usuario`.

Antes de cada paso se consulta si ya corrió:

```sql
SELECT resultado, fecha, detalle
  FROM seg.migracion_scripts
 WHERE script = 'REQ-004-base-y-atributos.sql';
```

- Si `resultado = 'ok'`, el paso **se saltea** y se sigue con el siguiente.
- Si no hay fila, o quedó en `error`, se corre.
- Después de cada paso se registra el resultado. La fila se actualiza si el script se reintenta:

```sql
INSERT INTO seg.migracion_scripts (script, requerimiento, resultado, detalle)
VALUES ('REQ-004-base-y-atributos.sql', 'REQ-004', 'ok', 'M-1 a M-7 sin error')
ON CONFLICT (script) DO UPDATE
   SET requerimiento = EXCLUDED.requerimiento,
       fecha = (now() AT TIME ZONE 'utc'),
       resultado = EXCLUDED.resultado,
       detalle = EXCLUDED.detalle,
       usuario = current_user;
```

**Si un paso falla**, el error se registra en una **transacción aparte** (no dentro de la transacción
del script, que se deshizo), con `resultado = 'error'` y un `detalle` corto con el mensaje. Después se
**corta**: no se corre ningún paso siguiente. El registro del error tiene que quedar aunque el script
haya abortado.

Las pruebas de REQ-004 en el orden de las reglas de Git **no se tocan**: el control vive en este
documento y en quien ejecuta (el "ejecutor"), no dentro de cada script de requerimientos ya cerrados.

## 5. El orden

> **Cómo se cuenta:** el requerimiento numera los scripts del **1 al 22** y llama **"paso 0"** al
> control. En este documento hay **23 ejecuciones: el paso 0 más los 22 pasos numerados**. El plan dice
> "22 pasos"; se mantiene la numeración del requerimiento para no desalinear los archivos y las pruebas.
> En `seg.migracion_scripts` quedan 23 filas posibles, una por ejecución.

> **Rendimiento antes de verificar (no es uno de los 23 pasos):** antes de los pasos 21 y 22
> correr [`sql/REQ-009-indice-memberships-menues.sql`](sql/REQ-009-indice-memberships-menues.sql)
> (aditivo; vuelta atrás en `sql/REQ-009-indice-memberships-menues-vuelta-atras.sql`). La tabla
> `seg.memberships_menues` no tenía índices y `seg.menu_resuelto()` la recorre muchas veces por
> usuario; sin esos índices la comparación M-8 puede tardar más de 40 minutos en un ambiente con
> muchos usuarios.

### Paso 0 — control (nuevo de REQ-016)

<!-- INICIO ORDEN -->

| Paso | Script | Requerimiento | Qué deja | Aprobación / impacto | Dónde se corre | Vuelta atrás |
|---|---|---|---|---|---|---|
| 0 | `REQ-016-control.sql` | REQ-016 | Crea `seg.migracion_scripts`, el registro de la corrida. | Aditivo: lo decide el equipo (regla de Rodolfo del 2026-11-10). No cambia filas existentes. | Terminal con `psql` contra la base del ambiente. | No lleva: es un registro histórico. |

### Bloque 1 — estructura y funciones (M-1)

| Paso | Script | Requerimiento | Qué deja | Aprobación / impacto | Dónde se corre | Vuelta atrás |
|---|---|---|---|---|---|---|
| 1 | `REQ-004-base-y-atributos.sql` | REQ-004 | M-1 (estructura) + M-2 (catálogo y herramientas del agente), M-5 (membresías), M-6 (superusuario) y M-7 (variables). Va **entero**, en una sola transacción. | M-2 y M-6 aprobadas por Rodolfo el **2026-11-24**; M-7 lo corrige Rodolfo antes de correr; M-1 y M-5 son aditivos (equipo). | Terminal con `psql` contra la base del ambiente. | `REQ-004-base-y-atributos-vuelta-atras.sql` |
| 2 | `REQ-005-catalogo-y-planes.sql` | REQ-005 | Tablas de planes y `cuota_mcp` sin `NOT NULL` (permite el plan "Completo" con IA ilimitada). | Aditivo: lo decide el equipo. | Terminal con `psql` contra la base del ambiente. | `REQ-005-catalogo-y-planes-vuelta-atras.sql` |
| 3 | `REQ-006-funcionalidades.sql` | REQ-006 | Funciones de funcionalidades por empresa. | Aditivo: solo agrega funciones. | Terminal con `psql` contra la base del ambiente. | `REQ-006-funcionalidades-vuelta-atras.sql` |
| 4 | `REQ-007-usuarios-roles-perfil.sql` | REQ-007 | Columnas de invitaciones y perfil. | Estructura aditiva; no cambia filas existentes. | Terminal con `psql` contra la base del ambiente. | `REQ-007-usuarios-roles-perfil-vuelta-atras.sql` |
| 5 | `REQ-007-funciones.sql` | REQ-007 | Función de acceso por rol. | Estructura aditiva; no cambia filas existentes. | Terminal con `psql` contra la base del ambiente. | `REQ-007-funciones-vuelta-atras.sql` |
| 6 | `REQ-007-fix-vista-menues.sql` | REQ-007 | Arregla la vista `seg.menues_users_vw`. | Estructura aditiva; no cambia filas existentes. **Tiene que estar antes de M-8**: si falta, la comparación de menús da diferencias falsas. | Terminal con `psql` contra la base del ambiente. | `REQ-007-fix-vista-menues-vuelta-atras.sql` |
| 7 | `REQ-008-consola-empresas.sql` | REQ-008 | Columnas de la Consola y variables nuevas. | Estructura y variables aditivas (equipo). | Terminal con `psql` contra la base del ambiente. | `REQ-008-consola-empresas-vuelta-atras.sql` |
| 8 | `REQ-009-menus.sql` | REQ-009 | Tablas y funciones del menú, y la columna `origen` de `seg.empresas_funcionalidades`. | Estructura aditiva (equipo). | Terminal con `psql` contra la base del ambiente. | `REQ-009-menus-vuelta-atras.sql` |
| 9 | `REQ-009-fix-jsonb-dss.sql` | REQ-009 | Redefine las funciones de guardado. Va **después** de `REQ-009-menus.sql`. | Solo agrega funciones; no cambia datos. | Terminal con `psql` contra la base del ambiente. | `REQ-009-fix-jsonb-dss-vuelta-atras.sql` |
| 10 | `REQ-010-plan-y-pedidos.sql` | REQ-010 | Plan y pedidos en el registro. | Aditivo: no cambia columnas ni filas existentes. | Terminal con `psql` contra la base del ambiente. | `REQ-010-plan-y-pedidos-vuelta-atras.sql` |
| 11 | `REQ-012-visibilidad.sql` | REQ-012 | Visibilidad de opciones del menú. | Aditivo. | Terminal con `psql` contra la base del ambiente. | `REQ-012-visibilidad-vuelta-atras.sql` |
| 12 | `REQ-013-actividad-auditoria.sql` | REQ-013 | Tabla `seg.accesos` e índices de auditoría. | Aditivo: no cambia filas ni columnas existentes. | Terminal con `psql` contra la base del ambiente. | `REQ-013-actividad-auditoria-vuelta-atras.sql` |
| 13 | `REQ-014-ejecutar-carga.sql` | REQ-014 | Función `seg.ejecutar_carga`. | Aditivo: no modifica objetos existentes. | Terminal con `psql` contra la base del ambiente. | `REQ-014-ejecutar-carga-vuelta-atras.sql` |
| 14 | `REQ-014-catalogo-articulos-acento.sql` | REQ-014 | Pone "Artículos" con acento en **3 filas** del catálogo. | Cambia 3 filas existentes: lo decidió Pablo el **2026-12-10**. No requiere la puerta de Rodolfo de M-3. | Terminal con `psql` contra la base del ambiente. | `REQ-014-catalogo-articulos-acento-vuelta-atras.sql` |
| 15 | `REQ-014-solicitantes-todo-o-nada.sql` | REQ-014 | Carga de Solicitantes de Transporte **todo o nada**. | Reemplaza una función: lo decidió Pablo el **2026-12-12**. No cambia tablas ni otras funciones. | Terminal con `psql` contra la base del ambiente. | `REQ-014-solicitantes-todo-o-nada-vuelta-atras.sql` |
| 16 | `REQ-011-cuota-agente.sql` | REQ-011 | Cuota de IA del agente. | La trae su requerimiento; ya está terminado. | Terminal con `psql` contra la base del ambiente. | `REQ-011-cuota-agente-vuelta-atras.sql` |
| 17 | `REQ-015-formularios.sql` | REQ-015 | Columnas `estado` y `copiado_de` en `frm.formularios`, tabla `seg.formularios_puntos_uso` y las funciones de formularios de la empresa (`seg.guardar_formulario`, `seg.cambiar_estado_formulario`, `seg.copiar_formulario`, `seg.guardar_uso_formulario` y `seg.guardar_punto_uso`). Va **antes** de desplegar `ADMDataService.dbs`. | Aditivo: lo decide el equipo. No cambia filas existentes de una columna existente. | Terminal con `psql` contra la base del ambiente. | `REQ-015-formularios-vuelta-atras.sql` |

### Bloque 2 — datos (M-4 y M-3)

| Paso | Script | Requerimiento | Qué deja | Aprobación / impacto | Dónde se corre | Vuelta atrás |
|---|---|---|---|---|---|---|
| 18 | `REQ-006-funcionalidades-m4.sql` | REQ-006 | M-4 base: las funcionalidades que cada rol ya tenía asignadas. | Inserta filas nuevas en `seg.empresas_funcionalidades`; no cambia filas existentes. | Terminal con `psql` contra la base del ambiente. | `REQ-006-funcionalidades-m4-vuelta-atras.sql` |
| 19 | `REQ-009-M4-hijas.sql` | REQ-009 | M-4 complemento (opciones hijas). Va después de `REQ-009-menus.sql` porque usa `origen`. | Inserta filas nuevas; no cambia filas existentes. | Terminal con `psql` contra la base del ambiente. | `REQ-009-M4-hijas-vuelta-atras.sql` |
| 20 | `REQ-016-plan-completo.sql` | REQ-016 | Plan **"Completo"**, plan base (Free) y todas las empresas con `plan_id` nulo al plan "Completo", con su auditoría de origen `migracion`. | 🔴 **Rodolfo aprueba este script antes de correrlo**, con el análisis de impacto del requerimiento. Cambia filas existentes de `core.empresas` (núcleo). | Terminal con `psql` contra la base del ambiente. | `REQ-016-plan-completo-vuelta-atras.sql` |

### Bloque 3 — verificación (solo lectura)

| Paso | Script | Requerimiento | Qué deja | Aprobación / impacto | Dónde se corre | Vuelta atrás |
|---|---|---|---|---|---|---|
| 21 | `REQ-009-M8-comparacion.sql` | REQ-009 | Comparación **menú v2 = menú v3** por usuario (M-8, CP-M1). | Solo lectura: no cambia ningún dato. | Terminal con `psql` contra la base del ambiente. | No lleva: es solo lectura. |
| 22 | `REQ-016-verificacion.sql` | REQ-016 | Informe completo (plan, membresías, funcionalidades, superusuario, variables, herramientas del agente) y "Ambiente listo" o "Ambiente no listo". | Solo lectura: no cambia ningún dato. | Terminal con `psql` contra la base del ambiente. | No lleva: es solo lectura. |

<!-- FIN ORDEN -->

## 6. Reglas del orden

1. **Cada paso se registra en `seg.migracion_scripts`.** Antes de correrlo se consulta; si está `ok`, se
   saltea. Al terminar se anota `ok` o `error` con un detalle corto.
2. **Se para en el primer error** y dice cuál. No se sigue con el paso siguiente.
3. **Si falta un script, también se para y lo dice.** No se saltea en silencio. Todos los scripts del
   orden existen hoy (REQ-011 y REQ-015 ya están terminados y unidos a `develop`).
4. **Cada script es repetible.** Se puede correr de nuevo sin duplicar ni romper: crea solo lo que falta
   y carga solo lo que no está. Si el ambiente ya tiene parte corrida (por ejemplo DEMO), los `ok` se
   saltean y se aplican los que faltan.
5. **Primero en una copia del ambiente y después en el ambiente.** Producción, con respaldo previo y la
   ventana que fije Rodolfo.
6. **El orden es el mismo en cualquier ambiente.** Cambian el correo del superusuario (M-6) y los valores
   de M-7, que se pasan al correr y no quedan en el repositorio.
7. **Ningún script de REQ-004 a REQ-015 se edita.** El control vive en este documento y en quien ejecuta.
8. **Cada script que cambia estructura o datos tiene su vuelta atrás al lado.** El control y las dos
   verificaciones (M-8 y el informe) no llevan vuelta atrás: la primera es un registro y las otras dos son
   de solo lectura.

## 7. Ambientes y quién corre

Se corre el orden completo, en este orden:

1. **Copia de DEMO.** Ensayo general: se corre dos veces seguidas y la segunda no tiene que cambiar nada.
2. **DEMO.** Después de que la copia salió bien.
3. **Copia de producción.** Con datos reales, protegidos según la política de copias.
4. **Producción.** Con respaldo, ventana y aprobación de Rodolfo.

**Quién corre en producción:** Rodolfo o el especialista de infraestructura, con este documento.
**Nunca Pablo directo.**

## 8. Aprobaciones

| Paso | Qué cambia | Quién aprueba | Estado |
|---|---|---|---|
| 0 | Tabla nueva `seg.migracion_scripts` (aditiva) | El equipo (regla del 2026-11-10) | Cumplida |
| 1 | M-2 y M-6 de REQ-004 | Rodolfo (2026-11-24) | Cumplida |
| 1 | Valores de M-7 de REQ-004 | Rodolfo los corrige antes de correr | Se revisa en cada ambiente |
| 14 | 3 filas del catálogo de artículos | Pablo (2026-12-10) | Decidida |
| 15 | Función de Solicitantes de Transporte | Pablo (2026-12-12) | Decidida |
| 20 | Empresas existentes de `core.empresas` (M-3) | 🔴 Rodolfo, con el análisis de impacto del requerimiento, **antes de correrlo** | **Aprobación confirmada por Pablo el 2026-12-12** |

El script de M-3 está **redactado, aprobado y probado por contrato**. La aprobación de Rodolfo se
confirmó por Pablo el 2026-12-12; **antes de esa aprobación no se corre en ningún ambiente**. La primera
corrida va en una copia.

## 9. Vuelta atrás

La vuelta atrás se hace **en orden inverso** (del último paso al primero) y solo para los pasos que
hayan cambiado algo. Cada fila de la tabla del punto 5 dice qué archivo usar.

- El **paso 0** (control), el **21** (comparación M-8) y el **22** (informe) **no llevan vuelta atrás**:
  uno es un registro histórico y los otros dos son de solo lectura.
- El **paso 20 (M-3)** se revierte con `REQ-016-plan-completo-vuelta-atras.sql`: vuelve a nulo
  `plan_id`, `estado_plan`, `plan_vence` y `uso_plan_gratuito` **solo** de las empresas que tienen
  auditoría `empresa.cambiar_plan` con origen `migracion` y siguen en "Completo". No borra el plan
  "Completo" (alguna empresa pudo elegirlo después) ni toca el plan base ni las empresas que nunca
  pasaron por la migración.
- El **paso 1 (REQ-004)** se revierte con su archivo, que también deshace M-2, M-5, M-6 y M-7. Por eso
  conviene correrlo entero y no partirlo.
- Si una vuelta atrás falla, **se para** y se restaura el **respaldo** de la base. No se sigue probando
  sentencias sueltas sobre el ambiente.

## 10. Verificación final y "Ambiente listo"

Los pasos **21** y **22** son de **solo lectura**:

- El **21** compara, para cada usuario con membresía activa, el menú que hoy ve en Tools contra el menú
  resuelto predeterminado. Las diferencias solo son aceptables con uno de los tres motivos de CP-M1:
  regla "todos los hijos", opción despublicada o membresía sin empresa. Cualquier otra es "sin
  justificar" y frena.
- El **22** arma el informe completo: toda empresa con `plan_id`, membresías con estado y lista de los
  `"group"` sin empresa, funcionalidades activas por empresa, al menos un superusuario, todas las
  variables de RF-102 más las de REQ-008 y REQ-009, y cada herramienta del agente como `tool_mcp`.

El informe termina con **"Ambiente listo"** o **"Ambiente no listo"** y la lista de lo que falta. Se
guarda **con la fecha y el ambiente** en el legajo de la corrida, **fuera del repositorio** (puede tener
correos y nombres de empresas): por ejemplo
`REQ-016-verificacion-<ambiente>-<AAAA-MM-DD>.txt`.

Con "Ambiente listo", Rodolfo puede autorizar encender `menu_resuelto_en_tools` en ese ambiente y, más
adelante, el corte final de REQ-018. **Este orden no enciende `menu_resuelto_en_tools`**: solo deja el
informe que lo habilita.

## 11. Registro de la corrida (plantilla)

Completar una fila por ambiente al terminar:

| Ambiente | Fecha | Quién | Pasos corridos | Resultado | Informe |
|---|---|---|---|---|---|
| Copia de DEMO | | | | | |
| DEMO | | | | | |
| Copia de producción | | | | | |
| Producción | | | | | |

Y consultar el registro real:

```sql
SELECT script, requerimiento, fecha, resultado, usuario, detalle
  FROM seg.migracion_scripts
 ORDER BY fecha, script;
```

## 12. Decisiones menores tomadas (para revisar)

1. **23 ejecuciones, no 22.** El requerimiento numera 22 scripts y llama "paso 0" al control. El plan
   habla de "22 pasos". Se documentan **el paso 0 más los 22 numerados** para no perder el control y no
   desalinear la numeración del requerimiento. *Decisión mía, de sentido común; si Pablo prefiere contar
   22 en total, hay que decidir cuál no se cuenta.*
2. **Una tabla por bloque.** El orden se parte en paso 0 + Bloque 1 + Bloque 2 + Bloque 3, con las mismas
   columnas. Se lee mejor que una tabla de 23 filas y respeta los bloques del requerimiento.
3. **El error se registra en una transacción aparte.** Si se registrara dentro de la transacción del
   script que falló, el `rollback` se llevaría la fila de error y se perdería el motivo. *Decisión mía.*
4. **Si falta un archivo, no se inventa una fila de control.** Se corta, se avisa y no se registra `ok`.
   El paso queda pendiente hasta que el archivo exista. *Decisión mía: una fila de un script que nunca
   corrió confundiría al revisor.*
5. **El script de verificación (paso 22) ya existe** (lo entregó la Tarea 6), igual que el de REQ-015
   (paso 17). Si faltara alguno, el orden se para en ese paso y lo dice; no se considera terminado.
6. **El informe de verificación se guarda fuera del repositorio.** Puede tener correos y nombres de
   empresas; el repositorio solo lleva el documento y los scripts.
7. **Los datos de conexión de producción y DEMO son una referencia.** Se copian de
   `kpi-cron-refresh.md` (PostgreSQL 11, puerto 5434). En una copia se usa el cliente y el puerto de esa
   copia, que pueden ser otros.
8. **No se creó un script "ejecutor" nuevo.** El requerimiento dice que el control vive en el ejecutor,
   no dentro de cada script; esta tarea es el documento. Los comandos y las consultas de registro quedan
   escritos para que el ejecutor (manual o automatizado) los use.
9. **La vuelta atrás va en orden inverso y, si falla, se restaura el respaldo.** El requerimiento no
   fija el orden de la vuelta atrás; invertir el orden es lo que evita dejar objetos dependientes
   colgados.
