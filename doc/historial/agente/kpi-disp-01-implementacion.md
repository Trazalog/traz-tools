# KPI-DISP-01 — Tablero igual a AssetPlanner: cómo quedó hecho y qué se decidió

## Objetivo

Qué es: el registro de la implementación de KPI-DISP-01 (tablero de Tools con los mismos indicadores y gráficos que el escritorio de AssetPlanner, elegibles por el administrador y armados por la entrevista de Kuntur). Para quién: el PM, que revisa las decisiones tomadas durante la implementación, y Pablo, que revisa el cambio. Cuándo leerlo: antes de aprobar la propuesta y antes de pasar a DEMO o PRODUCCIÓN. Qué NO cubre: el análisis de impacto y las decisiones previas del PM, que están en `analisis-impacto-disponibilidad-unica.md` (propuesta #743).

## 1. Qué se hizo

```mermaid
flowchart LR
  A[Escritorio de AssetPlanner<br/>Kpi.php + MANDataService] -->|misma cuenta, copiada en SQL| B[man_kpi_serie / man_kpi_periodo<br/>base AssetPlanner]
  B --> C[ToolsKPIDataService<br/>/man-serie /man-periodo ...]
  C --> D[Dash.php / Dashs.php]
  D --> E[Tablero de Tools<br/>Chart.js 2.5.0, mismos gráficos]
  F[kpi.tablero_catalogo<br/>kpi.tablero_empresa] --> C
  G[Entrevista de Kuntur] -->|módulos| D
  H[Administrador<br/>«Elegir indicadores»] -->|lista y orden| D
```

| Parte | Archivos |
|---|---|
| Cuenta de AssetPlanner en la base MySQL | `_backend/database/scripts/assetplanner/kpi-tablero-assetplanner.sql` (+ `.rollback.sql`) |
| Galería y elección por empresa (PostgreSQL) | `_backend/database/scripts/versiones/v2.8.1.10/kpi_tablero_indicadores.sql` (+ `.rollback.sql`) |
| Servicios | `ToolsKPIDataService.dbs` (nuevos recursos), `MANDataService.dbs` (disponibilidad del conector de Kuntur) |
| Servidor de Tools | `application/models/Dashs.php`, `application/controllers/Dash.php` |
| Pantalla | `application/views/dashboard/admin_dashboard.php`, `lib/props/dashboard_man.js`, `lib/props/dashboard_kpis.js`, `lib/props/vendor/chartjs-2.5.0/Chart.min.js` |
| Entrevista de Kuntur | `traz-comp-agente/controllers/Agente.php` (`kuntur_confirmar`), `traz-comp-agente/views/panel.php` |

## 2. Decisiones tomadas durante la implementación (para revisión del PM)

1. **La cuenta se copió en SQL, no se llama al PHP de AssetPlanner.** Los procedimientos `man_kpi_serie` y `man_kpi_periodo` copian las consultas de `MANDataService` y la aritmética de `Kpi::disponibilidadKpi` (master v2.9.9), incluidas sus rarezas, para que los números sean **idénticos**: redondeo como PHP, suma de meses como PHP, confiabilidad corrida cuando hay meses sin equipos, MTTF vacío en meses intermedios por equipo, y el rango que no muestra el último mes parcial (hallazgos 1 a 5 del análisis). No se corrigió ninguna: corregirlas haría que Tools y AssetPlanner muestren números distintos.
2. **La meta se filtra por empresa.** AssetPlanner no la filtra (toma metas de otras empresas si coinciden sector y grupo). Tools sí la filtra. Es la única diferencia buscada; en los 5 casos probados da igual.
3. **Rutas `/man-serie`, `/man-periodo`, `/man-ot-tipo`, `/man-equipos-operativos`, `/man-filtros`** (con guion), para no chocar con la ruta existente `/man/{nombre}/...` del mismo servicio.
4. **Conjunto por defecto** (supuesto propio, a confirmar): Mantenimiento → Disponibilidad, MTTR y Mantenimiento por tipo; Almacenes → los 2 de hoy; Herramientas → el de hoy. El resto queda en la galería.
5. **La entrevista no pisa al administrador** (aprobado por el PM): si el administrador ya eligió a mano, la entrevista no cambia nada y Kuntur se lo dice en el chat, invitándolo a «Elegir indicadores».
6. **Solo administradores (o súper usuarios) ven «Elegir indicadores» y pueden guardar.** Se usa la misma regla que el módulo Administración (`Contexto::obtener`). El resto de los usuarios ve el tablero de su empresa sin el botón.
7. **Hay que elegir al menos un indicador** al guardar: un tablero vacío no tiene sentido y no hay forma de volver al conjunto por defecto desde la pantalla (salvo «Marcar los recomendados»).
8. **Respaldo:** si el servicio de la galería no responde, el tablero usa la lista fija de `config/dashboard.php`, como hasta hoy.
9. **Gráficos con Chart.js 2.5.0**, la misma versión que AssetPlanner, copiada al repositorio (licencia MIT). Las opciones de cada gráfico se copiaron del escritorio, incluida la leyenda «undefined» que muestra la Disponibilidad en AssetPlanner. Única diferencia: el gráfico llena su caja (`maintainAspectRatio: false`).
10. **Filtros como el escritorio:** grupo, sector, equipo y fechas, con el atajo «Últimos 30 días». Sin fechas se ven los últimos 12 meses. Para un equipo hay que elegir fechas (en AssetPlanner también).
11. **Versión de base `v2.8.1.10`** para la migración de Tools.
12. **Kuntur sigue vigilando solo la disponibilidad.** MTTR, MTTF, MTBF y confiabilidad siguen sin seguimiento (H-96): las herramientas del conector para MTTR y MTTF usan consultas que también usa AssetPlanner en producción (`Kpis.php`), así que no se tocaron. Riesgo anotado: si se le pregunta a Kuntur por el MTTR, puede dar un número distinto al del gráfico.
14. **Cada parámetro se usa una sola vez en las consultas de los servicios** (tabla derivada `param`), porque el integrador de producción (EI 6.5) rechaza las que lo repiten. Lo detectó la comprobación automática de la #745; se verificó en desarrollo que las 4 consultas cambiadas devuelven exactamente lo mismo que antes (empresas 8, 1 y 6).
13. **Las filas `get*` viejas de la caché de AssetPlanner** quedan habilitadas pero ya no las usa el tablero; `getDisponibilidad` pasa a deshabilitada y la reemplaza `man_disponibilidad`.

## 3. Cómo se probó (2026-12-21, base de desarrollo)

| Prueba | Resultado |
|---|---|
| Serie mes a mes contra una copia fiel del PHP de AssetPlanner (4 empresas, sectores, grupos, equipos, 7 rangos, 3 fechas de «hoy») | 150 de 150 iguales |
| Línea de meta | 5 de 5 iguales |
| Filas de la caché (mes cerrado, mes en curso, mes futuro) | iguales a la serie |
| Servicios nuevos en el integrador de prueba (puerto 8301) | todos responden; disponibilidad marzo 2024 empresa 8 = 51,13 por los dos caminos |
| Galería: por defecto, entrevista, elección del administrador, entrevista posterior (-1), lista vacía | correctos |
| Pantalla en un banco de prueba con el controlador y el modelo reales (sesión simulada): los 7 gráficos, filtros, galería, guardar, no administrador (403), sin sesión (401), empresa sin AssetPlanner | correctos |

| **Dentro de Tools** (servidor web propio en el puerto 8480, sin tocar el del PM; ingreso real por Dnato con el administrador de prueba de la empresa 191) | el Tablero muestra el conjunto por defecto según sus módulos (Mantenimiento y Almacenes), los filtros, «Elegir indicadores» y los gráficos |
| Integrador de prueba apagado, dentro de Tools | **Se encontró un error y se corrigió:** la librería de llamadas (`REST.php`) corta la página cuando el integrador no responde, y el Tablero daba error 500. Ahora `Dashs.php` convierte ese corte en una excepción y el Tablero usa la lista fija de respaldo. No se tocó `REST.php` porque la usa todo Tools |
| Velocidad de la serie de 12 meses (empresa 8, la de más equipos en desarrollo: 107; empresa 6: 956 órdenes) | 1,2 a 1,3 segundos, incluida la conexión |

**No probado todavía, y por qué:**
- **Los números de Tierra Capayán:** la empresa no está en la base de desarrollo, solo en producción, y no se entra a producción sin aprobación del PM. Se hace en el paso 5 de la sección 4.
- **DEMO y PRODUCCIÓN:** es un cambio del núcleo. Lo instala el PM después de aprobar la propuesta (sección 4).

## 4. Para pasar a DEMO o PRODUCCIÓN

1. Base de AssetPlanner (MySQL): correr `kpi-tablero-assetplanner.sql`.
2. Base de Tools (PostgreSQL): correr `v2.8.1.10/kpi_tablero_indicadores.sql`.
3. Integrador: desplegar el `.car` con `ToolsKPIDataService` y `MANDataService` nuevos.
4. Tools: desplegar la rama.
5. Comparar a mano, con un usuario de Tierra Capayán, el tablero de Tools contra el escritorio de AssetPlanner con los mismos filtros.

## 5. Ver el tablero dentro de Tools en la máquina local (para el PM)

La copia `traz-tools-agente` (rama `feat/KPI-DISP-01-tablero`) ya tiene los submódulos bajados y, **solo en esta máquina**, una línea en su `.htaccess` que apunta el tablero al integrador de prueba (puerto 8301), que es el que tiene los servicios nuevos. Esa línea no se sube al repositorio (está marcada para que git no la vea). El integrador compartido de desarrollo (8280) no tiene los servicios nuevos hasta que se apruebe desplegarlos.

1. **Terminal local:** prender el servidor web (pide tu clave):
   ```
   sudo /opt/lampp/lampp start
   ```
2. **Terminal local, con la VPN prendida:** prender el integrador de prueba con los servicios de esta rama y el motor de los agentes (queda en primer plano; se corta con Ctrl + C):
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agente && \
     scripts/dev/agentes-prueba/levantar.sh
   ```
   Tiene que decir **✅ Integrador de prueba en el puerto 8301**. La primera vez tarda hasta 4 minutos.
3. **Navegador:** entrar a Tools como siempre (con un usuario administrador de una empresa vinculada a AssetPlanner, por ejemplo la de prueba de los agentes) y, ya adentro, escribir en la barra de direcciones `http://traz-comp.local/traz-v35/traz-tools-agente/` y Enter.
4. **En el Tablero, mirar:**
   - Las cajas de Mantenimiento (Disponibilidad, MTTR, Mantenimiento por tipo) con la barra de filtros arriba.
   - El botón **«Elegir indicadores»**: agregar MTBF, MTTF, confiabilidad y equipos operativos, y Guardar.
   - Abrir el escritorio de AssetPlanner con la misma empresa y los mismos filtros, y comparar número por número («Ver detalle» en cada caja muestra la tabla mes a mes).
5. **Al terminar, en la terminal local:** Ctrl + C en la del paso 2, y después:
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agente && \
     scripts/dev/agentes-prueba/levantar.sh parar
   ```
