"""El historial de la charla del panel (agente/historial.py, pedido del PM 2026-12-14).

Lo que importa:
  * al abrir se ven las últimas vueltas, de la más vieja a la más nueva;
  * «Cargar mensajes anteriores» trae la tanda anterior, sin repetir, hasta que no hay más;
  * cada persona ve solo su charla, y de su empresa;
  * un empleado no ve lo hablado con Kuntur, aunque esté en la base (R1);
  * las corridas que no son charla (sugerencias al abrir una pantalla) no aparecen.
"""
from __future__ import annotations

import base64
import json
from datetime import datetime, timedelta, timezone

import pytest
from httpx import ASGITransport, AsyncClient

from agente import historial, rag
from agente.config import Config

EMPRESA = 900611
OTRA = 900612
HACE = datetime(2026, 12, 1, 9, 0, tzinfo=timezone.utc)


def _jwt(**claims) -> str:
    def b64(d):
        return base64.urlsafe_b64encode(json.dumps(d).encode()).decode().rstrip("=")
    return f"Bearer {b64({'alg': 'none'})}.{b64(claims)}.firma"


async def _vuelta(con, n, *, empresa=EMPRESA, nick="ana", agente="quirqui", disparador="consulta"):
    await rag.fijar_empresa(con, empresa)
    async with con.cursor() as cur:
        await cur.execute(
            """INSERT INTO agente.interaccion
                   (empr_id, usuario_nick, canal, pregunta, respuesta, agente, disparador, fec_alta)
               VALUES (%s, %s, 'chat_tools', %s, %s, %s, %s, %s)""",
            (empresa, nick, f"pregunta {n}", f"respuesta {n}", agente, disparador,
             HACE + timedelta(minutes=n)))


@pytest.fixture
async def con(con_admin):
    async with con_admin.cursor() as cur:
        for t in ("feedback", "tool_llamada", "interaccion"):
            if t == "feedback":
                await cur.execute("DELETE FROM agente.feedback f USING agente.interaccion i "
                                  "WHERE f.interaccion_id = i.interaccion_id AND i.empr_id IN (%s, %s)",
                                  (EMPRESA, OTRA))
            else:
                await cur.execute(f"DELETE FROM agente.{t} WHERE empr_id IN (%s, %s)", (EMPRESA, OTRA))
    await con_admin.commit()
    try:
        c = await rag.abrir(Config())
    except Exception as e:  # noqa: BLE001
        pytest.skip(f"Base del agente no disponible: {e}")
    try:
        yield c
    finally:
        await c.close()


async def test_se_ve_lo_ultimo_y_se_cargan_las_tandas_anteriores(con):
    import agente.api as mod
    for n in range(1, 26):
        await _vuelta(con, n)
    await con.commit()
    yo = {"Authorization": _jwt(empr_id=EMPRESA, role="4", sub="ana")}
    async with AsyncClient(transport=ASGITransport(app=mod.app), base_url="http://t") as api:
        r = (await api.get("/historial", headers=yo)).json()
        assert [m["pregunta"] for m in r["mensajes"]] == [f"pregunta {n}" for n in range(16, 26)]
        assert r["hay_mas"] is True
        assert r["mensajes"][-1]["respuesta"] == "respuesta 25" and r["mensajes"][-1]["agente"] == "quirqui"

        r2 = (await api.get("/historial", params={"antes": r["mensajes"][0]["fecha"]}, headers=yo)).json()
        assert [m["pregunta"] for m in r2["mensajes"]] == [f"pregunta {n}" for n in range(6, 16)]
        assert r2["hay_mas"] is True

        r3 = (await api.get("/historial", params={"antes": r2["mensajes"][0]["fecha"]}, headers=yo)).json()
        assert [m["pregunta"] for m in r3["mensajes"]] == [f"pregunta {n}" for n in range(1, 6)]
        assert r3["hay_mas"] is False


async def test_cada_uno_ve_solo_su_charla_y_lo_que_puede_usar(con):
    import agente.api as mod
    await _vuelta(con, 1)                                    # Ana con Quirqui
    await _vuelta(con, 2, agente="kuntur")                   # Ana con Kuntur (cuando era administradora)
    await _vuelta(con, 3, nick="beto")                       # un compañero
    await _vuelta(con, 4, empresa=OTRA)                      # misma persona, otra empresa
    await _vuelta(con, 5, disparador="apertura_pantalla")    # sugerencias: no es charla
    await con.commit()
    async with AsyncClient(transport=ASGITransport(app=mod.app), base_url="http://t") as api:
        empleada = {"Authorization": _jwt(empr_id=EMPRESA, role="4", sub="ana")}
        assert [m["pregunta"] for m in (await api.get("/historial", headers=empleada)).json()["mensajes"]] \
            == ["pregunta 1"]
        admin = {"Authorization": _jwt(empr_id=EMPRESA, role="1", sub="ana")}
        r = (await api.get("/historial", headers=admin)).json()
        assert [(m["pregunta"], m["agente"]) for m in r["mensajes"]] == [("pregunta 1", "quirqui"),
                                                                         ("pregunta 2", "kuntur")]
        assert r["hay_mas"] is False
        # Sin usuario en el token no hay charla de quién mostrar.
        assert (await api.get("/historial", headers={"Authorization": _jwt(empr_id=EMPRESA, role="4")})).json() \
            == {"mensajes": [], "hay_mas": False}
        assert (await api.get("/historial", params={"limite": 500}, headers=empleada)).status_code == 422


# ------------------------------------------------- editar un mensaje (H-92)
async def _ids(con):
    await rag.fijar_empresa(con, EMPRESA)
    async with con.cursor() as cur:
        await cur.execute("SELECT interaccion_id::text AS id FROM agente.interaccion WHERE empr_id = %s "
                          "ORDER BY fec_alta", (EMPRESA,))
        return [f["id"] for f in await cur.fetchall()]


async def test_editar_el_ultimo_mensaje_lo_saca_del_historial_sin_borrarlo(con):
    for n in (1, 2):
        await _vuelta(con, n)
    ids = await _ids(con)
    datos = dict(empr_id=EMPRESA, nick="ana", agente="quirqui")
    assert not await historial.reemplazar(con, **datos, interaccion_id=ids[0]), "solo el último"
    assert not await historial.reemplazar(con, **datos | {"nick": "beto"}, interaccion_id=ids[1]), "solo el propio"
    assert await historial.reemplazar(con, **datos, interaccion_id=ids[1])
    r = await historial.leer(con, empr_id=EMPRESA, nick="ana", agentes=["quirqui"])
    assert [m["pregunta"] for m in r["mensajes"]] == ["pregunta 1"]
    assert len(await _ids(con)) == 2


# ------------------------------------------------------- parar una respuesta
async def test_parar_corta_la_consulta_y_solo_la_propia(monkeypatch):
    import asyncio
    import agente.api as api
    from fastapi import HTTPException
    yo, otra = (api.Identidad(empr_id=EMPRESA, usr_id=1, nick=n, rol="1", rol_trazalog=None, autorizacion="")
                for n in ("ana", "beto"))
    corto = []

    async def lenta(*_):
        try:
            await asyncio.sleep(30)
        except asyncio.CancelledError:
            corto.append(True)
            raise
    monkeypatch.setattr(api, "_consultar", lenta)
    pid = "c" * 32
    t = asyncio.create_task(api.consulta(api.ConsultaIn(pregunta="hola", pedido_id=pid), yo, None))
    await asyncio.sleep(0.05)
    await api.consulta_parar(pid, otra)
    await asyncio.sleep(0.05)
    assert not t.done(), "otra persona no la puede parar"
    assert (await api.consulta_parar(pid, yo))["estado"] == "detenida"
    with pytest.raises(HTTPException) as e:
        await t
    assert e.value.status_code == 409 and corto == [True]
    assert (await api.consulta_pendiente(pid, yo))["estado"] == "desconocida"
    # «Parar» llegó antes que la consulta: no arranca.
    await api.consulta_parar("d" * 32, yo)
    with pytest.raises(HTTPException):
        await api.consulta(api.ConsultaIn(pregunta="hola", pedido_id="d" * 32), yo, None)
