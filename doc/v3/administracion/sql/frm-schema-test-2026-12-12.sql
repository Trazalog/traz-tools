-- Retrato del esquema frm de tools_prod_t (PostgreSQL 11.18)
-- Generado SOLO con lecturas del catalogo (information_schema / pg_catalog).
-- No reemplaza a pg_dump: no incluye permisos, comentarios ni cuerpos de funciones.
-- Base de origen: TEST/DEV 10.142.0.13 (DEMO no era alcanzable).

CREATE SCHEMA IF NOT EXISTS frm;

CREATE SEQUENCE frm.formularios_form_id_seq START WITH 3 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE frm.instancias_formularios_info_id_batch_seq START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1;
CREATE SEQUENCE frm.instancias_formularios_inst_id_seq START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE frm.items_item_id_seq START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE frm.utl_tablas_tabl_id_seq START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;

CREATE TABLE frm.formularios (
        form_id integer DEFAULT nextval('frm.formularios_form_id_seq'::regclass) NOT NULL,
        nombre character varying(45),
        descripcion character varying(300),
        eliminado smallint DEFAULT 0,
        fec_alta timestamp without time zone DEFAULT now(),
        usuario character varying DEFAULT CURRENT_USER NOT NULL,
        empr_id integer
);

CREATE TABLE frm.instancias_formularios (
        inst_id integer DEFAULT nextval('frm.instancias_formularios_inst_id_seq'::regclass) NOT NULL,
        label character varying,
        name character varying,
        valor character varying,
        tipo_dato character varying(50),
        requerido boolean DEFAULT false,
        valo_id character varying,
        info_id integer DEFAULT currval('frm.instancias_formularios_info_id_batch_seq'::regclass),
        form_id integer,
        orden integer,
        variable character varying(100),
        fec_alta timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
        eliminado boolean DEFAULT false,
        valor4_base64 bytea,
        columna character varying(50),
        multiple boolean DEFAULT false
);

CREATE TABLE frm.items (
        item_id integer DEFAULT nextval('frm.items_item_id_seq'::regclass) NOT NULL,
        label character varying,
        name character varying,
        tipo_dato character varying,
        valo_id character varying,
        orden integer,
        variable character varying(100),
        form_id integer,
        fec_alta timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
        eliminado boolean DEFAULT false,
        requerido boolean DEFAULT false,
        valor character varying(500),
        columna character varying(50),
        multiple boolean DEFAULT false
);

CREATE TABLE frm.utl_tablas (
        tabl_id integer DEFAULT nextval('frm.utl_tablas_tabl_id_seq'::regclass) NOT NULL,
        tabla character varying(50) DEFAULT NULL::character varying,
        valor character varying(50) DEFAULT NULL::character varying,
        descripcion character varying(200) DEFAULT NULL::character varying,
        fec_alta timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
        eliminado boolean DEFAULT false
);

ALTER TABLE ONLY frm.formularios ADD CONSTRAINT formularios_pk PRIMARY KEY (form_id);
ALTER TABLE ONLY frm.instancias_formularios ADD CONSTRAINT instancias_formularios_pk PRIMARY KEY (inst_id);
ALTER TABLE ONLY frm.items ADD CONSTRAINT items_pk PRIMARY KEY (item_id);
ALTER TABLE ONLY frm.utl_tablas ADD CONSTRAINT utl_tablas_pkey PRIMARY KEY (tabl_id);
ALTER TABLE ONLY frm.items ADD CONSTRAINT items_fk FOREIGN KEY (form_id) REFERENCES frm.formularios(form_id);

CREATE INDEX ix_bandeja_inst_form_info ON frm.instancias_formularios USING btree (((info_id)::character varying));

CREATE TRIGGER tg_increment_info_id BEFORE INSERT ON frm.instancias_formularios FOR EACH STATEMENT EXECUTE PROCEDURE frm.increment_info_id_batch();

ALTER SEQUENCE frm.formularios_form_id_seq OWNED BY frm.formularios.form_id;
ALTER SEQUENCE frm.instancias_formularios_inst_id_seq OWNED BY frm.instancias_formularios.inst_id;
ALTER SEQUENCE frm.items_item_id_seq OWNED BY frm.items.item_id;
ALTER SEQUENCE frm.utl_tablas_tabl_id_seq OWNED BY frm.utl_tablas.tabl_id;
