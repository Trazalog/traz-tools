-- =============================================================================
-- 039 - Entrevista inicial de Kuntur: preguntas editables y respuestas completas
-- =============================================================================
-- Idempotente. Rollback: 039-entrevista-inicial.rollback.sql
-- Plan aprobado por el PM: doc/agente/plan-entrevista-inicial-kuntur.md (D-107).
--
--   * entrevista_pregunta: las preguntas de la entrevista inicial, para todas
--     las empresas. Las edita un curador de Trazalog desde la consola. Las
--     "del sistema" (industria, partes de Tools, operadora, exigencias,
--     preocupaciones) las usa el codigo para elegir el rubro y las primeras
--     metas: se les puede cambiar el texto y el orden, pero no borrarlas ni
--     cambiar sus opciones (las opciones de esas salen del codigo).
--     Las demas solo van como contexto a la IA (decision del PM, D4).
--
--   * perfil_empresa.respuestas: todas las respuestas confirmadas, con el
--     texto de la pregunta TAL COMO SE PREGUNTO (si despues se edita la
--     pregunta, se sigue sabiendo que contesto).
-- =============================================================================

\set ON_ERROR_STOP on

CREATE TABLE IF NOT EXISTS agente.entrevista_pregunta (
    clave        text        PRIMARY KEY,
    orden        numeric     NOT NULL,
    texto        text        NOT NULL,
    para_que     text        NOT NULL DEFAULT '',
    tipo         text        NOT NULL,
    opciones     jsonb       NOT NULL DEFAULT '[]'::jsonb,
    obligatoria  boolean     NOT NULL DEFAULT false,
    maximo       integer,
    texto_libre  text,
    del_sistema  boolean     NOT NULL DEFAULT false,
    activa       boolean     NOT NULL DEFAULT true,
    editado_por  text,
    fec_mod      timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT entrevista_pregunta_clave_ck    CHECK (clave ~ '^[a-z][a-z0-9_]{1,40}$'),
    CONSTRAINT entrevista_pregunta_tipo_ck     CHECK (tipo IN ('una', 'varias', 'texto')),
    CONSTRAINT entrevista_pregunta_texto_ck    CHECK (length(btrim(texto)) BETWEEN 3 AND 300),
    CONSTRAINT entrevista_pregunta_para_ck     CHECK (length(para_que) <= 400),
    CONSTRAINT entrevista_pregunta_opciones_ck CHECK (jsonb_typeof(opciones) = 'array'),
    CONSTRAINT entrevista_pregunta_maximo_ck   CHECK (maximo IS NULL OR maximo >= 1),
    -- Una del sistema no se apaga: el codigo la necesita.
    CONSTRAINT entrevista_pregunta_sistema_ck  CHECK (NOT del_sistema OR activa)
);

COMMENT ON TABLE agente.entrevista_pregunta IS
    'Preguntas de la entrevista inicial de Kuntur, para todas las empresas. Las edita un curador de Trazalog (D-107).';
COMMENT ON COLUMN agente.entrevista_pregunta.del_sistema IS
    'La usa el codigo (rubro y primeras metas): solo se edita texto, para que y orden. Sus opciones salen de agente/configuracion.py.';
COMMENT ON COLUMN agente.entrevista_pregunta.opciones IS
    '[{"valor": "...", "etiqueta": "..."}]. Vacio en las del sistema y en las de texto.';

-- Sin RLS: no es de ninguna empresa. El runtime solo lee; el curador edita.
GRANT SELECT ON agente.entrevista_pregunta TO agente_app;
GRANT SELECT, INSERT, UPDATE ON agente.entrevista_pregunta TO agente_curador;

-- Las preguntas por defecto (propuesta aprobada por el PM, 2026-12-08). Solo
-- se insertan si no estan: una migracion vuelta a correr no pisa lo editado.
INSERT INTO agente.entrevista_pregunta
    (clave, orden, texto, para_que, tipo, opciones, obligatoria, maximo, texto_libre, del_sistema, editado_por)
VALUES
 ('industria', 10, '¿En qué industria trabaja tu empresa?',
  'Con esto, Quirqui y Kuntur usan el conocimiento de tu rubro y no el de otros.',
  'una', '[]', true, NULL, NULL, true, 'sistema'),
 ('modulos', 20, '¿Qué partes del sistema usan hoy, o usarían?',
  'Con esto, te recomiendo funciones y metas solo de las partes que usás, sin insistir con las demás.',
  'varias', '[]', true, NULL, NULL, true, 'sistema'),
 ('operadora', 30, '¿Trabajan para una operadora (la empresa dueña del yacimiento o de la planta)?',
  'Si trabajás para una operadora, te pregunto qué te exige, para mirarlo primero.',
  'una', '[]', true, NULL, NULL, true, 'sistema'),
 ('operadora_nombre', 40, '¿Para cuál? Si preferís no decirlo, seguí.',
  'Es solo para nombrarla cuando te hable de lo que te pide.',
  'texto', '[]', false, NULL, 'Nombre de la operadora', true, 'sistema'),
 ('exigencias', 50, '¿Qué información o qué metas te exige hoy la operadora?',
  'Es lo primero que miramos juntos para ponerle una meta. Si no se mide en Tools, te lo aviso.',
  'varias', '[]', false, NULL, 'Otra cosa que te pida (escribila)', true, 'sistema'),
 ('preocupaciones', 60, 'Y a vos, ¿qué es lo que más te preocupa hoy? (hasta dos)',
  'Es lo primero que miramos juntos para ponerle una meta (si trabajás para una operadora, después de lo que te exige).',
  'varias', '[]', false, 2, NULL, true, 'sistema'),
 ('turnos', 70, '¿Cómo son los turnos de trabajo?',
  'Con esto, cuando te proponga un plan, reparto las tareas en días y turnos en los que hay gente.',
  'una', '[{"valor":"dia","etiqueta":"Un turno de día"},{"valor":"dos","etiqueta":"Dos turnos"},{"valor":"continuo","etiqueta":"Las 24 horas"},{"valor":"roster","etiqueta":"Por roster (7x7, 14x14…)"}]',
  true, NULL, 'Algún detalle (opcional)', false, 'sistema'),
 ('paradas', 80, '¿Tienen paradas programadas de planta o de equipos?',
  'Con esto, te propongo los trabajos grandes para cuando el equipo ya está parado.',
  'una', '[{"valor":"semanal","etiqueta":"Todas las semanas"},{"valor":"mensual","etiqueta":"Todos los meses"},{"valor":"operadora","etiqueta":"Cuando lo pide la operadora"},{"valor":"no","etiqueta":"No tienen"}]',
  true, NULL, '¿Qué día o cada cuánto? (opcional)', false, 'sistema'),
 ('mantenimiento_quien', 90, '¿Quién hace el mantenimiento?',
  'Con esto, en los planes te sugiero puestos que existen en tu empresa, o te aviso si hace falta contratar.',
  'una', '[{"valor":"propio","etiqueta":"Personal propio"},{"valor":"contratistas","etiqueta":"Contratistas"},{"valor":"mixto","etiqueta":"Una mezcla"}]',
  true, NULL, NULL, false, 'sistema'),
 ('equipos_criticos', 100, '¿Cuáles son los 2 o 3 equipos que, si paran, para todo?',
  'Con esto, en los planes pongo primero esos equipos.',
  'texto', '[]', false, NULL, 'Por ejemplo: chancadora primaria, camión 12', false, 'sistema'),
 ('repuestos_demora', 110, '¿Cuánto tarda en llegar un repuesto que no tienen?',
  'Con esto, en los planes te pido los repuestos con tiempo, al principio.',
  'una', '[{"valor":"semana","etiqueta":"Menos de una semana"},{"valor":"mes","etiqueta":"De una a cuatro semanas"},{"valor":"mas","etiqueta":"Más de un mes o es importado"}]',
  true, NULL, NULL, false, 'sistema'),
 ('algo_mas', 120, '¿Hay algo más que tenga que saber de cómo trabajan?',
  'Lo anoto como algo que aprendí de tu empresa: lo vas a ver en «Lo que aprendimos de tu empresa» y lo podés desechar.',
  'texto', '[]', false, NULL, 'Contame lo que quieras (opcional)', false, 'sistema')
ON CONFLICT (clave) DO NOTHING;

-- Todas las respuestas confirmadas, con el texto de cada pregunta.
ALTER TABLE agente.perfil_empresa
    ADD COLUMN IF NOT EXISTS respuestas jsonb NOT NULL DEFAULT '[]'::jsonb;
COMMENT ON COLUMN agente.perfil_empresa.respuestas IS
    'Todas las respuestas de la entrevista inicial: [{"clave", "pregunta", "elegido": [etiquetas], "texto"}]. Van como contexto a la IA (D-107).';
