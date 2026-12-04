"""Cliente MCP: la unica via por la que el agente ve datos del cliente (ADR-A3).

Dos modos, por AGENTE_MCP_MODO:

  apim  El camino real. Habla el protocolo MCP (JSON-RPC) contra el Virtual MCP
        Server del gateway, reenviando el Bearer del usuario TAL CUAL llego. El
        APIM ya lo valido y de el deriva el empr_id, asi que el agente no
        resuelve identidad ni la puede falsear.

  mi    Camino de desarrollo. REST directo al MI con X-JWT-Assertion, para
        poder trabajar sin un APIM levantado. Mismo contrato de tools, misma
        sequence de identidad en el MI. NO USAR fuera de desarrollo: el MI
        decodifica la assertion sin validar la firma, porque en el flujo real
        eso lo hace el gateway.

Regla de oro que este modulo respeta y hace cumplir: el empr_id NUNCA viaja
como parametro. Sale del token, y el token viene del usuario.
"""
from __future__ import annotations

import json
import string
from dataclasses import dataclass, field
from typing import Any
from urllib.parse import quote, urlencode

import httpx

from .config import Config

PROTOCOL_VERSION = "2025-06-18"


# Almacenes guarda «sin vencimiento» como una fecha lejana (3000-12-31). Esos
# lotes no son «vencidos o próximos a vencer»: si llegan a la IA, los muestra
# como «Sin vencimiento real (fecha 3000-12-31, placeholder)» (prueba en
# navegador 2026-12-03, F05).
_SIN_VENCIMIENTO = "2999"


def depurar(nombre: str, salida: Any) -> Any:
    """Saca de una respuesta lo que es una convención interna y no un dato."""
    if nombre != "alm_get_vencimientos":
        return salida

    def limpiar(x):
        if isinstance(x, list):
            return [limpiar(e) for e in x
                    if not (isinstance(e, dict) and str(e.get("fec_vencimiento") or "")[:4] > _SIN_VENCIMIENTO)]
        if isinstance(x, dict):
            return {k: limpiar(v) for k, v in x.items()}
        return x
    return limpiar(salida)


class MCPError(RuntimeError):
    def __init__(self, tool: str, mensaje: str, status: int | None = None, cuerpo: Any = None):
        self.tool, self.status, self.cuerpo = tool, status, cuerpo
        super().__init__(f"{tool}: {mensaje}")


@dataclass
class LlamadaTool:
    """Traza de una llamada, para guardar en agente.interaccion.tools_llamadas."""

    tool: str
    argumentos: dict
    status: str
    latencia_ms: int
    error: str | None = None

    def a_dict(self) -> dict:
        d = {
            "tool": self.tool, "argumentos": self.argumentos,
            "status": self.status, "latencia_ms": self.latencia_ms,
        }
        if self.error:
            d["error"] = self.error
        return d


@dataclass
class ClienteMCP:
    cfg: Config
    autorizacion: str          # el header Authorization del usuario, tal cual llego
    cliente: httpx.AsyncClient | None = None
    llamadas: list[LlamadaTool] = field(default_factory=list)
    _tools: list[dict] | None = None
    _session_id: str | None = None

    async def __aenter__(self) -> "ClienteMCP":
        if self.cliente is None:
            self.cliente = httpx.AsyncClient(timeout=float(self.cfg.mcp_timeout))
            self._propio = True
        return self

    async def __aexit__(self, *_) -> None:
        if getattr(self, "_propio", False) and self.cliente is not None:
            await self.cliente.aclose()
            self.cliente = None

    # ------------------------------------------------------------------ auth
    @property
    def _headers(self) -> dict[str, str]:
        h = {"Content-Type": "application/json", "Accept": "application/json, text/event-stream"}
        if self.cfg.mcp_modo == "apim":
            # Passthrough: el token del usuario va tal cual. El agente no lo
            # reemite, no lo modifica y no le agrega claims.
            h["Authorization"] = self.autorizacion
        else:
            # En modo MI la assertion viaja en su propio header; el valor lo
            # arma quien construye el cliente (ver scripts/dev/mcp_tools_client.py).
            h["X-JWT-Assertion"] = self.autorizacion.removeprefix("Bearer ").strip()
        if self._session_id:
            h["Mcp-Session-Id"] = self._session_id
        return h

    # ------------------------------------------------------------- JSON-RPC
    async def _rpc(self, metodo: str, params: dict | None = None) -> dict:
        if self.cliente is None:
            raise MCPError(metodo, "El cliente HTTP no esta abierto; usar 'async with'.")
        cuerpo = {"jsonrpc": "2.0", "id": 1, "method": metodo}
        if params is not None:
            cuerpo["params"] = params
        try:
            r = await self.cliente.post(self.cfg.mcp_url, headers=self._headers, json=cuerpo)
        except httpx.HTTPError as e:
            raise MCPError(metodo, f"no se pudo llegar al MCP Gateway: {e}") from e

        # El gateway devuelve el id de sesion en el primer intercambio.
        if "Mcp-Session-Id" in r.headers:
            self._session_id = r.headers["Mcp-Session-Id"]

        if r.status_code >= 400:
            raise MCPError(metodo, f"HTTP {r.status_code}", r.status_code, r.text[:500])

        try:
            data = _parsear_respuesta(r.text)
        except ValueError as e:
            raise MCPError(metodo, str(e), r.status_code, r.text[:500]) from e

        if "error" in data:
            raise MCPError(metodo, str(data["error"]), r.status_code, data["error"])
        return data.get("result", {})

    async def inicializar(self) -> None:
        if self.cfg.mcp_modo != "apim":
            return
        await self._rpc("initialize", {
            "protocolVersion": PROTOCOL_VERSION,
            "capabilities": {},
            "clientInfo": {"name": "trazalog-agentes", "version": "0.2.0"},
        })

    # ------------------------------------------------------------------ API
    async def listar_tools(self) -> list[dict]:
        """Las tools disponibles, en el formato que espera OpenAI/OpenRouter."""
        if self._tools is not None:
            return self._tools
        if self.cfg.mcp_modo != "apim":
            self._tools = _TOOLS_DEV
            return self._tools

        await self.inicializar()
        result = await self._rpc("tools/list")
        self._tools = [
            {
                "type": "function",
                "function": {
                    "name": t["name"],
                    "description": t.get("description", ""),
                    "parameters": t.get("inputSchema") or {"type": "object", "properties": {}},
                },
            }
            for t in result.get("tools", [])
        ]
        return self._tools

    async def llamar(self, nombre: str, argumentos: dict) -> Any:
        """Ejecuta una tool. El empr_id NO va aca: sale del token."""
        if "empr_id" in argumentos:
            # Defensa explicita: si el modelo alucina un empr_id, se descarta
            # antes de salir. La identidad la resuelve el gateway, no el agente.
            argumentos = {k: v for k, v in argumentos.items() if k != "empr_id"}

        import time
        t0 = time.monotonic()
        try:
            if self.cfg.mcp_modo == "apim":
                result = await self._rpc("tools/call", {"name": nombre, "arguments": argumentos})
                salida = _contenido_mcp(result)
            else:
                salida = await self._llamar_rest(nombre, argumentos)
        except MCPError as e:
            self.llamadas.append(LlamadaTool(
                nombre, argumentos, "error",
                int((time.monotonic() - t0) * 1000), str(e)[:300],
            ))
            raise
        self.llamadas.append(LlamadaTool(
            nombre, argumentos, "ok", int((time.monotonic() - t0) * 1000)
        ))
        return depurar(nombre, salida)

    # ------------------------------------------------------- modo desarrollo
    async def _llamar_rest(self, nombre: str, argumentos: dict) -> Any:
        if nombre in _ESCRITURAS_PLAN_DEV or nombre in _ALTAS_CONFIG_DEV:
            return await self._escribir_rest(nombre, argumentos)
        ruta = _RUTAS_DEV.get(nombre)
        if ruta is None:
            raise MCPError(nombre, "tool desconocida en modo 'mi'")
        if nombre.startswith("kpi_"):
            argumentos = {_ALIAS_DEV.get(k, k): v for k, v in argumentos.items()}
        # Los argumentos que no van en la ruta salen como parametros de la URL
        # (por ejemplo, tar_get_tareas?hito_id=3). Vacios o nulos no se mandan.
        en_ruta = {f for _, f, _, _ in string.Formatter().parse(ruta) if f}
        faltan = en_ruta - set(argumentos)
        if faltan:
            raise MCPError(nombre, f"falta {', '.join(sorted(faltan))}")
        resto = {k: (str(v).lower() if isinstance(v, bool) else str(v))
                 for k, v in argumentos.items() if k not in en_ruta and v not in (None, "")}
        url = self.cfg.mcp_url.rstrip("/") + ruta.format(
            **{k: quote(str(argumentos[k]), safe="") for k in en_ruta})
        if resto:
            url += "?" + urlencode(resto)
        try:
            r = await self.cliente.get(url, headers=self._headers)
        except httpx.HTTPError as e:
            raise MCPError(nombre, f"no se pudo llegar al MI: {e}") from e
        if r.status_code >= 400:
            raise MCPError(nombre, f"HTTP {r.status_code}", r.status_code, r.text[:500])
        try:
            return r.json()
        except (json.JSONDecodeError, ValueError):
            return r.text


    async def _escribir_rest(self, nombre: str, argumentos: dict) -> Any:
        """Las altas y bajas del plan de accion de Kuntur (AGENTE-CO-04).

        Solo las usa planes.aceptar() cuando el administrador toco "Aceptar":
        no estan en _TOOLS_DEV, asi que el modelo nunca las ve ni las puede pedir.
        Los datos viajan en el cuerpo JSON, como los espera la fachada."""
        metodo, ruta = _ESCRITURAS_PLAN_DEV.get(nombre) or _ALTAS_CONFIG_DEV[nombre]
        url = self.cfg.mcp_url.rstrip("/") + ruta
        try:
            r = await self.cliente.request(metodo, url, headers=self._headers, json=argumentos)
        except httpx.HTTPError as e:
            raise MCPError(nombre, f"no se pudo llegar al MI: {e}") from e
        if r.status_code >= 400:
            raise MCPError(nombre, f"HTTP {r.status_code}", r.status_code, r.text[:500])
        try:
            return r.json()
        except (json.JSONDecodeError, ValueError):
            return r.text


def _parsear_respuesta(texto: str) -> dict:
    """El gateway puede responder JSON o Server-Sent Events."""
    texto = texto.strip()
    if texto.startswith("{"):
        return json.loads(texto)
    for linea in texto.splitlines():
        if linea.startswith("data:"):
            return json.loads(linea[5:].strip())
    raise ValueError("respuesta que no es ni JSON ni SSE")


def _contenido_mcp(result: dict) -> Any:
    """Desempaqueta el content de un tools/call a algo usable."""
    contenido = result.get("content") or []
    textos = [c.get("text", "") for c in contenido if c.get("type") == "text"]
    crudo = "\n".join(textos) if textos else json.dumps(result)
    try:
        return json.loads(crudo)
    except (json.JSONDecodeError, ValueError):
        return crudo


# --- Tools del modo desarrollo -------------------------------------------
# Subconjunto de las tools reales, con las rutas REST del MI. Cubre las DOS
# areas del agente: mantenimiento (man_) y almacenes (alm_). Solo lectura: el
# modo dev no expone escritura para no crear OTs ni pedidos sin querer mientras
# se prueba. En modo apim el gateway publica tambien las de escritura, pero el
# orquestador las filtra con la lista blanca del agente (ADR-A8, 012-tools.sql).
_RUTAS_DEV = {
    # Mantenimiento
    "man_get_equipos": "/man/equipos",
    "man_get_equipo": "/man/equipo/{equi_id}",
    "man_get_ots": "/man/ot",
    "man_get_ot": "/man/ot/{id_solicitud}",
    "man_get_preventivos": "/man/preventivos",
    "man_get_lecturas": "/man/lecturas",
    "man_get_kpi_disponibilidad": "/man/kpi/disponibilidad",
    "man_get_kpi_mttr": "/man/kpi/mttr",
    "man_get_kpi_mttf": "/man/kpi/mttf",
    "man_get_kpi_fallas": "/man/kpi/fallas",
    # Almacenes
    "alm_get_stock": "/alm/stock",
    "alm_get_depositos": "/alm/depositos",
    "alm_get_movimientos": "/alm/movimientos",
    "alm_get_movimientos_internos": "/alm/movimientos-internos",
    "alm_get_entregas": "/alm/entregas",
    "alm_get_vencimientos": "/alm/vencimientos",
    "alm_get_pedidos_materiales": "/alm/pedidos",
    "alm_get_pedido_material": "/alm/pedido/{pema_id}",
    # Empresa (las tres de este bloque, sin ruta hasta la prueba en navegador 2026-12-04)
    "core_get_empresa_actual": "/core/empresa",
    # Tareas (AGENTE-TAR-01)
    "tar_get_pedidos": "/tar/pedidos",
    "tar_get_pedido": "/tar/pedido/{petr_id}",
    "tar_get_tareas": "/tar/tareas",
    "tar_get_atrasadas": "/tar/atrasadas",
    # Panol. Faltaban igual que los indicadores: «Funciones sin usar» y las sugerencias de
    # certificaciones fallaban con "tool desconocida" (prueba en navegador 2026-12-04).
    "pan_get_herramientas": "/pan/herramientas",
    "pan_get_herramienta": "/pan/herramienta/{herr_id}",
    "pan_get_movimientos": "/pan/movimientos",
    "pan_get_certificaciones": "/pan/certificaciones",
    # Indicadores (KPI-TOOLS, ADR-A9). Faltaban: Kuntur, la revision diaria de metas y
    # las mediciones recibian "tool desconocida" (prueba en navegador 2026-12-04, F32).
    "kpi_get_valor": "/kpi/valor",
    "kpi_get_historico": "/kpi/historico",
    "kpi_get_objetivos": "/kpi/objetivos",
    "kpi_get_desvios": "/kpi/desvios",
}

# Las mediciones guardan el indicador como {"kpi": ...}; la operacion lo recibe como nombre.
_ALIAS_DEV = {"kpi": "nombre"}

# Escrituras del plan de accion (anexo A del analisis de impacto, aprobado el
# 2026-11-22). No son tools del modelo: las llama planes.DestinoMCP al aceptar.
_ESCRITURAS_PLAN_DEV = {
    "tar_alta_pedido": ("POST", "/tar/pedido"),
    "tar_alta_hito": ("POST", "/tar/hito"),
    "tar_alta_tarea": ("POST", "/tar/tarea"),
    "tar_baja_pedido": ("DELETE", "/tar/pedido"),
    "tar_baja_tarea": ("DELETE", "/tar/tarea"),
}

# Altas de configuracion de Kuntur (ADR-A12, script 027; H-4). A diferencia de
# las del plan, el modelo SI las ve: pedirlas no graba nada, deja una carga
# PROPUESTA (agente/cargas.py). Se ejecutan recien cuando el administrador toca
# "Cargar", con su token, en su empresa.
_ALTAS_CONFIG_DEV = {
    "core_alta_establecimiento": ("POST", "/core/establecimiento"),
    "alm_alta_deposito": ("POST", "/alm/deposito"),
    "core_alta_valor": ("POST", "/core/valor"),
}


def _tool(nombre: str, descripcion: str, propiedades: dict | None = None,
          requeridos: list[str] | None = None) -> dict:
    esquema: dict = {"type": "object", "properties": propiedades or {}}
    if requeridos:
        esquema["required"] = requeridos
    return {"type": "function",
            "function": {"name": nombre, "description": descripcion,
                         "parameters": esquema}}


# Los KPI de mantenimiento exigen el periodo: sin fechas la fachada corta con
# error (y hasta el arreglo de toolsFault, tarda el timeout entero).
_PERIODO = {
    "fec_inicio": {"type": "string", "description": "Desde, formato AAAA-MM-DD (por ejemplo, hace 90 dias)"},
    "fec_fin": {"type": "string", "description": "Hasta, formato AAAA-MM-DD (por ejemplo, hoy)"},
}

# Las descripciones importan: son lo unico que el modelo lee para decidir si
# una tool sirve. Una descripcion vaga hace que no la llame cuando deberia.
_TOOLS_DEV = [
    # --- Mantenimiento ---------------------------------------------------
    _tool("man_get_equipos",
          "Lista los equipos de la empresa del usuario, con su codigo, sector y estado."),
    _tool("man_get_equipo",
          "Ficha completa de un equipo: datos, ubicacion y componentes.",
          {"equi_id": {"type": "string", "description": "Id del equipo"}}, ["equi_id"]),
    _tool("man_get_ots",
          "Ordenes de trabajo de la empresa: estado, equipo, asignado y fechas."),
    _tool("man_get_ot",
          "Una orden de trabajo con su detalle: equipo, tareas, estado, asignado y fechas.",
          {"id_solicitud": {"type": "string", "description": "Numero de la orden de trabajo"}}, ["id_solicitud"]),
    _tool("man_get_preventivos",
          "Planes de mantenimiento preventivo y su frecuencia."),
    _tool("man_get_lecturas",
          "Lecturas de horometro y contadores de los equipos."),
    _tool("man_get_kpi_disponibilidad",
          "Disponibilidad de los equipos: porcentaje de tiempo en condiciones de operar, en un periodo.",
          _PERIODO, ["fec_inicio", "fec_fin"]),
    _tool("man_get_kpi_mttr",
          "MTTR: tiempo medio de reparacion en un periodo. Cuanto se tarda en volver a poner un equipo en marcha.",
          _PERIODO, ["fec_inicio", "fec_fin"]),
    _tool("man_get_kpi_mttf",
          "MTTF: tiempo medio hasta la falla en un periodo. Cada cuanto falla un equipo.",
          _PERIODO, ["fec_inicio", "fec_fin"]),
    _tool("man_get_kpi_fallas",
          "Cantidad de fallas por equipo en un periodo.",
          _PERIODO, ["fec_inicio", "fec_fin"]),
    # --- Almacenes -------------------------------------------------------
    _tool("alm_get_stock",
          "Stock disponible de articulos: cantidades por deposito. Sirve para saber si hay "
          "un repuesto o insumo antes de planificar una tarea. Cada articulo trae "
          "punto_pedido (el minimo) y faltante (cuanto falta para llegar al minimo, ya "
          "calculado; 0 si no falta): para decir cuanto reponer usa faltante, no lo calcules."),
    _tool("alm_get_depositos",
          "Depositos de la empresa, con su codigo y descripcion."),
    _tool("alm_get_movimientos",
          "Movimientos de stock: entradas, salidas y ajustes, con fecha y articulo."),
    _tool("alm_get_movimientos_internos",
          "Movimientos internos entre depositos de la empresa."),
    _tool("alm_get_entregas",
          "Entregas de materiales realizadas: que se entrego, a quien y cuando."),
    _tool("alm_get_vencimientos",
          "Articulos vencidos o proximos a vencer. Importante para no entregar material fuera de fecha."),
    _tool("alm_get_pedidos_materiales",
          "Pedidos de materiales: que se pidio, su estado y para que obra o equipo."),
    _tool("alm_get_pedido_material",
          "Un pedido de materiales con sus articulos, cantidades y estado.",
          {"pema_id": {"type": "string", "description": "Numero del pedido de materiales"}}, ["pema_id"]),
    _tool("core_get_empresa_actual",
          "Datos de la empresa del usuario: nombre, rubro y modulos habilitados."),
    # --- Tareas ----------------------------------------------------------
    _tool("tar_get_pedidos",
          "Pedidos de trabajo de la empresa (sin los finalizados): codigo, estado, cliente y fechas.",
          {"buscar": {"type": "string", "description": "Texto a buscar (cliente, codigo, estado)"},
           "todos": {"type": "boolean", "description": "true para incluir los finalizados"}}),
    _tool("tar_get_pedido",
          "Un pedido de trabajo con sus hitos y las tareas de cada hito: estado, responsable y fechas.",
          {"petr_id": {"type": "string", "description": "Numero del pedido"}}, ["petr_id"]),
    _tool("tar_get_tareas",
          "Tareas planificadas de la empresa o de un hito, con estado, responsable y fechas; "
          "cuenta las que no tienen responsable.",
          {"hito_id": {"type": "string", "description": "Solo las de este hito"},
           "estado": {"type": "string", "description": "creada, planificada, iniciada o finalizada"}}),
    _tool("tar_get_atrasadas",
          "Tareas no finalizadas cuyo vencimiento ya paso, de la mas atrasada a la menos, con los dias de atraso."),
    # --- Panol ----------------------------------------------------------
    _tool("pan_get_herramientas",
          "Herramientas del panol: estado, ubicacion y certificacion. Puede filtrar las que tienen "
          "la certificacion por vencer.",
          {"cert_vencer": {"type": "boolean", "description": "true: solo las de certificacion por vencer"},
           "dias_vencimiento": {"type": "integer", "description": "Dias hacia adelante para 'por vencer'"},
           "buscar": {"type": "string", "description": "Texto a buscar (codigo, descripcion)"},
           "tipo": {"type": "string", "description": "Tipo de herramienta"}}),
    _tool("pan_get_herramienta",
          "Ficha de una herramienta del panol: datos, estado y certificaciones.",
          {"herr_id": {"type": "string", "description": "Id de la herramienta"}}, ["herr_id"]),
    _tool("pan_get_movimientos",
          "Historial de entregas y devoluciones de herramientas: quien la tiene y desde cuando.",
          {"herr_id": {"type": "string", "description": "Solo los de esta herramienta"},
           "desde": {"type": "string", "description": "Primer dia, YYYY-MM-DD"},
           "hasta": {"type": "string", "description": "Ultimo dia, YYYY-MM-DD"},
           "buscar": {"type": "string", "description": "Texto a buscar"}}),
    _tool("pan_get_certificaciones",
          "Certificaciones de las herramientas: entidad, fecha de vencimiento y estado.",
          {"herr_id": {"type": "string", "description": "Solo las de esta herramienta"},
           "buscar": {"type": "string", "description": "Texto a buscar"}}),
    # --- Indicadores (los mismos numeros del Tablero) --------------------
    _tool("kpi_get_valor",
          "Valor de hoy de un indicador de la empresa (o de todos, sin nombre). Es el mismo numero "
          "del Tablero. Usala antes de proponer o evaluar una meta.",
          {"nombre": {"type": "string", "description": "Nombre del indicador, por ejemplo alm_reorder"}}),
    _tool("kpi_get_historico",
          "Historia diaria de un indicador entre dos fechas (por defecto, los ultimos 90 dias).",
          {"nombre": {"type": "string", "description": "Nombre del indicador"},
           "desde": {"type": "string", "description": "Primer dia, YYYY-MM-DD"},
           "hasta": {"type": "string", "description": "Ultimo dia, YYYY-MM-DD"}}, ["nombre"]),
    _tool("kpi_get_objetivos",
          "Metas que tiene la empresa sobre sus indicadores: meta, plazo, valor de hoy y si se cumple.",
          {"todos": {"type": "boolean", "description": "true para sumar las canceladas y vencidas"}}),
    _tool("kpi_get_desvios",
          "Metas vigentes que hoy no se cumplen, con la tendencia de los ultimos 30 dias."),
    # --- Configuracion (solo se proponen: graba el administrador) -------
    _tool("core_alta_establecimiento",
          "Alta de un establecimiento (planta, obra, base operativa) de la empresa. Es lo primero "
          "que se carga: los depositos van dentro de un establecimiento. Requiere confirmacion "
          "del administrador.",
          {"nombre": {"type": "string", "description": "Nombre del establecimiento"},
           "calle": {"type": "string"}, "altura": {"type": "string"}}, ["nombre"]),
    _tool("alm_alta_deposito",
          "Alta de un deposito dentro de un establecimiento de la empresa (esta_id: el del "
          "establecimiento, que figura en alm_get_depositos). Requiere confirmacion del administrador.",
          {"nombre": {"type": "string"}, "descripcion": {"type": "string"},
           "esta_id": {"type": "string", "description": "Establecimiento de la empresa"}},
          ["nombre", "esta_id"]),
    _tool("core_alta_valor",
          "Agrega un valor a una lista de la empresa: unidades_medida, tipo_articulo o "
          "tipos_herramienta. Si ya esta, devuelve el existente. Requiere confirmacion del administrador.",
          {"lista": {"type": "string", "enum": ["unidades_medida", "tipo_articulo", "tipos_herramienta"]},
           "valor": {"type": "string"}, "descripcion": {"type": "string"}}, ["lista", "valor"]),
]
