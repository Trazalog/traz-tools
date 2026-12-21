"""El loop del agente, con OpenRouter mockeado (no gasta tokens).

Las interacciones que estos tests generan quedan en la base con empr_id 900001
--un id alto, reservado para pruebas, que no colisiona con empresas reales--.
No se borran porque el rol del orquestador no tiene DELETE sobre interaccion, y
eso es deliberado (ver test_el_orquestador_no_puede_borrar_interacciones). Para
purgarlas hace falta el rol propietario:

    DELETE FROM agente.interaccion WHERE empr_id >= 900000;

Los tests que necesitan base usan la base real del agente; si no esta
disponible se saltean, asi la suite corre igual en una maquina sin ella.
"""
from __future__ import annotations

import json
import os

import pytest

from agente import rag
from agente.config import Config
from agente.orquestador import Consulta, Orquestador
from conftest import respuesta_texto, respuesta_tool


# --------------------------------------------------------------- infraestructura
async def _conectar_o_saltear() -> object:
    cfg = Config()
    if not cfg.db_password:
        pytest.skip("Sin AGENTE_DB_PASSWORD: se saltean los tests con base")
    try:
        return await rag.abrir(cfg)
    except Exception as e:  # noqa: BLE001
        pytest.skip(f"Base del agente no disponible: {e}")


@pytest.fixture
async def con():
    c = await _conectar_o_saltear()
    try:
        yield c
    finally:
        await c.close()


class MCPFalso:
    """Doble del cliente MCP. Registra lo llamado, sin red."""

    def __init__(self, tools=None, salidas=None):
        self._tools = tools or []
        self._salidas = salidas or {}
        self.llamadas = []

    async def __aenter__(self):
        return self

    async def __aexit__(self, *_):
        return None

    async def listar_tools(self):
        return self._tools

    async def llamar(self, nombre, argumentos):
        from agente.mcp_client import LlamadaTool
        self.llamadas.append(LlamadaTool(nombre, argumentos, "ok", 1))
        return self._salidas.get(nombre, {"ok": True})


def _parchar(monkeypatch, llm, mcp):
    """Sustituye OpenRouter y ClienteMCP dentro del orquestador."""
    import agente.orquestador as mod
    monkeypatch.setattr(mod, "OpenRouter", lambda cfg: llm)
    monkeypatch.setattr(mod, "ClienteMCP", lambda cfg, auth: mcp)


TOOL_EQUIPOS = {
    "type": "function",
    "function": {"name": "man_get_equipos", "description": "equipos",
                 "parameters": {"type": "object", "properties": {}}},
}


# ------------------------------------------------------------------- tests
@pytest.mark.asyncio
async def test_responde_sin_llamar_tools(con, monkeypatch, llm_falso):
    """Una pregunta de conocimiento general no necesita datos del cliente."""
    # Sin cifras: desde R4 (AGENTE-M-04), un numero sin fuente se bloquea. Ese
    # caso esta en tests/test_guardian.py.
    llm = llm_falso([respuesta_texto("Según el desgaste que veas en la inspección.")])
    mcp = MCPFalso(tools=[TOOL_EQUIPOS])
    _parchar(monkeypatch, llm, mcp)

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cada cuánto se cambian las muelas?",
        autorizacion="Bearer t",
    ))

    assert res.respuesta == "Según el desgaste que veas en la inspección."
    assert res.tools_llamadas == []
    assert res.error is None
    assert llm.textos_vectorizados == ["¿Cada cuánto se cambian las muelas?"]


@pytest.mark.asyncio
async def test_llama_una_tool_y_despues_responde(con, monkeypatch, llm_falso):
    """Cuando la pregunta depende de datos, el modelo pide la tool."""
    llm = llm_falso([
        respuesta_tool("man_get_equipos"),
        respuesta_texto("Tenés 3 equipos activos."),
    ])
    mcp = MCPFalso(tools=[TOOL_EQUIPOS], salidas={"man_get_equipos": {"equipos": [1, 2, 3]}})
    _parchar(monkeypatch, llm, mcp)

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cuántos equipos tengo?", autorizacion="Bearer t",
    ))

    assert res.respuesta == "Tenés 3 equipos activos."
    assert [t["tool"] for t in res.tools_llamadas] == ["man_get_equipos"]
    # La salida de la tool tiene que haberle vuelto al modelo como mensaje 'tool'.
    ultimos = llm.llamadas_chat[-1]["mensajes"]
    assert any(m.get("role") == "tool" for m in ultimos)


@pytest.mark.asyncio
async def test_una_tool_que_falla_no_corta_la_conversacion(con, monkeypatch, llm_falso):
    """El error vuelve al modelo como contenido, para que pueda explicarlo.

    Si se propagara como excepcion, el usuario recibiria un error tecnico en
    lugar de "no pude consultar el dato".
    """
    from agente.mcp_client import MCPError

    class MCPQueFalla(MCPFalso):
        async def llamar(self, nombre, argumentos):
            from agente.mcp_client import LlamadaTool
            self.llamadas.append(LlamadaTool(nombre, argumentos, "error", 1, "HTTP 500"))
            raise MCPError(nombre, "HTTP 500")

    llm = llm_falso([
        respuesta_tool("man_get_equipos"),
        respuesta_texto("No pude consultar tus equipos en este momento."),
    ])
    mcp = MCPQueFalla(tools=[TOOL_EQUIPOS])
    _parchar(monkeypatch, llm, mcp)

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cuántos equipos tengo?", autorizacion="Bearer t",
    ))

    assert "No pude consultar" in res.respuesta
    assert res.tools_llamadas[0]["status"] == "error"
    contenido_tool = [
        m for m in llm.llamadas_chat[-1]["mensajes"] if m.get("role") == "tool"
    ][0]["content"]
    assert "error" in json.loads(contenido_tool)


@pytest.mark.asyncio
async def test_si_falla_el_modelo_el_usuario_recibe_un_mensaje_util(con, monkeypatch, llm_falso):
    """Un fallo del LLM no puede salir como stacktrace ni como 500 pelado."""
    from agente.llm import LLMError

    class LLMQueFalla:
        async def __aenter__(self):
            return self

        async def __aexit__(self, *_):
            return None

        async def embeddings(self, textos):
            return [[0.0] * 1023 + [1.0]]

        async def chat(self, mensajes, tools=None, tarea=None):
            raise LLMError("OpenRouter respondio 503", 503)

    _parchar(monkeypatch, LLMQueFalla(), MCPFalso())

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="hola", autorizacion="Bearer t",
    ))

    assert "problema técnico" in res.respuesta
    assert res.error and "LLMError" in res.error


@pytest.mark.asyncio
async def test_corta_si_el_modelo_pide_tools_para_siempre(con, monkeypatch, llm_falso):
    """Sin tope, un modelo que insiste en llamar tools nunca responderia."""
    llm = llm_falso([respuesta_tool("man_get_equipos") for _ in range(10)])
    mcp = MCPFalso(tools=[TOOL_EQUIPOS])
    _parchar(monkeypatch, llm, mcp)

    cfg = Config()
    res = await Orquestador(cfg).responder(con, Consulta(
        empr_id=900001, pregunta="dale", autorizacion="Bearer t",
    ))

    assert res.error == "max_iteraciones alcanzado"
    assert len(llm.llamadas_chat) == cfg.max_iteraciones
    assert res.respuesta  # igual le contesta algo al usuario


@pytest.mark.asyncio
async def test_la_interaccion_queda_registrada(con, monkeypatch, llm_falso):
    """Sin este registro, el feedback no sirve para nada."""
    llm = llm_falso([respuesta_texto("respuesta de prueba")])
    _parchar(monkeypatch, llm, MCPFalso())

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="pregunta de prueba", autorizacion="Bearer t",
    ))

    # interaccion tiene RLS (013): se lee con el contexto de la empresa, igual
    # que lo hace el codigo. Sin esto no se ve nada -- que es lo correcto.
    await rag.fijar_empresa(con, 900001)
    async with con.cursor() as cur:
        await cur.execute(
            "SELECT pregunta, respuesta, modelo, fragmentos_rag, tools_llamadas "
            "FROM agente.interaccion WHERE interaccion_id = %s",
            (res.interaccion_id,),
        )
        fila = await cur.fetchone()

    assert fila is not None, "La interaccion tiene que quedar registrada"
    assert fila["pregunta"] == "pregunta de prueba"
    assert fila["respuesta"] == "respuesta de prueba"
    assert fila["modelo"] == "modelo-de-prueba"


@pytest.mark.asyncio
async def test_el_orquestador_no_puede_borrar_interacciones(con, monkeypatch, llm_falso):
    """El historial no se puede alterar desde el runtime.

    agente_app tiene SELECT/INSERT/UPDATE sobre interaccion, pero NO DELETE. Es
    a proposito: el registro de que se pregunto y que se respondio es el insumo
    del ciclo de mejora y la evidencia de que dijo el agente. Un bug o un abuso
    del orquestador no tiene que poder borrarlo.
    """
    import psycopg

    llm = llm_falso([respuesta_texto("otra respuesta")])
    _parchar(monkeypatch, llm, MCPFalso())
    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="pregunta que no se puede borrar",
        autorizacion="Bearer t",
    ))

    with pytest.raises(psycopg.errors.InsufficientPrivilege):
        async with con.cursor() as cur:
            await cur.execute(
                "DELETE FROM agente.interaccion WHERE interaccion_id = %s",
                (res.interaccion_id,),
            )
    await con.rollback()


@pytest.mark.asyncio
async def test_la_misma_consulta_no_se_repite_en_una_respuesta(con, monkeypatch, llm_falso):
    """Los modelos chicos insisten con la misma tool: la segunda vez no sale al MCP."""
    llm = llm_falso([respuesta_tool("man_get_equipos"), respuesta_tool("man_get_equipos", call_id="c2"),
                     respuesta_texto("Revisé los equipos.")])
    mcp = MCPFalso(tools=[TOOL_EQUIPOS])
    _parchar(monkeypatch, llm, mcp)
    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Qué equipos hay?", autorizacion="Bearer t"))
    assert [ll.tool for ll in mcp.llamadas] == ["man_get_equipos"]
    assert res.respuesta == "Revisé los equipos."


class MCPCaido(MCPFalso):
    """El gateway no responde: falla al pedir la lista de tools."""

    async def listar_tools(self):
        from agente.mcp_client import MCPError
        raise MCPError("initialize", "no se pudo llegar al MCP Gateway: All connection attempts failed")


@pytest.mark.asyncio
async def test_sin_gateway_responde_igual_y_avisa_que_no_vio_los_datos(con, monkeypatch, llm_falso):
    """Antes: "problema técnico". Ahora responde con lo que sabe (2026-11-22)."""
    llm = llm_falso([respuesta_texto("Ahora no puedo ver los datos de tu empresa, pero en general se revisan en cada parada.")])
    _parchar(monkeypatch, llm, MCPCaido())

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cada cuánto se revisan las muelas?", autorizacion="Bearer t",
    ))

    assert res.error is None
    assert "problema técnico" not in res.respuesta
    assert any(c.get("control") == "mcp_no_disponible" for c in res.controles)


def test_la_respuesta_no_muestra_nombres_internos_de_herramientas():
    """Prueba en navegador 2026-12-03 (H-6): Kuntur escribió «dalo de alta con
    `core_alta_establecimiento`». El administrador no programa."""
    from agente.orquestador import sin_nombres_internos
    t = sin_nombres_internos(
        "Primero hay que darlo de alta con `core_alta_establecimiento` y después con alm_get_stock.",
        {"alm_get_stock"})
    assert "core_alta" not in t and "alm_get_stock" not in t and "`" not in t
    assert "el alta de establecimientos" in t
    assert sin_nombres_internos("Tenés 3 artículos.", {"alm_get_stock"}) == "Tenés 3 artículos."


def test_tampoco_muestra_campos_internos():
    from agente.orquestador import sin_nombres_internos
    t = sin_nombres_internos("Necesito el ID del establecimiento (el `esta_id`) y la `unidad_medida`.", set())
    assert "esta_id" not in t and "`" not in t and "unidad medida" in t


def test_kuntur_sabe_lo_que_devolvio_una_carga_confirmada():
    """Prueba en navegador 2026-12-03: después de cargar el establecimiento,
    Kuntur pedía su número para crear el depósito."""
    from agente import cargas
    t = cargas.contexto_confirmadas([{"tool": "core_alta_establecimiento", "argumentos": {"nombre": "Planta Central"},
                                      "resultado": {"respuesta": {"respuesta": {"esta_id": "141"}}}}])
    assert "141" in t and "Planta Central" in t


def test_la_tarjeta_de_carga_no_muestra_nombres_de_campos():
    from agente.cargas import Propuesta
    t = Propuesta("x", "alm_alta_deposito", "Alta", {"nombre": "Depósito", "esta_id": "141",
                                                      "descripcion": "Principal"}).tarjeta()
    assert "esta_id" not in t["datos"] and t["datos"]["establecimiento (número)"] == "141"
    t = Propuesta("x", "core_alta_valor", "Alta", {"lista": "unidades_medida", "valor": "litro"}).tarjeta()
    assert t["datos"]["lista"] == "unidades de medida"


def test_no_deja_texto_entre_acentos_graves():
    from agente.orquestador import sin_nombres_internos
    assert sin_nombres_internos('Falta `tipo`: la columna `"Cod. interno"` va en código.', set()) == \
        'Falta tipo: la columna "Cod. interno" va en código.'


def test_una_herramienta_sin_nombre_propio_se_nombra_por_su_area():
    """Prueba en navegador 2026-12-05: «stock del sistema (la función que corresponde)»."""
    from agente.orquestador import sin_nombres_internos
    t = sin_nombres_internos("Fuente: stock del sistema (alm_get_stock).", {"alm_get_stock"})
    assert t == "Fuente: stock del sistema (la consulta de almacenes)."
