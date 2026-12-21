"""Cliente de OpenRouter (ADR-A1: unico proveedor de LLM).

La API es compatible con la de OpenAI, asi que esto sirve para chat con
tool-calling y para embeddings, cambiando solo el modelo por variable de
entorno. Nada de nombres de modelo hardcodeados.
"""
from __future__ import annotations

import asyncio
import json
from dataclasses import dataclass
from typing import Any

import httpx

from . import modelos
from .config import Config


# Segundos de espera ante un 429 (se multiplica por el numero de intento).
REINTENTABLES = {429, 502, 503, 504}
ESPERA_429 = 3.0
# Clave mala (401) o sin saldo (402): no tiene sentido probar otro modelo.
NO_PASAR_AL_RESPALDO = {401, 402}


class LLMError(RuntimeError):
    """Fallo hablando con OpenRouter. Incluye el cuerpo para poder diagnosticar."""

    def __init__(self, mensaje: str, status: int | None = None, cuerpo: Any = None):
        self.status = status
        self.cuerpo = cuerpo
        super().__init__(mensaje)


@dataclass
class Respuesta:
    """Una respuesta del modelo: texto, tools que pidio llamar, y consumo."""

    texto: str
    tool_calls: list[dict]
    modelo: str
    tokens_prompt: int
    tokens_respuesta: int
    # Costo en dolares segun OpenRouter (usage.cost). None si no lo informo.
    costo_usd: float | None = None
    # Quien la sirvio y como (AGENTE-MODELOS-01).
    proveedor: str = ""
    tarea: str = ""
    tokens_razonamiento: int = 0
    # Los modelos que se probaron antes y fallaron: [{"modelo", "error"}].
    fallas: list[dict] | None = None

    @property
    def pide_tools(self) -> bool:
        return bool(self.tool_calls)


class OpenRouter:
    def __init__(self, cfg: Config, cliente: httpx.AsyncClient | None = None):
        self.cfg = cfg
        self._cliente = cliente
        self._propio = cliente is None

    async def __aenter__(self) -> "OpenRouter":
        if self._cliente is None:
            self._cliente = httpx.AsyncClient(timeout=120.0)
        return self

    async def __aexit__(self, *_) -> None:
        if self._propio and self._cliente is not None:
            await self._cliente.aclose()
            self._cliente = None

    @property
    def _headers(self) -> dict[str, str]:
        return {
            "Authorization": f"Bearer {self.cfg.openrouter_api_key}",
            "Content-Type": "application/json",
            # OpenRouter los usa para atribuir el trafico; no son obligatorios.
            "HTTP-Referer": "https://cloudtrazalog.com",
            "X-Title": "Trazalog Agente Minero",
        }

    async def _post(self, ruta: str, cuerpo: dict, segundos: float | None = None) -> dict:
        if self._cliente is None:
            raise LLMError("El cliente HTTP no esta abierto; usar 'async with'.")
        url = f"{self.cfg.openrouter_base_url.rstrip('/')}{ruta}"
        # 429 (limite de uso, comun en los modelos gratuitos) y 502/503/504 (corte
        # pasajero del proveedor; se vio un 502 en la prueba del 2026-12-03): hasta
        # 2 reintentos con espera corta antes de rendirse.
        for intento in range(3):
            try:
                r = await self._cliente.post(url, headers=self._headers, json=cuerpo,
                                             **({"timeout": segundos} if segundos else {}))
            except httpx.TimeoutException as e:
                raise LLMError(f"OpenRouter no contestó en {segundos or 'el tiempo'} s") from e
            except httpx.HTTPError as e:
                raise LLMError(f"No se pudo llegar a OpenRouter: {e}") from e
            if r.status_code not in REINTENTABLES or intento == 2:
                break
            await asyncio.sleep(ESPERA_429 * (intento + 1))
        if r.status_code >= 400:
            try:
                detalle = r.json()
            except (json.JSONDecodeError, ValueError):
                detalle = r.text[:500]
            raise LLMError(
                f"OpenRouter respondio {r.status_code}", r.status_code, detalle
            )
        return r.json()

    async def chat(
        self,
        mensajes: list[dict],
        tools: list[dict] | None = None,
        tarea: str | None = None,
    ) -> Respuesta:
        """Pregunta al modelo de la tarea; si se cae o tarda, pasa al respaldo."""
        eleccion = modelos.para(self.cfg, tarea)
        fallas: list[dict] = []
        for i, modelo in enumerate(eleccion.modelos):
            try:
                rsp = await self._chat_con(modelo, eleccion, mensajes, tools)
            except LLMError as e:
                # Sin clave o sin saldo: es igual para todos los modelos.
                if e.status in NO_PASAR_AL_RESPALDO or i == len(eleccion.modelos) - 1:
                    if fallas:
                        e.args = (f"{e.args[0]} (antes fallaron: "
                                  + ", ".join(f["modelo"] for f in fallas) + ")",)
                    raise
                fallas.append({"modelo": modelo, "error": str(e)[:200]})
                continue
            rsp.tarea, rsp.fallas = eleccion.tarea, fallas or None
            return rsp
        raise LLMError("La lista de modelos está vacía")  # no pasa: para() siempre da uno

    async def _chat_con(self, modelo: str, eleccion: "modelos.Eleccion",
                        mensajes: list[dict], tools: list[dict] | None) -> Respuesta:
        cuerpo: dict[str, Any] = {
            "model": modelo,
            "messages": mensajes,
            "temperature": self.cfg.temperatura,
            "max_tokens": eleccion.max_tokens,
            # Pide que OpenRouter informe el costo de la llamada (R8).
            "usage": {"include": True},
            # Solo proveedores que admiten todo lo que se pide (tools, razonamiento)
            # y, si la lista lo dice, que no guardan ni usan los datos.
            "provider": {"require_parameters": True, "allow_fallbacks": True,
                         **({"data_collection": "deny"} if eleccion.sin_guardar_datos else {})},
        }
        if eleccion.parametro_razonamiento is not None:
            cuerpo["reasoning"] = eleccion.parametro_razonamiento
        if tools:
            cuerpo["tools"] = tools
            cuerpo["tool_choice"] = "auto"

        data = await self._post_aflojando(cuerpo, eleccion.segundos_max)
        # OpenRouter a veces responde 200 con el error adentro (corte del proveedor).
        if data.get("error") and not data.get("choices"):
            err = data["error"]
            raise LLMError(f"OpenRouter: {err.get('message', err) if isinstance(err, dict) else err}",
                           err.get("code") if isinstance(err, dict) else None, data)

        try:
            mensaje = data["choices"][0]["message"]
        except (KeyError, IndexError) as e:
            raise LLMError("Respuesta de OpenRouter sin choices", cuerpo=data) from e

        uso = data.get("usage") or {}
        return Respuesta(
            texto=mensaje.get("content") or "",
            tool_calls=mensaje.get("tool_calls") or [],
            modelo=data.get("model", modelo),
            tokens_prompt=uso.get("prompt_tokens", 0),
            tokens_respuesta=uso.get("completion_tokens", 0),
            costo_usd=uso.get("cost"),
            proveedor=data.get("provider") or "",
            tokens_razonamiento=(uso.get("completion_tokens_details") or {}).get("reasoning_tokens") or 0,
        )

    async def _post_aflojando(self, cuerpo: dict, segundos: float) -> dict:
        """Manda el pedido; si el modelo rechaza un parámetro opcional, lo saca y reintenta.

        - 400 «reasoning is mandatory»: el modelo no deja apagar el razonamiento (Sonnet, GLM).
        - 404 «no endpoints … requested parameters»: ningún proveedor acepta todo lo
          pedido (ej. Sonnet 5.5 no acepta temperature). Se saca temperature y, si
          sigue, se deja de exigir que el proveedor soporte todos los parámetros.
        """
        aflojes = ["temperature", "require_parameters"]
        while True:
            try:
                return await self._post("/chat/completions", cuerpo, segundos)
            except LLMError as e:
                detalle = json.dumps(e.cuerpo or "", ensure_ascii=False).lower()
                if e.status == 400 and "reasoning" in cuerpo and "reasoning" in detalle:
                    cuerpo.pop("reasoning")
                elif e.status == 404 and "parameters" in detalle and aflojes:
                    paso = aflojes.pop(0)
                    if paso == "temperature" and "temperature" in cuerpo:
                        cuerpo.pop("temperature")
                    else:
                        cuerpo["provider"].pop("require_parameters", None)
                        aflojes.clear()
                else:
                    raise

    async def embeddings(self, textos: list[str]) -> list[list[float]]:
        """Vectoriza una lista de textos. Devuelve un vector por texto, en orden."""
        if not textos:
            return []
        data = await self._post(
            # dimensions: los modelos que lo aceptan (nemotron-3.5-embed, text-embedding-3)
            # devuelven el tamaño del esquema; sin esto devuelven el suyo y no entra.
            "/embeddings", {"model": self.cfg.modelo_embeddings, "input": textos,
                            "dimensions": self.cfg.dim_embeddings}
        )
        try:
            filas = sorted(data["data"], key=lambda d: d.get("index", 0))
            vectores = [f["embedding"] for f in filas]
        except (KeyError, TypeError) as e:
            raise LLMError("Respuesta de embeddings con formato inesperado", cuerpo=data) from e

        # Si la dimension no coincide con la del DDL, los INSERT van a fallar
        # despues con un error mucho menos claro que este.
        for v in vectores:
            if len(v) != self.cfg.dim_embeddings:
                raise LLMError(
                    f"El modelo {self.cfg.modelo_embeddings} devolvio vectores de "
                    f"{len(v)} dimensiones, pero el esquema espera "
                    f"{self.cfg.dim_embeddings}. Revisar AGENTE_MODELO_EMBEDDINGS "
                    f"y AGENTE_DIM_EMBEDDINGS, y ver db/agente/README.md."
                )
        return vectores
