-- REQ-015 · Formularios de la empresa
-- Consultas de SOLO LECTURA para sacar de una base real lo que el repositorio no tiene.
--
-- No crean, no modifican y no borran nada: se pueden correr en DEMO sin riesgo.
-- Lo único que escriben es la salida de `pg_dump` (Q0), y en un archivo aparte del repositorio.
--
-- Cómo correrlas:
--   psql "$DSN" -f doc/v3/administracion/sql/REQ-015-consultas-lectura.sql > salida-req015.txt
-- (en Windows, con la variable de conexión de siempre; o pegarlas de a una en pgAdmin).
--
-- Qué desbloquea cada bloque:
--   A · la estructura real de frm.* (tarea 0, F-5) — sin esto no se puede escribir el script aditivo
--   B · el estado de los datos: formularios sin empresa (verificación §8.5 del relevamiento),
--       qué pantalla usa qué formulario, nombres repetidos y datos que las reglas nuevas rechazarían
--
-- Orden sugerido: A completo en DEMO; B1 y B6 en DEMO y también en producción antes de desplegar.


-- ---------------------------------------------------------------------------
-- Entorno
-- ---------------------------------------------------------------------------

-- Q-1 · Versión del motor y base en la que estoy parado (para saber qué se puede usar)
select current_database() as base, current_user as usuario, version() as motor;


-- ---------------------------------------------------------------------------
-- A · Estructura real de frm.* (tarea 0)
-- ---------------------------------------------------------------------------

-- Q0 · Estructura completa del esquema frm, en un archivo (esto NO es una consulta: es el pg_dump
--      de solo lectura que pide la tarea 0). Trae tablas, columnas, PK, FK, índices y secuencias.
--      Correr desde la terminal, con la misma conexión de siempre:
--
--   pg_dump -h <host> -p <puerto> -U <usuario> -d <base> --schema-only -n frm -f frm-schema-demo.sql
--
--      Después se versiona ese .sql en el repositorio. No toca la base.

-- Q1 · Columnas de las cuatro tablas de frm (tipos, largos, nulos y valores por defecto).
--      Sirve para confirmar `frm.items.multiple` y el largo real de `nombre` (45).
select table_name      as tabla,
       ordinal_position as pos,
       column_name     as columna,
       data_type       as tipo,
       character_maximum_length as largo,
       is_nullable     as admite_nulo,
       column_default  as por_defecto
from information_schema.columns
where table_schema = 'frm'
order by table_name, ordinal_position;

-- Q2 · Restricciones de frm: PK, FK, unique y check, con su definición ya escrita.
select c.relname              as tabla,
       con.conname            as restriccion,
       case con.contype when 'p' then 'PK' when 'f' then 'FK'
                        when 'u' then 'UNIQUE' when 'c' then 'CHECK' else con.contype::text end as tipo,
       pg_get_constraintdef(con.oid) as definicion
from pg_constraint con
join pg_class c     on c.oid = con.conrelid
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'frm'
order by c.relname, con.conname;

-- Q3 · Índices de frm (incluye los que crea cada PK/unique).
select tablename as tabla, indexname as indice, indexdef as definicion
from pg_indexes
where schemaname = 'frm'
order by tablename, indexname;

-- Q4 · Disparadores declarados sobre las tablas de frm.
select c.relname as tabla, t.tgname as disparador, pg_get_triggerdef(t.oid) as definicion
from pg_trigger t
join pg_class c     on c.oid = t.tgrelid
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'frm' and not t.tgisinternal
order by 1, 2;

-- Q5 · Funciones cuyo cuerpo menciona las respuestas o el número de respuesta.
--      Esto es lo que falta en el repositorio: quién asigna `info_id` al insertar.
--      (Solo nombres; para ver una en detalle:  select pg_get_functiondef('esquema.funcion'::regproc); )
select n.nspname as esquema, p.proname as funcion
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where p.prosrc ilike '%instancias_formularios%'
   or p.prosrc ilike '%info_id%'
order by 1, 2;

-- Q6 · Secuencias del esquema frm y a qué tabla/columna pertenecen.
select sequence_schema as esquema, sequence_name as secuencia
from information_schema.sequences
where sequence_schema = 'frm'
order by sequence_name;

select s.relname as secuencia, t.relname as tabla, a.attname as columna
from pg_class s
join pg_depend d    on d.objid = s.oid and d.deptype in ('a', 'i')
join pg_class t     on t.oid = d.refobjid
join pg_attribute a on a.attrelid = t.oid and a.attnum = d.refobjsubid
join pg_namespace n on n.oid = s.relnamespace
where s.relkind = 'S' and n.nspname = 'frm'
order by 1, 2;


-- ---------------------------------------------------------------------------
-- B · Estado de los datos
-- ---------------------------------------------------------------------------

-- B1 · Verificación §8.5 del relevamiento: formularios SIN empresa.
--      Ojo: todos estos aparecerían como "globales" para todas las empresas en el ABM.
--      Hay que revisar cuáles son de un cliente puntual (YUDI, DDPE, SEIN) antes de desplegar.
--      Correr también en producción.
select form_id, nombre, fec_alta, eliminado
from frm.formularios
where empr_id is null
order by form_id;

-- B2 · Cuántos formularios tiene cada empresa (y cuántos globales hay), con los eliminados aparte.
select coalesce(f.empr_id::text, '(sin empresa / global)') as empresa,
       count(*) as formularios,
       sum(case when coalesce(f.eliminado, 0) <> 0 then 1 else 0 end) as eliminados
from frm.formularios f
group by 1
order by 2 desc;

-- B3 · Inventario: cada formulario con su empresa, sus campos activos y si tiene bajas lógicas.
select f.empr_id, e.nombre as empresa, f.form_id, f.nombre as formulario, f.eliminado,
       count(i.item_id) filter (where coalesce(i.eliminado, false) = false) as campos_activos,
       count(i.item_id) filter (where coalesce(i.eliminado, false) = true)  as campos_dados_de_baja
from frm.formularios f
left join core.empresas e on e.empr_id = f.empr_id
left join frm.items i     on i.form_id = f.form_id
group by f.empr_id, e.nombre, f.form_id, f.nombre, f.eliminado
order by f.empr_id nulls first, f.form_id;

-- B4 · Tipos de campo que se están usando de verdad (para no dibujar en la paleta tipos que nadie usa
--      y para confirmar la lista del relevamiento §2).
select tipo_dato, count(*) as items
from frm.items
where coalesce(eliminado, false) = false
group by 1
order by 2 desc;

-- B5 · Valores reales de `columna` (el ancho). Con esto se define el mapeo Completo/Mitad/Un tercio
--      sin inventarlo: se ve qué clases se usan hoy.
select coalesce(columna, '(vacío)') as columna, count(*) as items
from frm.items
where coalesce(eliminado, false) = false
group by 1
order by 2 desc;

-- B6 · Nombres internos repetidos dentro de un mismo formulario: la regla nueva los rechaza, así que
--      si hay datos viejos así, hay que decidir qué hacer con ellos antes de publicar.
select form_id, name, count(*) as veces,
       string_agg(item_id::text, ', ' order by item_id) as item_ids
from frm.items
where coalesce(eliminado, false) = false
group by form_id, name
having count(*) > 1
order by form_id, name;

-- B7 · Nombres de formulario repetidos en el mismo ámbito (la empresa, o los globales entre sí).
--      Es la otra regla nueva de unicidad: si hay repetidos hoy, se ven acá.
select coalesce(f.empr_id::text, '(global)') as ambito,
       lower(btrim(f.nombre)) as nombre,
       count(*) as veces,
       string_agg(f.form_id::text, ', ' order by f.form_id) as formularios
from frm.formularios f
where coalesce(f.eliminado, 0) <> 1
group by 1, 2
having count(*) > 1
order by 1, 2;

-- B8 · Qué pantalla usa qué formulario, por empresa (mecanismo A: la fila de configuración en core.tablas).
--      Incluye el cruce con el formulario apuntado, para ver referencias rotas (un form_id que ya no
--      existe o que es de otra empresa). Es la base de "Dónde se usan".
--      Correr también en producción antes de desplegar.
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

-- B9 · Listas de opciones que usan los formularios (para saber qué hay que copiar al duplicar y cuáles
--      son globales hoy).
select tipo_dato, coalesce(valo_id, '(sin lista)') as lista, count(*) as items
from frm.items
where coalesce(eliminado, false) = false
  and tipo_dato in ('select', 'check', 'radio')
group by 1, 2
order by 3 desc;

-- B10 · Cantidad de respuestas por formulario (columna "Respuestas" del listado).
--       PESADA: cuenta sobre toda frm.instancias_formularios. Correr en DEMO primero.
select f.form_id, f.nombre, coalesce(f.empr_id::text, '(global)') as empresa,
       count(distinct x.info_id) as respuestas,
       count(x.inst_id)          as filas_de_respuesta
from frm.formularios f
left join frm.instancias_formularios x
       on x.form_id = f.form_id and coalesce(x.eliminado, false) = false
group by f.form_id, f.nombre, f.empr_id
order by respuestas desc, f.form_id;
