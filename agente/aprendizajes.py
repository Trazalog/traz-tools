"""Lo que Quirqui y Kuntur aprenden de cada empresa (D-106, ADR-017).

Decisión del PM (2026-12-07):

  * Cuando un usuario cuenta cómo opera su empresa (una costumbre, una
    restricción, una corrección, una aclaración), el agente lo anota SIEMPRE,
    con la tool del motor agente_anotar_aprendizaje.
  * Lo anotado entra al momento a la memoria privada de esa empresa
    (agente.memoria, origen 'aprendizaje', con RLS) y desde ahí lo usan
    Quirqui y Kuntur, citándolo: «me contaron que…».
  * A la vez queda como candidato a la curaduría de Trazalog. Si el curador lo
    rechaza como conocimiento general, en la empresa sigue igual.
  * Si el usuario después dice lo contrario, el agente cita lo anterior y
    pregunta cuál vale. Cuando el usuario confirma, se anota el que vale con
    'reemplaza': el viejo queda 'desechado' (no se borra: es evidencia).
  * El administrador ve todo lo anotado y puede desecharlo (/kuntur/aprendizajes).

Nada de esto escribe en Tools: solo en la base del agente.
"""
from __future__ import annotations

import json
import logging
import re
from typing import Any

import psycopg

from . import rag
from .llm import LLMError

log = logging.getLogger("agente.aprendizajes")

NOMBRE = "agente_anotar_aprendizaje"
MAX_EN_CONTEXTO = 30        # lo que se le pasa entero al modelo en cada consulta
MAX_LARGO = 400
MIN_LARGO = 8
DISTANCIA_REPETIDO = 0.06   # coseno: por debajo, es lo mismo dicho con otras palabras

DEFINICION = {
    "type": "function",
    "function": {
        "name": NOMBRE,
        "description": (
            "Anota en la memoria de ESTA empresa algo que el usuario te contó de cómo opera: una costumbre, "
            "una restricción, una corrección o una aclaración (por ejemplo «la parada de planta es los martes», "
            "«acá el manto se cambia a los 35 mm», «ese depósito no se usa más»). Anotalo SIEMPRE que te "
            "cuenten algo así, aunque no te lo pidan. No anotes preguntas, lo que ya está cargado en el "
            "sistema, datos personales ni claves. Si choca con algo ya anotado ([memoria:N]), NO lo anotes "
            "todavía: citá lo anterior, preguntá cuál vale y, cuando el usuario confirme que vale lo nuevo, "
            "anotalo con 'reemplaza': N. Si confirma lo anterior, no anotes nada."
        ),
        "parameters": {
            "type": "object",
            "properties": {
                "contenido": {
                    "type": "string",
                    "description": ("Una o dos frases, como un hecho de la empresa y sin nombres de personas: "
                                    "«En la empresa la parada de planta es los martes de 6 a 14»."),
                },
                "sobre": {"type": "string",
                          "description": "Opcional: equipo, sector o tema al que se refiere, en pocas palabras."},
                "reemplaza": {"type": "integer",
                              "description": "Opcional: el N de [memoria:N] que el usuario confirmó que ya no vale."},
            },
            "required": ["contenido"],
        },
    },
}


class AprendizajeInvalido(ValueError):
    """Vuelve al modelo para que lo corrija."""


def _limpio(v: Any, maximo: int) -> str:
    return re.sub(r"\s+", " ", str(v or "")).strip()[:maximo]


def _fecha(ts) -> str:
    return ts.strftime("%d/%m/%Y") if ts else ""


# ------------------------------------------------------------------ anotar
async def anotar(con: psycopg.AsyncConnection, llm, *, empr_id: int, agente: str, usuario: str,
                 argumentos: Any) -> dict:
    """Anota (RLS ya fijado en la empresa). Devuelve lo que ve el modelo."""
    if not isinstance(argumentos, dict):
        raise AprendizajeInvalido("No vino bien armado.")
    contenido = _limpio(argumentos.get("contenido"), MAX_LARGO)
    if len(contenido) < MIN_LARGO:
        raise AprendizajeInvalido("Falta el contenido: qué contó el usuario de cómo opera su empresa.")
    sobre = _limpio(argumentos.get("sobre"), 80) or None
    reemplaza = argumentos.get("reemplaza")
    try:
        reemplaza = int(reemplaza) if reemplaza not in (None, "", 0) else None
    except (TypeError, ValueError):
        raise AprendizajeInvalido("'reemplaza' tiene que ser el número N de [memoria:N].") from None

    viejo = None
    async with con.cursor() as cur:
        if reemplaza is not None:
            await cur.execute(
                "SELECT memoria_id, contenido, candidato_id FROM agente.memoria "
                "WHERE empr_id = %s AND memoria_id = %s AND origen = 'aprendizaje' AND estado = 'vigente'",
                (empr_id, reemplaza))
            viejo = await cur.fetchone()
            if not viejo:
                raise AprendizajeInvalido(f"No hay nada vigente anotado con el número {reemplaza}.")

    try:
        vector = (await llm.embeddings([contenido]))[0] if llm is not None else None
    except LLMError as e:
        # Sin vector igual se anota: entra entero en el contexto (vigentes) aunque
        # no aparezca en la búsqueda por parecido.
        log.warning("Aprendizaje sin vector: %s", e)
        vector = None

    async with con.cursor() as cur:
        # Una empresa nueva todavía no tiene su lugar en la memoria (H-70): se
        # crea acá, solo para la empresa del contexto.
        await cur.execute("SELECT agente.asegurar_particion_actual()")
        if viejo is None:
            # Lo mismo dicho dos veces no se anota dos veces.
            if vector is not None:
                await cur.execute(
                    """SELECT memoria_id FROM agente.memoria
                        WHERE empr_id = %s AND origen = 'aprendizaje' AND estado = 'vigente'
                          AND (lower(contenido) = lower(%s)
                               OR (embedding IS NOT NULL AND embedding <=> %s::vector < %s))
                        ORDER BY embedding <=> %s::vector LIMIT 1""",
                    (empr_id, contenido, rag._a_vector(vector), DISTANCIA_REPETIDO, rag._a_vector(vector)))
            else:
                await cur.execute(
                    "SELECT memoria_id FROM agente.memoria WHERE empr_id = %s AND origen = 'aprendizaje' "
                    "AND estado = 'vigente' AND lower(contenido) = lower(%s) LIMIT 1", (empr_id, contenido))
            ya = await cur.fetchone()
            if ya:
                return {"ya_anotado": ya["memoria_id"], "contenido": contenido,
                        "nota": f"Eso ya estaba anotado para esta empresa [memoria:{ya['memoria_id']}]. "
                                "No hace falta decir nada más sobre la anotación."}

        await cur.execute(
            """INSERT INTO agente.memoria (empr_id, contenido, embedding, origen, entidad_tipo, entidad_id,
                                           metadata, registrado_por, agente)
               VALUES (%s, %s, %s::vector, 'aprendizaje', %s, %s, %s::jsonb, %s, %s)
               RETURNING memoria_id""",
            (empr_id, contenido, rag._a_vector(vector) if vector is not None else None,
             "tema" if sobre else None, sobre, json.dumps({"sobre": sobre} if sobre else {}, ensure_ascii=False),
             usuario, agente))
        nuevo = (await cur.fetchone())["memoria_id"]

        # A la curaduría: el curador decide si sirve para todos (sin datos de la empresa).
        # La industria de la empresa: la curaduría la muestra y, si se aprueba, el
        # conocimiento va a esa industria (ADR-A11). Sin perfil, queda general.
        evidencia = {"empr_id": empr_id, "memoria_id": nuevo, "agente": agente, "usuario": usuario,
                     "sobre": sobre, "vertical": await rag.vertical_de(con, empr_id) or "general"}
        if viejo:
            evidencia["reemplaza"] = {"memoria_id": viejo["memoria_id"], "contenido": viejo["contenido"]}
        await cur.execute(
            """INSERT INTO agente.candidato (contenido, embedding, origen, evidencia, situacion, propuesto_por)
               VALUES (%s, %s::vector, 'aprendizaje', %s::jsonb, %s, %s) RETURNING candidato_id""",
            (contenido, rag._a_vector(vector) if vector is not None else None,
             json.dumps(evidencia, ensure_ascii=False), sobre, f"{agente}:{usuario}"))
        candidato = (await cur.fetchone())["candidato_id"]
        await cur.execute("UPDATE agente.memoria SET candidato_id = %s WHERE empr_id = %s AND memoria_id = %s",
                          (candidato, empr_id, nuevo))

        if viejo:
            await _dar_de_baja(cur, empr_id, viejo["memoria_id"], viejo["candidato_id"], por=usuario,
                               motivo="contradicho", reemplazada_por=nuevo)

    nota = (f"Quedó anotado para esta empresa [memoria:{nuevo}]. Decile al usuario en una línea que lo "
            "anotaste, con sus palabras.")
    if viejo:
        nota += (f" Lo anterior [memoria:{viejo['memoria_id']}] quedó desechado: ya no lo uses, pero queda "
                 "guardado como antecedente.")
    # Lo anotado son palabras del usuario: vuelve al modelo, así el guardián de
    # cifras ve «35 mm» como algo dicho y no inventado al confirmarlo.
    return {"anotado": nuevo, "contenido": contenido,
            **({"reemplazo": viejo["memoria_id"]} if viejo else {}), "nota": nota}


async def _dar_de_baja(cur, empr_id: int, memoria_id: int, candidato_id: int | None, *, por: str,
                       motivo: str, reemplazada_por: int | None = None) -> None:
    await cur.execute(
        """UPDATE agente.memoria
              SET estado = 'desechado', baja_por = %s, motivo_baja = %s, fec_baja = now(),
                  reemplazada_por = %s
            WHERE empr_id = %s AND memoria_id = %s AND estado = 'vigente'""",
        (por, motivo, reemplazada_por, empr_id, memoria_id))
    if candidato_id:
        # Lo que la empresa dice que no vale no se hace general: el candidato pendiente se retira.
        comentario = ("La empresa lo corrigió" + (f" (lo reemplaza el aprendizaje {reemplazada_por})"
                                                   if reemplazada_por else "")
                      if motivo == "contradicho" else f"El administrador lo desechó: {motivo}")
        await cur.execute(
            """UPDATE agente.candidato SET estado = 'rechazado', curador = %s, comentario = %s,
                      fec_revision = now()
                WHERE candidato_id = %s AND estado = 'pendiente'""",
            (f"empresa:{por}", comentario[:300], candidato_id))


# ------------------------------------------------------------------ leer
async def vigentes(con: psycopg.AsyncConnection, limite: int = MAX_EN_CONTEXTO) -> list[dict]:
    """Lo vigente de la empresa del RLS, lo más nuevo primero."""
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT memoria_id, contenido, registrado_por, agente, fec_alta, metadata->>'sobre' AS sobre
                 FROM agente.memoria
                WHERE origen = 'aprendizaje' AND estado = 'vigente'
                ORDER BY fec_alta DESC LIMIT %s""", (limite,))
        return [dict(f) for f in await cur.fetchall()]


def contexto(lista: list[dict]) -> str | None:
    """El bloque que ve el modelo. None si no hay nada anotado."""
    if not lista:
        return None
    lineas = ["## Lo que se anotó de cómo opera esta empresa (lo contaron sus usuarios; privado de ellos)",
              "Usalo al recomendar o planear, y cuando lo uses decí que te lo contaron y cuándo "
              "(«me contaron el 03/12 que…»). Si lo que dice o pide el usuario choca con algo de esto, "
              "citalo y preguntale cuál vale antes de seguir. El [memoria:N] es para vos: no lo muestres.", ""]
    for a in lista:
        etiquetas = [f"lo contó {a['registrado_por'] or 'un usuario'} el {_fecha(a['fec_alta'])}"]
        if a.get("sobre"):
            etiquetas.append(f"sobre: {a['sobre']}")
        lineas.append(f"[memoria:{a['memoria_id']}] ({'; '.join(etiquetas)})\n{a['contenido']}\n")
    return "\n".join(lineas)


async def por_ids(con: psycopg.AsyncConnection, ids: list[int]) -> list[dict]:
    """Los vigentes de esa lista (RLS), en el orden pedido. Los que no existen se ignoran."""
    if not ids:
        return []
    async with con.cursor() as cur:
        await cur.execute(
            "SELECT memoria_id, contenido FROM agente.memoria WHERE origen = 'aprendizaje' "
            "AND estado = 'vigente' AND memoria_id = ANY(%s)", (ids,))
        por_id = {f["memoria_id"]: f["contenido"] for f in await cur.fetchall()}
    return [{"id": i, "texto": por_id[i]} for i in ids if i in por_id]


async def listar(con: psycopg.AsyncConnection) -> dict:
    """Para el administrador: lo vigente y lo desechado, con en qué quedó la curaduría."""
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT m.memoria_id, m.contenido, m.estado, m.registrado_por, m.agente, m.fec_alta,
                      m.metadata->>'sobre' AS sobre, m.reemplazada_por, m.baja_por, m.motivo_baja, m.fec_baja,
                      c.estado AS curaduria
                 FROM agente.memoria m
                 LEFT JOIN agente.candidato c ON c.candidato_id = m.candidato_id
                WHERE m.origen = 'aprendizaje'
                ORDER BY (m.estado = 'vigente') DESC, coalesce(m.fec_baja, m.fec_alta) DESC
                LIMIT 300""")
        filas = [dict(f) for f in await cur.fetchall()]
    for f in filas:
        for k in ("fec_alta", "fec_baja"):
            f[k] = f[k].isoformat() if f[k] else None
    return {"vigentes": [f for f in filas if f["estado"] == "vigente"],
            "desechados": [f for f in filas if f["estado"] == "desechado"][:50]}


async def desechar(con: psycopg.AsyncConnection, *, empr_id: int, memoria_id: int, usuario: str,
                   motivo: str | None) -> bool:
    """El administrador desecha uno vigente de su empresa. False si no existe o ya estaba desechado."""
    async with con.cursor() as cur:
        await cur.execute(
            "SELECT candidato_id FROM agente.memoria WHERE empr_id = %s AND memoria_id = %s "
            "AND origen = 'aprendizaje' AND estado = 'vigente'", (empr_id, memoria_id))
        fila = await cur.fetchone()
        if not fila:
            return False
        await _dar_de_baja(cur, empr_id, memoria_id, fila["candidato_id"], por=usuario,
                           motivo=_limpio(motivo, 200) or "lo desechó el administrador")
    return True
