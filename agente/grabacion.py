"""Graba los casos de la revisión de modelos corriéndolos de verdad (AGENTE-MODELOS-01).

Usa la base de agentes y el MCP del entorno (en local: la base de pruebas
automáticas agente_minero y el MI de prueba). Lo usa `python -m agente.revision
grabar`; no lo usa el motor.

De cada caso guarda la primera llamada a la IA (la conversación con la que
arranca y las herramientas que se le ofrecen) y la última (de donde salen las
respuestas de cada herramienta que se consultó).
"""
from __future__ import annotations

import base64
import copy
import json
import uuid
from pathlib import Path

from . import agentes, entrevistador, planillas, rag
from .config import Config
from .llm import OpenRouter
from .orquestador import Consulta, Orquestador

EMPRESA = 191
USUARIO = "revision.grabacion"
RAIZ = Path(__file__).resolve().parent.parent
PLANILLA = RAIZ / "scripts" / "dev" / "agentes-prueba" / "archivos" / "planilla-articulos-cliente.csv"

ENTREVISTA = [
    ("agente", "¿Cómo deciden cuándo cambiar los mantos de la chancadora primaria?"),
    ("experto", "Medimos el desgaste cada 250 horas de marcha. Cuando el manto pasa los 40 milímetros de "
                "desgaste programamos el cambio en la parada siguiente; nunca esperamos a que se rompa."),
    ("agente", "¿Y al montar el manto nuevo, hay algo que no se pueda saltear?"),
    ("experto", "Sí: la resina de respaldo necesita 8 horas de curado antes de arrancar. Si la apurás, el "
                "manto se afloja y en una semana lo tenés que cambiar de nuevo. Y siempre con bloqueo y "
                "etiquetado antes de entrar."),
]


def _autorizacion(nick: str) -> str:
    """Token sin firma, como el de las pruebas: el motor en modo «mi» solo lee los claims."""
    def b64(d):
        return base64.urlsafe_b64encode(json.dumps(d).encode()).decode().rstrip("=")
    return "Bearer " + ".".join([b64({"alg": "RS256"}), b64(
        {"sub": nick, "preferred_username": nick, "empr_id": str(EMPRESA), "role": "1",
         "usr_id": "328", "empr_id_mysql": EMPRESA}), "sin-firma"])


class _Grabadora:
    """Envuelve OpenRouter.chat para quedarse con la primera y la última llamada."""

    def __init__(self):
        self.llamadas: list[dict] = []
        self._original = OpenRouter.chat

    def __enter__(self):
        grab = self

        async def chat(ia, mensajes, tools=None, tarea=None):
            grab.llamadas.append({"mensajes": copy.deepcopy(mensajes), "tools": copy.deepcopy(tools)})
            return await grab._original(ia, mensajes, tools=tools, tarea=tarea)
        OpenRouter.chat = chat
        return self

    def __exit__(self, *_):
        OpenRouter.chat = self._original

    def par(self) -> tuple[dict, dict]:
        return self.llamadas[0], self.llamadas[-1]


def respuestas_de(llamada: dict) -> list[tuple[str, str, str]]:
    """(herramienta, argumentos, lo que devolvió) de cada consulta de la conversación."""
    pedidas = {}
    for m in llamada["mensajes"]:
        for ll in m.get("tool_calls") or []:
            fn = ll.get("function", {})
            pedidas[ll.get("id")] = (fn.get("name", ""), fn.get("arguments") or "{}")
    out = []
    for m in llamada["mensajes"]:
        if m.get("role") == "tool" and m.get("tool_call_id") in pedidas:
            nombre, args = pedidas[m["tool_call_id"]]
            out.append((nombre, args, str(m.get("content") or "")))
    return out


async def _vencer(con, nick: str) -> None:
    """Las propuestas que dejó la grabación no quedan pendientes: si no, el modelo
    siguiente las ve («ya tenés un plan para esto») y la grabación se contamina."""
    async with con.cursor() as cur:
        for tabla in ("carga_propuesta", "plan_propuesta"):
            await cur.execute(
                f"UPDATE agente.{tabla} SET estado = 'vencida', fec_respuesta = now() "
                "WHERE empr_id = %s AND estado = 'propuesta' AND interaccion_id IN "
                "(SELECT interaccion_id FROM agente.interaccion WHERE empr_id = %s AND usuario_nick = %s)",
                (EMPRESA, EMPRESA, nick))
    await con.commit()


async def correr_casos(cfg: Config) -> dict[str, tuple[dict, dict]]:
    """Cada caso con un usuario propio, para que no vea la charla de los otros."""
    out: dict[str, tuple[dict, dict]] = {}
    tanda = uuid.uuid4().hex[:6]
    con = await rag.abrir(cfg)
    try:
        await rag.fijar_empresa(con, EMPRESA)
        quirqui = await agentes.obtener(con, "quirqui")
        kuntur = await agentes.obtener(con, "kuntur")
        orq = Orquestador(cfg)

        async def consulta(clave, agente, pregunta, planilla=None, nick=None):
            nick = nick or f"{USUARIO}.{tanda}.{clave}"
            await rag.fijar_empresa(con, EMPRESA)
            with _Grabadora() as g:
                await orq.responder(con, Consulta(empr_id=EMPRESA, pregunta=pregunta,
                                                  autorizacion=_autorizacion(nick), usuario_nick=nick,
                                                  agente=agente, planilla_id=planilla))
            await rag.fijar_empresa(con, EMPRESA)
            await _vencer(con, nick)
            out[clave] = g.par()

        await consulta("plan_chancadoras", kuntur,
                       "Las chancadoras paran mucho por fallas. Armame un plan de acción para bajarlas.")
        await consulta("quirqui_stock", quirqui, "¿Qué artículos tengo por debajo del punto de pedido?")
        de_planilla = f"{USUARIO}.{tanda}.planilla"
        await rag.fijar_empresa(con, EMPRESA)
        p = await planillas.guardar(con, empr_id=EMPRESA, usuario=de_planilla, nombre=PLANILLA.name,
                                    contenido=PLANILLA.read_bytes())
        await con.commit()
        await consulta("planilla_preguntar", kuntur,
                       f"Te subí la planilla «{PLANILLA.name}». ¿Cómo la cargamos?", p.planilla_id, de_planilla)
        await consulta("planilla_cargar", kuntur,
                       "EPP para los tres primeros, insumo para los otros dos, lo demas todo bien adelante "
                       "con la carga", p.planilla_id, de_planilla)

        # Faustino: mismas instrucciones que entrevistador.responder y .estructurar.
        faustino = await agentes.obtener(con, entrevistador.CLAVE_AGENTE)
        sistema = {"role": "system", "content": faustino.sistema(cfg.prompts_dir)}
        trans = [{"rol": r, "texto": t} for r, t in ENTREVISTA]
        async with OpenRouter(cfg) as llm:
            with _Grabadora() as g:
                await llm.chat([sistema, {"role": "user", "content":
                    "Tema de la entrevista: Cambio de mantos de chancadora.\n\nConversación hasta ahora:\n\n"
                    + entrevistador._formatear(trans[:2]) + "\n\nEscribí SOLO tu próxima pregunta."}],
                    tarea="entrevista_preguntas")
            out["entrevista_pregunta"] = g.par()
            with _Grabadora() as g:
                await llm.chat([sistema, {"role": "user", "content":
                    "Tema: Cambio de mantos de chancadora.\n\nEsta es la entrevista completa:\n\n"
                    + entrevistador._formatear(trans)
                    + "\n\nConvertila en hechos, siguiendo las reglas de tu prompt.\n"
                      "Respondé SOLO un array JSON, sin texto alrededor y sin ```. "
                      "Cada elemento: {\"contenido\": str, \"tipo_equipo\": str|null, "
                      "\"situacion\": str|null, \"confianza\": float, \"revisar\": str|null}"}],
                    tarea="entrevista_ordenar")
            out["entrevista_ordenar"] = g.par()
    finally:
        await con.close()
    return out
