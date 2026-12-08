--
-- REQ-008 · Vuelta atrás del script de base.
--
alter table seg.eventos_registro drop column if exists detalle_envio;
alter table seg.eventos_registro drop column if exists resuelto_en;
alter table seg.eventos_registro drop column if exists resuelto_por;
alter table seg.eventos_registro drop column if exists motivo_resolucion;
alter table seg.eventos_registro drop column if exists plan_pedido_id;
drop function if exists seg.superusuario_cambiar(text, boolean, text);
delete from core.tablas where tabla in ('aviso_vencimiento_dias', 'notificacion_infra_url');
alter table core.empresas drop column if exists idioma;
alter table core.empresas drop column if exists moneda;
