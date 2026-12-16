"""Consola de Trazalog: Faustino y la curaduría (etapa 1 del plan del 2026-12-02).

Tres partes:
  1. Lectura de documentos (Word, Excel, texto): sin base.
  2. Quién puede entrar a cada recurso /trazalog/*: sin base (los 403).
  3. Temas, documentos, curaduría y feedback contra la base real, con la
     conexión del motor y la del curador (AGENTE_DB_CURADOR_USER/PASSWORD).

Los datos de prueba llevan el prefijo "TEST " y se borran con la conexión del
curador, que es la que tiene DELETE.
"""
from __future__ import annotations

import base64
import io
import json
import os
import uuid
import zipfile

import psycopg
import pytest
from httpx import ASGITransport, AsyncClient
from psycopg.rows import dict_row

from agente import entrevistador as ent
from agente import rag, trazalog
from agente.config import Config
from test_entrevistador import LLMFalso, con, expertos  # noqa: F401  (fixtures)

TRAZALOG = Config().empresa_trazalog


# ===================================================== armado de documentos
def _docx(parrafos: list[str]) -> bytes:
    w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
    cuerpo = "".join(f"<w:p><w:r><w:t>{p}</w:t></w:r></w:p>" for p in parrafos)
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        z.writestr("word/document.xml", f'<w:document xmlns:w="{w}"><w:body>{cuerpo}</w:body></w:document>')
    return buf.getvalue()


def _xlsx(hojas: dict[str, list[list[str]]]) -> bytes:
    ns = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
    rel = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        sheets, rels = "", ""
        for i, (nombre, filas) in enumerate(hojas.items(), 1):
            sheets += f'<sheet name="{nombre}" sheetId="{i}" r:id="rId{i}"/>'
            rels += f'<Relationship Id="rId{i}" Target="worksheets/sheet{i}.xml"/>'
            xml_filas = ""
            for n, fila in enumerate(filas, 1):
                celdas = "".join(
                    f'<c r="{chr(65 + j)}{n}" t="inlineStr"><is><t>{v}</t></is></c>' for j, v in enumerate(fila))
                xml_filas += f'<row r="{n}">{celdas}</row>'
            z.writestr(f"xl/worksheets/sheet{i}.xml",
                       f'<worksheet xmlns="{ns}"><sheetData>{xml_filas}</sheetData></worksheet>')
        z.writestr("xl/workbook.xml",
                   f'<workbook xmlns="{ns}" xmlns:r="{rel}"><sheets>{sheets}</sheets></workbook>')
        z.writestr("xl/_rels/workbook.xml.rels",
                   f'<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">{rels}</Relationships>')
    return buf.getvalue()


PARRAFO = "El cambio de mantos de la chancadora se hace con el equipo detenido y bloqueado, siguiendo el procedimiento."


# ===================================================== 1. lectura de documentos
def test_word_se_lee_por_parrafos():
    formato, piezas = trazalog.piezas_de_documento("manual.docx", _docx([PARRAFO, "Segundo párrafo " * 5]))
    assert formato == "docx"
    assert PARRAFO in piezas[0]


def test_excel_da_una_pieza_por_hoja():
    contenido = _xlsx({"Mantos": [["Equipo", "Desgaste"], ["Chancadora", "45 mm"]],
                       "Bombas": [["Equipo", "Horas"], ["Bomba 1", "2000"]]})
    formato, piezas = trazalog.piezas_de_documento("tabla.xlsx", contenido)
    assert formato == "xlsx"
    assert len(piezas) == 2
    assert piezas[0].startswith("Hoja: Mantos\nEquipo | Desgaste")
    assert "Chancadora | 45 mm" in piezas[0]
    assert piezas[1].startswith("Hoja: Bombas")


def test_una_hoja_enorme_se_parte_y_cada_parte_repite_el_encabezado():
    filas = [["Equipo", "Nota"]] + [[f"Equipo {i}", "x" * 80] for i in range(200)]
    _, piezas = trazalog.piezas_de_documento("grande.xlsx", _xlsx({"Hoja1": filas}))
    assert len(piezas) > 1
    assert all(p.startswith("Hoja: Hoja1\nEquipo | Nota") for p in piezas)
    assert all(len(p) <= trazalog.MAX_PIEZA + 200 for p in piezas)


@pytest.mark.parametrize("nombre, mensaje", [
    ("viejo.doc", "97-2003"), ("viejo.xls", "97-2003"), ("foto.png", "Se aceptan"),
    ("roto.docx", "dañado"), ("roto.pdf", "PDF"),
])
def test_formatos_que_no_se_pueden_leer_avisan_claro(nombre, mensaje):
    with pytest.raises(trazalog.Invalido, match=mensaje):
        trazalog.piezas_de_documento(nombre, b"esto no es un documento de verdad")


def test_documento_vacio_o_sin_texto():
    with pytest.raises(trazalog.Invalido, match="vacío"):
        trazalog.piezas_de_documento("a.txt", b"")
    with pytest.raises(trazalog.Invalido, match="No encontré texto"):
        trazalog.piezas_de_documento("a.docx", _docx([]))


def test_base64_invalido():
    with pytest.raises(trazalog.Invalido, match="base64"):
        trazalog.decodificar("no es base64 !!")


# ===================================================== 2. quién entra (403)
def _jwt(**claims) -> str:
    def b64(d):
        return base64.urlsafe_b64encode(json.dumps(d).encode()).decode().rstrip("=")
    return f"Bearer {b64({'alg': 'none'})}.{b64(claims)}.firma"


EXPERTO = {"empr_id": TRAZALOG, "usr_id": 501, "preferred_username": "TEST experto", "rol_trazalog": "experto"}
CURADOR = {**EXPERTO, "usr_id": 502, "preferred_username": "TEST curador", "rol_trazalog": "curador"}

RUTAS_EXPERTO = [
    ("get", "/trazalog/yo", None), ("get", "/trazalog/temas", None),
    ("post", "/trazalog/temas", {"nombre": "TEST tema"}),
    ("put", "/trazalog/temas/1", {"nombre": "TEST otro"}),
    ("post", "/trazalog/temas/1/archivar", {}), ("post", "/trazalog/temas/1/orden", {"prioridad_manual": 10}),
    ("post", "/trazalog/documentos", {"nombre": "a.txt", "contenido_base64": "aG9sYQ=="}),
    ("get", "/trazalog/documentos", None), ("get", "/trazalog/entrevista/agenda", None),
    ("get", "/trazalog/entrevista/abiertas", None),
    ("get", "/trazalog/entrevista/00000000-0000-0000-0000-000000000001", None),
    ("post", "/trazalog/entrevista/iniciar", {"tema_id": 1}),
    ("post", "/trazalog/entrevista/responder", {"sesion_id": "x", "respuesta": "y"}),
    ("post", "/trazalog/entrevista/estructurar?sesion_id=x", None),
    ("post", "/trazalog/entrevista/validar", {"hecho_id": 1, "aprobado": True}),
    ("post", "/trazalog/entrevista/cerrar?sesion_id=x", None),
    ("get", "/trazalog/validacion", None),
    ("post", "/trazalog/validacion/opinar", {"hecho_id": 1, "veredicto": "coincide"}),
]
RUTAS_CURADOR = [
    ("post", "/trazalog/entrevista/cerrar-y-aprobar?sesion_id=7a1c0f0e-0000-4000-8000-000000000000", None),
    ("get", "/trazalog/curaduria", None),
    ("post", "/trazalog/curaduria/aprobar", {"tipo": "hecho", "id": 1}),
    ("post", "/trazalog/curaduria/descartar", {"tipo": "hecho", "id": 1}),
    ("get", "/trazalog/conocimiento", None),
    ("post", "/trazalog/conocimiento/retirar", {"id": 1, "motivo": "TEST"}),
    ("post", "/trazalog/conocimiento/reemplazar", {"id": 1, "texto": "TEST"}),
    ("post", "/trazalog/conocimiento/restaurar", {"id": 1}),
    ("get", "/trazalog/feedback", None),
    ("get", "/trazalog/entrevista-inicial", None),
    ("post", "/trazalog/entrevista-inicial", {"texto": "¿TEST?", "tipo": "texto"}),
    ("put", "/trazalog/entrevista-inicial/turnos", {"texto": "¿TEST?"}),
    ("post", "/trazalog/entrevista-inicial/turnos/activa", {"activa": False}),
    ("post", "/trazalog/entrevista-inicial/turnos/orden", {"orden": 5}),
]


@pytest.fixture
def api():
    """La app sin base: si un pedido pasa el control de acceso y llega a usar
    la conexión, la conexión falsa explota y se nota."""
    import agente.api as mod

    class Prohibida:
        def __getattr__(self, nombre):
            raise AssertionError("pasó el control de acceso y no debía")

    async def conexion_falsa():
        yield Prohibida()

    mod.app.dependency_overrides[mod.conexion] = conexion_falsa
    mod.app.dependency_overrides[mod.conexion_curador] = conexion_falsa
    yield AsyncClient(transport=ASGITransport(app=mod.app), base_url="http://t")
    mod.app.dependency_overrides.clear()


async def _llamar(api, metodo, ruta, cuerpo, claims):
    headers = {"Authorization": _jwt(**claims)} if claims is not None else {}
    if cuerpo is None:
        return await getattr(api, metodo)(ruta, headers=headers)
    return await getattr(api, metodo)(ruta, json=cuerpo, headers=headers)


@pytest.mark.parametrize("metodo, ruta, cuerpo", RUTAS_EXPERTO + RUTAS_CURADOR)
async def test_sin_token_401(api, metodo, ruta, cuerpo):
    assert (await _llamar(api, metodo, ruta, cuerpo, None)).status_code == 401


@pytest.mark.parametrize("metodo, ruta, cuerpo", RUTAS_EXPERTO + RUTAS_CURADOR)
@pytest.mark.parametrize("claims", [
    {**CURADOR, "empr_id": 1},                               # rol de Trazalog, pero empresa de un cliente
    {"empr_id": TRAZALOG, "usr_id": 7, "role": "1"},          # administrador de la empresa de Trazalog, sin rol
    {"empr_id": 1, "usr_id": 7, "role": "1"},                 # administrador de un cliente
    {**EXPERTO, "rol_trazalog": "otro"},                      # rol que no existe
    {k: v for k, v in CURADOR.items() if k != "usr_id"},      # no dice quién es
], ids=["empresa-cliente", "admin-trazalog-sin-rol", "admin-cliente", "rol-raro", "sin-usuario"])
async def test_quien_no_es_de_trazalog_recibe_403(api, metodo, ruta, cuerpo, claims):
    assert (await _llamar(api, metodo, ruta, cuerpo, claims)).status_code == 403


@pytest.mark.parametrize("metodo, ruta, cuerpo", RUTAS_CURADOR)
async def test_el_experto_no_entra_a_la_curaduria(api, metodo, ruta, cuerpo):
    r = await _llamar(api, metodo, ruta, cuerpo, EXPERTO)
    assert r.status_code == 403
    assert "Curador" in r.json()["detail"]


async def test_el_curador_puede_todo_lo_del_experto(api, monkeypatch):
    import agente.api as mod

    async def listar(_con, **_k):
        return [{"tema_id": 1}]
    monkeypatch.setattr(mod.trazalog, "listar_temas", listar)
    r = await _llamar(api, "get", "/trazalog/temas", None, CURADOR)
    assert r.status_code == 200
    assert r.json() == {"temas": [{"tema_id": 1}]}


async def test_sin_usuario_de_base_curador_la_curaduria_responde_503(monkeypatch):
    import agente.api as mod
    monkeypatch.setattr(mod, "cfg", Config(db_curador_user="", db_curador_password=""))
    async with AsyncClient(transport=ASGITransport(app=mod.app), base_url="http://t") as api:
        r = await _llamar(api, "get", "/trazalog/curaduria", None, CURADOR)
    assert r.status_code == 503
    assert "AGENTE_DB_CURADOR_USER" in r.json()["detail"]


async def test_las_rutas_viejas_de_faustino_ya_no_existen(api):
    """Etapa 3: /entrevista/* y /admin/feedback se retiraron (cualquier token de
    cliente podía escribir entrevistas por ahí). Un cliente recibe 404."""
    cliente = {"empr_id": 191, "usr_id": 77, "preferred_username": "TEST cliente"}
    for metodo, ruta in (("post", "/entrevista/iniciar"), ("get", "/entrevista/agenda"),
                         ("post", "/entrevista/opinar"), ("get", "/admin/feedback")):
        r = await getattr(api, metodo)(ruta, headers={"Authorization": _jwt(**cliente)})
        assert r.status_code == 404, (ruta, r.status_code)


# ===================================================== 3. contra la base
async def _tema_prueba(con):
    """Un tema propio de estas pruebas. Cerrar una entrevista con algo validado
    marca el tema como cubierto, y eso queda (el motor confirma por dentro): con
    el primer tema de la agenda se ensuciaban los temas sembrados."""
    from types import SimpleNamespace
    async with con.cursor() as cur:
        await cur.execute(
            "INSERT INTO agente.tema (nombre, modulo, prioridad, vertical) "
            "VALUES ('TEST Tema de las pruebas de la consola', 'man', 1, 'general') "
            "ON CONFLICT (nombre) DO UPDATE SET estado = 'pendiente' RETURNING tema_id")
        tid = (await cur.fetchone())["tema_id"]
    await con.commit()
    return SimpleNamespace(tema_id=tid, nombre="TEST Tema de las pruebas de la consola")


@pytest.fixture
async def cur_con():
    """Conexión con el usuario de base curador, o se saltea."""
    dsn = Config().dsn_curador
    if not dsn:
        pytest.skip("Sin AGENTE_DB_CURADOR_USER/PASSWORD")
    try:
        c = await psycopg.AsyncConnection.connect(dsn, row_factory=dict_row)
    except Exception as e:  # noqa: BLE001
        pytest.skip(f"Base no disponible con el curador: {e}")
    try:
        yield c
    finally:
        await c.rollback()
        async with c.cursor() as cur:
            # Primero lo que apunta a los chunks (un aprobado sin chunk viola el CHECK).
            await cur.execute("DELETE FROM agente.documento WHERE nombre LIKE 'TEST %%'")
            await cur.execute("DELETE FROM agente.candidato WHERE contenido LIKE 'TEST %%'")
            await cur.execute("DELETE FROM agente.chunk WHERE fuente_id IN (SELECT fuente_id FROM agente.fuente WHERE nombre LIKE 'TEST %%')")
            await cur.execute("DELETE FROM agente.chunk WHERE contenido LIKE 'TEST %%'")
            await cur.execute("DELETE FROM agente.fuente WHERE nombre LIKE 'TEST %%'")
            await cur.execute("DELETE FROM agente.tema WHERE nombre LIKE 'TEST %%'")
        await c.commit()
        await c.close()


class LLMVectores:
    async def embeddings(self, textos):
        return [[0.0] * 1023 + [1.0] for _ in textos]


async def test_temas_alta_edicion_orden_a_mano_y_archivo(con, cur_con):  # noqa: F811
    nombre = f"TEST Tema {uuid.uuid4().hex[:6]}"
    t = await trazalog.alta_tema(con, {"nombre": nombre, "vertical": "mineria", "modulo": "man"}, por="TEST experto")
    assert t["prioridad"] == trazalog.SEED_TEMA_NUEVO and t["creado_por"] == "TEST experto"
    assert t["por_que"] == "Importancia inicial del tema."

    with pytest.raises(trazalog.Invalido, match="Ya hay un tema"):
        await trazalog.alta_tema(con, {"nombre": nombre}, por="TEST experto")
    with pytest.raises(trazalog.Invalido, match="Industria"):
        await trazalog.alta_tema(con, {"nombre": "TEST x", "vertical": "pesca"}, por="x")

    t = await trazalog.editar_tema(con, t["tema_id"], {"descripcion": "Cómo se cambian"}, por="TEST otro")
    assert t["descripcion"] == "Cómo se cambian" and t["modificado_por"] == "TEST otro"

    # Orden a mano: le gana a todo, queda primero en la agenda de su industria.
    t = await trazalog.fijar_orden(con, t["tema_id"], 9999, por="TEST experto")
    assert t["orden"] == 9999 and t["por_que"] == "Orden fijado a mano por un experto."
    agenda = await ent.agenda(con, limite=1, vertical="mineria")
    assert agenda[0].tema_id == t["tema_id"]

    # Liberar: vuelve el calculado.
    t = await trazalog.fijar_orden(con, t["tema_id"], None, por="TEST experto")
    assert t["prioridad_manual"] is None and t["orden"] == trazalog.SEED_TEMA_NUEVO

    # Archivar: sale de la agenda y del listado normal.
    await trazalog.archivar_tema(con, t["tema_id"], por="TEST experto")
    ids = [x["tema_id"] for x in await trazalog.listar_temas(con)]
    assert t["tema_id"] not in ids
    assert t["tema_id"] in [x["tema_id"] for x in await trazalog.listar_temas(con, incluir_archivados=True)]
    assert t["tema_id"] not in [x.tema_id for x in await ent.agenda(con, limite=500)]

    with pytest.raises(trazalog.Invalido, match="No existe"):
        await trazalog.fijar_orden(con, -1, 5, por="x")


async def test_documento_va_a_la_bandeja_y_el_curador_lo_aprueba(con, cur_con):  # noqa: F811
    nombre = f"TEST Manual {uuid.uuid4().hex[:6]}.xlsx"
    contenido = _xlsx({"Mantos": [["Equipo", "Desgaste"], ["TEST Chancadora", "45 mm"]],
                       "Bombas": [["Equipo", "Horas"], ["TEST Bomba", "2000"]]})
    d = await trazalog.subir_documento(con, nombre=nombre, contenido=contenido, vertical="mineria",
                                       modulo="man", tema_id=None, por="TEST experto")
    assert d["piezas"] == 2 and d["estado"] == "pendiente"

    # Las piezas NO son conocimiento todavía, y no aparecen sueltas en la bandeja.
    b = await trazalog.bandeja(cur_con)
    doc = [x for x in b["documentos"] if x["id"] == d["documento_id"]]
    assert doc and doc[0]["propuesto_por"] == "TEST experto"
    assert not [x for x in b["candidatos"] if (x["evidencia"] or {}).get("documento") == nombre]

    # El motor no puede aprobar: la base se lo impide (ADR-A4).
    with pytest.raises(psycopg.errors.InsufficientPrivilege):
        await trazalog.aprobar(con, Config(), LLMVectores(), tipo="documento", id=d["documento_id"],
                               curador="TEST curador")
    await con.rollback()

    # Un curador puede aprobar lo que subió él mismo (decisión C).
    r = await trazalog.aprobar(cur_con, Config(), LLMVectores(), tipo="documento", id=d["documento_id"],
                               curador="TEST experto")
    assert len(r["chunks"]) == 2
    async with cur_con.cursor() as cur:
        await cur.execute("SELECT vertical, modulo, metadata FROM agente.chunk WHERE chunk_id = ANY(%s)", (r["chunks"],))
        filas = await cur.fetchall()
        await cur.execute("SELECT estado, curador FROM agente.documento WHERE documento_id = %s", (d["documento_id"],))
        estado = await cur.fetchone()
    assert {f["vertical"] for f in filas} == {"mineria"} and {f["modulo"] for f in filas} == {"man"}
    assert filas[0]["metadata"]["propuesto_por"] == "TEST experto" and filas[0]["metadata"]["curador"] == "TEST experto"
    assert estado == {"estado": "aprobado", "curador": "TEST experto"}

    with pytest.raises(trazalog.Invalido, match="ya está aprobado"):
        await trazalog.aprobar(cur_con, Config(), LLMVectores(), tipo="documento", id=d["documento_id"], curador="x")
    await cur_con.rollback()
    with pytest.raises(trazalog.Invalido, match="se aprueba entero"):
        await trazalog.aprobar(cur_con, Config(), LLMVectores(), tipo="documento", id=d["documento_id"],
                               curador="x", texto="corregido")


async def test_documento_descartado_no_llega_al_conocimiento(con, cur_con):  # noqa: F811
    d = await trazalog.subir_documento(con, nombre="TEST Borrador.docx", contenido=_docx(["TEST " + PARRAFO]),
                                       vertical="general", modulo="general", tema_id=None, por="TEST experto")
    r = await trazalog.descartar(cur_con, tipo="documento", id=d["documento_id"], curador="TEST curador",
                                 comentario="Está desactualizado")
    assert r["estado"] == "descartado"
    async with cur_con.cursor() as cur:
        await cur.execute("SELECT estado, chunk_id, comentario FROM agente.candidato WHERE documento_id = %s",
                          (d["documento_id"],))
        piezas = await cur.fetchall()
    assert piezas and all(p["estado"] == "rechazado" and p["chunk_id"] is None for p in piezas)
    with pytest.raises(trazalog.Invalido, match="ya fue curado"):
        await trazalog.descartar(cur_con, tipo="documento", id=d["documento_id"], curador="x")


async def test_candidato_de_quirqui_y_kuntur_se_aprueba_corregido(con, cur_con):  # noqa: F811
    async with con.cursor() as cur:
        await cur.execute(
            "INSERT INTO agente.candidato (contenido, origen, evidencia, modulo) "
            "VALUES ('TEST Plan que funcionó', 'plan_accion', '{\"vertical\": \"oil_gas\"}', 'man') RETURNING candidato_id")
        cid = (await cur.fetchone())["candidato_id"]
    await con.commit()

    b = await trazalog.bandeja(cur_con)
    assert cid in [x["id"] for x in b["candidatos"]]

    r = await trazalog.aprobar(cur_con, Config(), LLMVectores(), tipo="candidato", id=cid,
                               curador="TEST curador", texto="TEST Plan corregido por el curador")
    async with cur_con.cursor() as cur:
        await cur.execute("SELECT contenido, vertical FROM agente.chunk WHERE chunk_id = %s", (r["chunks"][0],))
        chunk = await cur.fetchone()
        await cur.execute("SELECT estado, curador, contenido FROM agente.candidato WHERE candidato_id = %s", (cid,))
        cand = await cur.fetchone()
    assert chunk == {"contenido": "TEST Plan corregido por el curador", "vertical": "oil_gas"}
    assert cand["estado"] == "aprobado" and cand["curador"] == "TEST curador"


async def _hecho_validado(con, experto_id, texto):
    temas = [await _tema_prueba(con)]
    llm = LLMFalso(["¿Cómo?", "¿Y después?", json.dumps([{"contenido": texto, "confianza": 0.8}])])
    r = await ent.iniciar(con, Config(), llm, experto_id, temas[0].tema_id)
    await ent.responder(con, Config(), llm, r["sesion_id"], "Lo hacemos así en la planta.")
    hid = (await ent.estructurar(con, Config(), llm, r["sesion_id"]))[0]["hecho_id"]
    await ent.validar(con, hid, aprobado=True)
    return hid


async def test_hecho_de_entrevista_se_aprueba_con_texto_corregido_y_queda_quien(con, cur_con, expertos):  # noqa: F811
    hid = await _hecho_validado(con, expertos[0], "TEST Los mantos se cambian a los 45 mm.")
    assert hid in [x["id"] for x in (await trazalog.bandeja(cur_con))["hechos"]]

    r = await trazalog.aprobar(cur_con, Config(), LLMVectores(), tipo="hecho", id=hid,
                               curador="TEST curador", texto="TEST Los mantos se cambian a los 45 mm de desgaste.")
    async with cur_con.cursor() as cur:
        await cur.execute("SELECT estado_validacion, curador, fec_revision, contenido FROM agente.hecho WHERE hecho_id = %s", (hid,))
        h = await cur.fetchone()
        await cur.execute("SELECT contenido FROM agente.chunk WHERE chunk_id = %s", (r["chunks"][0],))
        c = await cur.fetchone()
    assert h["estado_validacion"] == "aprobado" and h["curador"] == "TEST curador" and h["fec_revision"]
    assert c["contenido"] == h["contenido"] == "TEST Los mantos se cambian a los 45 mm de desgaste."
    async with cur_con.cursor() as cur:
        await cur.execute("UPDATE agente.hecho SET chunk_id = NULL, estado_validacion = 'rechazado' WHERE hecho_id = %s", (hid,))
        await cur.execute("DELETE FROM agente.chunk WHERE chunk_id = %s", (r["chunks"][0],))
    await cur_con.commit()


async def test_un_solo_experto_que_tambien_es_curador_hace_todo(con, cur_con, expertos):  # noqa: F811
    """La validación cruzada es opcional (PM, 2026-12-16): lo más probable es un experto por industria."""
    async with con.cursor() as cur:
        await cur.execute("SELECT nombre FROM agente.experto WHERE experto_id = %s", (expertos[0],))
        yo = (await cur.fetchone())["nombre"]
    hid = await _hecho_validado(con, expertos[0], "TEST Se revisa el anillo de ajuste.")
    assert hid not in [h["hecho_id"] for h in await ent.para_validar(con, expertos[0])]
    x = next(h for h in (await trazalog.bandeja(cur_con))["hechos"] if h["id"] == hid)
    assert x["propuesto_por"] == yo and x["opiniones"] == []
    r = await trazalog.aprobar(cur_con, Config(), LLMVectores(), tipo="hecho", id=hid, curador=yo)
    assert r["chunks"]
    async with cur_con.cursor() as cur:
        await cur.execute("SELECT estado_validacion, curador FROM agente.hecho WHERE hecho_id = %s", (hid,))
        f = await cur.fetchone()
        assert f["estado_validacion"] == "aprobado" and f["curador"] == yo
        await cur.execute("UPDATE agente.hecho SET chunk_id = NULL, estado_validacion = 'rechazado' WHERE hecho_id = %s", (hid,))
        await cur.execute("DELETE FROM agente.chunk WHERE chunk_id = ANY(%s)", (r["chunks"],))
    await cur_con.commit()


async def test_cerrar_y_aprobar_sin_pasar_por_curaduria(con, cur_con, expertos):  # noqa: F811
    """PM, 2026-12-16: quien es experto y curador revisa una sola vez."""
    t = await _tema_prueba(con)
    llm = LLMFalso(["¿Cómo?", "¿Y después?", json.dumps([
        {"contenido": "TEST El manto se mide con galga en 4 puntos.", "confianza": 0.9},
        {"contenido": "TEST Las muelas se cambian sin bloquear el alimentador.", "confianza": 0.7,
         "revisar": "Saltea el bloqueo de energías."},
        {"contenido": "TEST Esta frase el experto la descarta.", "confianza": 0.7}])])
    r = await ent.iniciar(con, Config(), llm, expertos[0], t.tema_id)
    sid = r["sesion_id"]
    async def cerrar():
        return await trazalog.cerrar_y_aprobar(con, cur_con, Config(), LLMVectores(), sesion_id=sid, curador="TEST yo")
    with pytest.raises(trazalog.Invalido, match="no está lista"):
        await cerrar()
    await ent.responder(con, Config(), llm, sid, "Lo hacemos así en la planta.")
    a, b, c = [h["hecho_id"] for h in await ent.estructurar(con, Config(), llm, sid)]

    # Al retomar, la marca de Faustino viene con su motivo.
    d = await trazalog.entrevista(con, sid, expertos[0])
    assert [h["revisar"] for h in d["hechos"]] == [None, "Saltea el bloqueo de energías.", None]

    await ent.validar(con, a, aprobado=True)
    with pytest.raises(trazalog.Invalido, match="2 frases sin revisar"):
        await cerrar()
    await ent.validar(con, b, aprobado=True, contenido="TEST Las muelas se cambian con el alimentador bloqueado.")
    await ent.validar(con, c, aprobado=False)
    assert (await cerrar())["aprobados"] == 2

    async with cur_con.cursor() as cur:
        await cur.execute("SELECT h.hecho_id, h.estado_validacion, h.curador, c.contenido, c.vigente FROM agente.hecho h "
                          "LEFT JOIN agente.chunk c USING (chunk_id) WHERE h.sesion_id = %s ORDER BY 1", (sid,))
        f = await cur.fetchall()
        assert [x["estado_validacion"] for x in f] == ["aprobado", "aprobado", "rechazado"]
        assert f[1]["contenido"].endswith("con el alimentador bloqueado.") and f[1]["vigente"] and f[0]["curador"] == "TEST yo"
        await cur.execute("SELECT estado FROM agente.sesion_entrevista WHERE sesion_id = %s", (sid,))
        assert (await cur.fetchone())["estado"] == "cerrada"
        await cur.execute("UPDATE agente.hecho SET chunk_id = NULL, estado_validacion = 'rechazado' WHERE sesion_id = %s", (sid,))
    await cur_con.commit()


async def test_hecho_descartado(con, cur_con, expertos):  # noqa: F811
    hid = await _hecho_validado(con, expertos[0], "TEST Un hecho que el curador no aprueba.")
    await trazalog.descartar(cur_con, tipo="hecho", id=hid, curador="TEST curador")
    assert hid not in [x["id"] for x in (await trazalog.bandeja(cur_con))["hechos"]]


async def test_la_bandeja_muestra_lo_que_opinaron_otros_expertos(con, cur_con, expertos):  # noqa: F811
    hid = await _hecho_validado(con, expertos[0], "TEST Se mide cada 200 horas.")
    await ent.opinar(con, hid, expertos[1], "matiza", "TEST En la secundaria, cada 150")
    x = next(h for h in (await trazalog.bandeja(cur_con))["hechos"] if h["id"] == hid)
    assert x["opiniones"] == [{"experto": x["opiniones"][0]["experto"], "veredicto": "matiza",
                               "comentario": "TEST En la secundaria, cada 150"}]
    await trazalog.descartar(cur_con, tipo="hecho", id=hid, curador="TEST curador")


async def test_el_experto_es_quien_entra(con):  # noqa: F811
    usr = 900000 + uuid.uuid4().int % 99999
    a = await trazalog.experto_de(con, usr, f"TEST Experto {usr}")
    b = await trazalog.experto_de(con, usr, "otro nick")
    assert a == b
    # Un homónimo no se apropia del experto del otro.
    c = await trazalog.experto_de(con, usr + 1, f"TEST Experto {usr}")
    assert c["experto_id"] != a["experto_id"] and str(usr + 1) in c["nombre"]
    async with con.cursor() as cur:
        await cur.execute("UPDATE agente.experto SET activo = false WHERE usr_id IN (%s, %s)", (usr, usr + 1))
    await con.commit()


async def test_no_se_toca_la_entrevista_ni_el_hecho_de_otro(con, expertos):  # noqa: F811
    temas = [await _tema_prueba(con)]
    r = await ent.iniciar(con, Config(), LLMFalso(["¿Cómo?"]), expertos[0], temas[0].tema_id)
    with pytest.raises(PermissionError):
        await trazalog.sesion_es_de(con, r["sesion_id"], expertos[1])
    await trazalog.sesion_es_de(con, r["sesion_id"], expertos[0])
    await con.commit()


async def test_retomar_lista_solo_las_mias_sin_terminar(con, expertos):  # noqa: F811
    temas = [await _tema_prueba(con)]
    llm = LLMFalso(["¿Cómo arrancás?", "¿Y después?"])
    mia = await ent.iniciar(con, Config(), llm, expertos[0], temas[0].tema_id)
    await ent.responder(con, Config(), llm, mia["sesion_id"], "Primero aislamos el equipo.")
    cerrada = await ent.iniciar(con, Config(), LLMFalso(["¿Qué?"]), expertos[0], temas[0].tema_id)
    await ent.cerrar_sesion(con, cerrada["sesion_id"])
    ajena = await ent.iniciar(con, Config(), LLMFalso(["¿Qué?"]), expertos[1], temas[0].tema_id)

    lista = {e["sesion_id"]: e for e in await trazalog.entrevistas_abiertas(con, expertos[0])}
    assert mia["sesion_id"] in lista
    assert cerrada["sesion_id"] not in lista
    assert ajena["sesion_id"] not in lista
    e = lista[mia["sesion_id"]]
    assert e["etapa"] == "charla" and e["respuestas"] == 1 and e["tema"] == temas[0].nombre

    r = await trazalog.entrevista(con, mia["sesion_id"], expertos[0])
    assert r["pregunta"] == "¿Y después?" and r["intercambios"] == 1
    assert [m["rol"] for m in r["charla"]] == ["agente", "experto", "agente"]
    with pytest.raises(PermissionError):
        await trazalog.entrevista(con, ajena["sesion_id"], expertos[0])
    with pytest.raises(ValueError):
        await trazalog.entrevista(con, cerrada["sesion_id"], expertos[0])
    # Se retoma y se sigue: la charla continúa donde quedó.
    await ent.responder(con, Config(), LLMFalso(["¿Algo más?"]), mia["sesion_id"], "Después medimos.")
    assert (await trazalog.entrevista(con, mia["sesion_id"], expertos[0]))["pregunta"] == "¿Algo más?"
    for sid in (mia["sesion_id"], ajena["sesion_id"]):
        await ent.cerrar_sesion(con, sid)
    await con.commit()


async def test_retomar_en_la_revision_trae_los_hechos(con, expertos):  # noqa: F811
    temas = [await _tema_prueba(con)]
    llm = LLMFalso(["¿Cómo?", "¿Y?", json.dumps([{"contenido": "TEST Se aísla antes de medir.", "confianza": 0.7}])])
    r = await ent.iniciar(con, Config(), llm, expertos[0], temas[0].tema_id)
    await ent.responder(con, Config(), llm, r["sesion_id"], "Se aísla antes de medir.")
    await ent.estructurar(con, Config(), llm, r["sesion_id"])
    lista = {e["sesion_id"]: e for e in await trazalog.entrevistas_abiertas(con, expertos[0])}
    assert lista[r["sesion_id"]]["etapa"] == "revision" and lista[r["sesion_id"]]["por_revisar"] == 1
    d = await trazalog.entrevista(con, r["sesion_id"], expertos[0])
    assert d["pregunta"] is None
    assert [h["contenido"] for h in d["hechos"]] == ["TEST Se aísla antes de medir."]
    await ent.cerrar_sesion(con, r["sesion_id"])
    await con.commit()


async def test_retomar_con_un_id_raro_ni_llega_a_la_base(api):
    r = await _llamar(api, "get", "/trazalog/entrevista/no-es-un-id", None, EXPERTO)
    assert r.status_code == 422


async def test_feedback_de_todas_las_empresas_solo_para_el_curador(con, cur_con):  # noqa: F811
    empresas = (990001, 990002)
    for e in empresas:
        await rag.fijar_empresa(con, e)
        async with con.cursor() as cur:
            await cur.execute("INSERT INTO agente.interaccion (empr_id, pregunta) VALUES (%s, 'TEST pregunta') "
                              "RETURNING interaccion_id", (e,))
            iid = (await cur.fetchone())["interaccion_id"]
            await cur.execute("INSERT INTO agente.feedback (interaccion_id, util, motivo) VALUES (%s, false, 'incompleta')",
                              (iid,))
        await con.commit()

    f = await trazalog.feedback_todas(cur_con, limite=200)
    vistas = {x["empr_id"] for x in f["por_empresa"]}
    assert set(empresas) <= vistas

    # El motor, sin empresa fijada, no ve nada: la RLS sigue igual para él.
    async with con.cursor() as cur:
        await cur.execute("SELECT count(*) AS n FROM agente.v_feedback_negativo WHERE empr_id = ANY(%s)", (list(empresas),))
        assert (await cur.fetchone())["n"] == 0
    # Y el curador solo LEE: no puede escribir interacciones de otra empresa.
    with pytest.raises(psycopg.errors.InsufficientPrivilege):
        async with cur_con.cursor() as cur:
            await cur.execute("INSERT INTO agente.interaccion (empr_id, pregunta) VALUES (990001, 'TEST no')")
    await cur_con.rollback()

    # Limpieza: ni el motor ni el curador pueden borrar interacciones (está
    # bien); si hay conexión de administración, se borran con ella.
    dsn = os.environ.get("AGENTE_TEST_DB_ADMIN_DSN")
    if dsn:
        async with await psycopg.AsyncConnection.connect(dsn) as adm:
            await adm.execute("DELETE FROM agente.interaccion WHERE empr_id = ANY(%s) AND pregunta = 'TEST pregunta'",
                              (list(empresas),))


async def test_de_punta_a_punta_por_http(con, cur_con):  # noqa: F811
    """Los recursos de verdad, con la base de verdad: el experto sube, el
    curador ve la bandeja y descarta. Sin LLM (descartar no vectoriza)."""
    import agente.api as mod
    if not mod.cfg.dsn_curador:
        pytest.skip("El motor se cargó sin usuario curador")
    contenido = base64.b64encode(_docx(["TEST " + PARRAFO])).decode()
    async with AsyncClient(transport=ASGITransport(app=mod.app), base_url="http://t") as api:
        r = await api.get("/trazalog/yo", headers={"Authorization": _jwt(**EXPERTO)})
        assert r.status_code == 200 and r.json()["rol"] == "experto"
        assert "mineria" in r.json()["industrias"] and "man" in r.json()["modulos"]
        r = await api.get("/trazalog/temas", headers={"Authorization": _jwt(**EXPERTO)})
        assert r.status_code == 200 and r.json()["temas"]
        r = await api.post("/trazalog/documentos", headers={"Authorization": _jwt(**EXPERTO)},
                           json={"nombre": "TEST Http.docx", "contenido_base64": contenido, "vertical": "mineria"})
        assert r.status_code == 200, r.text
        doc_id = r.json()["documento_id"]
        r = await api.post("/trazalog/documentos", headers={"Authorization": _jwt(**EXPERTO)},
                           json={"nombre": "TEST viejo.doc", "contenido_base64": contenido})
        assert r.status_code == 400 and "97-2003" in r.json()["detail"]

        r = await api.get("/trazalog/curaduria", headers={"Authorization": _jwt(**CURADOR)})
        assert r.status_code == 200 and doc_id in [d["id"] for d in r.json()["documentos"]]
        r = await api.post("/trazalog/curaduria/descartar", headers={"Authorization": _jwt(**CURADOR)},
                           json={"tipo": "documento", "id": doc_id, "texto": "prueba"})
        assert r.status_code == 200
        r = await api.get("/trazalog/feedback", headers={"Authorization": _jwt(**CURADOR)})
        assert r.status_code == 200 and "por_empresa" in r.json()
    async with con.cursor() as cur:
        await cur.execute("UPDATE agente.experto SET activo = false WHERE usr_id IN (501, 502)")
    await con.commit()


async def test_el_pulgar_abajo_y_su_motivo_son_una_sola_calificacion(con):  # noqa: F811
    """Prueba en navegador 2026-12-03: el permiso de Tools no trae usr_id y el
    👎 más su motivo quedaban como dos filas («Sin motivo» e «Incompleta»)."""
    import agente.api as mod
    empresa = 990003
    await rag.fijar_empresa(con, empresa)
    async with con.cursor() as cur:
        await cur.execute("INSERT INTO agente.interaccion (empr_id, pregunta) VALUES (%s, 'TEST pulgar') "
                          "RETURNING interaccion_id", (empresa,))
        iid = str((await cur.fetchone())["interaccion_id"])
    await con.commit()

    async def misma_conexion():
        yield con
    mod.app.dependency_overrides[mod.conexion] = misma_conexion
    try:
        api = AsyncClient(transport=ASGITransport(app=mod.app), base_url="http://t")
        h = {"Authorization": _jwt(empr_id=empresa)}
        a = await api.post("/feedback", json={"interaccion_id": iid, "util": False}, headers=h)
        b = await api.post("/feedback", json={"interaccion_id": iid, "util": False, "motivo": "incompleta",
                                              "comentario": "TEST quería que me diga cómo"}, headers=h)
    finally:
        mod.app.dependency_overrides.clear()
    assert a.status_code == b.status_code == 200
    assert a.json()["feedback_id"] == b.json()["feedback_id"]
    await rag.fijar_empresa(con, empresa)
    async with con.cursor() as cur:
        await cur.execute("SELECT motivo, comentario FROM agente.feedback WHERE interaccion_id = %s", (iid,))
        filas = await cur.fetchall()
    assert filas == [{"motivo": "incompleta", "comentario": "TEST quería que me diga cómo"}]
    dsn = os.environ.get("AGENTE_TEST_DB_ADMIN_DSN")
    if dsn:
        async with await psycopg.AsyncConnection.connect(dsn) as adm:
            await adm.execute("DELETE FROM agente.interaccion WHERE interaccion_id = %s", (iid,))


# ------------------------------------------------- conocimiento (H-87)
async def _chunk(cur, tipo, nombre, texto, meta=None):
    await cur.execute("INSERT INTO agente.fuente (tipo, nombre) VALUES (%s, %s) ON CONFLICT (tipo, nombre) "
                      "DO UPDATE SET nombre = EXCLUDED.nombre RETURNING fuente_id", (tipo, nombre))
    f = (await cur.fetchone())["fuente_id"]
    await cur.execute("INSERT INTO agente.chunk (fuente_id, contenido, vertical, metadata) "
                      "VALUES (%s, %s, 'mineria', %s) RETURNING chunk_id", (f, texto, json.dumps(meta or {})))
    return (await cur.fetchone())["chunk_id"]


@pytest.fixture
async def saber(cur_con):
    async with cur_con.cursor() as cur:
        ids = {"frase": await _chunk(cur, "experto", "TEST saber experto", "TEST zzmanto se inspecciona cada 200 horas."),
               "doc1": await _chunk(cur, "documento", "TEST saber.docx", "TEST zzdocumento parte uno", {"documento_id": 991}),
               "doc2": await _chunk(cur, "documento", "TEST saber.docx", "TEST zzdocumento parte dos", {"documento_id": 991}),
               "otra": await _chunk(cur, "documento", "TEST saber.docx", "TEST zzdocumento version nueva", {"documento_id": 992}),
               "ayuda": await _chunk(cur, "ayuda", "TEST saber.html", "TEST zzayuda del sistema")}
    await cur_con.commit()
    yield ids
    await cur_con.rollback()
    async with cur_con.cursor() as cur:
        await cur.execute("DELETE FROM agente.fuente WHERE nombre LIKE 'TEST saber%%'")
    await cur_con.commit()


async def _buscar(cur_con, q, **k):
    return (await trazalog.conocimiento(cur_con, Config(), LLMVectores(), q=q, **k))["conocimiento"]


async def _vigente(cur_con, *ids):
    async with cur_con.cursor() as cur:
        await cur.execute("SELECT chunk_id, vigente FROM agente.chunk WHERE chunk_id = ANY(%s)", (list(ids),))
        v = {f["chunk_id"]: f["vigente"] for f in await cur.fetchall()}
    return [v[i] for i in ids]


async def test_retirar_y_restaurar_una_frase(cur_con, saber):
    f = saber["frase"]
    assert f in [x["id"] for x in await _buscar(cur_con, "zzmanto")]
    with pytest.raises(trazalog.Invalido, match="por qué"):
        await trazalog.retirar(cur_con, id=f, motivo=" ", curador="TEST Carla")
    await cur_con.rollback()
    await trazalog.retirar(cur_con, id=f, motivo="Cambió el fabricante", curador="TEST Carla")
    assert f not in [x["id"] for x in await _buscar(cur_con, "zzmanto")]
    x = next(x for x in await _buscar(cur_con, "zzmanto", estado="retirado") if x["id"] == f)
    assert (x["historial"][0]["por"], x["historial"][0]["motivo"]) == ("TEST Carla", "Cambió el fabricante")
    await trazalog.restaurar(cur_con, id=f, curador="TEST Carla")
    assert await _vigente(cur_con, f) == [True]
    with pytest.raises(trazalog.Invalido, match="en uso"):
        await trazalog.restaurar(cur_con, id=f, curador="TEST Carla")


async def test_reemplazar_nunca_deja_las_dos(cur_con, saber):
    f = saber["frase"]
    r1 = await trazalog.reemplazar(cur_con, LLMVectores(), id=f, curador="TEST Carla",
                                   texto="TEST zzmanto se inspecciona cada 250 horas.")
    r2 = await trazalog.reemplazar(cur_con, LLMVectores(), id=r1["id"], curador="TEST Carla",
                                   texto="TEST zzmanto se inspecciona cada 300 horas.")
    assert await _vigente(cur_con, f, r1["id"], r2["id"]) == [False, False, True]
    # Restaurar la primera saca la última, aunque haya otra en el medio.
    assert (await trazalog.restaurar(cur_con, id=f, curador="TEST Carla"))["retirado"] == r2["id"]
    assert await _vigente(cur_con, f, r1["id"], r2["id"]) == [True, False, False]


async def test_un_documento_se_retira_entero_y_no_toca_la_otra_version(cur_con, saber):
    docs = [x for x in await _buscar(cur_con, "zzdocumento") if x["fuente"] == "TEST saber.docx"]
    assert sorted(x["partes"] for x in docs) == [1, 2]
    assert (await trazalog.retirar(cur_con, id=saber["doc2"], motivo="Versión vieja", curador="T"))["partes"] == 2
    assert await _vigente(cur_con, saber["doc1"], saber["doc2"], saber["otra"]) == [False, False, True]
    with pytest.raises(trazalog.Invalido, match="se reemplaza entero"):
        await trazalog.reemplazar(cur_con, LLMVectores(), id=saber["otra"], curador="T", texto="TEST texto nuevo bien largo")


@pytest.mark.parametrize("tipo", ["caso_uso", "ayuda"])
async def test_el_conocimiento_del_sistema_jamas_se_edita(cur_con, saber, tipo):
    """PM, 2026-12-16: los casos de uso de DocTest no se editan desde la consola. Jamás."""
    async with cur_con.cursor() as cur:
        x = await _chunk(cur, tipo, f"TEST saber {tipo}", "TEST zzsistema: pasos de la pantalla de artículos")
    await cur_con.commit()
    assert x not in [c["id"] for c in await _buscar(cur_con, "zzsistema")]
    assert not next(c for c in await _buscar(cur_con, "zzsistema", tipo="ayudas") if c["id"] == x)["editable"]
    for intento in (
        lambda: trazalog.retirar(cur_con, id=x, motivo="no va más", curador="T"),
        lambda: trazalog.reemplazar(cur_con, LLMVectores(), id=x, texto="TEST un texto nuevo bien largo", curador="T"),
        lambda: trazalog.restaurar(cur_con, id=x, curador="T"),
    ):
        with pytest.raises(trazalog.Invalido, match="no se edita acá"):
            await intento()
        await cur_con.rollback()
    # El candado de la base (041): ni salteando el programa, ni mudándolo a otra fuente.
    for sql in ("UPDATE agente.chunk SET contenido = 'TEST otro' WHERE chunk_id = %s",
                "UPDATE agente.chunk SET vigente = false WHERE chunk_id = %s",
                "UPDATE agente.chunk SET fuente_id = (SELECT fuente_id FROM agente.fuente "
                "WHERE nombre = 'TEST saber experto') WHERE chunk_id = %s"):
        with pytest.raises(psycopg.errors.CheckViolation, match="no se edita"):
            async with cur_con.cursor() as cur:
                await cur.execute(sql, (x,))
        await cur_con.rollback()


async def test_la_conexion_del_motor_no_puede_retirar(con, saber):  # noqa: F811
    with pytest.raises(psycopg.errors.InsufficientPrivilege):
        await trazalog.retirar(con, id=saber["frase"], motivo="no puede", curador="T")
    await con.rollback()
