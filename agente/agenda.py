"""Orden de los temas de Faustino según lo que los agentes no supieron contestar.

Decisión del PM (2026-12-03, H-19): en lugar de contar órdenes de trabajo por
tipo de equipo de todos los clientes (no hay un servicio que lo dé sin tocar el
núcleo), el orden sube con las preguntas que Quirqui y Kuntur no supieron
responder. Cada una se asigna al tema con el que comparte más palabras.

DÓNDE SE CORRE: terminal del servidor del motor, una vez por día (junto con el
monitoreo). Usa el usuario de base curador, que es el único que puede leer las
consultas de todas las empresas.

    python -m agente.agenda              recalcula con los últimos 30 días
    python -m agente.agenda --dias 7
"""
from __future__ import annotations

import argparse
import asyncio
import json
import re
import unicodedata

import psycopg

from agente import entrevistador, rag
from agente.config import Config, cargar

DIAS = 30
# Las frases con las que los agentes dicen que no saben (prompts y guardián).
NO_SUPO = ("no tengo registrado%", "%no tengo ese dato confirmado%", "%no pude confirmar un dato%")
# Palabras que no dicen de qué trata una pregunta.
_VACIAS = {"cuales", "cuando", "donde", "porque", "tengo", "tenes", "tienen", "puedo", "hacer",
           "sobre", "entre", "desde", "hasta", "segun", "tiene", "estan", "nuestra", "nuestro",
           "conviene", "cuantas", "cuantos", "cuanto", "planta", "empresa"}


def _raices(texto: str) -> set[str]:
    """Las palabras con contenido, recortadas a 6 letras (chancadora ≈ chancado)."""
    t = unicodedata.normalize("NFKD", (texto or "").lower())
    t = "".join(c for c in t if not unicodedata.combining(c))
    return {p[:6] for p in re.findall(r"[a-zñ]{5,}", t) if p not in _VACIAS}


def asignar(preguntas: list[str], temas: list[dict]) -> dict[int, int]:
    """Cuenta, por tema, las preguntas que le corresponden (las de más palabras en común)."""
    claves = {t["tema_id"]: _raices(f"{t['nombre']} {t.get('tipo_equipo') or ''}") for t in temas}
    huecos: dict[int, int] = {}
    for p in preguntas:
        r = _raices(p)
        puntos = {tid: len(r & c) for tid, c in claves.items()}
        mejor = max(puntos.values(), default=0)
        if mejor == 0:
            continue
        for tid, n in puntos.items():
            if n == mejor:
                huecos[tid] = huecos.get(tid, 0) + 1
    return huecos


async def preguntas_sin_respuesta(con: psycopg.AsyncConnection, dias: int = DIAS) -> list[str]:
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT pregunta FROM agente.interaccion
                WHERE agente IN ('quirqui', 'kuntur') AND disparador = 'consulta' AND error IS NULL
                  AND fec_alta > now() - make_interval(days => %s)
                  AND respuesta ILIKE ANY(%s)""", (dias, list(NO_SUPO)))
        return [f["pregunta"] for f in await cur.fetchall()]


async def recalcular(con: psycopg.AsyncConnection, dias: int = DIAS) -> dict[int, int]:
    """Recalcula la prioridad de todos los temas. Devuelve los huecos por tema."""
    async with con.cursor() as cur:
        await cur.execute("SELECT tema_id, nombre, tipo_equipo FROM agente.tema")
        temas = await cur.fetchall()
    huecos = asignar(await preguntas_sin_respuesta(con, dias), temas)
    await entrevistador.recalcular_prioridades(con, {}, huecos)
    return huecos


async def _correr(cfg: Config, dias: int) -> dict[int, int]:
    if not cfg.dsn_curador:
        raise SystemExit("Falta configurar AGENTE_DB_CURADOR_USER y AGENTE_DB_CURADOR_PASSWORD")
    con = await psycopg.AsyncConnection.connect(cfg.dsn_curador, row_factory=rag.dict_row)
    try:
        return await recalcular(con, dias)
    finally:
        await con.close()


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Recalcula el orden de los temas de Faustino.")
    ap.add_argument("--dias", type=int, default=DIAS)
    a = ap.parse_args(argv)
    print(json.dumps({"huecos_por_tema": asyncio.run(_correr(cargar(), a.dias))}))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
