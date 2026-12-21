# Análisis de impacto — Una sola cuenta de disponibilidad, con período (KPI-DISP-01)

## Objetivo

Qué es: el análisis de impacto **obligatorio** antes de corregir el indicador «Disponibilidad de equipos», que hoy se calcula de tres maneras. Para quién: el PM, que lo aprueba; Pablo, que revisa lo que toca el Tablero y Mantenimiento; y quien lo implemente. Cuándo leerlo: antes de tocar `kpi_queries_a_cachear`, `ToolsKPIDataService`, `MANDataService` o las metas de Kuntur. Qué NO cubre: si el criterio de AssetPlanner es el mejor para la industria; eso está en [`kpis-consultas-a-ingenieria.md`](../../mantenimiento/kpis-consultas-a-ingenieria.md).

**Estado:** 🔴 para aprobar. No se cambió código ni datos. **Fecha:** 2026-12-21.
**Decisión del PM (2026-12-21):** la cuenta oficial es la de AssetPlanner (`Kpi.php::disponibilidadKpi`). Tiene que ser la misma en todos lados, con las mismas fuentes y reglas; lo que cambia es el período. Responde a H27 de [`HALLAZGOS-POST-MIGRACION.md`](../../migracion/HALLAZGOS-POST-MIGRACION.md).

---

## 1. Dónde vive la fórmula

**En una tabla, no en el código de Tools:** `kpi_queries_a_cachear`, en la base de AssetPlanner (MariaDB). Cada fila tiene el nombre del indicador y el texto de su consulta. El evento `kpi_correr_cache` llama cada 10 minutos al procedimiento `kpi_calcular_queries_cacheados`, que ejecuta cada consulta por empresa y por mes y guarda el resultado en `kpi_cache`. El Tablero solo lee ese resultado.

La excepción es el escritorio de AssetPlanner: ahí la cuenta final está en PHP, con datos que pide a `MANDataService`.

Los indicadores de Almacenes y Pañol usan un mecanismo parecido, pero aparte: `kpi.definiciones`, en PostgreSQL. No se toca.

## 2. Las cuentas que hay hoy

| Dónde se ve | Qué cuenta usa | ¿Es la oficial? |
|---|---|---|
| Escritorio de AssetPlanner | `disponibilidadKpi()` | ✅ |
| Tablero de Tools | Fila `getDisponibilidad` (#538), réplica de `calcularDisponibilidad()`, la que el escritorio de AssetPlanner tiene comentada como «disponibilidad anterior» | ❌ |
| Kuntur, Quirqui y el conector (`man_get_kpi_disponibilidad`) | `getKPIDisponibiidadPorFecha`, en `MANDataService` | ❌ |
| «Rep Equipo» (AssetPlanner y Mantenimiento en Tools) | `calcularDisponibilidad()`, por equipo | ❌ (ver sección 6) |

**La cuenta oficial:** (horas laborales × equipos − horas en reparación) ÷ (horas laborales × equipos) × 100.

- El equipo para cuando una lectura queda en `RE`, `IN` o `A`, y vuelve con la lectura siguiente en `AC`, `RE`, `AN` o `IN`. Si no hay siguiente, sigue parado hasta ahora.
- Horas laborales: lunes a sábado, de 6 a 14, sin feriados (`count_labourdays`).
- Equipos: los no anulados cuya primera lectura es anterior al fin del período. Un equipo cuya primera lectura tiene fecha vacía (`0000-00-00`) no se cuenta.

## 3. Lo que se comprobó

Base de desarrollo, solo lectura:

- **La cuenta oficial entra en una sola consulta** compatible con la tabla (anexo). Se comparó con las tres consultas originales de `MANDataService`: **60 de 60 casos iguales** (4 empresas; 12 meses y 3 rangos sueltos, uno de ellos «últimos 30 días»).
- **Mes en curso:** el procedimiento pasa el último día del mes, así que cuenta como disponibles días que no llegaron. En diciembre de 2026, la empresa 6 da 83,33 % en vez de 75 %. AssetPlanner corta en la fecha de hoy. La consulta propuesta también: 4 de 4 iguales. **Los otros cuatro indicadores de Mantenimiento tienen este mismo defecto.**

Diferencia entre las cuentas (empresa 6):

| Mes | Oficial | Tablero de Tools |
|---|---|---|
| 2023-06 | 93,03 | 15,11 |
| 2023-09 | 71,79 | 35,06 |
| 2024-03 | 66,65 | 39,99 |
| 2024-05 | 66,67 | 44,44 |

**No comprobado:**

- El número de Tierra Capayán: no está en desarrollo.
- Que el cliente haya validado la cuenta: lo informa el PM, no se encontró documento.
- La velocidad con datos reales. En las pruebas se leyó `historial_lecturas`; la definitiva lee la copia en memoria `historial_lecturas_mem`, que en desarrollo está vacía porque el programador de eventos está apagado.
- Qué contiene la tabla en producción y en DEMO. Hay que leerla antes de instalar.

## 4. Qué se propone

### Parte A — Corregir la fórmula del Tablero

1. Fila nueva `man_disponibilidad` en `kpi_queries_a_cachear`, con la cuenta oficial. La fila `getDisponibilidad` se **deshabilita, no se borra**.
2. `config/dashboard.php`: la caja pasa a leer `man_disponibilidad`, el mismo nombre que ya usan las metas.
3. Los otros cuatro indicadores: cortar el mes en curso en la fecha de hoy.

### Parte B — Elegir el período

1. Procedimiento nuevo `kpi_valor_periodo(nombre, empresa, desde, hasta)` en la base de AssetPlanner: toma la consulta **de la misma tabla** y la ejecuta con esas fechas. Así la fórmula queda escrita una sola vez. Solo acepta filas habilitadas, y no modifica el procedimiento actual.
2. `ToolsKPIDataService`: recurso nuevo con desde y hasta. El actual no cambia.
3. Tablero: selector con «Últimos 30 días», «Este mes», «Últimos 12 meses» y fechas a elección. La empresa sale siempre de la sesión.
4. El período se calcula **entero**, no como promedio de porcentajes mensuales. Eso resuelve H29: hoy los meses vacíos entran como 0 y bajan el valor.
5. Los otros cuatro indicadores hoy se arman con resultados mensuales ya guardados. Para aceptar cualquier período hay que reescribir sus consultas y compararlas igual que esta.

### Parte C — Kuntur, Quirqui y el conector

1. `man_get_kpi_disponibilidad` pasa a la cuenta oficial. Mantiene nombre, parámetros y formato de respuesta. La variante por equipo usa las consultas por equipo que AssetPlanner ya tiene.
2. Cada meta guarda su período: columna nueva `periodo_dias` en `kpi.objetivos`, con 30 por defecto, que es lo que Kuntur mide hoy.
3. Kuntur vigila los cinco indicadores de Mantenimiento cuando tienen meta (H-96). Un indicador nuevo entra solo si figura en la lista de indicadores con meta posible.

## 5. Qué se toca y qué riesgo tiene

| Pieza | Cambio | Riesgo |
|---|---|---|
| `kpi_queries_a_cachear` (AssetPlanner) | Una fila nueva, una deshabilitada, cuatro corregidas | 🟡 Si una consulta devuelve vacío, el procedimiento frena **todos** los indicadores (H28). La propuesta nunca devuelve vacío |
| `kpi_valor_periodo` (AssetPlanner) | Procedimiento nuevo | 🟡 Calcula en el momento: hay que medirlo en DEMO |
| `ToolsKPIDataService.dbs` | Recurso nuevo | 🟢 |
| `MANDataService.dbs` | Cambia la consulta detrás de `man_get_kpi_disponibilidad` | 🔴 Lo comparten AssetPlanner y el conector. El relevamiento previo no encontró pantallas que usen esa consulta; se vuelve a verificar antes de tocarla |
| `Dash.php`, `Dashs.php`, `dashboard.php`, `dashboard_kpis.js` | Período y nombre del indicador | 🟡 Núcleo: lo revisa Pablo |
| `kpi.objetivos` (PostgreSQL) | Columna con valor por defecto | 🟢 Las metas actuales siguen igual |
| `agente/metas.py`, `agente/coach.py` | Período e indicadores nuevos | 🟢 |

**Lo que va a notar el cliente:**

- El número del Tablero cambia sin que haya cambiado nada en la planta. En los meses comparados sube mucho. Conviene avisarle antes.
- También cambia lo que responden los agentes y el conector. Una meta de disponibilidad vigente puede pasar de cumplida a no cumplida, o al revés: hay que listar las metas vigentes antes de instalar.

## 6. Qué queda afuera

- **«Rep Equipo»**: es un reporte por equipo que usa la fórmula anterior también en AssetPlanner, y se migró igual a propósito (H30). Queda como única pantalla con otra cuenta; se propone decidirlo aparte.
- **Horario de 6 a 14 fijo para todos**: es parte de la cuenta oficial. Hacerlo configurable por empresa sería otra tarea.
- **AssetPlanner**: su pantalla no se toca.

## 7. Orden, pruebas y vuelta atrás

1. Rama aparte desde `develop`, **después de unir la #742**. Un cambio por parte, una sola propuesta.
2. Pruebas: comparación contra las consultas originales (los 60 casos, el mes en curso y los otros cuatro indicadores); motor de agentes completo; `MAN-UC-042` y las pruebas del conector; Tablero en pantalla con y sin datos; aislamiento entre dos empresas.
3. DEMO: guardar una copia de la tabla, instalar, medir el tiempo de respuesta y comparar el número con el escritorio de AssetPlanner.
4. Producción: solo si en DEMO coinciden. Comparar el número de Tierra Capayán en las dos pantallas.

**Orden de instalación:** base de AssetPlanner → `kpi.objetivos` → servicios de WSO2 → Tools → motor.
**Vuelta atrás:** habilitar `getDisponibilidad`, deshabilitar `man_disponibilidad`, restaurar las cuatro consultas desde la copia, borrar `kpi_valor_periodo` y volver a la versión anterior de servicios y Tools. La columna nueva puede quedar.

## 8. Qué tiene que decidir el PM

| # | Pregunta | Recomendación |
|---|---|---|
| 1 | ¿Se aprueban las partes A, B y C? | Sí, las tres juntas: si se corrige solo el Tablero, Kuntur seguiría dando otro número |
| 2 | ¿Qué período muestra el Tablero al abrir? | Últimos 30 días, el mismo que mira Kuntur |
| 3 | ¿«Rep Equipo» pasa también a la cuenta oficial? | Ahora no; verlo con Pablo |

---

## Anexo — La consulta propuesta

Recibe los mismos cinco datos, en el mismo orden, que las demás filas `MENSUAL`: desde, hasta, desde, hasta, empresa.

```sql
SELECT IFNULL(IF(t.equipos=0 OR t.lab=0,0,ROUND((t.lab*t.equipos-t.rep)/(t.lab*t.equipos)*100,2)),0) AS valor FROM (
 SELECT count_labourdays(CAST(CONCAT(p.fi,' 00:00:00') AS DATETIME),CAST(CONCAT(p.ff,' 23:59:59') AS DATETIME)) lab,
 (SELECT COUNT(*) FROM equipos e WHERE e.id_empresa=p.emp AND e.estado<>'AN' AND (SELECT IF(MIN(h.fecha),DATE(MIN(h.fecha)),NULL) FROM historial_lecturas_mem h WHERE h.id_equipo=e.id_equipo)<=p.ff) equipos,
 (SELECT IFNULL(SUM(ROUND(count_labourdays(GREATEST(r.fecha,CAST(CONCAT(p.fi,' 00:00:00') AS DATETIME)),LEAST(IFNULL((SELECT MIN(r2.fecha) FROM historial_lecturas_mem r2 WHERE r2.id_equipo=r.id_equipo AND r2.fecha>r.fecha AND r2.estado IN ('AC','RE','AN','IN')),NOW()),CAST(CONCAT(p.ff,' 23:59:59') AS DATETIME))),2)),0)
  FROM historial_lecturas_mem r JOIN equipos e ON e.id_equipo=r.id_equipo WHERE e.id_empresa=p.emp AND r.estado IN ('RE','A','IN') AND r.fecha<=CONCAT(p.ff,' 23:59:59')
  AND IFNULL((SELECT MIN(r3.fecha) FROM historial_lecturas_mem r3 WHERE r3.id_equipo=r.id_equipo AND r3.fecha>r.fecha AND r3.estado IN ('AC','RE','AN','IN')),NOW())>=CONCAT(p.fi,' 00:00:00')) rep
 FROM (SELECT ? fi,LEAST(?,CURDATE()) ff,? fi2,? ff2,? emp) p) t
```
