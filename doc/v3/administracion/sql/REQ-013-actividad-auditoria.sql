-- REQ-013 · Módulo Administración — Actividad, auditoría y accesos
-- Tarea 2 del plan: script de base ADITIVO.
--
-- Qué hace:
--   1. Crea la tabla seg.accesos: una fila por sesión y por empresa. La escribe
--      Tools desde Dash::index() (Tarea 10) con el recurso POST /acceso (Tarea 4).
--   2. Agrega cuatro índices a seg.auditoria (tabla de REQ-004), para que los
--      filtros de Auditoría y Actividad respondan en menos de 2 s (RNF-12).
--
-- Qué NO hace:
--   - No cambia filas ni columnas existentes.
--   - No carga datos.
--   - No agrega claves foráneas: `empr_id` queda suelto, igual que en
--     seg.auditoria, para que una baja de empresa no bloquee el registro ni
--     obligue a borrar el historial.
--
-- Idempotente: se puede correr más de una vez sin efecto adicional.
-- Vuelta atrás: REQ-013-actividad-auditoria-vuelta-atras.sql
--
-- Dónde se ejecuta: en DEV dentro de una transacción. NUNCA en producción sin
-- aprobación.
--   psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-013-actividad-auditoria.sql
--
-- Notas para quien lea la tabla:
--   - `email` se guarda en minúsculas (el recurso POST /acceso hace lower()).
--   - `fecha` es UTC explícita: timestamp sin zona, con now() AT TIME ZONE 'utc'.
--     Las pantallas la pasan a la zona horaria de `zona_horaria_cuotas`.
--   - Los accesos se conservan 5 años, como la auditoría (decisión del plan).
--   - No hay restricción de unicidad: una misma persona puede entrar varias
--     veces a la misma empresa en sesiones distintas (es uso, no padrón).
--     La deduplicación por recarga vive en la sesión de Tools (Tarea 10).

BEGIN;

CREATE TABLE IF NOT EXISTS seg.accesos (
    acce_id bigserial    PRIMARY KEY,
    email   varchar(100) NOT NULL,
    empr_id integer      NOT NULL,
    fecha   timestamp    NOT NULL DEFAULT (now() AT TIME ZONE 'utc')
);

COMMENT ON TABLE seg.accesos IS
    'Accesos a cada empresa: una fila por sesión y empresa (RF-101, REQ-013). Solo inserción desde la aplicación.';
COMMENT ON COLUMN seg.accesos.email IS
    'Correo de la persona, en minúsculas (coincide con seg.users.email y seg.auditoria.quien).';
COMMENT ON COLUMN seg.accesos.empr_id IS
    'Empresa a la que entró (core.empresas.empr_id).';
COMMENT ON COLUMN seg.accesos.fecha IS
    'Momento del acceso en UTC, sin zona horaria (se muestra en zona_horaria_cuotas).';

-- Búsquedas de "Uso": accesos de una empresa en un rango de fechas, y
-- "Último acceso" por persona dentro de una empresa (Tareas 4 y 5).
CREATE INDEX IF NOT EXISTS accesos_empr_id_fecha_idx
    ON seg.accesos (empr_id, fecha);
CREATE INDEX IF NOT EXISTS accesos_email_empr_id_idx
    ON seg.accesos (email, empr_id);

-- Auditoría: orden por fecha (listado principal, más nuevo primero) y los
-- tres filtros que acompañan siempre al rango de fechas (Tareas 3, 5, 7 y 8).
CREATE INDEX IF NOT EXISTS auditoria_fecha_idx
    ON seg.auditoria (fecha DESC);
CREATE INDEX IF NOT EXISTS auditoria_empr_id_fecha_idx
    ON seg.auditoria (empr_id, fecha);
CREATE INDEX IF NOT EXISTS auditoria_accion_fecha_idx
    ON seg.auditoria (accion, fecha);
CREATE INDEX IF NOT EXISTS auditoria_quien_fecha_idx
    ON seg.auditoria (quien, fecha);

COMMIT;
