-- ============================================================================
-- AssetPlanner (MariaDB) — Los indicadores del escritorio de AssetPlanner, idénticos, para el Tablero
-- de Tools, Kuntur y el conector (KPI-DISP-01).
--
-- Análisis de impacto: doc/historial/agente/analisis-impacto-disponibilidad-unica.md
-- Decisión del PM (2026-12-21): Tierra Capayán tiene que ver en Tools el mismo número y el mismo
-- gráfico que en el escritorio de AssetPlanner (otrabajos/dashOriginal.php → Kpi::disponibilidadKpi).
--
-- Cómo se logra "idéntico por construcción":
--   * man_kpi_tiempo_total, man_kpi_tiempo_reparacion(_equipo), man_kpi_fallas(_equipo),
--     man_kpi_cant_equipos y man_kpi_fecha_alta_equipo son COPIA TEXTUAL de las consultas de
--     MANDataService que llama el escritorio (solo cambian los :parametros por argumentos).
--   * man_kpi_serie repite, mes a mes, los pasos de Kpi::disponibilidadKpi (rama de 12 meses, rama
--     con fechas y rama por equipo), con sus redondeos (round() de PHP: man_kpi_redondeo).
--   * man_kpi_periodo hace la cuenta de un mes sobre un período cualquiera (Kuntur, conector, caché).
--
-- Particularidades del escritorio que se reproducen tal cual (son de AssetPlanner, no de Tools):
--   1. Con fechas, los meses se recorren sumando meses como PHP: si el día de "hasta" es menor que el
--      de "desde", el último mes no aparece (15/01 → 10/06 muestra de enero a mayo).
--   2. La rama "primer mes" compara solo el número de mes: en rangos de más de 12 meses, el mes que
--      repite el número del primero se calcula desde la fecha "desde" (un período de más de un año).
--   3. En los 12 meses, un mes sin equipos no agrega confiabilidad: esa serie queda corrida hacia los
--      meses más viejos.
--   4. Por equipo, en los meses intermedios sin fallas el MTTF queda vacío (round() con 4 argumentos
--      en PHP 7; supuesto: producción corre PHP 7).
--   5. La meta es el promedio de meta_disponibilidad de los equipos; con sector o grupo 'all' da 0,
--      porque el escritorio filtra id_sector = 'all'. Acá además se filtra por empresa (allá no; en la
--      práctica da lo mismo porque los sectores y grupos son de una sola empresa).
--
-- Comprobado en desarrollo (2026-12-21): 150 de 150 casos iguales contra una copia del PHP que corre
-- las consultas originales (empresas 1, 6, 8 y 52; 12 meses con tres fechas de hoy, 6 rangos, sectores,
-- grupos y 7 equipos) y la meta en 5 combinaciones.
--
-- Se ejecuta CONECTADO A LA BASE DE ASSETPLANNER (dev: assetv2). Idempotente.
-- Rollback: kpi-tablero-assetplanner.rollback.sql.
-- ============================================================================

DROP FUNCTION IF EXISTS man_kpi_tiempo_total;
DELIMITER $$
CREATE FUNCTION man_kpi_tiempo_total(p_fi VARCHAR(10), p_ff VARCHAR(10)) RETURNS DOUBLE
    READS SQL DATA
-- Copia textual de MANDataService.getTiempoTotal (la consulta que usa el escritorio de AssetPlanner).
RETURN (SELECT 
    count_labourdays(
        STR_TO_DATE(CONCAT(p_fi, ' 00:00:00'), '%Y-%m-%d %H:%i:%s'),
        STR_TO_DATE(CONCAT(p_ff, ' 23:59:59'), '%Y-%m-%d %H:%i:%s')
    ) as tiempo_total
)$$
DELIMITER ;

DROP FUNCTION IF EXISTS man_kpi_tiempo_reparacion;
DELIMITER $$
CREATE FUNCTION man_kpi_tiempo_reparacion(p_fi VARCHAR(10), p_ff VARCHAR(10), p_emp VARCHAR(20), p_sector VARCHAR(20), p_grupo VARCHAR(20)) RETURNS DOUBLE
    READS SQL DATA
-- Copia textual de MANDataService.getTiempoTotalReparacion (la consulta que usa el escritorio de AssetPlanner).
RETURN (SELECT  IFNULL(sum(tiempo_reparac), 0) as tiempo_total_reparacion
FROM(
	select e.id_equipo, histo.tiempo_reparac, histo.fec_ini, histo.fec_fi 
	from equipos e
	inner join(
		SELECT
			reparac.id_equipo,
			reparac.inicio_reparacion fec_ini,
			reparac.fin_reparacion fec_fi,
			ROUND(count_labourdays(cast(reparac.inicio_reparacion as datetime) , cast(reparac.fin_reparacion AS datetime)), 2) as tiempo_reparac,
			param.id_grupo,
			param.id_sector
		FROM
			(
			SELECT
				p_fi fec_inicio,
				p_ff fec_fin,
				p_grupo id_grupo,
		   		p_sector id_sector
    			)
      		param,
			(
			SELECT
				reparaciones.id_equipo ,
				reparaciones.inicio_reparacion,
				reparaciones.fin_reparacion	
			FROM
				(
				SELECT
					id_equipo,
					CASE
						WHEN (fecha_inicio_reparacion < str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s')
						AND fecha_inicio_reparacion > fecha_fin_reparacion
						OR fecha_inicio_reparacion < str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s')) 
				        THEN str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s')
						ELSE fecha_inicio_reparacion
					END AS inicio_reparacion,
					CASE
						WHEN (fecha_fin_reparacion > str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
						AND fecha_inicio_reparacion > fecha_fin_reparacion
						OR fecha_fin_reparacion > str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s'))
				        THEN str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
						ELSE fecha_fin_reparacion
					END AS fin_reparacion
				FROM
					(
					SELECT
						param.fec_fin AS fecha_fin,
						param.fec_inicio AS fecha_inicio,
						id_equipo,
						fecha AS fecha_inicio_reparacion,
						IFNULL(
				           		(SELECT MIN(fecha) 
				            	FROM historial_lecturas_mem AS r2 
				            	WHERE r2.id_equipo = r1.id_equipo 
				            	AND r2.fecha > r1.fecha 
				            	AND (r2.estado = 'AC' or r2.estado = 'RE' or r2.estado= 'AN' or r2.estado= 'IN')
				           		), 
				           		NOW() 
				            ) AS fecha_fin_reparacion
					FROM
						historial_lecturas_mem AS r1,
						(
						SELECT
							p_fi fec_inicio,
							p_ff fec_fin
				    			)
				      		param
					WHERE
						(r1.estado = 'RE' OR r1.estado = 'A' or r1.estado = 'IN') 
						AND r1.fecha <= str_to_date( concat( param.fec_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
				) AS intervalo_reparacion
				WHERE
					(fecha_inicio_reparacion <= str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
						AND fecha_fin_reparacion >= str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s'))
				ORDER BY
					inicio_reparacion) AS reparaciones
      		) reparac) histo
      		on histo.id_equipo = e.id_equipo
      		where e.id_empresa = cast(p_emp as integer)
      		and CASE
					WHEN (histo.id_sector != 'all')
				        THEN cast(histo.id_sector as integer) = e.id_sector 
				        else 1
				        END
			and CASE
					WHEN (histo.id_grupo != 'all')
				        THEN cast(histo.id_grupo as integer) = e.id_grupo 
				        else 1
				        END
	)tiempo_reparacion
)$$
DELIMITER ;

DROP FUNCTION IF EXISTS man_kpi_tiempo_reparacion_equipo;
DELIMITER $$
CREATE FUNCTION man_kpi_tiempo_reparacion_equipo(p_fi VARCHAR(10), p_ff VARCHAR(10), p_equipo VARCHAR(20)) RETURNS DOUBLE
    READS SQL DATA
-- Copia textual de MANDataService.getTiempoTotalReparacionxEquipo (la consulta que usa el escritorio de AssetPlanner).
RETURN (SELECT IFNULL(sum(tiempo_reparacion.tiempo_reparac), 0) as tiempo_total_reparacion
	FROM(
		SELECT
			reparac.id_equipo,
			reparac.inicio_reparacion fec_ini,
			reparac.fin_reparacion fec_fi,
			ROUND(count_labourdays(cast(reparac.inicio_reparacion as datetime) , cast(reparac.fin_reparacion AS datetime)), 2) as tiempo_reparac
		FROM
			(
			SELECT
				p_fi fec_inicio,
				p_ff fec_fin
    			)
      		param,
			(
			SELECT
				reparaciones.id_equipo ,
				reparaciones.inicio_reparacion,
				reparaciones.fin_reparacion	
			FROM
				(
				SELECT
					id_equipo,
					CASE
						WHEN (fecha_inicio_reparacion < str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s')
						AND fecha_inicio_reparacion > fecha_fin_reparacion
						OR fecha_inicio_reparacion < str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s')) 
				        THEN str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s')
						ELSE fecha_inicio_reparacion
					END AS inicio_reparacion,
					CASE
						WHEN (fecha_fin_reparacion > str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
						AND fecha_inicio_reparacion > fecha_fin_reparacion
						OR fecha_fin_reparacion > str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s'))
				        THEN str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
						ELSE fecha_fin_reparacion
					END AS fin_reparacion
				FROM
					(
					SELECT
						param.fec_fin AS fecha_fin,
						param.fec_inicio AS fecha_inicio,
						id_equipo,
						fecha AS fecha_inicio_reparacion,
						IFNULL(
				           		(SELECT MIN(fecha) 
				            	FROM historial_lecturas_mem AS r2 
				            	WHERE r2.id_equipo = r1.id_equipo 
				            	AND r2.fecha > r1.fecha 
				            	AND (r2.estado = 'AC' or r2.estado = 'RE' or r2.estado= 'AN' or r2.estado= 'IN')
				           		), 
				           		NOW() 
				            ) AS fecha_fin_reparacion
					FROM
						historial_lecturas_mem AS r1,
						(
						SELECT
							p_fi fec_inicio,
							p_ff fec_fin
				    			)
				      		param
					WHERE
						(r1.estado = 'RE' or r1.estado = 'IN')
						AND r1.fecha <= str_to_date( concat( param.fec_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
						AND r1.id_equipo = p_equipo 
				) AS intervalo_reparacion
				WHERE
					(fecha_inicio_reparacion <= str_to_date( concat( fecha_fin , ' 23:59:59') , '%Y-%m-%d %H:%i:%s')
						AND fecha_fin_reparacion >= str_to_date( concat( fecha_inicio, ' 00:00:00') , '%Y-%m-%d %H:%i:%s'))
				ORDER BY
					inicio_reparacion) AS reparaciones
      		) reparac
	)tiempo_reparacion
)$$
DELIMITER ;

DROP FUNCTION IF EXISTS man_kpi_fallas;
DELIMITER $$
CREATE FUNCTION man_kpi_fallas(p_fi VARCHAR(10), p_ff VARCHAR(10), p_emp VARCHAR(20), p_sector VARCHAR(20), p_grupo VARCHAR(20)) RETURNS DOUBLE
    READS SQL DATA
-- Copia textual de MANDataService.getCantidadFallos (la consulta que usa el escritorio de AssetPlanner).
RETURN (select COUNT(his_lec.estado) AS numero_fallos
from (
select h.id_lectura ,
	h.id_equipo,
	h.fecha_inicio, 
	IFNULL(h.fecha_fin, str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')) fecha_fin,
	TIMESTAMPDIFF( MINUTE , h.fecha_inicio, IFNULL(h.fecha_fin,str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')))/24 horas,
	h.estado,
	h.id_empresa,
	h.fec_inicio_usr,
	h.fec_fin_usr
from 
(select param.fec_inicio fec_inicio_usr, param.fec_fin fec_fin_usr,
	hl.id_lectura,
	e.id_equipo,
	hl.fecha fecha_inicio, 
	(select hl2.fecha
	from historial_lecturas_mem hl2
	where hl2.id_equipo = hl.id_equipo
	and hl2.id_lectura > hl.id_lectura
	order by hl2.id_lectura
	limit 1) fecha_fin
	,hl.estado
	,e.id_empresa
from historial_lecturas_mem hl 
	, equipos e
	,(select
            p_fi fec_inicio,
            p_ff fec_fin, 
            p_grupo id_grupo,
		   	p_sector id_sector
    )
      param
where e.id_equipo = hl.id_equipo 
and CASE
					WHEN (param.id_sector != 'all')
				        THEN cast(param.id_sector as integer) = e.id_sector 
				        else 1
				        END
			and CASE
					WHEN (param.id_grupo != 'all')
				        THEN cast(param.id_grupo as integer) = e.id_grupo 
				        else 1
				        END) h) his_lec
where his_lec.id_empresa= p_emp
and his_lec.estado = 'RE'
and (his_lec.fecha_inicio <= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s')
and his_lec.fecha_fin >= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s') and his_lec.fecha_fin >= his_lec.fecha_inicio
or (
	  	(his_lec.fecha_inicio >= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 	and his_lec.fecha_fin <= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')and his_lec.fecha_fin >= his_lec.fecha_inicio) 
	 	or(
	 		his_lec.fecha_inicio <= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 		and( his_lec.fecha_fin <= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')
	 		and his_lec.fecha_inicio >= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')and his_lec.fecha_fin >= his_lec.fecha_inicio) 
	 	)
	 	or(his_lec.fecha_inicio >= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 		and
	 		(
	 		his_lec.fecha_inicio < str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')
	 		and his_lec.fecha_fin >= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')and his_lec.fecha_fin >= his_lec.fecha_inicio
			)
	 	)
	 	or(
	 		his_lec.fecha_inicio <= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 		and( his_lec.fecha_fin <= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')
	 		and his_lec.fecha_fin >= his_lec.fecha_inicio and  his_lec.fecha_fin BETWEEN  str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') and str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')) 
	 	)
	))
)$$
DELIMITER ;

DROP FUNCTION IF EXISTS man_kpi_fallas_equipo;
DELIMITER $$
CREATE FUNCTION man_kpi_fallas_equipo(p_fi VARCHAR(10), p_ff VARCHAR(10), p_emp VARCHAR(20), p_equipo VARCHAR(20)) RETURNS DOUBLE
    READS SQL DATA
-- Copia textual de MANDataService.getCantidadFallosxEquipo (la consulta que usa el escritorio de AssetPlanner).
RETURN (select COUNT(his_lec.estado) AS numero_fallos
from (
select h.id_lectura ,
	h.id_equipo,
	h.fecha_inicio, 
	IFNULL(h.fecha_fin, str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')) fecha_fin,
	TIMESTAMPDIFF( MINUTE , h.fecha_inicio, IFNULL(h.fecha_fin,str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')))/24 horas,
	h.estado,
	h.id_empresa,
	h.fec_inicio_usr,
	h.fec_fin_usr
from 
(select param.fec_inicio fec_inicio_usr, param.fec_fin fec_fin_usr,
	hl.id_lectura,
	e.id_equipo,
	hl.fecha fecha_inicio, 
	(select hl2.fecha
	from historial_lecturas_mem hl2
	where hl2.id_equipo = hl.id_equipo
	and hl2.id_lectura > hl.id_lectura
	order by hl2.id_lectura
	limit 1) fecha_fin
	,hl.estado
	,e.id_empresa
from historial_lecturas_mem hl 
	, equipos e
	,(select
            p_fi fec_inicio,
            p_ff fec_fin
    )
      param
where e.id_equipo = hl.id_equipo) h) his_lec
where his_lec.id_empresa= p_emp
and his_lec.id_equipo= p_equipo
and his_lec.estado = 'RE'
and (his_lec.fecha_inicio <= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s')
and his_lec.fecha_fin >= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s') and his_lec.fecha_fin >= his_lec.fecha_inicio
or (
	  	(his_lec.fecha_inicio >= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 	and his_lec.fecha_fin <= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')and his_lec.fecha_fin >= his_lec.fecha_inicio) 
	 	or(
	 		his_lec.fecha_inicio <= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 		and( his_lec.fecha_fin <= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')
	 		and his_lec.fecha_inicio >= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')and his_lec.fecha_fin >= his_lec.fecha_inicio) 
	 	)
	 	or(his_lec.fecha_inicio >= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 		and
	 		(
	 		his_lec.fecha_inicio < str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')
	 		and his_lec.fecha_fin >= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')and his_lec.fecha_fin >= his_lec.fecha_inicio
			)
	 	)
	 	or(
	 		his_lec.fecha_inicio <= str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') 
	 		and( his_lec.fecha_fin <= str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')
	 		and his_lec.fecha_fin >= his_lec.fecha_inicio and  his_lec.fecha_fin BETWEEN  str_to_date( concat( fec_inicio_usr,' 00:00:00') , '%Y-%m-%d %H:%i:%s') and str_to_date( concat( fec_fin_usr,' 23:59:59') , '%Y-%m-%d %H:%i:%s')) 
	 	)
	))
)$$
DELIMITER ;

DROP FUNCTION IF EXISTS man_kpi_cant_equipos;
DELIMITER $$
CREATE FUNCTION man_kpi_cant_equipos(p_emp VARCHAR(20), p_sector VARCHAR(20), p_grupo VARCHAR(20), p_fi VARCHAR(10), p_ff VARCHAR(10)) RETURNS DOUBLE
    READS SQL DATA
-- Copia textual de MANDataService.getCantEquiposxEmpresaxSectorxGrupo (la consulta que usa el escritorio de AssetPlanner).
RETURN (SELECT COUNT(*) AS cantidad
FROM (
    SELECT e.id_equipo, date(hl.fecha)as fecha
    FROM 
    (select 
    	p_sector id_sector,
    	p_grupo id_grupo
    )param,
    equipos e
    INNER JOIN historial_lecturas_mem hl ON e.id_equipo = hl.id_equipo and e.estado != 'AN'
    WHERE e.id_empresa = p_emp
    and CASE
					WHEN (param.id_sector != 'all')
				        THEN cast(param.id_sector as integer) = e.id_sector 
				        else 1
				        END
			and CASE
					WHEN (param.id_grupo != 'all')
				        THEN cast(param.id_grupo as integer) = e.id_grupo 
				        else 1
				        END
    GROUP BY e.id_equipo
    HAVING MIN(hl.fecha) 
) AS equipos_con_primera_lectura
where (p_fi >= equipos_con_primera_lectura.fecha or p_ff >= equipos_con_primera_lectura.fecha)
)$$
DELIMITER ;

DROP FUNCTION IF EXISTS man_kpi_fecha_alta_equipo;
DELIMITER $$
CREATE FUNCTION man_kpi_fecha_alta_equipo(p_emp VARCHAR(20), p_equipo VARCHAR(20)) RETURNS DATE
    READS SQL DATA
-- MANDataService.getFechaAltaEquipo (solo la columna fecha).
RETURN (SELECT date(hl.fecha)as fecha
    FROM 
    equipos e
    INNER JOIN historial_lecturas_mem hl ON e.id_equipo = hl.id_equipo
    WHERE e.id_empresa = p_emp and hl.id_equipo = p_equipo and hl.estado = 'AC'
    GROUP BY e.id_equipo
    HAVING MIN(hl.fecha)
)$$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- Un indicador sobre un período entero (sin cortar por mes), con la misma cuenta que un mes del
-- escritorio de AssetPlanner. Lo usan Kuntur, el conector (man_get_kpi_disponibilidad) y la
-- caché de indicadores (kpi_queries_a_cachear). p_nombre: disponibilidad | mttr | mttf | mtbf |
-- confiabilidad. p_equipo: 'all' o un id de equipo.
-- ----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS man_kpi_periodo;
DELIMITER $$
CREATE FUNCTION man_kpi_periodo(p_nombre VARCHAR(20), p_emp VARCHAR(20), p_equipo VARCHAR(20),
                                p_fi VARCHAR(10), p_ff VARCHAR(10)) RETURNS DOUBLE
    READS SQL DATA
BEGIN
    DECLARE v_eq DOUBLE;
    DECLARE v_total DOUBLE;
    DECLARE v_rep DOUBLE;
    DECLARE v_act DOUBLE;
    DECLARE v_fallas DOUBLE;
    DECLARE v_mttr DOUBLE;
    DECLARE v_mttf DOUBLE;
    DECLARE v_mtbf DOUBLE;

    IF IFNULL(p_equipo, 'all') = 'all' THEN
        SET v_eq = IFNULL(man_kpi_cant_equipos(p_emp, 'all', 'all', p_fi, p_ff), 0);
        SET v_total = IFNULL(man_kpi_tiempo_total(p_fi, p_ff), 0) * v_eq;
        SET v_rep = IFNULL(man_kpi_tiempo_reparacion(p_fi, p_ff, p_emp, 'all', 'all'), 0);
        SET v_fallas = IFNULL(man_kpi_fallas(p_fi, p_ff, p_emp, 'all', 'all'), 0);
    ELSE
        SET v_eq = 1;
        SET v_total = IFNULL(man_kpi_tiempo_total(p_fi, p_ff), 0);
        SET v_rep = IFNULL(man_kpi_tiempo_reparacion_equipo(p_fi, p_ff, p_equipo), 0);
        SET v_fallas = IFNULL(man_kpi_fallas_equipo(p_fi, p_ff, p_emp, p_equipo), 0);
    END IF;
    IF v_eq = 0 OR v_total = 0 THEN
        RETURN 0;
    END IF;
    SET v_act = v_total - v_rep;
    IF p_nombre = 'disponibilidad' THEN
        RETURN man_kpi_redondeo(v_act / v_total * 100, 2);
    END IF;
    IF v_fallas = 0 THEN
        SET v_mttr = 0, v_mttf = man_kpi_redondeo(v_act, 0);
    ELSE
        SET v_mttr = man_kpi_redondeo(v_rep / v_fallas, 2), v_mttf = man_kpi_redondeo(v_act / v_fallas, 2);
    END IF;
    SET v_mtbf = man_kpi_redondeo(v_mttr + v_mttf, 2);
    RETURN CASE p_nombre
        WHEN 'mttr' THEN v_mttr
        WHEN 'mttf' THEN v_mttf
        WHEN 'mtbf' THEN v_mtbf
        WHEN 'confiabilidad' THEN IF(v_mtbf = 0 AND v_mttr = 0, 0, man_kpi_redondeo(v_mtbf / (v_mtbf + v_mttr) * 100, 2))
        ELSE NULL
    END;
END$$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- Suma de meses como PHP: strtotime('AAAA-MM-DD + N month') y DateTime::modify('+1 month').
-- Si el día no existe en el mes destino, PHP desborda al mes siguiente (31/01 + 1 mes = 03/03 o 02/03),
-- a diferencia de DATE_ADD, que recorta al último día. El escritorio de AssetPlanner usa la de PHP.
-- ----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS man_kpi_mas_meses;
DELIMITER $$
CREATE FUNCTION man_kpi_mas_meses(p_fecha DATE, p_meses INT) RETURNS DATE
    DETERMINISTIC
RETURN DATE_ADD(DATE_ADD(DATE_FORMAT(p_fecha, '%Y-%m-01'), INTERVAL p_meses MONTH), INTERVAL DAY(p_fecha) - 1 DAY)$$
DELIMITER ;

-- Redondeo como PHP round(): mitad hacia afuera, sobre el valor decimal.
DROP FUNCTION IF EXISTS man_kpi_redondeo;
DELIMITER $$
CREATE FUNCTION man_kpi_redondeo(p_valor DOUBLE, p_decimales INT) RETURNS DOUBLE
    DETERMINISTIC
RETURN ROUND(CAST(p_valor AS DECIMAL(40,12)), p_decimales)$$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- Un mes del gráfico: la misma cuenta que cada rama de Kpi::disponibilidadKpi.
-- p_equipo = 'all' usa las consultas por empresa/sector/grupo; otro valor, las de un equipo.
-- Deja el resultado en las variables de sesión @kd, @kmttr, @kmttf, @kmtbf, @kconf y @keq.
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS man_kpi_mes;
DELIMITER $$
CREATE PROCEDURE man_kpi_mes(IN p_emp VARCHAR(20), IN p_sector VARCHAR(20), IN p_grupo VARCHAR(20),
                             IN p_equipo VARCHAR(20), IN p_fi VARCHAR(10), IN p_ff VARCHAR(10),
                             IN p_rama_mttf_nula TINYINT)
BEGIN
    DECLARE v_total DOUBLE;
    DECLARE v_rep DOUBLE;
    DECLARE v_act DOUBLE;
    DECLARE v_fallas DOUBLE;

    IF p_equipo = 'all' THEN
        SET @keq = IFNULL(man_kpi_cant_equipos(p_emp, p_sector, p_grupo, p_fi, p_ff), 0);
        SET v_total = IFNULL(man_kpi_tiempo_total(p_fi, p_ff), 0) * @keq;
        SET v_rep = IFNULL(man_kpi_tiempo_reparacion(p_fi, p_ff, p_emp, p_sector, p_grupo), 0);
        SET v_fallas = IFNULL(man_kpi_fallas(p_fi, p_ff, p_emp, p_sector, p_grupo), 0);
    ELSE
        SET @keq = 1;
        SET v_total = IFNULL(man_kpi_tiempo_total(p_fi, p_ff), 0);
        SET v_rep = IFNULL(man_kpi_tiempo_reparacion_equipo(p_fi, p_ff, p_equipo), 0);
        SET v_fallas = IFNULL(man_kpi_fallas_equipo(p_fi, p_ff, p_emp, p_equipo), 0);
    END IF;

    IF @keq = 0 THEN
        SET @kd = 0, @kmttr = 0, @kmttf = 0, @kmtbf = 0, @kconf = 0;
    ELSE
        SET v_act = v_total - v_rep;
        SET @kd = IF(v_total = 0, NULL, man_kpi_redondeo(v_act / v_total * 100, 2));
        IF v_fallas = 0 THEN
            SET @kmttr = 0;
            -- En la rama «mes intermedio» por equipo, AssetPlanner llama a round() con 4 argumentos:
            -- PHP 7 devuelve NULL y el gráfico deja ese mes sin barra (supuesto: producción corre PHP 7).
            SET @kmttf = IF(p_rama_mttf_nula = 1, NULL, man_kpi_redondeo(v_act, 0));
        ELSE
            SET @kmttr = man_kpi_redondeo(v_rep / v_fallas, 2);
            SET @kmttf = man_kpi_redondeo(v_act / v_fallas, 2);
        END IF;
        SET @kmtbf = man_kpi_redondeo(@kmttr + IFNULL(@kmttf, 0), 2);
        SET @kconf = IF(@kmtbf = 0 AND @kmttr = 0, 0, man_kpi_redondeo(@kmtbf / (@kmtbf + @kmttr) * 100, 2));
    END IF;
END$$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- man_kpi_serie: los datos del escritorio de AssetPlanner (Kpi::disponibilidadKpi), mes a mes.
--
--   p_emp      id de empresa de AssetPlanner
--   p_sector   id de sector o 'all'          p_grupo  id de grupo o 'all'
--   p_equipo   id de equipo o 'all'
--   p_desde    'AAAA-MM-DD' o '' (vacío = últimos 12 meses, como al abrir el escritorio)
--   p_hasta    'AAAA-MM-DD' o ''
--   p_hoy      fecha de hoy según el servidor web ('AAAA-MM-DD'); AssetPlanner usa date() de PHP
--
-- Devuelve una fila por mes, en orden: mes ('MM-AAAA', la etiqueta del gráfico), desde, hasta,
-- disponibilidad, mttr, mttf, mtbf, confiabilidad, meta (promedio de metas de los equipos).
-- Reproduce también las particularidades del escritorio (ver kpi-tablero-assetplanner.sql, encabezado).
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS man_kpi_serie;
DELIMITER $$
CREATE PROCEDURE man_kpi_serie(IN p_emp VARCHAR(20), IN p_sector VARCHAR(20), IN p_grupo VARCHAR(20),
                               IN p_equipo VARCHAR(20), IN p_desde VARCHAR(10), IN p_hasta VARCHAR(10),
                               IN p_hoy VARCHAR(10))
BEGIN
    DECLARE i INT DEFAULT 0;
    DECLARE v_fi DATE;
    DECLARE v_ff DATE;
    DECLARE v_obj DATE;
    DECLARE v_desde DATE;
    DECLARE v_hasta DATE;
    DECLARE v_alta DATE;
    DECLARE v_estado VARCHAR(4);
    DECLARE v_pi VARCHAR(10);
    DECLARE v_pf VARCHAR(10);
    DECLARE v_cero TINYINT;
    DECLARE v_nula TINYINT;
    DECLARE v_meta DOUBLE;

    SET p_sector = IF(IFNULL(p_sector, '') = '', 'all', p_sector);
    SET p_grupo = IF(IFNULL(p_grupo, '') = '', 'all', p_grupo);
    SET p_equipo = IF(IFNULL(p_equipo, '') = '', 'all', p_equipo);

    DROP TEMPORARY TABLE IF EXISTS man_kpi_t_mes;
    CREATE TEMPORARY TABLE man_kpi_t_mes (
        fi DATE, pi VARCHAR(10), pf VARCHAR(10), con_equipos TINYINT,
        disponibilidad DOUBLE, mttr DOUBLE, mttf DOUBLE, mtbf DOUBLE, confiabilidad DOUBLE
    ) ENGINE = MEMORY;

    IF p_equipo = 'all' AND (IFNULL(p_desde, '') = '' OR IFNULL(p_hasta, '') = '') THEN
        -- Sin fechas: los 12 meses hasta hoy; el mes en curso se corta en hoy.
        WHILE i < 12 DO
            SET v_fi = IF(i = 0, DATE_FORMAT(p_hoy, '%Y-%m-01'), DATE_SUB(v_fi, INTERVAL 1 MONTH));
            SET v_ff = IF(i = 0, DATE(p_hoy), LAST_DAY(v_fi));
            CALL man_kpi_mes(p_emp, p_sector, p_grupo, 'all', v_fi, v_ff, 0);
            INSERT INTO man_kpi_t_mes VALUES (v_fi, v_fi, v_ff, @keq <> 0, @kd, @kmttr, @kmttf, @kmtbf,
                                              IF(@keq = 0, NULL, @kconf));
            SET i = i + 1;
        END WHILE;
    ELSE
        IF IFNULL(p_desde, '') = '' OR IFNULL(p_hasta, '') = '' THEN
            -- Por equipo sin fechas: Tools manda siempre fechas; por las dudas, los últimos 12 meses.
            SET p_desde = DATE_FORMAT(DATE_SUB(p_hoy, INTERVAL 11 MONTH), '%Y-%m-01');
            SET p_hasta = p_hoy;
        END IF;
        SET v_desde = p_desde, v_hasta = p_hasta, v_obj = p_desde;
        IF p_equipo <> 'all' THEN
            SELECT e.estado INTO v_estado FROM equipos e WHERE e.id_equipo = p_equipo;
            SET v_alta = IFNULL(man_kpi_fecha_alta_equipo(p_emp, p_equipo), '1970-01-01');
        END IF;
        WHILE v_obj <= v_hasta DO
            SET v_fi = DATE_FORMAT(man_kpi_mas_meses(v_desde, i), '%Y-%m-01');
            SET v_ff = LAST_DAY(v_fi);
            SET v_nula = 0;
            IF p_equipo = 'all' THEN
                -- Las comparaciones de mes son por número de mes, como en AssetPlanner
                -- (en la rama del primer mes no se mira el año).
                IF MONTH(v_hasta) = MONTH(v_obj) AND YEAR(v_obj) = YEAR(v_hasta) THEN
                    SET v_pi = v_fi, v_pf = p_hasta;
                ELSEIF MONTH(v_desde) = MONTH(v_obj) THEN
                    SET v_pi = p_desde, v_pf = v_ff;
                ELSE
                    SET v_pi = v_fi, v_pf = v_ff;
                END IF;
                SET v_cero = 0;
            ELSE
                -- Por equipo, AssetPlanner no mira el año en ninguna de las dos ramas.
                IF MONTH(v_hasta) = MONTH(v_obj) THEN
                    SET v_pi = v_fi, v_pf = p_hasta;
                    SET v_cero = (v_estado = 'AL' OR (v_alta > v_fi AND v_alta > v_hasta));
                ELSEIF MONTH(v_desde) = MONTH(v_obj) THEN
                    SET v_pi = p_desde, v_pf = v_ff;
                    SET v_cero = (v_estado = 'AL' OR (v_alta > v_desde AND v_alta > v_ff));
                ELSE
                    SET v_pi = v_fi, v_pf = v_ff;
                    SET v_cero = (v_estado = 'AL' OR (v_alta > v_fi AND v_alta > v_ff));
                    SET v_nula = 1;
                END IF;
            END IF;
            IF v_cero = 1 THEN
                INSERT INTO man_kpi_t_mes VALUES (v_fi, v_pi, v_pf, 0, 0, 0, 0, 0, 0);
            ELSE
                CALL man_kpi_mes(p_emp, p_sector, p_grupo, p_equipo, v_pi, v_pf, v_nula);
                INSERT INTO man_kpi_t_mes VALUES (v_fi, v_pi, v_pf, 1, @kd, @kmttr, @kmttf, @kmtbf, @kconf);
            END IF;
            SET v_obj = man_kpi_mas_meses(v_obj, 1);
            SET i = i + 1;
        END WHILE;
    END IF;

    -- Meta: promedio de meta_disponibilidad de los equipos activos o en reparación, con los mismos
    -- filtros que Kpis::getEquiposKpi (un sector o grupo 'all' se compara contra el número, como allá).
    SELECT IFNULL(ROUND(SUM(e.meta_disponibilidad) / COUNT(*), 2), 0) INTO v_meta
      FROM equipos e
     WHERE (e.estado = 'AC' OR e.estado = 'RE')
       AND e.id_empresa = p_emp
       AND (p_equipo = 'all' OR e.id_equipo = p_equipo)
       AND e.id_sector = p_sector
       AND e.id_grupo = p_grupo
       AND e.meta_disponibilidad IS NOT NULL AND e.meta_disponibilidad <> 0;

    -- En los 12 meses, AssetPlanner no agrega confiabilidad en los meses sin equipos: su lista queda
    -- más corta y el gráfico la dibuja corrida hacia los meses más viejos. Se reproduce igual.
    DROP TEMPORARY TABLE IF EXISTS man_kpi_t_ord;
    CREATE TEMPORARY TABLE man_kpi_t_ord (pos INT AUTO_INCREMENT PRIMARY KEY, fi DATE, pi VARCHAR(10),
        pf VARCHAR(10), disponibilidad DOUBLE, mttr DOUBLE, mttf DOUBLE, mtbf DOUBLE) ENGINE = MEMORY;
    DROP TEMPORARY TABLE IF EXISTS man_kpi_t_conf;
    CREATE TEMPORARY TABLE man_kpi_t_conf (pos INT AUTO_INCREMENT PRIMARY KEY, confiabilidad DOUBLE) ENGINE = MEMORY;
    INSERT INTO man_kpi_t_ord (fi, pi, pf, disponibilidad, mttr, mttf, mtbf)
        SELECT fi, pi, pf, disponibilidad, mttr, mttf, mtbf FROM man_kpi_t_mes ORDER BY fi;
    INSERT INTO man_kpi_t_conf (confiabilidad)
        SELECT confiabilidad FROM man_kpi_t_mes WHERE confiabilidad IS NOT NULL OR con_equipos = 1 ORDER BY fi;

    SELECT DATE_FORMAT(o.fi, '%m-%Y') AS mes, o.pi AS desde, o.pf AS hasta,
           o.disponibilidad, o.mttr, o.mttf, o.mtbf, c.confiabilidad, v_meta AS meta
      FROM man_kpi_t_ord o LEFT JOIN man_kpi_t_conf c ON c.pos = o.pos
     ORDER BY o.pos;

    DROP TEMPORARY TABLE IF EXISTS man_kpi_t_mes;
    DROP TEMPORARY TABLE IF EXISTS man_kpi_t_ord;
    DROP TEMPORARY TABLE IF EXISTS man_kpi_t_conf;
END$$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- Caché de indicadores (kpi_queries_a_cachear): la disponibilidad pasa a la cuenta oficial y el mes en
-- curso se corta en hoy (antes contaba como disponibles los días que faltaban). Los cuatro de tiempos
-- pasan a man_kpi_periodo, la misma cuenta, sin depender de otras filas de la caché.
-- Binding de MENSUAL: 5 '?' = (fecha_inicio, fecha_fin, fecha_inicio, fecha_fin, id_empresa).
-- ----------------------------------------------------------------------------
INSERT INTO kpi_queries_a_cachear (nombre, query, periodicidad, periodos_a_cachear, habilitado)
SELECT n.nombre,
       -- Siempre devuelve una fila (una consulta vacía frena toda la caché, H28).
       CONCAT('SELECT IF(p.fi > CURDATE(), 0, IFNULL(man_kpi_periodo(''', n.cuenta, ''', p.emp, ''all'', p.fi, LEAST(p.ff, CURDATE())), 0)) AS valor ',
              'FROM (SELECT ? fi, ? ff, ? fi2, ? ff2, ? emp) p'),
       'MENSUAL', 12, 1
  FROM (SELECT 'man_disponibilidad' nombre, 'disponibilidad' cuenta UNION ALL
        SELECT 'man_mttr', 'mttr' UNION ALL SELECT 'man_mttf', 'mttf' UNION ALL
        SELECT 'man_mtbf', 'mtbf' UNION ALL SELECT 'man_confiabilidad', 'confiabilidad') n
ON DUPLICATE KEY UPDATE query = VALUES(query), periodicidad = VALUES(periodicidad),
  periodos_a_cachear = VALUES(periodos_a_cachear), habilitado = VALUES(habilitado);

-- La fórmula vieja del Tablero queda deshabilitada, no borrada (vuelta atrás: habilitado = 1).
UPDATE kpi_queries_a_cachear SET habilitado = 0 WHERE nombre = 'getDisponibilidad';
