"""Modelo de IA por tipo de tarea, con respaldos (AGENTE-MODELOS-01).

2026-12-17: una consulta de F41 falló porque el modelo gratuito tardó más de
120 s y no había a quién pasarle la pregunta. El PM pidió una lista de tipos de
tarea con su modelo, respaldos de modelo y de proveedor, y no gastar de más en
razonamiento.
"""
from __future__ import annotations

import dataclasses
import json
from types import SimpleNamespace

import httpx
import pytest

from agente import llm as modulo
from agente import modelos
from agente.config import Config

OK = {"choices": [{"message": {"content": "hola"}}], "model": "x", "provider": "Prov",
      "usage": {"prompt_tokens": 10, "completion_tokens": 2, "cost": 0.001,
                "completion_tokens_details": {"reasoning_tokens": 0}}}


def _cfg(**kw) -> Config:
    return dataclasses.replace(Config(), modelo="", **kw)


def _cliente(respuestas):
    """respuestas: función (cuerpo) -> httpx.Response. Devuelve el cliente y lo que se pidió."""
    pedidos: list[dict] = []

    def manejar(req):
        cuerpo = json.loads(req.content)
        pedidos.append(cuerpo)
        return respuestas(cuerpo)
    return httpx.AsyncClient(transport=httpx.MockTransport(manejar)), pedidos


def test_la_lista_del_repo_es_valida_y_tiene_todas_las_tareas():
    lista = modelos.leer(Config().modelos_ia)
    assert set(modelos.TAREAS) <= set(lista.tareas)
    for t in lista.tareas.values():
        assert t["modelo"] not in t.get("respaldos", []), "el respaldo no puede ser el mismo modelo"
        assert t.get("respaldos"), "cada tarea necesita al menos un respaldo"


def test_una_lista_rota_avisa_en_la_salud(tmp_path):
    rota = tmp_path / "m.toml"
    rota.write_text('[tareas.consulta_datos]\nmodelo = "a"\n', encoding="utf-8")
    assert any("Lista de modelos" in p for p in _cfg(modelos_ia=rota).validar())


def test_agente_modelo_pisa_la_lista():
    e = modelos.para(dataclasses.replace(Config(), modelo="vendor/forzado"), modelos.PLAN_Y_METAS)
    assert e.modelos == ["vendor/forzado"]


def test_tipo_de_tarea_por_agente_y_planilla():
    kuntur, quirqui = SimpleNamespace(clave="kuntur"), SimpleNamespace(clave="quirqui")
    c = lambda a, p=None: SimpleNamespace(agente=a, planilla_id=p)  # noqa: E731
    assert modelos.tarea_de(c(quirqui)) == modelos.CONSULTA_DATOS
    assert modelos.tarea_de(c(None)) == modelos.CONSULTA_DATOS
    assert modelos.tarea_de(c(kuntur)) == modelos.PLAN_Y_METAS
    assert modelos.tarea_de(c(kuntur, "p1")) == modelos.CARGA_PLANILLA


@pytest.mark.asyncio
async def test_manda_modelo_razonamiento_y_proveedor_sin_guardar_datos():
    cliente, pedidos = _cliente(lambda c: httpx.Response(200, json=OK))
    cfg = _cfg()
    async with modulo.OpenRouter(cfg, cliente) as ia:
        r = await ia.chat([{"role": "user", "content": "x"}], tarea=modelos.CONSULTA_DATOS)
    e = modelos.para(cfg, modelos.CONSULTA_DATOS)
    p = pedidos[0]
    assert p["model"] == e.modelos[0]
    assert p["reasoning"] == modelos.RAZONAMIENTO[e.razonamiento]
    assert p["max_tokens"] == e.max_tokens
    assert p["provider"]["data_collection"] == "deny" and p["provider"]["require_parameters"]
    assert (r.proveedor, r.tarea, r.fallas) == ("Prov", modelos.CONSULTA_DATOS, None)


@pytest.mark.asyncio
@pytest.mark.parametrize("falla", [503, 500, "corte", "error_en_200"])
async def test_si_el_principal_falla_pasa_al_respaldo(monkeypatch, falla):
    monkeypatch.setattr(modulo, "ESPERA_429", 0)
    cfg = _cfg()
    e = modelos.para(cfg, modelos.PLAN_Y_METAS)

    def responder(c):
        if c["model"] != e.modelos[0]:
            return httpx.Response(200, json=OK)
        if falla == "corte":
            raise httpx.ReadTimeout("tarde")
        if falla == "error_en_200":
            return httpx.Response(200, json={"error": {"message": "proveedor caído", "code": 502}})
        return httpx.Response(falla, json={"error": "x"})
    cliente, pedidos = _cliente(responder)
    async with modulo.OpenRouter(cfg, cliente) as ia:
        r = await ia.chat([{"role": "user", "content": "x"}], tarea=modelos.PLAN_Y_METAS)
    assert r.texto == "hola"
    assert pedidos[-1]["model"] == e.modelos[1]
    assert [f["modelo"] for f in r.fallas] == [e.modelos[0]]


@pytest.mark.asyncio
async def test_sin_saldo_no_prueba_otro_modelo():
    cliente, pedidos = _cliente(lambda c: httpx.Response(402, json={"error": "sin saldo"}))
    async with modulo.OpenRouter(_cfg(), cliente) as ia:
        with pytest.raises(modulo.LLMError):
            await ia.chat([{"role": "user", "content": "x"}], tarea=modelos.CONSULTA_DATOS)
    assert len(pedidos) == 1


@pytest.mark.asyncio
async def test_si_todos_fallan_el_error_dice_cuales():
    cliente, _ = _cliente(lambda c: httpx.Response(400, json={"error": "malo"}))
    async with modulo.OpenRouter(_cfg(), cliente) as ia:
        with pytest.raises(modulo.LLMError, match="antes fallaron"):
            await ia.chat([{"role": "user", "content": "x"}], tarea=modelos.CONSULTA_DATOS)


@pytest.mark.asyncio
async def test_modelo_que_no_deja_apagar_el_razonamiento_se_reintenta_sin_pedirlo():
    def responder(c):
        if "reasoning" in c:
            return httpx.Response(400, json={"error": {
                "message": "Reasoning is mandatory for this endpoint and cannot be disabled.", "code": 400}})
        return httpx.Response(200, json=OK)
    cliente, pedidos = _cliente(responder)
    cfg = dataclasses.replace(Config(), modelo="anthropic/claude-sonnet-5.5")
    async with modulo.OpenRouter(cfg, cliente) as ia:
        r = await ia.chat([{"role": "user", "content": "x"}], tarea=modelos.CONSULTA_DATOS)
    assert r.texto == "hola" and len(pedidos) == 2 and "reasoning" not in pedidos[1]


@pytest.mark.asyncio
async def test_modelo_que_no_acepta_temperatura_se_reintenta_sin_ella():
    """Sonnet 5.5 no acepta temperature: con require_parameters OpenRouter da 404."""
    def responder(c):
        if "temperature" in c:
            return httpx.Response(404, json={"error": {
                "message": "No endpoints found that can handle the requested parameters.", "code": 404}})
        return httpx.Response(200, json=OK)
    cliente, pedidos = _cliente(responder)
    cfg = dataclasses.replace(Config(), modelo="anthropic/claude-sonnet-5.5")
    async with modulo.OpenRouter(cfg, cliente) as ia:
        r = await ia.chat([{"role": "user", "content": "x"}], tarea=modelos.CONSULTA_DATOS)
    assert r.texto == "hola" and "temperature" not in pedidos[-1]
    assert pedidos[-1]["provider"]["require_parameters"]


@pytest.mark.asyncio
async def test_si_sigue_sin_proveedor_deja_de_exigir_todos_los_parametros():
    def responder(c):
        if c["provider"].get("require_parameters"):
            return httpx.Response(404, json={"error": {
                "message": "No endpoints found that can handle the requested parameters.", "code": 404}})
        return httpx.Response(200, json=OK)
    cliente, pedidos = _cliente(responder)
    cfg = dataclasses.replace(Config(), modelo="vendor/raro")
    async with modulo.OpenRouter(cfg, cliente) as ia:
        r = await ia.chat([{"role": "user", "content": "x"}], tarea=modelos.CONSULTA_DATOS)
    assert r.texto == "hola" and len(pedidos) == 3
    assert pedidos[-1]["provider"]["data_collection"] == "deny"
