--
-- REQ-008 · Vuelta atrás del script de base.
--
drop function if exists seg.superusuario_cambiar(text, boolean, text);
delete from core.tablas where tabla in ('aviso_vencimiento_dias', 'notificacion_infra_url');
alter table core.empresas drop column if exists idioma;
alter table core.empresas drop column if exists moneda;
