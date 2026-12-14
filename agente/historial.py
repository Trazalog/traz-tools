"""El historial de la charla del panel (pedido del PM, 2026-12-14).

Lo que la persona habló con Quirqui y con Kuntur tiene que verse siempre: al
recargar la página, al cambiar de pantalla y, hacia atrás, con «Cargar mensajes
anteriores». No hace falta guardar nada nuevo: cada pregunta y su respuesta ya
quedan en agente.interaccion (R8). Esto solo las lee.

Quién ve qué:
  * la empresa la fija la RLS (fijar_empresa) y además se filtra por empr_id;
  * cada persona ve SOLO su charla (usuario_nick), nunca la de un compañero;
  * solo de los agentes que hoy puede usar: si a alguien le sacan el rol de
    administrador, deja de ver lo que habló con Kuntur (R1).

Las tarjetas (metas, cargas, planes) no se repiten: no se guardan en la
interacción y las que siguen esperando una decisión ya están en «Lo que te
propone Kuntur».
"""
from __future__ import annotations

from datetime import datetime

import psycopg

from agente import rag

# De a cuántas vueltas (pregunta + respuesta) se trae. Al abrir el panel se
# muestran las últimas; «Cargar mensajes anteriores» trae otra tanda.
POR_TANDA = 10
MAX_TANDA = 50


async def leer(con: psycopg.AsyncConnection, *, empr_id: int, nick: str | None,
               agentes: list[str], antes: datetime | None = None,
               limite: int = POR_TANDA) -> dict:
    """Las vueltas más nuevas (o las anteriores a `antes`), de la más vieja a la más nueva.

    `hay_mas` dice si quedan vueltas más viejas para «Cargar mensajes anteriores».
    """
    if not nick or not agentes:
        return {"mensajes": [], "hay_mas": False}
    limite = max(1, min(int(limite), MAX_TANDA))
    await rag.fijar_empresa(con, empr_id)
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT i.interaccion_id, i.agente, i.pregunta, i.respuesta, i.error IS NOT NULL AS con_error,
                      i.fec_alta,
                      (SELECT f.util FROM agente.feedback f
                        WHERE f.interaccion_id = i.interaccion_id
                        ORDER BY f.fec_alta DESC LIMIT 1) AS util
                 FROM agente.interaccion i
                WHERE i.empr_id = %s AND i.usuario_nick = %s AND i.agente = ANY(%s)
                  AND i.disparador = 'consulta' AND i.canal = 'chat_tools'
                  AND i.respuesta IS NOT NULL
                  AND (%s::timestamptz IS NULL OR i.fec_alta < %s::timestamptz)
                ORDER BY i.fec_alta DESC
                LIMIT %s""",
            (empr_id, nick, list(agentes), antes, antes, limite + 1))
        filas = list(await cur.fetchall())
    hay_mas = len(filas) > limite
    filas = filas[:limite]
    mensajes = [{
        "interaccion_id": str(f["interaccion_id"]),
        "agente": f["agente"],
        "pregunta": f["pregunta"],
        "respuesta": f["respuesta"],
        "error": bool(f["con_error"]),
        "util": f["util"],
        "fecha": f["fec_alta"].isoformat(),
    } for f in reversed(filas)]
    return {"mensajes": mensajes, "hay_mas": hay_mas}
