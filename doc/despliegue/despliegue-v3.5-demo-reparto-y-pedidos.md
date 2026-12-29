# Despliegue de la 3.5 en DEMO — quién hace cada paso y pedidos listos para copiar

## Objetivo

Reparto del despliegue de la 3.5 en DEMO entre **Rodolfo** (todo lo de los agentes en `mcp-demo`) y **Pablo** (Tools,
en `vm-demo-trazalog`), con el orden, los pases de un lado al otro y un pedido listo para copiar por tarea: los de
Rodolfo para una sesión de **Claude Code**, los de Pablo para **DeepSeek**. Se lee el día anterior y se usa durante la
ventana. **No** repite los comandos: el qué y el cómo de cada paso están en
[`despliegue-v3.5-agentes-demo-prod.md`](despliegue-v3.5-agentes-demo-prod.md), que es la única fuente. Tampoco cubre
PRODUCCIÓN.

**Metadata**

- Decisión del PM del 2026-12-28. Los números de paso (4.x, 5.x) son los del procedimiento.
- 🔎 = supuesto de quien escribió esto, sin confirmar.
- Las contraseñas, claves y secretos **nunca** se pegan en un chat con una IA ni se escriben en el repositorio. Se pasan
  por el gestor de contraseñas del equipo y se escriben a mano en el archivo que diga el paso.

---

## 1. Quién hace qué

| Paso | Qué | Quién | Dónde |
|---|---|---|---|
| 4.1 | Acceso al dominio, contraseñas de las bases de DEMO | Rodolfo | Panel del dominio, gestor de contraseñas |
| 4.2, 4.3, 4.4, 4.5, 4.7 | Controles que solo leen (4.5 con VPN contra desarrollo) | Pablo | `vm-demo-trazalog` |
| 4.6 | Etiquetar `develop` como `v3.5` | ✅ Hecho el 2026-12-28 | Terminal local |
| 5.2.1, puntos 1 a 4 | Copia del disco de `mcp-trazalog`, crear `mcp-demo` y el cortafuegos | Rodolfo | Cloud Shell |
| 5.2.1, punto 6 (la parte de `vm-demo-trazalog`) | Que PostgreSQL y MariaDB de DEMO acepten a `mcp-demo` | ✅ No hizo falta: ya lo aceptan (probado el 2026-12-28) | `vm-demo-trazalog` |
| 5.2.1 (resto) a 5.2.7 | Armar `mcp-demo`: paquete apuntado a DEMO, dominio y emisor, base de los agentes, motor | ✅ Hecho el 2026-12-28 (Rodolfo) | `mcp-demo` |
| 5.3 a 5.7 | Fotos y respaldos, bases de Tools y AssetPlanner, código de Tools y WSO2, ingreso por Administración | Pablo | `vm-demo-trazalog` y Cloud Shell |
| 5.8 | Puerta de entrada de DEMO | ✅ Publicada el 2026-12-29 con 41 herramientas. Falta probarla con una credencial de Administración, después del pase 3 (Rodolfo) | `mcp-demo` |
| 5.9 | Que lo de siempre ande, con los agentes apagados, y sus pruebas contra DEMO | Pablo | Navegador y DocTest |
| 5.10, puntos 1 a 4 y 6 | Interruptor del agente (opción de menú escondida), asignarlo, plan de Kuntur, roles de Conocimiento | Pablo | Base de Tools de DEMO |
| 5.10, punto 5 | Probar Quirqui y Kuntur | Rodolfo | Navegador |
| 5.11, punto 1 y 3 | Clave de cifrado y tareas programadas del motor | Rodolfo | `mcp-demo` |
| 5.11, punto 2 | Alta del cliente de máquina por empresa | Pablo da el alta; Rodolfo la carga en el motor | `vm-demo-trazalog`, después `mcp-demo` |
| 5.12-A, puntos 1, 2 y 4 | Publicar `toolsNTFAPI`, conectar el motor y probar | Rodolfo | `mcp-demo` |
| 5.12-A, punto 3 | Quién recibe los avisos (`ntf.suscripcion`) | Pablo | Base de Tools de DEMO |
| 5.12-B, controles en `vm-demo-trazalog`, B2 y B6 | Conector de Firebase en el EI de DEMO y el Streaming Integrator viejo de DEMO, si existe | Pablo | `vm-demo-trazalog` |
| 5.12-B, controles en `mcp-demo`, B3 a B5 | Streaming Integrator nuevo y sus dos apps | Rodolfo | `mcp-demo` |
| 5.12-B, B7 | Probar con un celular | Los dos | Celular y `vm-demo-trazalog` |
| 5.13 | Cerrar el ensayo y corregir el procedimiento | Los dos | — |

**El interruptor del agente (decisión del PM del 2026-12-28):** el panel de Quirqui y Kuntur aparece solo si el menú
del usuario tiene la opción `agente_minero` (`application/views/layout/Admin.php`). Se sigue usando **solo como
interruptor**: el panel la esconde del menú, así que el usuario ve el botón redondo y ningún ítem nuevo. Lo da de alta
Pablo, en 5.10.

## 2. El orden y los pases

```mermaid
flowchart TD
  R0["Rodolfo · día anterior<br/>4.1 y 5.2: mcp-demo armado"] -->|"pase 1: dirección interna de mcp-demo"| P0["Pablo · día anterior<br/>4.2 a 4.7 y permisos de las bases"]
  P0 -->|"pase 2: dirección de Tools y número de la empresa de Trazalog"| R0
  P0 --> P1["Pablo · ventana<br/>5.3 a 5.7"]
  P1 -->|"pase 3: Administración ya emite credenciales"| R1["Rodolfo · 5.8<br/>puerta de entrada"]
  P1 --> P2["Pablo · 5.9<br/>lo de siempre"]
  P2 -->|"rojo"| V["Pablo vuelve atrás<br/>(sección 8)"]
  P2 -->|"pase 4: verde"| P3["Pablo · 5.10<br/>interruptor y roles"]
  R1 --> R2
  P3 -->|"pase 5: interruptor asignado"| R2["Rodolfo · 5.10 punto 5<br/>probar agentes"]
  R2 --> R3["Rodolfo y Pablo · 5.11 y 5.12"]
```

| Pase | De | A | Qué se pasa | Por dónde |
|---|---|---|---|---|
| 1 | Rodolfo | Pablo | Dirección interna de `mcp-demo`, puerto del motor (8098) y `Consumer Key` para `JWT_AZP` (5.6) | Chat |
| 2 | Pablo | Rodolfo | ✅ Ya no hace falta: se obtuvo el 2026-12-28 | — |
| 3 | Pablo | Rodolfo | Que 5.4 y 5.6 terminaron y el `curl` de Administración del paso 5.6 dio bien | Chat |
| 4 | Pablo | Rodolfo | Que 5.9 dio verde | Chat |
| 5 | Pablo | Rodolfo | Que el interruptor está asignado a la empresa de Trazalog y a la de prueba | Chat |
| 6 | Pablo | Rodolfo | `client_id` y secreto de cada cliente de máquina (5.11) | **Gestor de contraseñas**, nunca por chat |

## 3. Pedidos de Rodolfo — sesión de Claude Code

**Antes de la primera tarea**, en `mcp-demo` (SSH), dejar el repositorio en la versión del despliegue:
`cd ~/git/traz-tools && git fetch --tags origin && git checkout v3.5`. Abrir Claude Code parado en
`~/git/traz-tools`.

Los pasos 5.2.1, puntos 1 a 4, no corren en `mcp-demo`, porque todavía no existe: van en Cloud Shell (tarea R0).

Este bloque va **al principio de cada pedido**:

```text
Vas a ejecutar conmigo una parte del despliegue de la 3.5 en DEMO. La fuente es
doc/despliegue/despliegue-v3.5-agentes-demo-prod.md, en la rama develop (lo que se despliega es la etiqueta v3.5): leé completa la sección que te
indico, y la 8 (vuelta atrás) para saber cómo deshacer.
Reglas:
- Ejecutá vos lo que solo lee. Antes de cada comando que cambie algo (instalar, editar, copiar, reiniciar, crear),
  mostrámelo con una línea de qué hace y esperá mi OK.
- Las contraseñas y claves no me las pidas por el chat: cuando un paso las necesite, decime en qué archivo y en qué
  línea van y las escribo yo.
- Lo marcado con 🔎 es un supuesto: verificalo antes de usarlo.
- Si algo no da lo que el documento espera, pará y mostrame la salida completa. No improvises otro camino.
- No toques vm-demo-trazalog: esos pasos son de Pablo.
- Al terminar, anotá en una lista lo que salió distinto del documento y cuánto tardó cada paso.
```

**R0 — Crear `mcp-demo` (día anterior, Cloud Shell).** Sesión de Claude Code en Cloud Shell, con una copia de
`traz-tools` en la etiqueta.

```text
<bloque común>
Tarea: sección 5.2.1, puntos 1 a 4 (datos de mcp-trazalog, copia del disco, crear mcp-demo y cortafuegos). Ojo: el
punto 2 corta el conector de Claude.ai unos minutos; avisame antes de parar el servicio. Al final dame la dirección
interna y la pública de mcp-demo. El registro del dominio del punto 7 lo creo yo en el panel.
```

**R1 — Apuntar `mcp-demo` a DEMO (día anterior).**

```text
<bloque común>
Tarea: sección 5.2.1, puntos 5, 6 y 7 (parar el integrador, apuntar el paquete a DEMO, dominio y emisor). Del punto 6
hacé solo lo de mcp-demo: los permisos de las bases en vm-demo-trazalog los da Pablo, y la prueba de puertos tiene que
dar ABIERTO recién cuando él termine. Para el punto 7, el emisor es la dirección de Tools de DEMO que me pasa Pablo más
traz-comp-adm/oauth (decisión D11): pedímela antes de editar.
```

**R2 — Base de los agentes y motor (día anterior).**

```text
<bloque común>
Tarea: secciones 5.2.2 a 5.2.7 (Python y git, código, base de los agentes, motor, su configuración y su servicio). En
la configuración del motor (5.2.6), AGENTE_EMPRESA_TRAZALOG es el número de la empresa interna de Trazalog en DEMO: 9000. Dejá vacías las
tres variables que el documento dice que van vacías. Al final, el control de salud del 5.2.7 tiene que dar 200.
```

**R3 — Puerta de entrada de DEMO (ventana, después del pase 3).**

```text
<bloque común>
Tarea: solo la verificación de la sección 5.8: el paquete ya está instalado y publicado. Pablo ya me confirmó
que Administración emite credenciales en DEMO. Para la verificación, el permiso lo emite Administración de DEMO, no
Dnato. Si da 401 por firma, mirá la nota 🔎 de 5.2.1 punto 7. Si da 401 al pedir las membresías de Bonita, es el
hallazgo de la sección 9: pará y avisame.
```

**R4 — Probar los agentes (después del pase 5).**

```text
<bloque común>
Tarea: sección 5.10, punto 5. Yo pruebo en el navegador; vos mirá desde mcp-demo los registros del motor
(journalctl -u agente) mientras pregunto, y si el panel dice «no disponible», ayudame a leer la salud del agente.
Contame cualquier error aunque la respuesta haya salido bien.
```

**R5 — Permisos de máquina y tareas programadas.**

```text
<bloque común>
Tarea: sección 5.11, puntos 1 y 3, y la segunda mitad del 2 (cargar en el motor cada cliente de máquina que dio de alta
Pablo; el secreto lo tipeo yo cuando el comando lo pida). AGENTE_DNATO_TOKEN_URL es el emisor de Administración de
DEMO más /token. La clave de cifrado la guardo yo en el gestor de contraseñas: no la muestres de nuevo después de
generarla.
```

**R6 — Avisos de los agentes.**

```text
<bloque común>
Tarea: sección 5.12-A, puntos 1, 2 y 4, y de 5.12-B los controles previos de mcp-demo, B3, B4 y B5. Los suscriptos
(5.12-A punto 3), el conector de Firebase (B2) y el Streaming Integrator viejo de DEMO (B6) los hace Pablo. B5 y B6 van
en el mismo momento: antes de copiar las dos apps, avisame para coordinar con Pablo. Para B4 punto 1, los usuarios
si_avisos y si_puente y sus contraseñas: si no existen en las bases de DEMO, pará y avisame.
```

## 4. Pedidos de Pablo — DeepSeek

DeepSeek **no** entra a los servidores: guía, revisa y controla. Pablo ejecuta cada comando en el servidor y le pega la
salida. DeepSeek trabaja con la copia local de `traz-tools` en `develop`, para leer el procedimiento: lo que se despliega es la etiqueta `v3.5`.

Este bloque va **al principio de cada pedido**:

```text
Leé y seguí doc/metodologia/REGLAS-PARA-AGENTES.md. Vas a acompañarme en una parte del despliegue de la 3.5 en DEMO.
La fuente es doc/despliegue/despliegue-v3.5-agentes-demo-prod.md, en la rama develop (lo que se despliega es la etiqueta v3.5), y el reparto está en
doc/despliegue/despliegue-v3.5-demo-reparto-y-pedidos.md. Leé completa la sección que te indico, y la 8 (vuelta atrás).
Reglas:
- Vos no entrás al servidor: yo ejecuto y te pego la salida. Dame los comandos de a uno, cada uno con la línea de qué
  hace y qué tiene que dar. No inventes salidas ni des un paso por bueno sin verla.
- Copiá los comandos del documento tal cual. Si hace falta cambiar algo, decime qué y por qué.
- Antes de cada comando que cambie algo, recordame si tiene vuelta atrás y cuál es.
- Las contraseñas no las quiero en el chat: decime en qué archivo y línea van y las escribo yo.
- Si una salida no da lo esperado, pará y explicame qué significa. No sigas con el paso siguiente.
- No toques nada de mcp-demo: es de Rodolfo.
- Al terminar, armá la lista de lo que salió distinto del documento y cuánto tardó cada paso.
```

**P0 — Controles y permisos (día anterior).**

```text
<bloque común>
Tarea: los controles 4.2, 4.3, 4.4, 4.5 y 4.7, que solo leen (4.5 va con VPN contra la base de desarrollo, para
copiar la fila del interruptor del agente). Los permisos de las bases para mcp-demo ya están: no se tocan. Sumá un
control: que vm-demo-trazalog pueda bajar de GitHub el módulo traz-comp-adm, que es un repositorio privado (git
ls-remote contra su dirección de .gitmodules, con el usuario que corre deploytools.sh). Al final armá el resumen para
Rodolfo: si los controles dieron lo esperado.
```

**P1 — Etiquetar la versión.** ✅ Hecho el 2026-12-28: no se corre.

```text
<bloque común>
Tarea: sección 4.6. Antes de etiquetar, confirmá conmigo que Rodolfo dio el OK a develop y mostrame el último commit
de origin/develop.
```

**P2 — La ventana: respaldos, bases y código.**

```text
<bloque común>
Tarea: secciones 5.3, 5.4, 5.5, 5.6 y 5.7, en ese orden. En 5.4 los 23 scripts de Administración van con su
procedimiento (doc/v3/administracion/REQ-016-orden-ejecucion.md), y el paso 20 ya está aprobado (D5). En 5.6, la
configuración a mano va DESPUÉS de deploytools.sh, nunca antes. La dirección del motor, su puerto (8098) y el valor de
JWT_AZP son los que me pasó Rodolfo.
Dnato no se despliega (D11). Cuando termine el curl de Administración de 5.6 con el issuer correcto, armame el aviso
para Rodolfo (pase 3).
```

**P3 — Verificar lo de siempre.**

```text
<bloque común>
Tarea: sección 5.9, con los agentes todavía apagados. Las pruebas automáticas van contra DEMO, desde doctest/
(npm run doctest -- casi-full --entorno demo la primera vez). Si algo falla, primero comparamos contra lo que andaba
antes (regla de CLAUDE.md): el sospechoso es el cambio. Si no se resuelve en la ventana, guiame en la vuelta atrás de la
sección 8. Si todo da verde, armame el aviso para Rodolfo (pase 4).
```

**P4 — Interruptor del agente y roles.**

```text
<bloque común>
Tarea: sección 5.10, puntos 1, 2, 3, 4 y 6. La opción de menú es solo el interruptor del panel: el usuario no la ve en
el menú. Primero la empresa interna de Trazalog, después la de prueba. El punto 4 toca núcleo: antes de correrlo,
confirmá conmigo que Rodolfo dio el OK. El punto 5 lo prueba Rodolfo. Al terminar, armame el aviso para Rodolfo
(pase 5).
```

**P5 — Clientes de máquina.**

```text
<bloque común>
Tarea: sección 5.11, punto 2, solo la primera mitad: dar de alta un cliente de máquina por empresa prendida, desde
/var/www/html/traz-tools. El comando imprime el secreto una sola vez: no lo pegues en el chat. Lo guardo yo en el gestor
de contraseñas, junto con el client_id, para Rodolfo (pase 6).
```

**P6 — Avisos y conector de Firebase.**

```text
<bloque común>
Tarea: sección 5.12-A punto 3 (suscriptos de la empresa de prueba), y de 5.12-B los controles previos de
vm-demo-trazalog, B2 (conector de Firebase en el EI de DEMO) y B6 (el Streaming Integrator viejo de DEMO, si existe).
B6 va en el mismo momento que B5 de Rodolfo: avisame antes, para coordinar con él. B2 caso «no está» reinicia el EI y
corta Tools unos minutos: si es ese caso, pará y confirmá conmigo antes de reiniciar. Después, en B7, el aviso de prueba
lo publico yo desde vm-demo-trazalog.
```
