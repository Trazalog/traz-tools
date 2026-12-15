-- =============================================================================
-- REQ-015 · Chequeos de SOLO LECTURA para DEMO (y producción)
-- =============================================================================
-- Seguro: no crea, no modifica y no borra nada. No despliega nada.
-- Acompaña al runbook doc/despliegue/req-015-formularios-demo.md.
--
-- Cómo usarlo (elegí una):
--   1) DBeaver: abrí la conexión de DEMO, abrí este archivo y ejecutá (Alt+X).
--   2) pgAdmin: abrí la base de DEMO, Query Tool, pegá el bloque que quieras.
--   3) Terminal: psql "<conexión de DEMO>" -f scripts/dev/req015-chequeos-demo.sql > salida-demo.txt
--
-- Ojo: Q0 no es SQL (es pg_dump). DBeaver no lo puede correr; se hace desde la
-- terminal, como explica el runbook.
-- Usá el mismo host/puerto/base de la conexión de DEMO que ya funciona: en DEMO
-- hay más de una instancia de PostgreSQL y no todas tienen la base de Tools.
--
-- Qué mirar:
--   ANTES DEL PASAJE
--     B1  · Si devuelve filas, son formularios sin empresa. Hay que decidir a qué
--           empresa pertenece cada uno ANTES de desplegar (si no, el ABM nuevo
--           los muestra como globales para todas). Es la verificación §8.5.
--     B8  · Qué pantalla usa qué formulario. Revisar referencias rotas.
--     B11 · Radiografía de los formularios de B1 para decidir qué hacer con cada uno.
--     Q0  · Estructura de frm.*: comparar contra el retrato de TEST.
--   DESPUÉS DEL PASAJE
--     P1 a P3 · Confirman que el script aditivo quedó aplicado.
--   AL PROBAR A MANO
--     R1  · Cantidad de respuestas antes y después de abrir vistas previas.
-- =============================================================================


-- Entorno: confirma en qué base estás parado.
select current_database() as base, current_user as usuario, version() as motor;


-- =============================================================================
-- ANTES DEL PASAJE
-- =============================================================================

-- B1 · Formularios SIN empresa (verificación §8.5 del relevamiento).
--      Antes de desplegar tiene que devolver CERO filas, o estar decidido qué
--      empresa recibe cada una.
select form_id, nombre, fec_alta, eliminado
from frm.formularios
where empr_id is null
order by form_id;


-- B8 · Qué pantalla usa qué formulario, por empresa.
--      Incluye el cruce con el formulario apuntado, para ver referencias rotas
--      o formularios de otra empresa.
select t.empr_id,
       t.valor                              as punto_uso,
       t.descripcion                        as form_id_guardado,
       f.form_id,
       f.nombre                             as formulario,
       f.empr_id                            as empresa_del_formulario,
       f.eliminado                          as formulario_eliminado
from core.tablas t
left join frm.formularios f
       on f.form_id = case when btrim(t.descripcion) ~ '^[0-9]+$'
                           then btrim(t.descripcion)::int end
where t.tabla like '%configuraciones'
  and t.valor ilike '%form%'
  and coalesce(t.eliminado, false) = false
order by t.empr_id, t.valor;


-- B11 · SOLO si B1 devolvió filas: radiografía de esos formularios huérfanos.
--       Dice quién los creó, cuántos campos y respuestas tienen, si alguna
--       pantalla/proceso/tarea/etapa los usa y los rótulos de sus campos.
select f.form_id,
       f.nombre,
       f.fec_alta,
       f.usuario                                              as creado_por,
       (select count(*) from frm.items i
         where i.form_id = f.form_id and coalesce(i.eliminado, false) = false) as campos,
       (select count(distinct x.info_id) from frm.instancias_formularios x
         where x.form_id = f.form_id and coalesce(x.eliminado, false) = false) as respuestas,
       (select count(*) from pro.procesos_forms pf
         where btrim(coalesce(pf.form_id, '')) = f.form_id::text
           and coalesce(pf.eliminado, false) = false)                     as procesos,
       (select count(*) from tst.tareas_std ts
         where ts.form_id = f.form_id and coalesce(ts.eliminado, false) = false) as tareas,
       (select count(*) from prd.etapas e
         where e.form_id = f.form_id and coalesce(e.eliminado, 0) = 0)    as etapas,
       (select string_agg(distinct i.label, ' · ' order by i.label)
          from frm.items i
         where i.form_id = f.form_id and coalesce(i.eliminado, false) = false) as rotulos
from frm.formularios f
where f.empr_id is null
order by f.form_id;


-- Q0 · Estructura de frm.* (NO es SQL; desde la terminal, en solo lectura):
--
--   pg_dump -h 10.142.0.11 -p 5432 -U <usuario> -d <base> \
--     --schema-only -n frm -f frm-schema-demo.sql
--
--   Comparar contra doc/v3/administracion/sql/frm-schema-test-2026-12-12.sql.
--   Tiene que traer, entre otras, frm.items.multiple. Si no hay pg_dump a mano,
--   en DBeaver: clic derecho sobre el esquema frm > Generate SQL > DDL.


-- =============================================================================
-- DESPUÉS DEL PASAJE · Confirman que el script aditivo quedó aplicado
-- =============================================================================

-- P1 · Las dos columnas nuevas de frm.formularios (estado y copiado_de).
select table_name, column_name, data_type, column_default, is_nullable
from information_schema.columns
where table_schema = 'frm'
  and table_name = 'formularios'
  and column_name in ('estado', 'copiado_de')
order by column_name;


-- P2 · Catálogo de puntos de uso: tienen que estar las TRES claves reales
--      (no la de recepción, que no la lee nadie).
select clave, pantalla, modulo, form_id_alta, orden
from seg.formularios_puntos_uso
order by orden, clave;


-- P3 · Las cinco funciones nuevas de seg.
select p.proname,
       pg_get_function_identity_arguments(p.oid) as argumentos
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'seg'
  and p.proname in ('guardar_formulario', 'cambiar_estado_formulario',
                    'copiar_formulario', 'guardar_uso_formulario',
                    'guardar_punto_uso')
order by p.proname;


-- =============================================================================
-- AL PROBAR A MANO · Vista previa que no crea respuestas
-- =============================================================================

-- R1 · Correr antes y después de abrir varias vistas previas.
--      El resultado tiene que ser EXACTAMENTE el mismo.
select count(*)                        as respuestas_totales,
       count(distinct info_id)         as numeros_de_respuesta,
       count(distinct form_id)         as formularios_con_respuestas
from frm.instancias_formularios
where coalesce(eliminado, false) = false;
