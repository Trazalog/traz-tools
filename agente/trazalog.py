"""Faustino y la curaduría en la consola de Trazalog (etapa 1 del plan).

Plan aprobado por el PM el 2026-12-02: doc/agente/plan-faustino-consola-trazalog.md.
Faustino y la curaduría son herramientas INTERNAS de Trazalog: las usan los
expertos y curadores de Trazalog desde Dnato, no los usuarios del cliente.

Toda la lógica está acá (y en entrevistador.py); api.py solo expone los
recursos /trazalog/* y Dnato solo muestra las pantallas. Así, migrar al Dnato
nuevo es rehacer las pantallas.

Qué escribe cada conexión:
  - la del motor (agente_app): temas, documentos y sus piezas pendientes,
    entrevistas y validación cruzada. Nada de esto es conocimiento todavía.
  - la del curador (agente_curador): aprobar y descartar, que es lo único que
    escribe en agente.chunk. Solo la abren los recursos de curaduría y solo si
    el permiso dice "Curador Trazalog" (cambio a ADR-A4, decisión B del PM).
"""
from __future__ import annotations

import base64
import binascii
import io
import json
import zipfile
from xml.etree import ElementTree as ET

import psycopg

from .config import Config
from .entrevistador import cerrar_sesion, promover
from .ingesta import trocear
from .planillas import _NS, _REL, _columna, _numero
from .llm import LLMError
from .rag import VERTICALES, _a_vector

MAX_BYTES = 10 * 1024 * 1024
MAX_PIEZAS = 300
# Una hoja de Excel es una pieza; si es enorme, se parte por filas y cada parte
# repite el nombre de la hoja y el encabezado.
MAX_PIEZA = 3000
FORMATOS = {"pdf": "pdf", "docx": "docx", "xlsx": "xlsx", "md": "md", "markdown": "md", "txt": "txt"}
MODULOS = ("man", "alm", "general")
ESTADOS_TEMA = ("pendiente", "en_curso", "cubierto", "descartado")
# Prioridad con la que entra un tema que da de alta un experto: alta, para que
# aparezca arriba en la agenda. El experto la puede cambiar a mano.
SEED_TEMA_NUEVO = 50.0
# Lo que el experto ya revisó (los mismos estados que acepta promover()).
HECHOS_PARA_APROBAR = ("validado_experto", "en_validacion_cruzada", "zona_gris")


class Invalido(ValueError):
    """El pedido no se puede cumplir (dato mal, cosa que no existe o ya curada)."""


# ============================================================== expertos
async def experto_de(con: psycopg.AsyncConnection, usr_id: int, nick: str | None) -> dict:
    """El experto que corresponde al usuario de Dnato que entró; lo crea si no existe.

    El experto es quien entra: ya no se elige de una lista (plan §3).
    """
    async with con.cursor() as cur:
        await cur.execute(
            "SELECT experto_id, nombre FROM agente.experto WHERE usr_id = %s "
            "ORDER BY activo DESC, experto_id LIMIT 1", (usr_id,))
        fila = await cur.fetchone()
        if fila:
            await cur.execute("UPDATE agente.experto SET activo = true WHERE experto_id = %s",
                              (fila["experto_id"],))
            await con.commit()
            return dict(fila)
        base = (nick or "").strip() or f"Usuario {usr_id}"
        # Si el nombre ya es de otro experto (homónimo o cargado a mano), no se
        # lo apropia: se le agrega el número de usuario.
        for nombre in (base, f"{base} ({usr_id})"):
            await cur.execute(
                "INSERT INTO agente.experto (nombre, usr_id, especialidad) VALUES (%s, %s, 'Trazalog') "
                "ON CONFLICT (nombre) DO NOTHING RETURNING experto_id, nombre", (nombre, usr_id))
            fila = await cur.fetchone()
            if fila:
                await con.commit()
                return dict(fila)
    raise Invalido(f"No se pudo dar de alta al experto del usuario {usr_id}")


async def sesion_es_de(con: psycopg.AsyncConnection, sesion_id: str, experto_id: int) -> None:
    async with con.cursor() as cur:
        await cur.execute("SELECT experto_id FROM agente.sesion_entrevista WHERE sesion_id = %s",
                          (sesion_id,))
        f = await cur.fetchone()
    if not f or f["experto_id"] != experto_id:
        raise PermissionError("Esa entrevista no es tuya")


async def hecho_es_de(con: psycopg.AsyncConnection, hecho_id: int, experto_id: int) -> None:
    async with con.cursor() as cur:
        await cur.execute(
            "SELECT s.experto_id FROM agente.hecho h JOIN agente.sesion_entrevista s USING (sesion_id) "
            "WHERE h.hecho_id = %s", (hecho_id,))
        f = await cur.fetchone()
    if not f or f["experto_id"] != experto_id:
        raise PermissionError("Ese hecho no es de una entrevista tuya")


# ======================================================= retomar entrevistas
# En qué punto quedó una entrevista sin terminar, según su estado:
#   abierta        -> «charla»:     sigue la conversación
#   estructurando  -> «ordenar»:    el agente dio el tema por cubierto, falta ordenar
#   en_validacion  -> «revision»:   ya está ordenada, falta que el experto revise
_ETAPA = {"abierta": "charla", "estructurando": "ordenar", "en_validacion": "revision"}


async def entrevistas_abiertas(con: psycopg.AsyncConnection, experto_id: int) -> list[dict]:
    """Las entrevistas sin terminar de ESTE experto, la más nueva primero.
    Las cerradas, las abandonadas y las de otros expertos no aparecen."""
    async with con.cursor() as cur:
        await cur.execute(
            """
            SELECT s.sesion_id::text AS sesion_id, s.tema_id, t.nombre AS tema, s.estado,
                   s.fec_inicio,
                   (SELECT count(*) FROM jsonb_array_elements(s.transcripcion) m
                     WHERE m->>'rol' = 'experto') AS respuestas,
                   (SELECT count(*) FROM agente.hecho h
                     WHERE h.sesion_id = s.sesion_id AND h.estado_validacion = 'borrador') AS por_revisar
            FROM agente.sesion_entrevista s
            LEFT JOIN agente.tema t ON t.tema_id = s.tema_id
            WHERE s.experto_id = %s AND s.estado = ANY(%s)
            ORDER BY s.fec_inicio DESC
            LIMIT 50
            """, (experto_id, list(_ETAPA)))
        filas = await cur.fetchall()
    return [{**f, "etapa": _ETAPA[f["estado"]], "fec_inicio": f["fec_inicio"].isoformat()}
            for f in filas]


async def entrevista(con: psycopg.AsyncConnection, sesion_id: str, experto_id: int) -> dict:
    """Todo lo necesario para retomar una entrevista donde quedó: la charla
    hasta ahora, la última pregunta (si sigue la charla) y los hechos ya
    ordenados (si está en revisión). Solo para el experto que la dio."""
    await sesion_es_de(con, sesion_id, experto_id)
    async with con.cursor() as cur:
        await cur.execute(
            """
            SELECT s.sesion_id::text AS sesion_id, s.tema_id, t.nombre AS tema, s.estado,
                   s.fec_inicio, s.transcripcion
            FROM agente.sesion_entrevista s
            LEFT JOIN agente.tema t ON t.tema_id = s.tema_id
            WHERE s.sesion_id = %s
            """, (sesion_id,))
        s = await cur.fetchone()
        await cur.execute(
            """
            SELECT hecho_id, contenido, confianza::float AS confianza, tipo_equipo, situacion,
                   estado_validacion, metadata->>'revisar' AS revisar
            FROM agente.hecho WHERE sesion_id = %s ORDER BY hecho_id
            """, (sesion_id,))
        hechos = await cur.fetchall()
    if s["estado"] not in _ETAPA:
        raise ValueError("Esa entrevista ya está terminada: no se puede retomar")

    charla = [m for m in (s["transcripcion"] or []) if m.get("rol") in ("agente", "experto")]
    ultima = charla[-1]["texto"] if charla and charla[-1]["rol"] == "agente" else None
    from .entrevistador import INTERCAMBIOS_SUGERIDOS
    return {
        "sesion_id": s["sesion_id"], "tema_id": s["tema_id"], "tema": s["tema"],
        "estado": s["estado"], "etapa": _ETAPA[s["estado"]],
        "fec_inicio": s["fec_inicio"].isoformat(),
        "charla": [{"rol": m["rol"], "texto": m["texto"]} for m in charla],
        "pregunta": ultima if s["estado"] == "abierta" else None,
        "intercambios": sum(1 for m in charla if m["rol"] == "experto"),
        "sugeridos": INTERCAMBIOS_SUGERIDOS,
        "hechos": [dict(h) for h in hechos],
    }


# ================================================================= temas
_COLS_TEMA = """tema_id, tema_padre_id, nombre, descripcion, modulo, vertical, tipo_equipo,
    situacion, estado, prioridad, prioridad_manual,
    coalesce(prioridad_manual, prioridad) AS orden, origen_prioridad, creado_por, modificado_por"""


def _por_que(origen: dict, manual) -> str:
    """El porqué del orden, en palabras (prueba del PM, F20: nada de jerga)."""
    if manual is not None:
        return "Orden fijado a mano por un experto."
    partes = []
    if float(origen.get("ots") or 0) > 0:
        partes.append(f"{origen.get('ots_contadas', 0)} órdenes de mantenimiento de este tipo de equipo en los clientes")
    if float(origen.get("huecos") or 0) > 0:
        partes.append("preguntas que los agentes no supieron responder")
    if not partes:
        return "Importancia inicial del tema."
    return "Sube por " + " y ".join(partes) + "."


def _tema(f: dict) -> dict:
    d = dict(f)
    for k in ("prioridad", "prioridad_manual", "orden"):
        d[k] = float(d[k]) if d[k] is not None else None
    d["por_que"] = _por_que(d.get("origen_prioridad") or {}, d["prioridad_manual"])
    return d


async def listar_temas(con, *, incluir_archivados: bool = False, vertical: str | None = None) -> list[dict]:
    async with con.cursor() as cur:
        await cur.execute(
            f"""SELECT {_COLS_TEMA} FROM agente.tema
                 WHERE (%(todos)s OR estado <> 'descartado')
                   AND (%(vertical)s::text IS NULL OR vertical IN (%(vertical)s, 'general'))
                 ORDER BY estado = 'descartado', coalesce(prioridad_manual, prioridad) DESC, nombre""",
            {"todos": incluir_archivados, "vertical": vertical})
        return [_tema(f) for f in await cur.fetchall()]


def _validar_tema(datos: dict) -> None:
    if "vertical" in datos and datos["vertical"] not in VERTICALES:
        raise Invalido(f"Industria inválida: {datos['vertical']}")
    if "modulo" in datos and datos["modulo"] not in MODULOS:
        raise Invalido(f"Módulo inválido: {datos['modulo']}")
    if "estado" in datos and datos["estado"] not in ESTADOS_TEMA:
        raise Invalido(f"Estado inválido: {datos['estado']}")
    if "nombre" in datos and not (datos["nombre"] or "").strip():
        raise Invalido("El tema necesita un nombre")


async def alta_tema(con, datos: dict, *, por: str) -> dict:
    _validar_tema(datos)
    seed = SEED_TEMA_NUEVO
    async with con.cursor() as cur:
        try:
            await cur.execute(
                f"""INSERT INTO agente.tema (nombre, descripcion, modulo, vertical, tipo_equipo,
                        situacion, tema_padre_id, prioridad, origen_prioridad, creado_por, modificado_por)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                    RETURNING {_COLS_TEMA}""",
                (datos["nombre"].strip(), datos.get("descripcion"), datos.get("modulo", "general"),
                 datos.get("vertical", "general"), datos.get("tipo_equipo"), datos.get("situacion"),
                 datos.get("tema_padre_id"), seed, json.dumps({"seed": seed}), por, por))
        except psycopg.errors.UniqueViolation:
            await con.rollback()
            raise Invalido(f"Ya hay un tema que se llama «{datos['nombre'].strip()}»") from None
        except psycopg.errors.ForeignKeyViolation:
            await con.rollback()
            raise Invalido("El tema padre no existe") from None
        f = await cur.fetchone()
    await con.commit()
    return _tema(f)


async def editar_tema(con, tema_id: int, cambios: dict, *, por: str) -> dict:
    permitidos = ("nombre", "descripcion", "modulo", "vertical", "tipo_equipo", "situacion",
                  "tema_padre_id", "estado")
    cambios = {k: v for k, v in cambios.items() if k in permitidos}
    _validar_tema(cambios)
    if cambios.get("tema_padre_id") == tema_id:
        raise Invalido("Un tema no puede ser su propio padre")
    if "nombre" in cambios:
        cambios["nombre"] = cambios["nombre"].strip()
    sets = ", ".join(f"{k} = %({k})s" for k in cambios)
    sets = (sets + ", " if sets else "") + "modificado_por = %(por)s, fec_mod = now()"
    async with con.cursor() as cur:
        try:
            await cur.execute(
                f"UPDATE agente.tema SET {sets} WHERE tema_id = %(tema_id)s RETURNING {_COLS_TEMA}",
                {**cambios, "por": por, "tema_id": tema_id})
        except psycopg.errors.UniqueViolation:
            await con.rollback()
            raise Invalido("Ya hay otro tema con ese nombre") from None
        except psycopg.errors.ForeignKeyViolation:
            await con.rollback()
            raise Invalido("El tema padre no existe") from None
        f = await cur.fetchone()
    if not f:
        await con.rollback()
        raise Invalido(f"No existe el tema {tema_id}")
    await con.commit()
    return _tema(f)


async def archivar_tema(con, tema_id: int, *, por: str, archivar: bool = True) -> dict:
    """Archivar = 'descartado' (sale de la agenda, no se borra lo capturado)."""
    return await editar_tema(con, tema_id, {"estado": "descartado" if archivar else "pendiente"}, por=por)


async def fijar_orden(con, tema_id: int, prioridad_manual: float | None, *, por: str) -> dict:
    """Orden a mano: le gana al calculado hasta que se libere (None)."""
    if prioridad_manual is not None and not (0 <= prioridad_manual <= 9999):
        raise Invalido("El orden va de 0 a 9999 (más alto, antes se pregunta)")
    async with con.cursor() as cur:
        await cur.execute(
            f"""UPDATE agente.tema SET prioridad_manual = %s, modificado_por = %s, fec_mod = now()
                 WHERE tema_id = %s RETURNING {_COLS_TEMA}""", (prioridad_manual, por, tema_id))
        f = await cur.fetchone()
    if not f:
        await con.rollback()
        raise Invalido(f"No existe el tema {tema_id}")
    await con.commit()
    return _tema(f)


# ============================================================ documentos
def decodificar(contenido_base64: str) -> bytes:
    try:
        return base64.b64decode(contenido_base64, validate=True)
    except (binascii.Error, ValueError):
        raise Invalido("El archivo no llegó bien (base64 inválido)") from None


def formato_de(nombre: str) -> str:
    ext = nombre.lower().rsplit(".", 1)[-1] if "." in nombre else ""
    if ext in ("doc", "xls"):
        raise Invalido(f"El formato .{ext} (Office 97-2003) no se puede leer: guardalo como .{ext}x")
    if ext not in FORMATOS:
        raise Invalido("Se aceptan PDF, Word (.docx), Excel (.xlsx), Markdown o texto")
    return FORMATOS[ext]


def piezas_de_documento(nombre: str, contenido: bytes) -> tuple[str, list[str]]:
    """El formato y los fragmentos de texto de un documento subido."""
    if not contenido:
        raise Invalido("El archivo está vacío")
    if len(contenido) > MAX_BYTES:
        raise Invalido(f"El archivo pasa de {MAX_BYTES // (1024 * 1024)} MB")
    formato = formato_de(nombre)
    if formato == "xlsx":
        piezas = _hojas_xlsx(contenido)
    else:
        if formato == "pdf":
            texto = _texto_pdf(contenido)
        elif formato == "docx":
            texto = _texto_docx(contenido)
        else:
            texto = contenido.decode("utf-8", errors="replace")
        piezas = trocear(texto)
    if not piezas:
        raise Invalido("No encontré texto en el documento (¿es un PDF escaneado?)")
    if len(piezas) > MAX_PIEZAS:
        raise Invalido(f"El documento da más de {MAX_PIEZAS} fragmentos: partilo en documentos más chicos")
    return formato, piezas


def _texto_pdf(contenido: bytes) -> str:
    try:
        from pypdf import PdfReader
        from pypdf.errors import PdfReadError
    except ImportError:  # pragma: no cover - pypdf esta en requirements
        raise Invalido("El motor no tiene instalado el lector de PDF (pypdf)") from None
    try:
        lector = PdfReader(io.BytesIO(contenido))
        return "\n\n".join((p.extract_text() or "") for p in lector.pages)
    except (PdfReadError, ValueError, KeyError):
        raise Invalido("No pude leer el PDF") from None


_W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"


def _zip(contenido: bytes) -> zipfile.ZipFile:
    try:
        z = zipfile.ZipFile(io.BytesIO(contenido))
    except zipfile.BadZipFile:
        raise Invalido("El archivo está dañado o no es del formato que dice su nombre") from None
    if sum(i.file_size for i in z.infolist()) > 20 * MAX_BYTES:
        raise Invalido("El archivo descomprimido es demasiado grande")
    return z


def _texto_docx(contenido: bytes) -> str:
    """Los párrafos de un .docx (las celdas de tablas incluidas), con lo que trae Python."""
    z = _zip(contenido)
    try:
        raiz = ET.fromstring(z.read("word/document.xml"))
    except (KeyError, ET.ParseError):
        raise Invalido("No pude leer el Word: guardalo de nuevo como .docx") from None
    parrafos = []
    for p in raiz.iter(_W + "p"):
        texto = "".join(t.text or "" for t in p.iter(_W + "t")).strip()
        if texto:
            parrafos.append(texto)
    return "\n\n".join(parrafos)


def _hojas_xlsx(contenido: bytes) -> list[str]:
    """Una pieza por hoja: «Hoja: X» y las filas como «a | b | c».

    Si una hoja es muy larga, se parte por filas y cada parte repite el nombre
    de la hoja y el encabezado, para que cada pieza se entienda sola.
    """
    z = _zip(contenido)
    try:
        nombres = set(z.namelist())
        compartidos = []
        if "xl/sharedStrings.xml" in nombres:
            for si in ET.fromstring(z.read("xl/sharedStrings.xml")).iter(_NS + "si"):
                compartidos.append("".join(t.text or "" for t in si.iter(_NS + "t")))
        libro = ET.fromstring(z.read("xl/workbook.xml"))
        rels = {r.get("Id"): r.get("Target", "").lstrip("/")
                for r in ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))}
        piezas: list[str] = []
        for hoja in libro.iter(_NS + "sheet"):
            destino = rels.get(hoja.get(_REL + "id"), "")
            destino = destino if destino.startswith("xl/") else "xl/" + destino
            if destino not in nombres:
                continue
            filas = []
            for fila in ET.fromstring(z.read(destino)).iter(_NS + "row"):
                valores: dict[int, str] = {}
                for c in fila.iter(_NS + "c"):
                    col = _columna(c.get("r")) if c.get("r") else len(valores)
                    t, v = c.get("t"), c.find(_NS + "v")
                    if t == "s" and v is not None:
                        valores[col] = compartidos[int(v.text)]
                    elif t == "inlineStr":
                        valores[col] = "".join(x.text or "" for x in c.iter(_NS + "t"))
                    else:
                        valores[col] = _numero(v.text) if v is not None and v.text else ""
                celdas = [valores.get(i, "").strip() for i in range(max(valores) + 1)] if valores else []
                if any(celdas):
                    filas.append(" | ".join(celdas))
            if filas:
                piezas.extend(_partir_hoja(hoja.get("name") or "Hoja", filas))
        return piezas
    except Invalido:
        raise
    except (KeyError, ET.ParseError, IndexError, ValueError, AttributeError):
        raise Invalido("No pude leer el Excel: guardalo de nuevo como .xlsx") from None


def _partir_hoja(nombre: str, filas: list[str]) -> list[str]:
    cabeza = f"Hoja: {nombre}\n{filas[0]}"
    partes, actual = [], []
    largo = len(cabeza)
    for f in filas[1:]:
        if actual and largo + len(f) + 1 > MAX_PIEZA:
            partes.append(cabeza + "\n" + "\n".join(actual))
            actual, largo = [], len(cabeza)
        actual.append(f)
        largo += len(f) + 1
    partes.append(cabeza + ("\n" + "\n".join(actual) if actual else ""))
    return partes


async def subir_documento(con, *, nombre: str, contenido: bytes, vertical: str, modulo: str,
                          tema_id: int | None, por: str) -> dict:
    """Guarda el documento y deja sus piezas pendientes en la bandeja del curador.

    No gasta vectores: se vectoriza recién al aprobar (lo descartado no cuesta).
    """
    if vertical not in VERTICALES:
        raise Invalido(f"Industria inválida: {vertical}")
    if modulo not in MODULOS:
        raise Invalido(f"Módulo inválido: {modulo}")
    formato, piezas = piezas_de_documento(nombre, contenido)
    async with con.cursor() as cur:
        try:
            await cur.execute(
                """INSERT INTO agente.documento (nombre, formato, vertical, modulo, tema_id, piezas, subido_por)
                   VALUES (%s, %s, %s, %s, %s, %s, %s) RETURNING documento_id, fec_alta""",
                (nombre, formato, vertical, modulo, tema_id, len(piezas), por))
        except psycopg.errors.ForeignKeyViolation:
            await con.rollback()
            raise Invalido(f"No existe el tema {tema_id}") from None
        doc = await cur.fetchone()
        for i, texto in enumerate(piezas, 1):
            await cur.execute(
                """INSERT INTO agente.candidato (contenido, origen, evidencia, modulo, documento_id, propuesto_por)
                   VALUES (%s, 'documento', %s, %s, %s, %s)""",
                (texto, json.dumps({"documento": nombre, "parte": i, "de": len(piezas),
                                    "vertical": vertical, "tema_id": tema_id}),
                 modulo, doc["documento_id"], por))
    await con.commit()
    return {"documento_id": doc["documento_id"], "nombre": nombre, "formato": formato,
            "piezas": len(piezas), "estado": "pendiente", "vista_previa": piezas[0][:300]}


async def listar_documentos(con, *, limite: int = 100) -> list[dict]:
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT d.documento_id, d.nombre, d.formato, d.vertical, d.modulo, d.tema_id,
                      t.nombre AS tema, d.piezas, d.subido_por, d.estado, d.curador, d.comentario,
                      d.fec_alta, d.fec_revision
                 FROM agente.documento d LEFT JOIN agente.tema t USING (tema_id)
                ORDER BY d.fec_alta DESC LIMIT %s""", (limite,))
        return [dict(f) for f in await cur.fetchall()]


# ============================================================= curaduría
async def bandeja(con) -> dict:
    """Una sola bandeja: lo de las entrevistas, los documentos y lo que
    propusieron Quirqui y Kuntur (plan §3, pantalla Curaduría)."""
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT 'hecho' AS tipo, h.hecho_id AS id, h.contenido, h.estado_validacion AS estado,
                      h.confianza, e.nombre AS propuesto_por, t.nombre AS tema,
                      coalesce(t.vertical, 'general') AS vertical, h.modulo, h.fec_alta,
                      h.metadata->>'revisar' AS revisar,
                      -- Lo que opinaron otros expertos: la curadora lo necesita para
                      -- decidir (prueba en navegador 2026-12-03, no se veía).
                      (SELECT coalesce(json_agg(json_build_object(
                                 'experto', e2.nombre, 'veredicto', v.veredicto,
                                 'comentario', v.comentario) ORDER BY v.fec_alta), '[]'::json)
                         FROM agente.validacion_cruzada v
                         JOIN agente.experto e2 ON e2.experto_id = v.experto_id
                        WHERE v.hecho_id = h.hecho_id) AS opiniones
                 FROM agente.hecho h
                 JOIN agente.sesion_entrevista s USING (sesion_id)
                 JOIN agente.experto e ON e.experto_id = s.experto_id
                 LEFT JOIN agente.tema t ON t.tema_id = s.tema_id
                WHERE h.estado_validacion = ANY(%s) AND h.chunk_id IS NULL
                ORDER BY h.fec_alta""", (list(HECHOS_PARA_APROBAR),))
        hechos = [dict(f) for f in await cur.fetchall()]
        await cur.execute(
            """SELECT 'documento' AS tipo, d.documento_id AS id, d.nombre, d.formato, d.piezas,
                      d.subido_por AS propuesto_por, t.nombre AS tema, d.vertical, d.modulo, d.fec_alta,
                      (SELECT left(c.contenido, 400) FROM agente.candidato c
                        WHERE c.documento_id = d.documento_id ORDER BY c.candidato_id LIMIT 1) AS vista_previa
                 FROM agente.documento d LEFT JOIN agente.tema t USING (tema_id)
                WHERE d.estado = 'pendiente' ORDER BY d.fec_alta""")
        documentos = [dict(f) for f in await cur.fetchall()]
        await cur.execute(
            """SELECT 'candidato' AS tipo, candidato_id AS id, contenido, origen, evidencia,
                      empresas_vistas, veces_observado, coalesce(evidencia->>'vertical', 'general') AS vertical,
                      coalesce(modulo, 'general') AS modulo, propuesto_por, fec_alta
                 FROM agente.candidato
                WHERE estado = 'pendiente' AND documento_id IS NULL
                ORDER BY fec_alta""")
        candidatos = [dict(f) for f in await cur.fetchall()]
    for h in hechos:
        h["confianza"] = float(h["confianza"])
    return {"hechos": hechos, "documentos": documentos, "candidatos": candidatos,
            "total": len(hechos) + len(documentos) + len(candidatos)}


async def aprobar(con, cfg: Config, llm, *, tipo: str, id: int, curador: str,
                  texto: str | None = None) -> dict:
    """Pasa a la base de conocimiento de su industria. `con` tiene que ser la
    conexión del CURADOR: con la del motor falla con permission denied (ADR-A4)."""
    texto = (texto or "").strip() or None
    if tipo == "hecho":
        if texto:
            async with con.cursor() as cur:
                await cur.execute(
                    "UPDATE agente.hecho SET contenido = %s WHERE hecho_id = %s AND chunk_id IS NULL "
                    "RETURNING hecho_id", (texto, id))
                if not await cur.fetchone():
                    await con.rollback()
                    raise Invalido(f"No existe el hecho {id}, o ya está aprobado")
        r = await promover(con, cfg, llm, id, curador=curador)
        return {"tipo": "hecho", "id": id, "chunks": [r["chunk_id"]]}
    if tipo == "candidato":
        return await _aprobar_candidatos(con, llm, curador=curador, candidato_id=id, texto=texto)
    if tipo == "documento":
        if texto:
            raise Invalido("Un documento se aprueba entero: para corregirlo, descartalo y subilo de nuevo")
        return await _aprobar_candidatos(con, llm, curador=curador, documento_id=id)
    raise Invalido(f"Tipo inválido: {tipo}")


async def cerrar_y_aprobar(con, con_curador, cfg: Config, llm, *, sesion_id: str, curador: str) -> dict:
    """Cierra la entrevista y aprueba lo que su experto acaba de revisar.

    Para quien es experto y curador a la vez (pedido del PM, 2026-12-16): revisa
    una sola vez, sin pasar por Curaduría. Primero aprueba y al final cierra: si
    algo falla en el medio, la entrevista sigue abierta y se puede reintentar
    (lo ya aprobado no se repite). `con_curador` es la conexión del curador: la
    del motor no puede escribir el conocimiento compartido (ADR-A4).
    """
    async with con.cursor() as cur:
        await cur.execute("SELECT estado FROM agente.sesion_entrevista WHERE sesion_id = %s", (sesion_id,))
        s = await cur.fetchone()
        if not s or s["estado"] != "en_validacion":
            raise Invalido("Esta entrevista no está lista para aprobar: primero ordená lo que contaste")
        await cur.execute("SELECT hecho_id, estado_validacion, chunk_id FROM agente.hecho "
                          "WHERE sesion_id = %s ORDER BY hecho_id", (sesion_id,))
        hechos = await cur.fetchall()
    sin_revisar = sum(1 for h in hechos if h["estado_validacion"] == "borrador")
    if sin_revisar:
        raise Invalido("Te queda 1 frase sin revisar" if sin_revisar == 1
                       else f"Te quedan {sin_revisar} frases sin revisar")
    for h in hechos:
        if h["estado_validacion"] in HECHOS_PARA_APROBAR and h["chunk_id"] is None:
            await promover(con_curador, cfg, llm, h["hecho_id"], curador=curador)
    r = await cerrar_sesion(con, sesion_id)
    return {"sesion_id": sesion_id, "aprobados": r["hechos_validados"]}


_FUENTE_CANDIDATO = {"patron_operativo": "Lo que se repite en los clientes",
                     "plan_accion": "Planes de acción que funcionaron",
                     "feedback": "Feedback de los usuarios",
                     "entrevista": "Entrevistas"}


async def _aprobar_candidatos(con, llm, *, curador: str, candidato_id: int | None = None,
                              documento_id: int | None = None, texto: str | None = None) -> dict:
    async with con.cursor() as cur:
        if documento_id is not None:
            await cur.execute("SELECT nombre, formato, vertical, modulo, estado FROM agente.documento "
                              "WHERE documento_id = %s FOR UPDATE", (documento_id,))
            doc = await cur.fetchone()
            if not doc:
                raise Invalido(f"No existe el documento {documento_id}")
            if doc["estado"] != "pendiente":
                raise Invalido(f"El documento ya está {doc['estado']}")
            await cur.execute(
                """SELECT candidato_id, contenido, tipo_equipo, situacion, modulo, origen, evidencia, propuesto_por
                     FROM agente.candidato WHERE documento_id = %s AND estado = 'pendiente'
                    ORDER BY candidato_id FOR UPDATE""", (documento_id,))
        else:
            await cur.execute(
                """SELECT candidato_id, contenido, tipo_equipo, situacion, modulo, origen, evidencia,
                          propuesto_por, estado, documento_id
                     FROM agente.candidato WHERE candidato_id = %s FOR UPDATE""", (candidato_id,))
        filas = await cur.fetchall()
    if candidato_id is not None:
        if not filas:
            raise Invalido(f"No existe el candidato {candidato_id}")
        if filas[0]["documento_id"] is not None:
            raise Invalido("Esa pieza es de un documento: se aprueba el documento entero")
        if filas[0]["estado"] != "pendiente":
            raise Invalido(f"El candidato ya está {filas[0]['estado']}")
        if texto:
            filas[0]["contenido"] = texto
    if not filas:
        raise Invalido("El documento no tiene piezas pendientes")

    vectores = await llm.embeddings([f["contenido"] for f in filas])

    chunks = []
    async with con.cursor() as cur:
        if documento_id is not None:
            fuente = ("documento", doc["nombre"])
            vertical = doc["vertical"]
        else:
            f0 = filas[0]
            fuente = ("operativo", _FUENTE_CANDIDATO.get(f0["origen"], f0["origen"]))
            vertical = (f0["evidencia"] or {}).get("vertical") or "general"
            if vertical not in VERTICALES:
                vertical = "general"
        await cur.execute(
            """INSERT INTO agente.fuente (tipo, nombre) VALUES (%s, %s)
               ON CONFLICT (tipo, nombre) DO UPDATE SET nombre = EXCLUDED.nombre
               RETURNING fuente_id""", fuente)
        fuente_id = (await cur.fetchone())["fuente_id"]
        for f, v in zip(filas, vectores):
            await cur.execute(
                """INSERT INTO agente.chunk (fuente_id, contenido, embedding, tipo_equipo, situacion,
                        modulo, confianza, metadata, vertical)
                   VALUES (%s, %s, %s::vector, %s, %s, %s, %s, %s::jsonb, %s) RETURNING chunk_id""",
                (fuente_id, f["contenido"], _a_vector(v), f["tipo_equipo"], f["situacion"],
                 f["modulo"] or "general", 0.8,
                 json.dumps({"candidato_id": f["candidato_id"], "origen": f["origen"],
                             "propuesto_por": f["propuesto_por"], "curador": curador,
                             "documento_id": documento_id}),
                 vertical))
            chunk_id = (await cur.fetchone())["chunk_id"]
            chunks.append(chunk_id)
            await cur.execute(
                """UPDATE agente.candidato SET estado = 'aprobado', chunk_id = %s, contenido = %s,
                          curador = %s, fec_revision = now() WHERE candidato_id = %s""",
                (chunk_id, f["contenido"], curador, f["candidato_id"]))
        if documento_id is not None:
            await cur.execute("UPDATE agente.documento SET estado = 'aprobado', curador = %s, "
                              "fec_revision = now() WHERE documento_id = %s", (curador, documento_id))
    await con.commit()
    return {"tipo": "documento" if documento_id is not None else "candidato",
            "id": documento_id if documento_id is not None else candidato_id, "chunks": chunks}


async def descartar(con, *, tipo: str, id: int, curador: str, comentario: str | None = None) -> dict:
    """No pasa al conocimiento. Queda registrado quién lo descartó y por qué."""
    async with con.cursor() as cur:
        if tipo == "hecho":
            await cur.execute(
                """UPDATE agente.hecho SET estado_validacion = 'rechazado', curador = %s, fec_revision = now()
                    WHERE hecho_id = %s AND chunk_id IS NULL AND estado_validacion = ANY(%s)
                    RETURNING hecho_id""", (curador, id, list(HECHOS_PARA_APROBAR) + ["borrador"]))
        elif tipo == "candidato":
            await cur.execute(
                """UPDATE agente.candidato SET estado = 'rechazado', curador = %s, comentario = %s,
                          fec_revision = now()
                    WHERE candidato_id = %s AND estado = 'pendiente' AND documento_id IS NULL
                    RETURNING candidato_id""", (curador, comentario, id))
        elif tipo == "documento":
            await cur.execute(
                """UPDATE agente.documento SET estado = 'descartado', curador = %s, comentario = %s,
                          fec_revision = now()
                    WHERE documento_id = %s AND estado = 'pendiente' RETURNING documento_id""",
                (curador, comentario, id))
            if await cur.fetchone():
                await cur.execute(
                    """UPDATE agente.candidato SET estado = 'rechazado', curador = %s, comentario = %s,
                              fec_revision = now() WHERE documento_id = %s AND estado = 'pendiente'""",
                    (curador, comentario, id))
                await con.commit()
                return {"tipo": tipo, "id": id, "estado": "descartado"}
            await con.rollback()
            raise Invalido(f"No existe el documento {id}, o ya fue curado")
        else:
            raise Invalido(f"Tipo inválido: {tipo}")
        ok = await cur.fetchone()
    if not ok:
        await con.rollback()
        raise Invalido(f"No existe el {tipo} {id}, o ya fue curado")
    await con.commit()
    return {"tipo": tipo, "id": id, "estado": "descartado"}


# ============================================================ conocimiento
# Dar de baja lo viejo (H-87, pedido del PM 2026-12-16). Nada se borra: se retira
# con vigente = false, que es lo que ya respeta la búsqueda de los agentes. Quién,
# cuándo y por qué queda en metadata.historial, sin cambiar la base.
#
# La unidad: una frase (entrevistas y lo aprendido en los clientes) o un documento
# entero. La pantalla manda el número de cualquiera de sus partes.
_DE_A_UNA = ("experto", "operativo")
TIPOS_CONOCIMIENTO = {
    "entrevistas": ("experto",),
    "documentos": ("documento", "manual", "normativa"),
    "clientes": ("operativo",),
    # Salen de los manuales y casos de uso del sistema: se miran, no se tocan acá.
    "ayudas": ("ayuda", "caso_uso"),
}
_SE_CURAN = sum((v for k, v in TIPOS_CONOCIMIENTO.items() if k != "ayudas"), ())
POR_TANDA = 20
# Más permisiva que la búsqueda de los agentes: acá decide una persona.
_DISTANCIA_PANTALLA = 0.65


def _patron(palabra: str) -> str:
    return "%" + palabra.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%"


async def conocimiento(con, cfg: Config, llm, *, q: str | None = None, estado: str = "vigente",
                       vertical: str | None = None, tipo: str | None = None, desde: int = 0) -> dict:
    """Lo que saben los agentes, de a tandas. Con `q` busca por sentido y por palabras."""
    if estado not in ("vigente", "retirado", "todos"):
        raise Invalido(f"Estado inválido: {estado}")
    if vertical and vertical not in VERTICALES:
        raise Invalido(f"Industria inválida: {vertical}")
    if tipo and tipo not in TIPOS_CONOCIMIENTO:
        raise Invalido(f"Tipo inválido: {tipo}")
    q = (q or "").strip()
    vector = None
    if q:
        try:
            vector = _a_vector((await llm.embeddings([q]))[0])
        except LLMError:
            pass  # sin vectores se busca igual, solo por palabras
    async with con.cursor() as cur:
        await cur.execute(
            """
            WITH piezas AS (
                SELECT c.*, f.tipo, f.nombre AS fuente,
                       CASE WHEN f.tipo = ANY(%(de_a_una)s) THEN 'c' || c.chunk_id
                            ELSE 'd' || c.fuente_id || '-' || coalesce(c.metadata->>'documento_id', '') END AS unidad,
                       CASE WHEN %(q)s = '' THEN NULL
                            WHEN c.contenido ILIKE ALL(%(palabras)s) THEN 0
                            ELSE c.embedding <=> %(vector)s::vector END AS distancia
                  FROM agente.chunk c JOIN agente.fuente f USING (fuente_id)
                 WHERE f.tipo = ANY(%(tipos)s)
                   AND (%(estado)s = 'todos' OR c.vigente = (%(estado)s = 'vigente'))
                   AND (%(vertical)s::text IS NULL OR c.vertical = %(vertical)s)
            ), unidades AS (
                SELECT DISTINCT ON (unidad) *, count(*) OVER (PARTITION BY unidad) AS partes
                  FROM piezas
                 WHERE %(q)s = '' OR distancia <= %(max)s
                 ORDER BY unidad, distancia NULLS LAST, chunk_id
            )
            SELECT u.chunk_id AS id, u.tipo, u.fuente, u.contenido, u.vertical, u.modulo, u.vigente,
                   u.metadata, u.fec_alta, t.nombre AS tema,
                   CASE WHEN u.tipo = ANY(%(de_a_una)s) THEN 1 ELSE
                        (SELECT count(*) FROM agente.chunk p WHERE p.fuente_id = u.fuente_id
                            AND p.metadata->>'documento_id' IS NOT DISTINCT FROM u.metadata->>'documento_id') END AS partes
              FROM unidades u
              LEFT JOIN agente.hecho h ON h.hecho_id = (u.metadata->>'hecho_id')::bigint
              LEFT JOIN agente.sesion_entrevista s ON s.sesion_id = h.sesion_id
              LEFT JOIN agente.tema t ON t.tema_id = s.tema_id
             ORDER BY u.distancia NULLS LAST, u.fec_alta DESC, u.chunk_id DESC
             LIMIT %(limite)s OFFSET %(desde)s
            """,
            {"de_a_una": list(_DE_A_UNA), "q": q, "vector": vector,
             "palabras": [_patron(p) for p in q.split()] or ["%"],
             "tipos": list(TIPOS_CONOCIMIENTO[tipo] if tipo else _SE_CURAN), "estado": estado,
             "vertical": vertical or None, "max": _DISTANCIA_PANTALLA,
             "limite": POR_TANDA + 1, "desde": max(0, desde)})
        filas = await cur.fetchall()
    salida = []
    for f in filas[:POR_TANDA]:
        meta = f["metadata"] or {}
        salida.append({
            "id": f["id"], "clase": "frase" if f["tipo"] in _DE_A_UNA else "documento",
            "editable": f["tipo"] in _SE_CURAN, "fuente": f["fuente"], "tipo": f["tipo"],
            "contenido": f["contenido"], "partes": f["partes"], "tema": f["tema"],
            "vertical": f["vertical"], "modulo": f["modulo"], "vigente": f["vigente"],
            "aprobo": meta.get("curador"), "fec_alta": f["fec_alta"],
            "reemplazado_por": meta.get("reemplazado_por"), "historial": meta.get("historial") or []})
    return {"conocimiento": salida, "hay_mas": len(filas) > POR_TANDA}


async def _unidad(cur, id: int) -> list[dict]:
    """Las partes de lo que se eligió en la pantalla, tomadas para cambiarlas."""
    await cur.execute("SELECT c.fuente_id, c.metadata->>'documento_id' AS doc, f.tipo FROM agente.chunk c "
                      "JOIN agente.fuente f USING (fuente_id) WHERE c.chunk_id = %s", (id,))
    u = await cur.fetchone()
    if not u:
        raise Invalido(f"No existe el conocimiento {id}")
    if u["tipo"] not in _SE_CURAN:
        raise Invalido("Esto sale de los manuales y casos de uso del sistema: no se edita acá, se actualiza solo cuando cambian")
    if u["tipo"] in _DE_A_UNA:
        await cur.execute("SELECT * FROM agente.chunk WHERE chunk_id = %s FOR UPDATE", (id,))
    else:
        await cur.execute("SELECT * FROM agente.chunk WHERE fuente_id = %s AND "
                          "metadata->>'documento_id' IS NOT DISTINCT FROM %s ORDER BY chunk_id FOR UPDATE",
                          (u["fuente_id"], u["doc"]))
    return [{**f, "tipo": u["tipo"]} for f in await cur.fetchall()]


async def _marcar(cur, filas: list[dict], *, vigente: bool, accion: str, por: str, motivo: str | None,
                  reemplazado_por: int | None = None) -> None:
    await cur.execute(
        """UPDATE agente.chunk
              SET vigente = %s,
                  metadata = (metadata - 'reemplazado_por') || %s::jsonb || jsonb_build_object('historial',
                      coalesce(metadata->'historial', '[]'::jsonb) || jsonb_build_array(jsonb_build_object(
                          'accion', %s::text, 'por', %s::text, 'motivo', %s::text, 'fecha', now())))
            WHERE chunk_id = ANY(%s)""",
        (vigente, json.dumps({"reemplazado_por": reemplazado_por} if reemplazado_por else {}),
         accion, por, motivo, [f["chunk_id"] for f in filas]))


async def retirar(con, *, id: int, motivo: str, curador: str) -> dict:
    """Los agentes dejan de usarlo. Queda guardado, con quién lo retiró y por qué."""
    motivo = (motivo or "").strip()
    if len(motivo) < 3:
        raise Invalido("Contá por qué lo retirás")
    async with con.cursor() as cur:
        filas = await _unidad(cur, id)
        if not any(f["vigente"] for f in filas):
            raise Invalido("Ya estaba retirado")
        await _marcar(cur, filas, vigente=False, accion="retirado", por=curador, motivo=motivo)
    await con.commit()
    return {"id": id, "estado": "retirado", "partes": len(filas)}


async def reemplazar(con, llm, *, id: int, texto: str, curador: str, motivo: str | None = None) -> dict:
    """Entra la versión nueva y sale la vieja, en la misma operación: nunca conviven."""
    texto = (texto or "").strip()
    if len(texto) < 20:
        raise Invalido("El texto nuevo es muy corto: escribí la frase completa")
    async with con.cursor() as cur:
        filas = await _unidad(cur, id)
        vieja = filas[0]
        if vieja["tipo"] not in _DE_A_UNA:
            raise Invalido("Un documento se reemplaza entero: subí la versión nueva, aprobala y retirá esta")
        if not vieja["vigente"]:
            raise Invalido("Ya estaba retirado: restauralo antes de reemplazarlo")
        if texto == vieja["contenido"].strip():
            raise Invalido("El texto es igual al actual: no hay nada para reemplazar")
        vector = (await llm.embeddings([texto]))[0]
        meta = {k: v for k, v in (vieja["metadata"] or {}).items() if k not in ("historial", "reemplazado_por")}
        meta.update(curador=curador, reemplaza=id)
        await cur.execute(
            """INSERT INTO agente.chunk (fuente_id, contenido, embedding, tipo_equipo, situacion, modulo,
                                         confianza, metadata, vertical)
               VALUES (%s, %s, %s::vector, %s, %s, %s, %s, %s::jsonb, %s) RETURNING chunk_id""",
            (vieja["fuente_id"], texto, _a_vector(vector), vieja["tipo_equipo"], vieja["situacion"],
             vieja["modulo"], vieja["confianza"], json.dumps(meta), vieja["vertical"]))
        nueva = (await cur.fetchone())["chunk_id"]
        await _marcar(cur, filas, vigente=False, accion="reemplazado", por=curador,
                      motivo=(motivo or "").strip() or None, reemplazado_por=nueva)
    await con.commit()
    return {"id": nueva, "reemplaza": id, "estado": "reemplazado"}


async def restaurar(con, *, id: int, curador: str) -> dict:
    """Deshace: vuelve a usarse. Si la había reemplazado otra versión, esa sale."""
    async with con.cursor() as cur:
        filas = await _unidad(cur, id)
        if all(f["vigente"] for f in filas):
            raise Invalido("Ya está en uso")
        sale, siguiente, vistos = None, (filas[0]["metadata"] or {}).get("reemplazado_por"), {id}
        while siguiente and siguiente not in vistos:
            vistos.add(siguiente)
            await cur.execute("SELECT * FROM agente.chunk WHERE chunk_id = %s FOR UPDATE", (siguiente,))
            otra = await cur.fetchone()
            if not otra:
                break
            if otra["vigente"]:
                sale = siguiente
                await _marcar(cur, [otra], vigente=False, accion="retirado", por=curador,
                              motivo="Se restauró la versión anterior")
                break
            siguiente = (otra["metadata"] or {}).get("reemplazado_por")
        await _marcar(cur, filas, vigente=True, accion="restaurado", por=curador, motivo=None)
    await con.commit()
    return {"id": id, "estado": "vigente", "retirado": sale}


# =============================================================== feedback
async def feedback_todas(con, *, limite: int = 50) -> dict:
    """El feedback negativo de TODAS las empresas, para el curador.

    Necesita la conexión del curador: la policy de 037 le deja leer (solo leer)
    interaccion y feedback de todas las empresas. Con la conexión del motor y
    sin empresa fijada, la RLS no devuelve nada, que es lo correcto.
    """
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT coalesce(motivo, 'sin_motivo') AS motivo, count(*) AS cantidad
                 FROM agente.v_feedback_negativo GROUP BY 1 ORDER BY 2 DESC""")
        resumen = await cur.fetchall()
        await cur.execute(
            """SELECT empr_id, count(*) AS cantidad FROM agente.v_feedback_negativo
                GROUP BY 1 ORDER BY 2 DESC""")
        por_empresa = await cur.fetchall()
        await cur.execute("SELECT * FROM agente.v_feedback_negativo LIMIT %s", (min(limite, 200),))
        detalle = await cur.fetchall()
    return {"resumen": resumen, "por_empresa": por_empresa, "detalle": detalle}

