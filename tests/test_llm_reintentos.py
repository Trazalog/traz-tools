"""El cliente de la IA reintenta los cortes pasajeros del proveedor.

2026-12-03: en el recorrido completo una pregunta a Kuntur terminó en «problema
técnico» por un 502 de OpenRouter; un segundo intento lo resuelve.
"""
from __future__ import annotations

import httpx
import pytest

from agente import llm as modulo
from agente.config import Config


def _cliente(codigos: list[int]) -> tuple[httpx.AsyncClient, list[int]]:
    vistos: list[int] = []

    def responder(_req):
        c = codigos[min(len(vistos), len(codigos) - 1)]
        vistos.append(c)
        return httpx.Response(c, json={"ok": c == 200})
    return httpx.AsyncClient(transport=httpx.MockTransport(responder)), vistos


@pytest.mark.asyncio
@pytest.mark.parametrize("codigo", [429, 502, 503, 504])
async def test_un_corte_pasajero_se_reintenta(monkeypatch, codigo):
    monkeypatch.setattr(modulo, "ESPERA_429", 0)
    cliente, vistos = _cliente([codigo, 200])
    async with modulo.OpenRouter(Config(), cliente) as ia:
        assert await ia._post("/x", {}) == {"ok": True}
    assert vistos == [codigo, 200]


@pytest.mark.asyncio
async def test_un_error_del_pedido_no_se_reintenta(monkeypatch):
    monkeypatch.setattr(modulo, "ESPERA_429", 0)
    cliente, vistos = _cliente([400, 200])
    async with modulo.OpenRouter(Config(), cliente) as ia:
        with pytest.raises(modulo.LLMError):
            await ia._post("/x", {})
    assert vistos == [400]
