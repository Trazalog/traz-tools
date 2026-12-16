"""Los casos de uso y las ayudas se actualizan solos (H-89, pedido del PM 2026-12-16).

Su única fuente son los archivos: doctest/catalogo/**/*.yaml y ayuda/*.html. Nadie los
edita en la consola (lo frenan trazalog.py y, en la base, la migración 041). Cuando un
archivo cambia, se reemplaza lo suyo; cuando se borra, o un caso deja de estar
'validado', se saca. Antes había que acordarse de correr la ingesta a mano, y lo
borrado quedaba para siempre.

El motor lo hace al arrancar y cada tanto (AGENTE_SINCRONIZAR_MINUTOS; 0 = apagado).
Solo se vectoriza lo que cambió. A mano, con las credenciales del curador en
AGENTE_DB_CURADOR_*:

    python -m agente.sincronizar
"""
from __future__ import annotations

import asyncio
import hashlib
import json
import logging
import sys
from datetime import datetime
from pathlib import Path

import psycopg
import yaml
from psycopg.rows import dict_row

from .config import Config, cargar
from .fuentes import Pieza, es_caso_uso
from .ingesta import _embeber, piezas_de
from .llm import LLMError, OpenRouter
from .rag import _a_vector

log = logging.getLogger("agente.sincronizar")

TIPOS = ("caso_uso", "ayuda")
CONFIANZA = 0.8
_CANDADO = 890041  # uno solo a la vez, aunque haya varios procesos del motor
# Si de golpe falta más de esta parte, lo más probable es que falte la carpeta y no que
# se hayan borrado tantos: no se toca nada y se avisa.
MAX_BAJAS = 0.5

# Lo último que pasó, para /salud.
ultimo: dict = {}


def leer_archivos(raiz: Path) -> tuple[dict[tuple[str, str], tuple[Path, list[Pieza]]], list[str]]:
    """{(tipo, archivo): piezas} y los archivos que no se entienden (se dejan como están)."""
    salida, rotos = {}, []
    for f in sorted((raiz / "doctest" / "catalogo").rglob("*.yaml")):
        if not es_caso_uso(f):
            continue
        try:
            yaml.safe_load(f.read_text(encoding="utf-8"))
        except (yaml.YAMLError, UnicodeDecodeError):
            rotos.append(f.name)
            continue
        salida["caso_uso", f.name] = (f, piezas_de(f, tipo="documento", modulo="general")[1])
    for f in sorted((raiz / "ayuda").glob("*.html")):
        salida["ayuda", f.name] = (f, piezas_de(f, tipo="documento", modulo="general")[1])
    # Sin piezas: un borrador, un obsoleto, o una página sin secciones. No va.
    return {k: v for k, v in salida.items() if v[1]}, rotos


def _ficha(texto: str, modulo: str, metadata: dict) -> str:
    return json.dumps([texto, modulo, metadata], ensure_ascii=False, sort_keys=True)


def huella(fichas: list[str]) -> str:
    return hashlib.sha256("\n".join(sorted(fichas)).encode()).hexdigest()


async def sincronizar(cfg: Config, llm, *, raiz: Path, solo: str = "%") -> dict:
    """Deja la base igual que los archivos. Devuelve qué cambió.

    solo: patrón LIKE de los nombres que se miran; lo usan las pruebas para no tocar el resto."""
    r = {"revisados": 0, "actualizados": [], "sacados": [], "con_error": []}
    archivos, rotos = await asyncio.to_thread(leer_archivos, raiz)
    r["con_error"] += [f"{n}: no se entiende el archivo, queda lo anterior" for n in rotos]
    r["revisados"] = len(archivos)
    con = await psycopg.AsyncConnection.connect(cfg.dsn_curador, row_factory=dict_row, autocommit=True)
    try:
        async with con.cursor() as cur:
            await cur.execute("SELECT pg_try_advisory_lock(%s) AS mio", (_CANDADO,))
            if not (await cur.fetchone())["mio"]:
                return {**r, "ocupado": True}
            await cur.execute(
                """SELECT f.fuente_id, f.tipo, f.nombre, f.metadata->>'huella' AS huella,
                          coalesce(jsonb_agg(jsonb_build_array(c.contenido, c.modulo, c.metadata))
                                   FILTER (WHERE c.chunk_id IS NOT NULL AND f.metadata->>'huella' IS NULL),
                                   '[]') AS guardado
                     FROM agente.fuente f LEFT JOIN agente.chunk c USING (fuente_id)
                    WHERE f.tipo = ANY(%s) AND f.nombre LIKE %s GROUP BY f.fuente_id""", (list(TIPOS), solo))
            hay = {(f["tipo"], f["nombre"]): f for f in await cur.fetchall()}

        for clave, (archivo, piezas) in archivos.items():
            nueva = huella([_ficha(p.texto, p.modulo, p.metadata) for p in piezas])
            vieja = hay.get(clave)
            if vieja and vieja["huella"] == nueva:
                continue
            if vieja and vieja["huella"] is None and nueva == huella([_ficha(*g) for g in vieja["guardado"]]):
                # Cargado a mano antes de esto y ya está igual: se anota, sin gastar.
                await con.execute("UPDATE agente.fuente SET metadata = metadata || %s::jsonb WHERE fuente_id = %s",
                                  (json.dumps({"huella": nueva}), vieja["fuente_id"]))
                continue
            try:
                vectores = []
                for i in range(0, len(piezas), 32):
                    vectores += await _embeber(llm, [p.texto for p in piezas[i:i + 32]])
            except LLMError as e:
                r["con_error"].append(f"{clave[1]}: {e}; queda lo anterior y se reintenta")
                continue
            listas = [(p, v) for p, v in zip(piezas, vectores) if v is not None]
            if not listas:
                r["con_error"].append(f"{clave[1]}: el servicio lo rechazó, queda lo anterior")
                continue
            async with con.transaction():
                await _reemplazar(con, clave, str(archivo.relative_to(raiz)), listas, nueva)
            r["actualizados"].append(clave[1])

        sobran = [f for k, f in hay.items() if k not in archivos and k[1] not in rotos]
        for tipo in TIPOS:
            bajas, total = [f for f in sobran if f["tipo"] == tipo], sum(k[0] == tipo for k in hay)
            if not bajas:
                continue
            if len(bajas) > max(3, total * MAX_BAJAS):
                r["con_error"].append(f"faltan {len(bajas)} de {total} archivos de tipo {tipo}: "
                                      "parece que falta la carpeta, no se sacó ninguno")
                continue
            await con.execute("DELETE FROM agente.fuente WHERE fuente_id = ANY(%s)",
                              ([f["fuente_id"] for f in bajas],))
            r["sacados"] += [f["nombre"] for f in bajas]
        return r
    finally:
        await con.close()  # suelta el candado


async def _reemplazar(con, clave, uri: str, listas: list, nueva: str) -> None:
    """Sale lo viejo y entra lo nuevo en la misma operación."""
    async with con.cursor() as cur:
        await cur.execute(
            """INSERT INTO agente.fuente (tipo, nombre, uri, metadata) VALUES (%s, %s, %s, %s::jsonb)
               ON CONFLICT (tipo, nombre) DO UPDATE
                  SET uri = EXCLUDED.uri, metadata = agente.fuente.metadata || EXCLUDED.metadata
               RETURNING fuente_id""", (*clave, uri, json.dumps({"huella": nueva})))
        fuente_id = (await cur.fetchone())["fuente_id"]
        await cur.execute("DELETE FROM agente.chunk WHERE fuente_id = %s", (fuente_id,))
        for p, v in listas:
            await cur.execute(
                """INSERT INTO agente.chunk (fuente_id, contenido, embedding, modulo, confianza, metadata, vertical)
                   VALUES (%s, %s, %s::vector, %s, %s, %s::jsonb, 'general')""",
                (fuente_id, p.texto, _a_vector(v), p.modulo, CONFIANZA, json.dumps(p.metadata, ensure_ascii=False)))


async def una_vez(cfg: Config, *, raiz: Path | None = None) -> dict:
    async with OpenRouter(cfg) as llm:
        r = await sincronizar(cfg, llm, raiz=raiz or Path(cfg.fuentes_dir))
    if r["actualizados"] or r["sacados"]:
        log.info("Conocimiento del sistema: actualizados %s, sacados %s", r["actualizados"], r["sacados"])
    for e in r["con_error"]:
        log.warning("Conocimiento del sistema: %s", e)
    return r


async def siempre(cfg: Config) -> None:
    """La tarea de fondo del motor. Un error no la corta ni molesta a las consultas."""
    while True:
        try:
            r = await una_vez(cfg)
            if not r.get("ocupado"):
                ultimo.clear()
                ultimo.update(r, cuando=datetime.now().isoformat(timespec="seconds"))
        except Exception as e:  # noqa: BLE001 - de fondo: se anota y se reintenta
            log.exception("No se pudo actualizar el conocimiento del sistema")
            ultimo.update(cuando=datetime.now().isoformat(timespec="seconds"), con_error=[type(e).__name__])
        await asyncio.sleep(cfg.sincronizar_minutos * 60)


def main() -> int:
    cfg = cargar()
    if not cfg.dsn_curador:
        print("Falta configurar AGENTE_DB_CURADOR_USER y AGENTE_DB_CURADOR_PASSWORD", file=sys.stderr)
        return 2
    r = asyncio.run(una_vez(cfg))
    print(f"Revisados: {r['revisados']}. Actualizados: {r['actualizados'] or 'ninguno'}. "
          f"Sacados: {r['sacados'] or 'ninguno'}.")
    for e in r["con_error"]:
        print(f"aviso: {e}", file=sys.stderr)
    return 1 if r["con_error"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
