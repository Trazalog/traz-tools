"""Cargas de configuracion que propone Kuntur (ADR-A12).

Las tools de clase 'configuracion' graban: depositos, unidades, tipos, ABM de
Mantenimiento, menus y roles. Kuntur puede usarlas, pero el motor NUNCA las
ejecuta en la charla:

  1. Kuntur "llama" la tool. El motor guarda una carga PROPUESTA
     (agente.carga_propuesta) y le devuelve al modelo que quedo para
     confirmar, sin decir que se grabo.
  2. El panel la muestra como tarjeta con lo que se va a grabar.
  3. El administrador toca "Cargar". Recien ahi se ejecuta la tool, con SU
     token (nunca el de maquina), y queda quien confirmo y que devolvio.

Lo que se ejecuta es exactamente lo que se guardo: la tarjeta solo manda el id
de la carga, no los datos. Una carga vence a las VIGENCIA_HORAS.

Las cinco condiciones de ADR-A12: confirmacion, token del administrador, lista
cerrada (agente.tools_de_configuracion), registro y todo o nada (las cargas de
varias filas van por una sola tool que lo garantiza).
"""
from __future__ import annotations

import json
import re
import time
import uuid
from dataclasses import dataclass

import psycopg

from . import planillas, rag, simulados
from .config import Config
from .mcp_client import ClienteMCP, MCPError

VIGENCIA_HORAS = 24
MAX_FILAS_MUESTRA = 10


class CargaInvalida(ValueError):
    """La carga no se puede confirmar: no existe, ya se respondio o vencio."""


async def de_configuracion(con: psycopg.AsyncConnection, clave_agente: str) -> frozenset[str]:
    """Las tools que este agente solo puede PROPONER (agente.tools_de_configuracion)."""
    async with con.cursor() as cur:
        await cur.execute("SELECT agente.tools_de_configuracion(%s) AS nombre", (clave_agente,))
        return frozenset(f["nombre"] for f in await cur.fetchall())


async def descripcion(con: psycopg.AsyncConnection, tool: str) -> str:
    async with con.cursor() as cur:
        await cur.execute("SELECT descripcion FROM agente.tool WHERE nombre = %s", (tool,))
        f = await cur.fetchone()
    return f["descripcion"] if f else tool


def _filas(argumentos: dict) -> list | None:
    """Si la carga es de varias filas, la lista. Por convencion, el argumento 'filas'."""
    filas = argumentos.get("filas")
    return filas if isinstance(filas, list) else None


def _filas_en_texto(filas: list[str]) -> str:
    """["2", "3", "4"] -> "las filas 2, 3 y 4"; ["5"] -> "la fila 5"."""
    if len(filas) == 1:
        return f"la fila {filas[0]}"
    return "las filas " + ", ".join(filas[:-1]) + " y " + filas[-1]


def _legible(v):
    """Un mapeo {columna: encabezado} como texto, para la tarjeta. Los valores por fila
    ({columna: {fila: valor}}) se agrupan por valor: se mostraba el diccionario crudo,
    «tipo ← {'2': 'EPP', ...}» (prueba en navegador 2026-12-04, F41)."""
    if isinstance(v, str) and v in _LISTAS:
        return _LISTAS[v]
    if isinstance(v, dict) and v and all(isinstance(x, dict) for x in v.values()):
        partes = []
        for col, por_fila in v.items():
            grupos: dict[str, list[str]] = {}
            for fila, valor in sorted(por_fila.items(), key=lambda kv: (len(str(kv[0])), str(kv[0]))):
                grupos.setdefault(str(valor), []).append(str(fila))
            partes.append(f"{_etiqueta(col)}: " + "; ".join(
                f"{valor} en {_filas_en_texto(filas)}" for valor, filas in grupos.items()))
        return " · ".join(partes)
    if isinstance(v, dict):
        return ", ".join(f"{_etiqueta(k)} ← {x}" for k, x in v.items())
    return v


# Lo que ve el administrador en la tarjeta (prueba en navegador 2026-12-03: decía «esta_id»).
ETIQUETAS = {"esta_id": "establecimiento (número)", "depo_id": "depósito (número)",
             "descripcion": "descripción", "lista": "lista", "valor": "valor", "codigo": "código"}
_LISTAS = {"unidades_medida": "unidades de medida", "tipo_articulo": "tipos de artículo",
           "tipos_herramienta": "tipos de herramienta"}


def _etiqueta(clave: str) -> str:
    return ETIQUETAS.get(clave, clave.replace("_", " "))


@dataclass
class Propuesta:
    carga_id: str
    tool: str
    titulo: str
    argumentos: dict

    def tarjeta(self) -> dict:
        """Lo que ve el administrador: que se va a grabar. Con muchas filas, una muestra."""
        filas = _filas(self.argumentos)
        # Para leer, no para ejecutar: lo que se ejecuta es self.argumentos tal cual.
        datos = {_etiqueta(k): _legible(v) for k, v in self.argumentos.items()
                 if k not in ("filas", "planilla_id") and v not in ({}, None, "")}
        return {"carga_id": self.carga_id, "tool": self.tool, "titulo": self.titulo,
                "simulado": self.tool in simulados.SERVICIOS or (self.tool == planillas.NOMBRE and planillas.SIMULADO),
                "datos": datos, "filas": (filas or [])[:MAX_FILAS_MUESTRA],
                "total_filas": len(filas) if filas is not None else None}

    def para_el_modelo(self) -> dict:
        """Lo que vuelve al modelo. Sin 'ya esta': todavia no se grabo nada."""
        filas = _filas(self.argumentos)
        # Cada carga dice si es simulada: sin esto, despues de una simulada Kuntur decia
        # «es simulado» tambien del alta real de un deposito (prueba en navegador 2026-12-04, F40).
        simulado = self.tool in simulados.SERVICIOS or (self.tool == planillas.NOMBRE and planillas.SIMULADO)
        return {"carga_propuesta": self.carga_id, "total_filas": len(filas) if filas is not None else 1,
                "simulado": simulado,
                "nota": "No se grabó nada. Se le muestra al administrador como tarjeta y se graba "
                        "solo si toca «Cargar». Decíselo así; no digas que ya está cargado. "
                        + ("Es una simulación: al cargarla todavía no llega al sistema real; decíselo."
                           if simulado else
                           "Es real: al tocar «Cargar» se graba en el sistema. No digas que es simulado.")}


async def proponer(con: psycopg.AsyncConnection, *, empr_id: int, interaccion_id: str, agente: str,
                   usuario: str, tool: str, argumentos: dict) -> Propuesta:
    carga_id = str(uuid.uuid4())
    async with con.cursor() as cur:
        await cur.execute(
            """
            INSERT INTO agente.carga_propuesta (carga_id, empr_id, interaccion_id, agente, tool,
                                                argumentos, usuario)
            VALUES (%s, %s, %s, %s, %s, %s::jsonb, %s)
            """, (carga_id, empr_id, interaccion_id, agente, tool,
                  json.dumps(argumentos, ensure_ascii=False), usuario))
    return Propuesta(carga_id, tool, await descripcion(con, tool), argumentos)


async def nombrada(con: psycopg.AsyncConnection, *, respuesta: str, usuario: str, minutos: int) -> dict | None:
    """La última carga de esta charla que espera respuesta, si la respuesta habla de ella.

    «La tarjeta con la carga ya está lista», sin tarjeta a la vista, dejaba sin salida (H-92)."""
    if not re.search(r"tarjeta", respuesta, re.I) or not re.search(r"\bcarg", respuesta, re.I):
        return None
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT carga_id::text, tool, argumentos FROM agente.carga_propuesta
                WHERE estado = 'propuesta' AND usuario = %s
                  AND fec_alta > now() - make_interval(mins => %s)
                ORDER BY fec_alta DESC LIMIT 1""", (usuario, minutos))
        f = await cur.fetchone()
    if not f:
        return None
    return Propuesta(f["carga_id"], f["tool"], await descripcion(con, f["tool"]), f["argumentos"]).tarjeta()


async def _pendiente(con: psycopg.AsyncConnection, carga_id: str) -> dict:
    try:
        uuid.UUID(carga_id)
    except ValueError:
        raise CargaInvalida("No existe esa carga") from None
    async with con.cursor() as cur:
        await cur.execute(
            """
            SELECT carga_id, agente, tool, argumentos, estado,
                   fec_alta < now() - make_interval(hours => %s) AS vencida
            FROM agente.carga_propuesta WHERE carga_id = %s FOR UPDATE
            """, (VIGENCIA_HORAS, carga_id))
        f = await cur.fetchone()
    if not f:
        raise CargaInvalida("No existe esa carga")
    if f["estado"] != "propuesta":
        raise CargaInvalida(f"Esa carga ya está {f['estado']}")
    if f["vencida"]:
        async with con.cursor() as cur:
            await cur.execute("UPDATE agente.carga_propuesta SET estado = 'vencida', fec_respuesta = now() "
                              "WHERE carga_id = %s", (carga_id,))
        await con.commit()
        raise CargaInvalida(f"La propuesta venció (dura {VIGENCIA_HORAS} horas). Pedile a Kuntur que la arme de nuevo.")
    return dict(f)


async def confirmar(con: psycopg.AsyncConnection, cfg: Config, *, empr_id: int, carga_id: str,
                    usuario: str, autorizacion: str) -> dict:
    """El administrador toco "Cargar": se ejecuta la tool con SU token.

    Antes se verifica que la tool siga en la lista de configuracion del agente:
    si la sacaron despues de proponerla, no se ejecuta.
    """
    c = await _pendiente(con, carga_id)
    if c["tool"] not in await de_configuracion(con, c["agente"]):
        raise CargaInvalida(f"{c['tool']} ya no está habilitada para {c['agente']}")
    t0 = time.monotonic()
    try:
        if c["tool"] == planillas.NOMBRE:
            # Las filas que vio el administrador (lote 2). Simulada hasta Dnato v3.
            salida = await planillas.ejecutar(con, empr_id, c["argumentos"])
        elif c["tool"] in simulados.SERVICIOS:
            # Deuda tecnica: servicio simulado con la interfaz del real (agente/simulados.py).
            salida = await simulados.ejecutar(con, empr_id, c["tool"], c["argumentos"])
        else:
            async with ClienteMCP(cfg, autorizacion) as mcp:
                salida = await mcp.llamar(c["tool"], c["argumentos"])
        estado, resultado = "ejecutada", {"respuesta": salida}
    except (MCPError, simulados.SimulacionInvalida, planillas.CargaFallida) as e:
        estado, resultado = "fallida", {"error": str(e)[:1000]}
    resultado["ms"] = int((time.monotonic() - t0) * 1000)
    async with con.cursor() as cur:
        await cur.execute(
            "UPDATE agente.carga_propuesta SET estado = %s, confirmado_por = %s, resultado = %s::jsonb, "
            "fec_respuesta = now() WHERE carga_id = %s",
            (estado, usuario, json.dumps(resultado, ensure_ascii=False, default=str), carga_id))
    await con.commit()
    await rag.fijar_empresa(con, empr_id)
    return {"carga_id": carga_id, "estado": estado, **resultado}


async def confirmadas_recientes(con: psycopg.AsyncConnection, horas: int = 24, limite: int = 10) -> list[dict]:
    """Las cargas que el administrador confirmo hace poco, con lo que devolvio el sistema.

    Prueba en navegador (2026-12-03): Kuntur proponia el establecimiento, el
    administrador lo cargaba, y al pedirle el deposito no sabia el numero del
    establecimiento nuevo: el resultado de la tarjeta no le volvia. La empresa
    la fija la RLS (rag.fijar_empresa).
    """
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT tool, argumentos, resultado FROM agente.carga_propuesta
                WHERE estado = 'ejecutada' AND fec_respuesta > now() - make_interval(hours => %s)
                ORDER BY fec_respuesta DESC LIMIT %s""", (horas, limite))
        return list(await cur.fetchall())


def contexto_confirmadas(filas: list[dict]) -> str:
    """Texto para el modelo: que se cargo y que devolvio (los ids nuevos)."""
    lineas = []
    for f in filas:
        resp = (f.get("resultado") or {}).get("respuesta")
        lineas.append(f"- {f['tool']} con {json.dumps(f['argumentos'], ensure_ascii=False)} "
                      f"-> devolvio {json.dumps(resp, ensure_ascii=False)[:300]}")
    return ("Cargas que el administrador ya confirmó en las últimas 24 horas (están grabadas; "
            "usá los números que devolvieron, por ejemplo el del establecimiento nuevo, "
            "y no se los pidas):\n" + "\n".join(lineas))


async def descartar(con: psycopg.AsyncConnection, *, empr_id: int, carga_id: str, usuario: str) -> dict:
    await _pendiente(con, carga_id)
    async with con.cursor() as cur:
        await cur.execute("UPDATE agente.carga_propuesta SET estado = 'descartada', confirmado_por = %s, "
                          "fec_respuesta = now() WHERE carga_id = %s", (usuario, carga_id))
    await con.commit()
    await rag.fijar_empresa(con, empr_id)
    return {"carga_id": carga_id, "estado": "descartada"}
