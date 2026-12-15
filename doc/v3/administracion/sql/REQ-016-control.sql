-- =============================================================================
-- REQ-016 · Módulo Administración — Tarea 1
-- Control de la migración completa: tabla seg.migracion_scripts (paso 0)
-- =============================================================================
-- Qué hace:
--   Crea la tabla nueva `seg.migracion_scripts`, el registro donde el ejecutor
--   del orden único de REQ-016 anota cada script que corrió en el ambiente:
--   cuál, de qué requerimiento, cuándo, con qué resultado y con qué detalle.
--
-- Va PRIMERO en el orden (paso 0) porque los demás pasos dejan ahí su resultado.
-- El ejecutor consulta esta tabla antes de correr cada script: si ya está en
-- `ok`, lo saltea; si está en `error`, lo vuelve a correr y actualiza la fila.
--
-- Qué NO hace:
--   - No cambia filas ni columnas de ninguna tabla existente.
--   - No carga datos: la primera fila la escribe el ejecutor, no este script.
--   - No crea claves foráneas contra `seg`, `core` ni `dnato`: tiene que poder
--     correrse antes que cualquier otro script del orden, cuando esas tablas
--     todavía pueden no existir.
--   - No lleva vuelta atrás: es un registro histórico. Borrarlo haría perder
--     qué se corrió y en qué orden, que es justamente lo que ADM-UC-271 pide
--     poder auditar. La vuelta atrás de los pasos de datos es la de cada script.
--
-- Idempotente: si la tabla ya existe, `CREATE TABLE IF NOT EXISTS` no hace nada.
--   Los comentarios se vuelven a aplicar con el mismo texto (no cambian nada).
--
-- Cambio de base: ADITIVO. La tabla nueva y las filas que escriba el ejecutor
--   las decide el equipo (regla de Rodolfo del 2026-11-10); no es una migración
--   de datos existentes.
--
-- Dónde se ejecuta: terminal con acceso a la base del ambiente, como el resto
--   del orden de REQ-016. Primero en una copia del ambiente; en producción,
--   con respaldo y la ventana que fije Rodolfo.
--     psql -h <host> -p <puerto> -U <usuario> -d <base> -f REQ-016-control.sql
--
-- Decisiones menores de la tarea (para revisión de Pablo):
--   * `script` es la clave primaria: la unicidad por script del requerimiento
--     queda garantizada por la base y no depende del ejecutor. El nombre es el
--     del archivo (por ejemplo `REQ-004-base-y-atributos.sql`).
--   * `fecha` es UTC explícita (`timestamp` sin zona, como `seg.accesos` y
--     `seg.auditoria`): el registro no cambia de sentido según la zona horaria
--     del servidor que lo corre.
--   * `usuario` es el usuario de base que ejecuta (`DEFAULT current_user`), no
--     el correo de la sesión de Tools: el script se corre por terminal.
--   * `resultado` solo admite `ok` o `error`, con un CHECK: evita que un
--     ejecutor distinto invente estados y rompa la consulta del orden.
--   * `detalle` queda nulo cuando no hay nada que contar (por ejemplo un `ok`
--     sin observaciones); no se guarda un texto vacío.
-- =============================================================================

BEGIN;

CREATE TABLE IF NOT EXISTS seg.migracion_scripts (
    script        varchar(200) NOT NULL PRIMARY KEY,
    requerimiento varchar(20)  NOT NULL,
    fecha         timestamp    NOT NULL DEFAULT (now() AT TIME ZONE 'utc'),
    resultado     varchar(10)  NOT NULL,
    detalle       text,
    usuario       varchar(100) NOT NULL DEFAULT current_user,
    CONSTRAINT migracion_scripts_resultado_ck
        CHECK (resultado IN ('ok', 'error'))
);

COMMENT ON TABLE seg.migracion_scripts IS
    'Registro del orden único de migración de REQ-016: un script por fila, con su resultado. Lo escribe el ejecutor, no los scripts individuales.';

COMMENT ON COLUMN seg.migracion_scripts.script IS
    'Nombre del archivo SQL ejecutado (por ejemplo REQ-004-base-y-atributos.sql). Único: el ejecutor actualiza la fila si vuelve a correr el mismo script.';

COMMENT ON COLUMN seg.migracion_scripts.requerimiento IS
    'Requerimiento que definió el script (por ejemplo REQ-004 o REQ-016).';

COMMENT ON COLUMN seg.migracion_scripts.fecha IS
    'Momento de la última ejecución en UTC, sin zona horaria.';

COMMENT ON COLUMN seg.migracion_scripts.resultado IS
    'ok si el script terminó bien; error si se cortó. El ejecutor saltea los scripts en ok y reintenta los que están en error.';

COMMENT ON COLUMN seg.migracion_scripts.detalle IS
    'Detalle libre de la ejecución: qué hizo el script o el texto del error. Nulo si no hay nada que informar.';

COMMENT ON COLUMN seg.migracion_scripts.usuario IS
    'Usuario de base que ejecutó el script (current_user por defecto), no el correo de la sesión de Tools.';

COMMIT;
