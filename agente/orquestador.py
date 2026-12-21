"""El loop del agente: recibe una consulta y arma la respuesta.

El ciclo, en criollo:

  1. Vectoriza la pregunta.
  2. Busca en el conocimiento compartido y en la memoria de ESA empresa.
  3. Le pasa al modelo el prompt de sistema + ese contexto + las tools MCP.
  4. Si el modelo pide llamar tools, las llama y le devuelve los resultados.
     Repite hasta que responda o se agote el maximo de iteraciones.
  5. Registra todo en agente.interaccion: pregunta, respuesta, que fragmentos
     uso y que tools llamo. Eso es lo que despues hace accionable un pulgar
     abajo.

Lo que decide si usar RAG, MCP o ambos es el modelo, no una heuristica nuestra:
tiene el contexto recuperado a la vista y las tools declaradas, y elige. El
prompt de sistema le dice cuando corresponde cada fuente.
"""
from __future__ import annotations

import asyncio
import copy
import json
import re
import time
import uuid
from dataclasses import dataclass, field
from datetime import date

import logging

import psycopg

from . import agentes, aprendizajes, cargas, configuracion, funciones, guardian, historial, mediciones, metas, modelos, pantalla, planes, planillas, rag, simulados, sugerencias, web
from .agentes import Agente
from .config import Config
from .llm import LLMError, OpenRouter
from .mcp_client import ClienteMCP, LlamadaTool, MCPError

_SIN_DATO = object()  # una consulta de las sugerencias que no trajo nada
log = logging.getLogger("agente.orquestador")

# Quien responde cuando la consulta no dice a que agente va.
AGENTE_POR_DEFECTO = "quirqui"
# Los que anotan y usan lo que cuentan los usuarios de su empresa (D-106).
AGENTES_QUE_APRENDEN = ("quirqui", "kuntur")


_DIAS = ("lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo")
_MESES = ("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto",
          "septiembre", "octubre", "noviembre", "diciembre")


def fecha_de_hoy(hoy: date) -> str:
    """La fecha del día para el modelo: «Hoy es viernes 4 de diciembre de 2026 (2026-12-04)»."""
    return (f"Hoy es {_DIAS[hoy.weekday()]} {hoy.day} de {_MESES[hoy.month - 1]} de {hoy.year} "
            f"({hoy.isoformat()}). Usala para «fin de mes», «la semana que viene» y cualquier plazo.")


@dataclass
class Consulta:
    empr_id: int
    pregunta: str
    autorizacion: str
    usr_id: int | None = None
    usuario_nick: str | None = None
    canal: str = "chat_tools"
    # Que puso en marcha la corrida (R8): una consulta, un evento operativo...
    disparador: str = "consulta"
    # La pantalla de Tools donde esta el usuario (AGENTE-AS-01), ej.
    # "traz-comp-almacenes/Articulo". None = no se sabe (el chat de pagina).
    pantalla: str | None = None
    # La ventana emergente abierta sobre esa pantalla, si hay (ej. "Nuevo artículo").
    ventana: str | None = None
    # El agente ya resuelto y con el acceso verificado (agentes.para_consulta).
    # None = el agente por defecto.
    agente: Agente | None = None
    # La planilla que el administrador subio para que Kuntur la pase a la
    # Carga Masiva (agente/planillas.py). None = no hay planilla en juego.
    planilla_id: str | None = None
    # El mensaje que la persona editó: este ocupa su lugar (H-92).
    reemplaza: str | None = None


@dataclass
class Resultado:
    interaccion_id: str
    respuesta: str
    fragmentos: list[dict] = field(default_factory=list)
    tools_llamadas: list[dict] = field(default_factory=list)
    modelo: str = ""
    tokens_prompt: int = 0
    tokens_respuesta: int = 0
    latencia_ms: int = 0
    error: str | None = None
    # R8: que se controlo, que hay que revisar, cuanto costo, y lo que cada tool
    # le devolvio al modelo (insumo del guardian de cifras, R4).
    costo_usd: float | None = None
    controles: list[dict] = field(default_factory=list)
    incidentes: list[dict] = field(default_factory=list)
    # Lo que se anoto en esta respuesta (D-106): el panel lo muestra.
    aprendizajes: list[dict] = field(default_factory=list)
    contenidos_tools: list[str] = field(default_factory=list)
    # (tool, contenido) en el orden en que se ejecutaron: lo que lee el guardian.
    tools_vistas: list[tuple[str, str]] = field(default_factory=list)
    # Lo que ya se dijo en la charla reciente. Pasó por el guardián al mostrarse,
    # así que sus cifras valen como fuente por valor, igual que una tool: en una
    # tabla («| 100 |») no hay palabras alrededor para el control por entorno
    # (prueba en navegador 2026-12-03, F07 bloqueado por el 100 y el 90 del F06).
    charla_vista: list[tuple[str, str]] = field(default_factory=list)
    # Metas que Kuntur propuso con kpi_proponer_meta (AGENTE-CO-03). No se
    # graban: el panel las muestra y las carga el administrador.
    propuestas_meta: list[dict] = field(default_factory=list)
    # Como los planes: las metas de una respuesta bloqueada cuyo motivo esta sano vuelven
    # si el reintento pasa; las otras se cuentan (prueba en navegador 2026-12-04, F32).
    metas_limpias: list[dict] = field(default_factory=list)
    metas_caidas: int = 0
    # Cargas de configuracion que propuso Kuntur (ADR-A12): no se ejecutaron;
    # el panel las muestra y se ejecutan si el administrador toca "Cargar".
    propuestas_carga: list[dict] = field(default_factory=list)
    # Las cargas de una respuesta bloqueada: vuelven si el reintento pasa.
    cargas_guardadas: list[dict] = field(default_factory=list)
    # Planes de accion que propuso Kuntur (ADR-A13): no se creo nada en Tareas;
    # el panel los muestra y se crean si el administrador toca "Aceptar".
    propuestas_plan: list[dict] = field(default_factory=list)
    planes_limpios: list[dict] = field(default_factory=list)
    # Los que, sin la frase mala, se pueden mostrar si el modelo no logra uno mejor (H-90).
    planes_rescate: list[dict] = field(default_factory=list)
    # Planes que el guardian saco por tener cifras sin respaldo en su propio texto.
    planes_caidos: int = 0


def _args_normalizados(crudo) -> dict:
    """Los argumentos de una tool como dict, para comparar dos llamadas."""
    try:
        v = json.loads(crudo or "{}") if isinstance(crudo, str) else (crudo or {})
    except (json.JSONDecodeError, ValueError):
        return {"_crudo": str(crudo)}
    return v if isinstance(v, dict) else {"_valor": v}


# Prueba en navegador (2026-12-03, H-6): aunque las instrucciones lo prohíben,
# la IA a veces nombra la herramienta («dalo de alta con `core_alta_establecimiento`»).
# El administrador no programa: el nombre se cambia por palabras antes de mostrarlo.
NOMBRES_EN_PALABRAS = {
    "core_alta_establecimiento": "el alta de establecimientos",
    "alm_alta_deposito": "el alta de depósitos",
    "core_alta_valor": "el alta de valores de las listas",
    "kuntur_carga_masiva": "la carga de planillas",
    "kpi_proponer_meta": "la tarjeta de meta",
    "kuntur_proponer_plan": "la tarjeta de plan",
    "agente_anotar_aprendizaje": "la anotación de lo que contaste de tu empresa",
    # Campos internos que también se escaparon (H-6)
    "esta_id": "el número del establecimiento",
    "depo_id": "el número del depósito",
    "valores_fijos": "los valores fijos",
}


_AREA_EN_PALABRAS = {"alm": "la consulta de almacenes", "man": "la consulta de mantenimiento",
                     "kpi": "la consulta de indicadores", "pan": "la consulta del pañol",
                     "tst": "la consulta de tareas", "core": "los datos de la empresa"}


# Las marcas de los fragmentos ([memoria:2], [conocimiento:15]) son para el modelo:
# Quirqui las copiaba en la respuesta (prueba en navegador 2026-12-07, D-106).
_CITA_INTERNA = re.compile(r"\s*\[(?:memoria|conocimiento)\s*:\s*\d+(?:\s*[,;]\s*(?:(?:memoria|conocimiento)\s*:\s*)?\d+)*\]")


def sin_citas_internas(texto: str) -> str:
    """Saca las marcas internas de los fragmentos de la respuesta que ve el usuario."""
    return _CITA_INTERNA.sub("", texto) if texto else texto


def sin_nombres_internos(texto: str, nombres: set[str]) -> str:
    """Cambia los nombres internos de las herramientas por palabras."""
    if not texto:
        return texto
    todos = set(nombres) | set(NOMBRES_EN_PALABRAS)
    def cambiar(m: re.Match) -> str:
        nombre = m.group(1)
        if nombre in NOMBRES_EN_PALABRAS:
            return NOMBRES_EN_PALABRAS[nombre]
        # Por el área, no un genérico: «stock del sistema (la función que corresponde)»
        # no le decía nada al usuario (prueba en navegador 2026-12-05).
        return _AREA_EN_PALABRAS.get(nombre.split("_", 1)[0], "el sistema")
    patron = r"`?\b(" + "|".join(sorted(map(re.escape, todos), key=len, reverse=True)) + r")\b`?"
    texto = planes.sin_campos_id(re.sub(patron, cambiar, texto))
    # Cualquier otro nombre_con_guiones entre acentos graves queda como palabras.
    texto = re.sub(r"`([a-z]+(?:_[a-z0-9]+)+)`", lambda m: m.group(1).replace("_", " "), texto)
    # Y ningún texto entre acentos graves: en el panel se ve como código
    # (prueba en navegador 2026-12-03, F41: «`tipo`», «`"Cod. interno"`»).
    return re.sub(r"(?<!`)`([^`\n]+)`(?!`)", r"\1", texto)


CHARLA_VUELTAS = 3
# Eran 30: el PM volvio a los 37 minutos, veia la charla entera en el panel y
# Quirqui le nego lo que habia dicho (H-86, 2026-12-16).
CHARLA_MINUTOS = 120
AVISO_CHARLA = (
    "De la charla con este usuario ves solo las últimas vueltas; en la pantalla puede ver más. "
    "Si menciona algo que dijiste y no lo ves, NO lo niegues: decí que no tenés a la vista esa parte "
    "de la charla y respondé con el conocimiento recuperado o pedile que repita la pregunta.")


async def charla_reciente(con: psycopg.AsyncConnection, consulta: "Consulta") -> list[dict]:
    """Las últimas vueltas del mismo usuario con el mismo agente, de la más vieja a la más nueva.

    La empresa la fija la RLS; además se filtra por usuario y agente, así nadie ve
    la charla de otro.
    """
    agente = consulta.agente.clave if consulta.agente else None
    async with con.cursor() as cur:
        await cur.execute(
            """SELECT pregunta, respuesta FROM agente.interaccion
                WHERE empr_id = %s AND usuario_nick = %s AND agente IS NOT DISTINCT FROM %s
                  AND disparador = 'consulta' AND error IS NULL AND respuesta IS NOT NULL
                  AND NOT reemplazada AND interaccion_id::text IS DISTINCT FROM %s::text
                  AND fec_alta > now() - make_interval(mins => %s)
                ORDER BY fec_alta DESC LIMIT %s""",
            (consulta.empr_id, consulta.usuario_nick, agente, consulta.reemplaza, CHARLA_MINUTOS, CHARLA_VUELTAS))
        filas = list(await cur.fetchall())
    mensajes: list[dict] = []
    for f in reversed(filas):
        mensajes.append({"role": "user", "content": f["pregunta"][:1500]})
        mensajes.append({"role": "assistant", "content": f["respuesta"][:2000]})
    return mensajes


AVISO_META_CAIDA = ("\n\n_Armé la meta, pero tenía una cifra que no sale de tus datos y no te "
                    "muestro la tarjeta. Pedímela de nuevo y la rehago._")
AVISO_PLAN_CAIDO = ("\n\n_Armé un plan, pero tenía una cifra que no sale de tus datos y no te lo "
                    "muestro. Pedímelo de nuevo y lo rehago._")


# H-94: la respuesta dice que anotó algo de la empresa.
_ANOTO = re.compile(r"(?i)(\banot[ée]\b|\bqued[óo] anotad[oa]\b|^\W*anotad[oa]\b|"
                    r"\b(?:lo|la|te lo|te la) dej[ée] anotad[oa]\b|\bya (?:lo|la) anot[ée]\b)")


def _dice_que_anoto(texto: str) -> bool:
    return bool(_ANOTO.search(texto))


ANOTAR_SIN_HERRAMIENTA = (
    "Dijiste que lo anotaste, pero no llamaste a agente_anotar_aprendizaje: NO quedó anotado. "
    "Si lo que contó el usuario es de cómo opera su empresa, llamá a la herramienta ahora y "
    "después respondé. Si no correspondía anotar nada nuevo, respondé sin decir que lo anotaste. "
    "El usuario no vio tu respuesta anterior: escribila completa.")

CARGA_EN_TARJETA = "Te dejé la carga lista en la tarjeta: revisá los datos y, si están bien, tocá «Cargar»."
PLAN_EN_TARJETA = "Te dejé el plan en la tarjeta: revisalo y decidí."
PORQUE_SACADO = ("Saqué la explicación que había escrito porque tenía un número que no pude confirmar con tus "
                 "datos. Si la necesitás, preguntame.")


def _sanear_plan(p: dict, revisar) -> tuple[dict, list]:
    """El plan sin las frases cuyo número no se pudo confirmar, y lo que se sacó (H-90).

    Rehacer un plan entero por una frase de la explicación tarda minutos: se saca la frase.
    Los nombres de hitos y tareas no se tocan: si el número malo está ahí, el plan se cae."""
    p = copy.deepcopy(p)
    sacado = []

    def limpiar(d: dict, campo: str) -> None:
        texto = d.get(campo) or ""
        v = revisar(texto) if texto else None
        if v and v.bloquear:
            sacado.append(v.incidente(texto) | {"tipo": "frase_sacada_del_plan"})
            d[campo] = (guardian.recortar(texto, v) or "").removesuffix(guardian.AVISO_RECORTE)
            # «tuvo 3 correctivas: [frase sacada] La secundaria…»: el «:» no puede quedar colgado.
            d[campo] = re.sub(r":\s+(?=[A-ZÁÉÍÓÚÑ])", ". ", d[campo])

    limpiar(p, "porque")
    limpiar(p, "objetivo")
    for campo in list(p.get("justificacion") or {}):
        limpiar(p["justificacion"], campo)
        if not p["justificacion"][campo]:
            del p["justificacion"][campo]
    limpiar(p.get("pedido") or {}, "descripcion")
    for h in p.get("hitos") or []:
        for t in h.get("tareas") or []:
            limpiar(t, "descripcion")
    return p, sacado


def _periodo(argumentos) -> str:
    """Los días que abarca lo que se consultó: «en los últimos 90 días» sale de ahí (H-90)."""
    try:
        a = json.loads(argumentos or "{}") if not isinstance(argumentos, dict) else argumentos
        desde = date.fromisoformat(str(a.get("fec_inicio") or a.get("desde"))[:10])
        hasta = date.fromisoformat(str(a.get("fec_fin") or a.get("hasta"))[:10])
    except (ValueError, AttributeError):
        return ""
    dias = (hasta - desde).days
    return f"\n\nPeríodo consultado: los últimos {dias} días." if dias > 1 else ""


def _textos_del_plan(p: dict) -> list[str]:
    """Todo lo que el plan deja escrito en Tareas, para que el guardian lo revise.

    Prueba contra DEV (2026-11-23): una tarea llevaba "sugerido: 100 u. aceite",
    cantidades que no salian de ninguna tool, y terminaban en el pedido real."""
    out = [p.get("porque", ""), p.get("objetivo", "")]
    out += list((p.get("justificacion") or {}).values())
    ped = p.get("pedido") or {}
    out += [ped.get("nombre", ""), ped.get("descripcion", "")]
    for h in p.get("hitos") or []:
        out.append(h.get("nombre", ""))
        for t in h.get("tareas") or []:
            out += [t.get("nombre", ""), t.get("descripcion", "")]
    return [x for x in out if x]


# Cuántas veces se le devuelve la respuesta al modelo (PM, 2026-12-16). Con tarjetas
# en juego es una sola: rehacer un plan tarda minutos. Pasado el tiempo, no se insiste.
MAX_CORRECCIONES = 2
SEGUNDOS_PARA_CORREGIR = 60


class Orquestador:
    def __init__(self, cfg: Config):
        self.cfg = cfg

    async def responder(
        self, con: psycopg.AsyncConnection, consulta: Consulta,
    ) -> Resultado:
        t0 = time.monotonic()
        interaccion_id = str(uuid.uuid4())
        res = Resultado(interaccion_id=interaccion_id, respuesta="")

        # RLS: sin esto no se ve ni se escribe nada de la empresa.
        await rag.fijar_empresa(con, consulta.empr_id)

        if consulta.agente is None:
            consulta.agente = await agentes.obtener(con, AGENTE_POR_DEFECTO)

        try:
            async with OpenRouter(self.cfg) as llm, ClienteMCP(
                self.cfg, consulta.autorizacion
            ) as mcp:
                res = await self._loop(con, consulta, llm, mcp, res)
        except (LLMError, MCPError) as e:
            res.error = f"{type(e).__name__}: {e}"
            res.propuestas_plan = []  # lo que quedó a medias no pasó el control
            res.respuesta = (
                "No pude responder ahora mismo por un problema técnico. "
                "Probá de nuevo en un momento."
            )
        except Exception as e:  # noqa: BLE001 - se registra y se responde igual
            res.error = f"{type(e).__name__}: {e}"
            res.propuestas_plan = []
            res.respuesta = "No pude responder ahora mismo por un problema técnico."

        res.latencia_ms = int((time.monotonic() - t0) * 1000)

        # Si lo que fallo fue la base, la transaccion quedo abortada y el
        # registro tambien fallaria. Justo esas corridas son las que mas
        # interesa ver: se vuelve a una transaccion limpia, con la empresa.
        if con.info.transaction_status == psycopg.pq.TransactionStatus.INERROR:
            await con.rollback()
            await rag.fijar_empresa(con, consulta.empr_id)
            res.propuestas_plan = []
        if consulta.agente.clave == "kuntur":
            res.propuestas_plan = await planes.cerrar(
                con, empr_id=consulta.empr_id, interaccion_id=res.interaccion_id,
                agente=consulta.agente.clave, tarjetas=res.propuestas_plan)
        if consulta.reemplaza and not res.error:
            await historial.reemplazar(con, empr_id=consulta.empr_id, nick=consulta.usuario_nick,
                                       agente=consulta.agente.clave, interaccion_id=consulta.reemplaza)
        await self._registrar(con, consulta, res)
        return res

    # ------------------------------------------------------------------ loop
    async def _loop(self, con, consulta, llm, mcp, res: Resultado) -> Resultado:
        # 1-2. Recuperacion
        #
        # Si la vectorizacion falla, el agente NO se cae: sigue sin RAG, con las
        # tools y lo que el modelo sepa. Una respuesta sin conocimiento propio es
        # peor que una con el, pero es muchisimo mejor que ninguna -- y el caso
        # tipico es quedarse sin credito para embeddings, que no tiene por que
        # dejar al agente mudo.
        #
        # Queda registrado en la interaccion para que se vea por que esa
        # respuesta no tuvo fragmentos.
        fragmentos = []
        esperan: list[dict] = []  # los planes de Kuntur que esperan respuesta
        # Lo que contaron los usuarios de como opera la empresa (D-106): va entero
        # al contexto, no solo lo parecido a la pregunta, para que un plan no
        # choque con una restriccion que no se parece a lo que se pregunto.
        anotados = (await aprendizajes.vigentes(con)
                    if consulta.agente.clave in AGENTES_QUE_APRENDEN else [])
        # ADR-A11: el conocimiento de la industria de la empresa, mas lo general.
        vertical = await rag.vertical_de(con, consulta.empr_id)
        res.controles.append({"control": "vertical", "vertical": vertical or "sin_declarar"})
        previos = (await charla_reciente(con, consulta)
                   if consulta.disparador == "consulta" and consulta.usuario_nick else [])

        async def recuperar(texto: str) -> list:
            vector = (await llm.embeddings([texto]))[0]
            return (await rag.buscar_conocimiento(con, self.cfg, vector, vertical=vertical)
                    + await rag.buscar_memoria(con, self.cfg, consulta.empr_id, vector,
                                               excluir=[a["memoria_id"] for a in anotados]))
        try:
            fragmentos = await recuperar(consulta.pregunta)
            anteriores = [m["content"] for m in previos if m["role"] == "user"]
            if not fragmentos and anteriores:
                # «¿no está en un documento?» sola no se parece a nada: se busca
                # junto con lo que venia preguntando (H-86).
                fragmentos = await recuperar("\n".join(anteriores + [consulta.pregunta]))
                res.controles.append({"control": "busqueda_con_charla", "encontrados": len(fragmentos)})
            fragmentos.sort(key=lambda f: f.distancia)
        except LLMError as e:
            res.error = f"RAG no disponible: {e}"
            log.warning("Sin embeddings, se responde sin RAG: %s", e)
        res.fragmentos = [
            {"cita": f.cita, "origen": f.origen, "id": f.id,
             "distancia": round(f.distancia, 4)}
            for f in fragmentos
        ]

        # 3. Conversacion
        sistema = consulta.agente.sistema(self.cfg.prompts_dir)
        contexto = rag.armar_contexto(fragmentos)
        mensajes = [
            {"role": "system", "content": sistema},
            # Sin la fecha, Kuntur propuso una meta «para fin de mes» en agosto de 2025
            # (prueba en navegador 2026-12-04, F32).
            {"role": "system", "content": fecha_de_hoy(date.today())},
            {"role": "system", "content":
                "Contexto recuperado para esta consulta:\n\n" + contexto},
        ]
        # Donde esta parado el usuario (AGENTE-AS-01): los casos de uso de esa
        # pantalla, encontrados por su controlador. Tambien cuentan como fuente
        # para el guardian de cifras.
        if consulta.pantalla and pantalla.ruta_valida(consulta.pantalla):
            casos = await pantalla.casos_de(con, consulta.pantalla)
            texto_pantalla = pantalla.contexto(consulta.pantalla, casos, consulta.ventana)
            mensajes.append({"role": "system", "content": texto_pantalla})
            contexto += "\n\n" + texto_pantalla
            res.controles.append({"control": "pantalla", "ruta": consulta.pantalla,
                                  "casos": [c.caso_uso for c in casos]})
        # Lo que el administrador le conto a Kuntur en la entrevista de
        # configuracion (AGENTE-CO-02): que exige la operadora, que le preocupa.
        # Quirqui tambien lo ve (D-106): recomienda sobre como opera la empresa.
        if consulta.agente.clave in AGENTES_QUE_APRENDEN:
            texto_perfil = configuracion.contexto(await configuracion.perfil(con, consulta.empr_id))
            if texto_perfil:
                mensajes.append({"role": "system", "content": texto_perfil})
                contexto += "\n\n" + texto_perfil
            elif consulta.agente.clave == "kuntur":
                # D-107: a las empresas que ya existían no se las obliga; Kuntur
                # les propone la entrevista hasta que la hagan.
                mensajes.append({"role": "system", "content":
                    "Esta empresa todavía no hizo la entrevista inicial. Si viene al caso, o si te piden "
                    "un plan o una meta, proponele hacerla: son unas preguntas con opciones, en la parte "
                    "de arriba de esta pestaña (botón «Dale»). Sin eso, tus planes no saben cómo trabaja."})
            res.controles.append({"control": "perfil_empresa", "configurado": bool(texto_perfil)})
            texto_anotado = aprendizajes.contexto(anotados)
            if texto_anotado:
                mensajes.append({"role": "system", "content": texto_anotado})
                contexto += "\n\n" + texto_anotado
            res.controles.append({"control": "aprendizajes", "vigentes": len(anotados)})
        if consulta.agente.clave == "kuntur":
            # La planilla subida: al modelo, solo encabezados y unas 20 filas (P-8).
            # Cuenta como fuente para el guardian de cifras.
            if consulta.planilla_id:
                try:
                    subida = await planillas.obtener(con, consulta.planilla_id)
                    texto_planilla = planillas.contexto(subida)
                    res.charla_vista.append((guardian.PLANILLA, planillas.leido(subida)))
                    mensajes.append({"role": "system", "content": texto_planilla})
                    contexto += "\n\n" + texto_planilla
                    res.controles.append({"control": "planilla", "planilla_id": consulta.planilla_id})
                except planillas.PlanillaInvalida:
                    res.controles.append({"control": "planilla", "planilla_id": consulta.planilla_id,
                                          "error": "no existe"})
            # Planes que el administrador no quiso (ADR-A13): para no repetirlos.
            descartados = await planes.descartados_recientes(con)
            if descartados:
                lineas = [f"- «{d['pedido']}»: {planes.MOTIVOS.get(d['motivo'], d['motivo'])}"
                          + (f" ({d['texto']})" if d.get("texto") else "") for d in descartados]
                mensajes.append({"role": "system", "content":
                                 "Planes de acción que el administrador no quiso en los últimos 90 días "
                                 "(no los vuelvas a proponer igual):\n" + "\n".join(lineas)})
            esperan = await planes.pendientes(con)
            if esperan and consulta.disparador == "consulta" and planes.pide_verla(consulta.pregunta):
                # Pedir que la vuelva a mostrar hacía rehacer el plan entero, y si el nuevo no
                # pasaba el control se quedaba sin ninguno (PM, 2026-12-16, H-90).
                res.propuestas_plan = esperan[:1]
                res.error = None
                res.controles.append({"control": "tarjeta_mostrada_de_nuevo", "plan_id": esperan[0]["plan_id"]})
                res.respuesta = (f"Acá la tenés: es el plan «{esperan[0]['pedido']['nombre']}», que sigue "
                                 "esperando tu respuesta. Podés aceptarlo, pedir cambios o descartarlo.")
                return res
            texto_planes = planes.contexto_pendientes(esperan)
            if texto_planes:
                mensajes.append({"role": "system", "content": texto_planes})
                contexto += "\n\n" + texto_planes
            confirmadas = await cargas.confirmadas_recientes(con)
            if confirmadas:
                texto_cargas = cargas.contexto_confirmadas(confirmadas)
                mensajes.append({"role": "system", "content": texto_cargas})
                contexto += "\n\n" + texto_cargas
        # La charla reciente: sin esto cada pregunta llegaba sola y una respuesta
        # corta («Sí, en Mina Angaco») perdía el hilo (prueba en navegador 2026-12-03).
        if consulta.disparador == "consulta" and consulta.usuario_nick:
            mensajes.append({"role": "system", "content": AVISO_CHARLA})
            mensajes.extend(previos)
            # Lo que ya se dijo en la charla pasó por el guardián al mostrarse: vale como fuente.
            contexto += "".join("\n\n" + m["content"] for m in previos)
            res.charla_vista += [("charla_reciente", m["content"]) for m in previos]
        mensajes.append({"role": "user", "content": consulta.pregunta})
        # Lista blanca (ADR-A8, AGENTE-M-02). Primera barrera: el modelo solo
        # VE las tools que este agente puede usar. Las de escritura no estan,
        # aunque el gateway las publique.
        permitidas = await agentes.tools_permitidas(con, consulta.agente.clave)
        # Las de configuracion (ADR-A12) se ofrecen, pero el motor no las ejecuta.
        de_config = await cargas.de_configuracion(con, consulta.agente.clave)
        try:
            del_gateway = await mcp.listar_tools()
        except MCPError as e:
            # Sin el gateway igual se responde con lo que se sabe (conocimiento y
            # web), avisando que no se pudieron consultar los datos de la empresa.
            # Antes, la consulta entera terminaba en "problema técnico".
            log.warning("Gateway MCP no disponible, se responde sin datos de la empresa: %s", e)
            res.controles.append({"control": "mcp_no_disponible", "error": str(e)[:200]})
            del_gateway = []
            mensajes.insert(len(mensajes) - 1, {"role": "system", "content":
                "Ahora no podés consultar los datos de la empresa: el sistema que los da no responde. "
                "Si la pregunta los necesita, decilo así y no des cifras de la empresa. "
                "Si se puede responder con lo que sabés o con internet, respondé."})
        tools = [t for t in del_gateway
                 if t.get("function", {}).get("name") in permitidas]
        # La busqueda web es una tool del motor, no del gateway: pasa por la
        # misma lista blanca, y solo se ofrece si hay un buscador configurado.
        if web.NOMBRE in permitidas and web.habilitada(self.cfg):
            tools.append(web.DEFINICION)
        # Proponer una meta tambien es del motor: no escribe nada (AGENTE-CO-03).
        if metas.NOMBRE in permitidas:
            tools.append(metas.DEFINICION)
        # Proponer un plan de accion es del motor y no crea nada en Tareas (ADR-A13).
        if planes.NOMBRE in permitidas:
            tools.append(planes.DEFINICION)
        # Pedir una medicion a Quirqui (AGENTE-CO-06): del motor, solo escribe la
        # base del agente y el administrador la ve y la cancela (R11).
        if mediciones.NOMBRE in permitidas:
            tools.append(mediciones.DEFINICION)
        # Anotar lo que cuenta el usuario (D-106): solo en una charla con una persona.
        if (aprendizajes.NOMBRE in permitidas and consulta.disparador == "consulta"
                and consulta.usuario_nick):
            tools.append(aprendizajes.DEFINICION)
        # Servicios simulados de la puesta en marcha (deuda tecnica): mismo
        # nombre e interfaz que tendran los reales. Si el gateway ya publica
        # uno, gana el del gateway.
        # Son parte de la puesta en marcha: solo para el agente que la hace (el
        # que tiene tools de configuracion). Quirqui no ve datos simulados.
        publicadas = {t.get("function", {}).get("name") for t in tools}
        if de_config:
            tools += [d for d in simulados.definiciones(permitidas) if d["function"]["name"] not in publicadas]
        # La carga masiva de una planilla es del motor (lote 2): solo si hay planilla.
        if planillas.NOMBRE in de_config and consulta.planilla_id:
            tools.append(planillas.DEFINICION)
        res.controles.append({
            "control": "lista_blanca",
            "publicadas": len(del_gateway), "ofrecidas": len(tools),
        })

        tarea = modelos.tarea_de(consulta)
        anoto = reclamo_anotar = False
        correcciones = 0
        empezo = time.monotonic()
        cerrada = False
        ya_consultadas: set[tuple[str, str]] = set()
        # Vueltas de mas, reservadas para las correcciones: no compiten con las consultas.
        for vuelta in range(self.cfg.max_iteraciones + MAX_CORRECCIONES):
            if vuelta >= self.cfg.max_iteraciones + correcciones:
                break
            respuesta = await llm.chat(mensajes, tools=tools, tarea=tarea)
            res.modelo = respuesta.modelo
            # Qué modelo y proveedor contestó, y si hubo que pasar a un respaldo
            # (AGENTE-MODELOS-01): queda en los controles de la corrida.
            if vuelta == 0 or respuesta.fallas:
                res.controles.append({
                    "control": "modelo", "tarea": respuesta.tarea, "modelo": respuesta.modelo,
                    "proveedor": respuesta.proveedor,
                    **({"respaldo_por": respuesta.fallas} if respuesta.fallas else {})})
            res.tokens_prompt += respuesta.tokens_prompt
            res.tokens_respuesta += respuesta.tokens_respuesta
            if respuesta.costo_usd is not None:
                res.costo_usd = (res.costo_usd or 0.0) + float(respuesta.costo_usd)

            if not respuesta.pide_tools:
                texto = respuesta.texto.strip()
                # H-94: dijo «lo anoté» sin llamar a la herramienta, y no quedó anotado
                # (Kimi, F65, 2026-12-17). Una vuelta más para que lo anote de verdad.
                if (texto and not anoto and not reclamo_anotar and _dice_que_anoto(texto)
                        and any(t["function"]["name"] == aprendizajes.NOMBRE for t in tools)):
                    reclamo_anotar = True
                    correcciones += 1
                    res.controles.append({"control": "anotar_sin_herramienta"})
                    mensajes.append({"role": "assistant", "content": texto})
                    mensajes.append({"role": "system", "content": ANOTAR_SIN_HERRAMIENTA})
                    continue
                res.respuesta = texto
                veredicto = self._guardian(consulta, res, contexto) if texto else None
                bloqueada = veredicto is not None
                con_tarjetas = bool(res.propuestas_plan or res.propuestas_meta or res.propuestas_carga
                                    or res.planes_limpios or res.metas_limpias or res.cargas_guardadas
                                    or res.planes_caidos or res.metas_caidas)
                insistir = correcciones == 0 or (
                    correcciones < MAX_CORRECCIONES and not con_tarjetas
                    and time.monotonic() - empezo < SEGUNDOS_PARA_CORREGIR)
                # Un reintento, o dos (2026-11-22; desde 2026-12-16 se le dice que frase): si la respuesta vino vacia o el guardian
                # la bloqueo, se le pide al modelo que la rehaga. Lo que se muestra pasa
                # igual por el guardian: R4 no se afloja, se le da una segunda oportunidad.
                if (not texto or bloqueada) and insistir:
                    correcciones += 1
                    res.controles.append({"control": "reintento",
                                          "motivo": "vacia" if not texto else "cifras_sin_fuente"})
                    # Los planes sanos vuelven a la respuesta: el reintento los controla de nuevo.
                    res.propuestas_plan, res.planes_limpios = res.planes_limpios, []
                    res.propuestas_meta, res.metas_limpias = res.metas_limpias, []
                    # Las cargas son datos que dio el administrador: vuelven igual
                    # (prueba en navegador 2026-12-03: la tarjeta del depósito se perdía).
                    res.propuestas_carga, res.cargas_guardadas = res.cargas_guardadas, []
                    if texto:
                        detalle = guardian.pedido_de_correccion(
                            res.incidentes[-1]["respuesta_bloqueada"], veredicto, contexto)
                        tarjetas = ("Los planes que ya propusiste quedan en pie: no los vuelvas a proponer. "
                                    if res.propuestas_plan else "")
                        if res.propuestas_carga:
                            tarjetas += ("Las cargas que propusiste quedan en pie como tarjeta: no las "
                                         "vuelvas a proponer. ")
                        if res.planes_caidos and not res.propuestas_plan:
                            # Prueba en navegador (2026-12-03): en el reintento describió el
                            # plan en el texto («te propuse un plan revisado») sin tarjeta.
                            tarjetas = ("El plan que propusiste NO se mostró. Volvé a proponerlo con la "
                                        "herramienta del plan, sin esas cifras ni cuentas propias; no lo "
                                        "describas en el texto. ")
                        if res.propuestas_meta:
                            tarjetas += "Las metas que propusiste quedan en pie como tarjeta: no las vuelvas a proponer. "
                        elif res.metas_caidas:
                            tarjetas += ("La meta que propusiste NO se mostró. Volvé a proponerla con la herramienta "
                                         "de la meta, con un motivo sin cuentas propias; no digas que la tarjeta "
                                         "está lista sin proponerla. ")
                        mensajes.append({"role": "assistant", "content": texto})
                        mensajes.append({"role": "system", "content":
                            "Esa respuesta no se le mostró al usuario (no la vio: escribí la respuesta completa, "
                            "sin «de nuevo» ni «otra vez» y sin comentar esta corrección). Comparé sus números "
                            f"con lo que leíste y estos no los pude confirmar:\n{detalle}\n\n"
                            "Corregí SOLO esas frases y dejá el resto igual, con sus advertencias de seguridad. "
                            "En cada una podés: usar el dato de la fuente, consultarlo con una herramienta, "
                            "escribirla sin el número, o decir que no tenés ese dato. No hagas cuentas propias: "
                            "nombrá cada valor como vino. " + (tarjetas or "Las tarjetas que propusiste en esta respuesta tampoco se "
                            "mostraron: si querés proponer algo, volvé a usar la herramienta sin esas cifras.")})
                    else:
                        mensajes.append({"role": "system", "content":
                            "No respondiste nada. Respondele al usuario ahora con lo que ya consultaste, "
                            "o usá la herramienta que corresponda."})
                    continue
                if bloqueada and not con_tarjetas:
                    # Último recurso: sale la frase sin respaldo y queda el resto. Con una
                    # tarjeta en juego no: ahí un número malo termina en el sistema.
                    recortada = guardian.recortar(texto, veredicto)
                    if recortada:
                        res.respuesta = recortada
                        res.controles.append({"control": "recorte", "cifras": len(veredicto.donde)})
                self._rescatar_plan(res, texto, veredicto)
                self._rescatar_carga(res)
                if not texto and res.propuestas_plan:
                    res.respuesta = PLAN_EN_TARJETA
                elif not texto and res.propuestas_carga:
                    res.respuesta = CARGA_EN_TARJETA
                elif not texto:
                    res.respuesta = ("No pude armar una respuesta esta vez. "
                                     "Probá de nuevo o reformulá la pregunta.")
                elif res.planes_caidos and not res.propuestas_plan and not bloqueada:
                    # Prueba contra DEV (2026-11-24): el reintento paso, el plan no, y la
                    # respuesta decia "te deje el plan en una tarjeta" sin tarjeta.
                    res.respuesta += AVISO_PLAN_CAIDO
                if texto and res.metas_caidas and not res.propuestas_meta and not bloqueada:
                    res.respuesta += AVISO_META_CAIDA
                cerrada = True
                break

            # 4. El modelo pidio datos: se los buscamos y volvemos a preguntar.
            mensajes.append({
                "role": "assistant", "content": respuesta.texto or None,
                "tool_calls": respuesta.tool_calls,
            })
            for llamada in respuesta.tool_calls:
                pedida = llamada.get("function", {}).get("name")
                if pedida == mediciones.NOMBRE and pedida in permitidas:
                    mensaje = await self._pedir_medicion(con, consulta, mcp, llamada)
                elif pedida == aprendizajes.NOMBRE and any(
                        t["function"]["name"] == pedida for t in tools):
                    anoto = True
                    mensaje = await self._anotar(con, consulta, llm, mcp, llamada, res)
                elif pedida in de_config:
                    mensaje = await self._proponer_carga(con, consulta, mcp, llamada, res)
                elif pedida == planes.NOMBRE and pedida in permitidas:
                    mensaje = await self._proponer_plan(con, consulta, mcp, llamada, res)
                elif (de_config and pedida in permitidas and pedida in simulados.SERVICIOS
                      and simulados.SERVICIOS[pedida].clase == simulados.LECTURA):
                    mensaje = await self._leer_simulado(con, consulta, mcp, llamada)
                else:
                    # La misma consulta con los mismos parametros no se repite en una
                    # corrida: los modelos chicos insisten y gastan las vueltas.
                    fn = llamada.get("function", {})
                    clave_llamada = (pedida, json.dumps(_args_normalizados(fn.get("arguments")), sort_keys=True))
                    if clave_llamada in ya_consultadas:
                        mensaje = {"role": "tool", "tool_call_id": llamada.get("id"), "name": pedida,
                                   "content": json.dumps({"aviso": "Ya hiciste esta misma consulta en esta "
                                                          "respuesta; usá ese resultado y seguí."}, ensure_ascii=False)}
                        mensajes.append(mensaje)
                        continue
                    ya_consultadas.add(clave_llamada)
                    mensaje = await self._ejecutar(mcp, llamada, permitidas, res)
                    contexto += _periodo(fn.get("arguments"))
                mensajes.append(mensaje)
                res.contenidos_tools.append(mensaje["content"])
                res.tools_vistas.append((mensaje["name"], mensaje["content"]))
                if mcp.llamadas and mcp.llamadas[-1].status == "bloqueada":
                    res.incidentes.append({
                        "tipo": "tool_bloqueada", "tool": mensaje["name"],
                        "detalle": "el modelo pidio una tool fuera de su lista blanca",
                    })
        if not cerrada and (res.propuestas_meta or res.propuestas_carga
                            or getattr(res, "propuestas_plan", None)):
            # Se quedo sin vueltas justo despues de proponer: la propuesta es la respuesta.
            # Pasa por el control como cualquiera (hasta H-90 salía sin revisar).
            aviso = res.respuesta = "Te dejé la propuesta lista en la tarjeta: revisala y decidí."
            self._rescatar_plan(res, aviso, self._guardian(consulta, res, contexto))
            self._rescatar_carga(res)
        elif not cerrada:
            # Se agotaron las iteraciones sin una respuesta final.
            res.respuesta = (
                "Necesité consultar varios datos y no llegué a cerrar una respuesta. "
                "Probá acotando un poco la pregunta."
            )
            res.error = "max_iteraciones alcanzado"

        # Igual con una carga: si dice que la tarjeta está, va con la respuesta (H-92).
        if (de_config and consulta.disparador == "consulta" and consulta.usuario_nick
                and not (res.error or res.propuestas_plan or res.propuestas_meta or res.propuestas_carga)):
            if tarjeta := await cargas.nombrada(con, respuesta=res.respuesta, usuario=consulta.usuario_nick,
                                                minutos=CHARLA_MINUTOS):
                res.propuestas_carga = [tarjeta]
                res.controles.append({"control": "tarjeta_mostrada_de_nuevo", "carga_id": tarjeta["carga_id"]})
        # «Ya tenés la tarjeta del plan…» sin la tarjeta no sirve: va con ella (H-90).
        if esperan and not (res.error or res.propuestas_plan or res.propuestas_meta or res.propuestas_carga):
            if tarjeta := planes.nombrada(res.respuesta, esperan):
                res.propuestas_plan = [tarjeta]
                res.controles.append({"control": "tarjeta_mostrada_de_nuevo", "plan_id": tarjeta["plan_id"]})

        res.respuesta = sin_nombres_internos(res.respuesta, {t["function"]["name"] for t in tools})
        # «disponibilidad de equipos (disponibilidad de equipos)»: el nombre interno ya traducido.
        res.respuesta = re.sub(r"\b([^\W\d_][\w ]{3,60}) \(\1\)", r"\1", res.respuesta, flags=re.I)
        res.respuesta = sin_citas_internas(res.respuesta)
        res.tools_llamadas = [ll.a_dict() for ll in mcp.llamadas]
        return res

    @staticmethod
    def _rescatar_plan(res: Resultado, texto: str, veredicto) -> None:
        """Último recurso: si el plan ya está sano (o se le sacó la frase), se muestra igual.

        Sin esto, un número dudoso en la explicación dejaba al administrador sin plan y sin
        manera de conseguirlo (H-90)."""
        if res.propuestas_plan or not (res.planes_limpios or res.planes_rescate):
            return
        res.propuestas_plan = (res.planes_limpios or res.planes_rescate)[-1:]
        if veredicto is not None:
            res.respuesta = guardian.recortar(texto, veredicto) or PLAN_EN_TARJETA
        res.controles.append({"control": "plan_rescatado", "plan_id": res.propuestas_plan[0]["plan_id"]})

    @staticmethod
    def _rescatar_carga(res: Resultado) -> None:
        """La explicación no pasó el control, pero la carga ya está armada: se muestra igual.

        La tarjeta enseña los datos y se graba solo si el administrador toca «Cargar». Sin
        esto leía «No tengo ese dato confirmado» y la carga quedaba escondida (F41, H-92)."""
        if res.propuestas_carga or not res.cargas_guardadas:
            return
        res.propuestas_carga, res.cargas_guardadas = res.cargas_guardadas, []
        if not res.propuestas_plan:
            res.respuesta = CARGA_EN_TARJETA
        res.controles.append({"control": "carga_rescatada", "cargas": len(res.propuestas_carga)})

    def _guardian(self, consulta: Consulta, res: Resultado, contexto: str) -> "guardian.Veredicto | None":
        """R4: toda cifra de la respuesta tiene que tener origen, o se bloquea.

        Se compara contra lo que el modelo LEYO en esta corrida: el contenido de
        cada tool tal como se le paso, el contexto de conocimiento y memoria, y
        la pregunta. Ver agente/guardian.py.
        """
        def revisar(t: str) -> guardian.Veredicto:
            return guardian.revisar(t, tools=res.tools_vistas + res.charla_vista, contexto=contexto,
                                    pregunta=consulta.pregunta)

        # Al plan se le saca la frase que no se pudo confirmar, en vez de rehacerlo entero (H-90).
        # Si sin eso queda sin explicación, se le pide al modelo otro y este queda de reserva.
        for i, p in enumerate(res.propuestas_plan):
            sano, sacado = _sanear_plan(p, revisar)
            if not sacado or revisar("\n\n".join(_textos_del_plan(sano))).bloquear:
                continue
            if sano["porque"] and sano["objetivo"]:
                res.propuestas_plan[i] = sano
                res.incidentes += sacado
                res.controles.append({"control": "recorte_del_plan", "frases": len(sacado)})
            else:
                res.planes_rescate.append(sano | {"porque": sano["porque"] or PORQUE_SACADO,
                                                  "objetivo": sano["objetivo"] or sano["pedido"]["nombre"]})
        # El motivo de una meta propuesta lo escribe el modelo y se muestra en la
        # tarjeta: sus cifras se controlan igual que las de la respuesta.
        texto = "\n\n".join([res.respuesta] + [p["motivo"] for p in res.propuestas_meta]
                              + [t for p in res.propuestas_plan for t in _textos_del_plan(p)])
        veredicto = guardian.revisar(texto, tools=res.tools_vistas + res.charla_vista, contexto=contexto,
                                     pregunta=consulta.pregunta)
        res.controles.append(veredicto.control())
        if veredicto.bloquear:
            log.warning("R4: respuesta bloqueada por cifras sin fuente: %s",
                        veredicto.sin_fuente + veredicto.web_sin_cita)
            res.incidentes.append(veredicto.incidente(texto))
            res.respuesta = guardian.MENSAJE_BLOQUEO
            # Una tarjeta de meta al lado de "no tengo datos" confunde: se cae con la respuesta.
            # Las de motivo sano se guardan aparte y vuelven si el reintento pasa.
            res.metas_limpias = [
                m for m in res.propuestas_meta
                if not guardian.revisar(m["motivo"], tools=res.tools_vistas + res.charla_vista,
                                        contexto=contexto, pregunta=consulta.pregunta).bloquear]
            res.metas_caidas += len(res.propuestas_meta) - len(res.metas_limpias)
            res.propuestas_meta = []
            # Las cargas quedan guardadas como propuesta, pero no se muestran: sin
            # tarjeta nadie las confirma y vencen solas.
            res.cargas_guardadas += res.propuestas_carga
            res.propuestas_carga = []
            # Igual con los planes: quedan como propuesta y vencen solos. Los que no
            # tienen cifras sin fuente en su propio texto se guardan aparte: si el
            # reintento pasa, vuelven a mostrarse (2026-11-23, prueba contra DEV).
            res.planes_limpios = [
                p for p in res.propuestas_plan
                if not guardian.revisar("\n\n".join(_textos_del_plan(p)), tools=res.tools_vistas + res.charla_vista,
                                        contexto=contexto, pregunta=consulta.pregunta).bloquear]
            res.planes_caidos += len(res.propuestas_plan) - len(res.planes_limpios)
            res.propuestas_plan = []
            return veredicto
        return None

    async def _ejecutar(self, mcp: ClienteMCP, llamada: dict,
                        permitidas: frozenset[str], res: Resultado | None = None) -> dict:
        """Ejecuta una tool y arma el mensaje de vuelta para el modelo."""
        fn = llamada.get("function", {})
        nombre = fn.get("name", "")
        try:
            argumentos = json.loads(fn.get("arguments") or "{}")
        except (json.JSONDecodeError, ValueError):
            argumentos = {}

        # Segunda barrera: el modelo puede pedir una tool que no se le ofrecio
        # (porque la invento, o porque la conoce de otra conversacion). No sale
        # al MCP: se registra como bloqueada y vuelve al modelo como error.
        if nombre not in permitidas:
            log.warning("Tool fuera de la lista blanca bloqueada: %s", nombre)
            mcp.llamadas.append(LlamadaTool(
                nombre, argumentos, "bloqueada", 0, "fuera de la lista blanca del agente",
            ))
            contenido = json.dumps(
                {"error": f"La herramienta {nombre} no está disponible. "
                          "Solo podés consultar datos, no modificarlos."},
                ensure_ascii=False,
            )
            return {"role": "tool", "tool_call_id": llamada.get("id", ""),
                    "name": nombre, "content": contenido}

        if nombre == web.NOMBRE:
            return await self._buscar_web(mcp, llamada, argumentos)
        if nombre == metas.NOMBRE:
            return self._proponer_meta(mcp, llamada, argumentos, res)

        try:
            salida = await mcp.llamar(nombre, argumentos)
            contenido = json.dumps(salida, ensure_ascii=False)[:8000]
        except MCPError as e:
            # El error vuelve al modelo como contenido, no como excepcion: asi
            # puede decirle al usuario que no pudo consultar el dato, en vez de
            # que se corte la conversacion entera.
            contenido = json.dumps(
                {"error": f"No se pudo consultar {nombre}: {e}"}, ensure_ascii=False
            )

        return {
            "role": "tool",
            "tool_call_id": llamada.get("id", ""),
            "name": nombre,
            "content": contenido,
        }

    async def _buscar_web(self, mcp: ClienteMCP, llamada: dict, argumentos: dict) -> dict:
        """Ejecuta web_buscar. La traza va a la misma lista que las tools MCP,
        para que quede en tool_llamada en el orden en que se llamo."""
        t0 = time.monotonic()
        if not web.habilitada(self.cfg):
            salida, status, error = {"error": "La búsqueda en internet no está habilitada."}, "error", "sin AGENTE_WEB_URL"
        else:
            try:
                salida = await web.buscar(self.cfg, argumentos.get("consulta", ""))
                status, error = "ok", None
            except web.WebError as e:
                salida = {"error": f"No se pudo buscar en internet: {e}"}
                status, error = "error", str(e)[:300]
        mcp.llamadas.append(LlamadaTool(
            web.NOMBRE, argumentos, status, int((time.monotonic() - t0) * 1000), error,
        ))
        return {"role": "tool", "tool_call_id": llamada.get("id", ""), "name": web.NOMBRE,
                "content": json.dumps(salida, ensure_ascii=False)[:8000]}

    async def _proponer_carga(self, con, consulta: Consulta, mcp: ClienteMCP, llamada: dict,
                              res: Resultado) -> dict:
        """Una tool de configuracion (ADR-A12): se guarda como carga propuesta y
        NO sale al MCP. La ejecuta el administrador desde la tarjeta."""
        fn = llamada.get("function", {})
        nombre = fn.get("name", "")
        try:
            argumentos = json.loads(fn.get("arguments") or "{}")
        except (json.JSONDecodeError, ValueError):
            argumentos = None
        error = None
        if not isinstance(argumentos, dict):
            error = "Los datos de la carga no son válidos: revisalos y volvé a armarla."
        elif nombre == planillas.NOMBRE:
            # El modelo dio el mapeo; las filas las transforma el codigo, todas.
            try:
                argumentos = await planillas.preparar(con, argumentos)
            except planillas.PlanillaInvalida as e:
                error = f"No se puede proponer: {e}. Corregilo y volvé a armarla."
        elif nombre in simulados.SERVICIOS:
            # La interfaz se controla al proponer: una tarjeta que no se puede cargar no se muestra.
            try:
                argumentos = simulados.validar(nombre, argumentos)
            except simulados.SimulacionInvalida as e:
                error = f"No se puede proponer: {e}. Corregilo y volvé a armarla."
        if error:
            mcp.llamadas.append(LlamadaTool(nombre, argumentos if isinstance(argumentos, dict) else {},
                                            "error", 0, error[:300]))
            salida = {"error": error}
        else:
            p = await cargas.proponer(
                con, empr_id=consulta.empr_id, interaccion_id=res.interaccion_id,
                agente=consulta.agente.clave, usuario=consulta.usuario_nick or str(consulta.usr_id or ""),
                tool=nombre, argumentos=argumentos)
            res.propuestas_carga.append(p.tarjeta())
            registro = ({k: v for k, v in argumentos.items() if k != "filas"} | {"total_filas": len(argumentos["filas"])}
                        if isinstance(argumentos.get("filas"), list) else argumentos)
            mcp.llamadas.append(LlamadaTool(nombre, registro, "propuesta", 0, None))
            salida = p.para_el_modelo()
        return {"role": "tool", "tool_call_id": llamada.get("id", ""), "name": nombre,
                "content": json.dumps(salida, ensure_ascii=False)[:8000]}

    async def _proponer_plan(self, con, consulta: Consulta, mcp: ClienteMCP, llamada: dict,
                             res: Resultado) -> dict:
        """kuntur_proponer_plan (ADR-A13): se valida y se guarda como propuesta.
        No sale al MCP ni crea nada en Tareas; lo crea el administrador al aceptar."""
        fn = llamada.get("function", {})
        try:
            argumentos = json.loads(fn.get("arguments") or "{}")
        except (json.JSONDecodeError, ValueError):
            argumentos = None
        try:
            plan = planes.validar(argumentos)
        except planes.PlanInvalido as e:
            mcp.llamadas.append(LlamadaTool(planes.NOMBRE, argumentos if isinstance(argumentos, dict) else {},
                                            "error", 0, str(e)[:300]))
            salida = {"error": f"No se puede proponer: {e} Corregilo y volvé a armarlo."}
        else:
            # Lo que tuvo en cuenta de la empresa (D-106): solo lo vigente y de esta empresa.
            plan["tuvo_en_cuenta"] = await aprendizajes.por_ids(con, plan.get("tuvo_en_cuenta") or [])
            if not plan["tuvo_en_cuenta"]:
                del plan["tuvo_en_cuenta"]
            p = await planes.proponer(
                con, empr_id=consulta.empr_id, interaccion_id=res.interaccion_id,
                usuario=consulta.usuario_nick or str(consulta.usr_id or ""), plan=plan,
                agente=consulta.agente.clave, reemplazar=False)
            res.propuestas_plan.append(p.tarjeta())
            mcp.llamadas.append(LlamadaTool(planes.NOMBRE, {"pedido": plan["pedido"]["nombre"],
                                                             "hitos": len(plan["hitos"]),
                                                             "tareas": plan["total_tareas"]}, "propuesta", 0, None))
            salida = p.para_el_modelo()
        return {"role": "tool", "tool_call_id": llamada.get("id", ""), "name": planes.NOMBRE,
                "content": json.dumps(salida, ensure_ascii=False)}

    async def _anotar(self, con, consulta: Consulta, llm, mcp: ClienteMCP, llamada: dict,
                      res: Resultado) -> dict:
        """agente_anotar_aprendizaje (D-106): a la memoria de la empresa y a la curaduria."""
        fn = llamada.get("function", {})
        try:
            argumentos = json.loads(fn.get("arguments") or "{}")
        except (json.JSONDecodeError, ValueError):
            argumentos = None
        try:
            # Un error de base aca no tiene que tirar la respuesta entera.
            async with con.transaction():
                salida = await aprendizajes.anotar(
                    con, llm, empr_id=consulta.empr_id, agente=consulta.agente.clave,
                    usuario=consulta.usuario_nick or str(consulta.usr_id or ""), argumentos=argumentos)
            estado = "ok"
            res.aprendizajes.append(salida)
        except aprendizajes.AprendizajeInvalido as e:
            salida, estado = {"error": f"No se anotó: {e}"}, "error"
        except psycopg.Error as e:
            log.warning("No se pudo anotar el aprendizaje: %s", e)
            salida, estado = {"error": "No se pudo anotar ahora. Seguí con la respuesta sin decir que quedó anotado."}, "error"
        mcp.llamadas.append(LlamadaTool(aprendizajes.NOMBRE,
                                        {"contenido": str((argumentos or {}).get("contenido", ""))[:120]}
                                        if isinstance(argumentos, dict) else {}, estado, 0, salida.get("error")))
        return {"role": "tool", "tool_call_id": llamada.get("id", ""), "name": aprendizajes.NOMBRE,
                "content": json.dumps(salida, ensure_ascii=False)}

    async def _leer_simulado(self, con, consulta: Consulta, mcp: ClienteMCP, llamada: dict) -> dict:
        """Una lectura de los servicios simulados (agente/simulados.py)."""
        nombre = llamada.get("function", {}).get("name", "")
        t0 = time.monotonic()
        salida = await simulados.leer(con, consulta.empr_id, nombre)
        mcp.llamadas.append(LlamadaTool(nombre, {}, "ok", int((time.monotonic() - t0) * 1000)))
        return {"role": "tool", "tool_call_id": llamada.get("id", ""), "name": nombre,
                "content": json.dumps(salida, ensure_ascii=False)[:8000]}

    async def _pedir_medicion(self, con, consulta: Consulta, mcp: ClienteMCP, llamada: dict) -> dict:
        """kuntur_pedir_medicion: valida y deja la medicion activa en la base del
        agente (AGENTE-CO-06). Quirqui la ejecuta en el trabajo programado."""
        fn = llamada.get("function", {})
        try:
            argumentos = json.loads(fn.get("arguments") or "{}")
        except (json.JSONDecodeError, ValueError):
            argumentos = {}
        try:
            salida = await mediciones.pedir(con, consulta.empr_id, argumentos)
            salida["nota"] = ("Queda activa: el administrador la ve en 'Lo que estoy midiendo' y la puede "
                              "cancelar. Quirqui la mide en el trabajo programado.")
            status, error = "ok", None
        except mediciones.MedicionInvalida as e:
            salida, status, error = {"error": str(e)}, "error", str(e)[:300]
        mcp.llamadas.append(LlamadaTool(mediciones.NOMBRE, argumentos, status, 0, error))
        return {"role": "tool", "tool_call_id": llamada.get("id", ""), "name": mediciones.NOMBRE,
                "content": json.dumps(salida, ensure_ascii=False, default=str)}

    def _proponer_meta(self, mcp: ClienteMCP, llamada: dict, argumentos: dict,
                       res: Resultado | None) -> dict:
        """kpi_proponer_meta: valida y deja la propuesta en la respuesta. No graba
        nada; la meta la carga el administrador desde la tarjeta (ADR-A8)."""
        try:
            propuesta = metas.proponer(argumentos)
            if res is not None:
                res.propuestas_meta.append(propuesta)
            # Al modelo vuelve la propuesta SIN el motivo: si volviera entero, una
            # cifra inventada en el motivo pasaria despues como "leida de una tool".
            salida = {"propuesta": {k: propuesta[k] for k in ("kpi", "titulo", "operador", "meta", "hasta")},
                      "nota": "Se le muestra al administrador como tarjeta; la carga él si está de acuerdo."}
            status, error = "ok", None
        except metas.PropuestaInvalida as e:
            salida, status, error = {"error": str(e)}, "error", str(e)[:300]
        mcp.llamadas.append(LlamadaTool(metas.NOMBRE, argumentos, status, 0, error))
        return {"role": "tool", "tool_call_id": llamada.get("id", ""), "name": metas.NOMBRE,
                "content": json.dumps(salida, ensure_ascii=False)}

    # ------------------------------------------------------- siguiente paso
    async def sugerir(self, con: psycopg.AsyncConnection, consulta: Consulta) -> list[dict]:
        """Hasta N propuestas de siguiente paso para la pantalla (AGENTE-AS-02).

        Reglas sobre las tools de esa pantalla (agente/sugerencias.py), con el
        token del usuario y por la lista blanca de su agente. No usa el modelo.
        La corrida queda registrada como cualquier otra (R8), con disparador
        'apertura_pantalla'.
        """
        t0 = time.monotonic()
        res = Resultado(interaccion_id=str(uuid.uuid4()), respuesta="")
        consulta.disparador = "apertura_pantalla"
        await rag.fijar_empresa(con, consulta.empr_id)
        if consulta.agente is None:
            consulta.agente = await agentes.obtener(con, AGENTE_POR_DEFECTO)

        propuestas: list[dict] = []
        modulo = sugerencias.modulo_de(consulta.pantalla)
        tools = tuple(sugerencias.REGLAS_POR_MODULO.get(modulo or "", ())) + sugerencias.REGLAS_SIEMPRE
        try:
            permitidas = await agentes.tools_permitidas(con, consulta.agente.clave)
            usar = [t for t in tools if t in permitidas]
            res.controles.append({"control": "lista_blanca", "publicadas": len(tools),
                                  "ofrecidas": len(usar)})
            cands: list[sugerencias.Candidata] = []
            async with ClienteMCP(self.cfg, consulta.autorizacion) as mcp:
                # A la vez y con tope cada una (H-77): una consulta lenta o caída no
                # deja sin sugerencias a las demás ni hace vencer la espera del panel.
                async def _una(tool: str):
                    try:
                        return await asyncio.wait_for(mcp.llamar(tool, {}), self.cfg.sugerencia_timeout)
                    except asyncio.TimeoutError:
                        log.warning("Sugerencias: %s tardó más de %ss, se saltea",
                                    tool, self.cfg.sugerencia_timeout)
                    except MCPError as e:
                        log.warning("Sugerencias: %s fallo: %s", tool, e)
                    return _SIN_DATO
                datos = await asyncio.gather(*(_una(t) for t in usar))
                for tool, data in zip(usar, datos):
                    if data is _SIN_DATO:
                        continue
                    res.tools_vistas.append((tool, json.dumps(data, ensure_ascii=False)[:8000]))
                    res.contenidos_tools.append(res.tools_vistas[-1][1])
                    cands += sugerencias.candidatas(
                        tool, data, hoy=date.today(),
                        dias_certificacion=self.cfg.sugerencia_dias_certificacion,
                        usuario=consulta.usuario_nick)
                res.tools_llamadas = [ll.a_dict() for ll in mcp.llamadas]
            cands.sort(key=lambda c: c.prioridad)
            propuestas = await self._guardar_propuestas(con, consulta, cands)
            res.respuesta = " · ".join(p["titulo"] for p in propuestas) or "(sin propuestas)"
        except Exception as e:  # noqa: BLE001 - se registra y se devuelve vacio
            res.error = f"{type(e).__name__}: {e}"
            res.respuesta = "(sin propuestas: error)"
            propuestas = []

        res.latencia_ms = int((time.monotonic() - t0) * 1000)
        if con.info.transaction_status == psycopg.pq.TransactionStatus.INERROR:
            await con.rollback()
            await rag.fijar_empresa(con, consulta.empr_id)
        await self._registrar(con, consulta, res)
        return propuestas

    async def _guardar_propuestas(self, con, consulta: Consulta, cands: list, *,
                                  maximo: int | None = None, silencio_dias: int | None = None,
                                  silencio_por_empresa: bool = False) -> list[dict]:
        """Guarda las propuestas nuevas y devuelve las que hay que mostrar.

        No repite lo que el usuario descarto hace menos de N dias, y reusa la
        pendiente si ya se habia propuesto lo mismo. Con silencio_por_empresa
        (funciones sin usar de Kuntur, AGENTE-CO-08), lo descartado por
        cualquier usuario de la empresa cuenta para todos.
        """
        usuario = consulta.usuario_nick or str(consulta.usr_id or "")
        maximo = self.cfg.sugerencias_max if maximo is None else maximo
        silencio = self.cfg.sugerencia_silencio_dias if silencio_dias is None else silencio_dias
        salida: list[dict] = []
        async with con.cursor() as cur:
            for c in cands:
                if len(salida) >= maximo:
                    break
                # Lo que insiste (los depositos, F18) solo se calla hasta el dia siguiente.
                dias = 1 if (getattr(c, "accion", None) or {}).get("insiste") else silencio
                await cur.execute(
                    """
                    SELECT 1 FROM agente.propuesta
                    WHERE empr_id = %s AND clave = %s AND (%s OR usuario = %s)
                      AND estado = 'descartada'
                      AND fec_respuesta > now() - make_interval(days => %s)
                    """, (consulta.empr_id, c.clave, silencio_por_empresa, usuario, dias))
                if await cur.fetchone():
                    continue
                await cur.execute(
                    """
                    INSERT INTO agente.propuesta
                        (empr_id, usuario, clave, tipo, pantalla, titulo, detalle, accion)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                    ON CONFLICT (empr_id, usuario, clave) WHERE estado = 'pendiente'
                    DO UPDATE SET titulo = EXCLUDED.titulo, detalle = EXCLUDED.detalle,
                                  accion = EXCLUDED.accion, pantalla = EXCLUDED.pantalla
                    RETURNING propuesta_id, tipo, titulo, detalle, accion
                    """,
                    (consulta.empr_id, usuario, c.clave, c.tipo, consulta.pantalla, c.titulo,
                     c.detalle, json.dumps(c.accion, ensure_ascii=False)))
                salida.append(dict(await cur.fetchone()))
        return salida

    async def recomendar_funciones(self, con: psycopg.AsyncConnection,
                                   consulta: Consulta) -> list[dict]:
        """Hasta N funciones de Tools que la empresa no usa (AGENTE-CO-08).

        Solo para Kuntur (quien llama ya verifico que es administrador, R1).
        Reglas sobre las tools de lectura (agente/funciones.py), con el token
        del administrador y por la lista blanca de Kuntur. No usa el modelo.
        Queda registrada como corrida (R8), con disparador 'apertura_pantalla'.
        """
        t0 = time.monotonic()
        res = Resultado(interaccion_id=str(uuid.uuid4()), respuesta="")
        consulta.disparador = "apertura_pantalla"
        await rag.fijar_empresa(con, consulta.empr_id)
        if consulta.agente is None:
            consulta.agente = await agentes.obtener(con, "kuntur")

        propuestas: list[dict] = []
        try:
            perfil = await configuracion.perfil(con, consulta.empr_id)
            modulos = list((perfil or {}).get("modulos") or []) if (perfil or {}).get("confirmado_por") else []
            tools = funciones.tools_necesarias(modulos)
            permitidas = await agentes.tools_permitidas(con, consulta.agente.clave)
            usar = [t for t in tools if t in permitidas]
            res.controles.append({"control": "lista_blanca", "publicadas": len(tools),
                                  "ofrecidas": len(usar)})
            datos: dict = {}
            async with ClienteMCP(self.cfg, consulta.autorizacion) as mcp:
                for tool in usar:
                    try:
                        datos[tool] = await mcp.llamar(tool, {})
                    except MCPError as e:
                        log.warning("Funciones sin usar: %s fallo: %s", tool, e)
                        continue
                    res.tools_vistas.append((tool, json.dumps(datos[tool], ensure_ascii=False)[:8000]))
                    res.contenidos_tools.append(res.tools_vistas[-1][1])
                res.tools_llamadas = [ll.a_dict() for ll in mcp.llamadas]
            cands = funciones.candidatas(datos, modulos)
            propuestas = await self._guardar_propuestas(
                con, consulta, cands, maximo=self.cfg.funciones_max,
                silencio_dias=self.cfg.funciones_silencio_dias, silencio_por_empresa=True)
            res.respuesta = " · ".join(p["titulo"] for p in propuestas) or "(sin funciones para recomendar)"
        except Exception as e:  # noqa: BLE001 - se registra y se devuelve vacio
            res.error = f"{type(e).__name__}: {e}"
            res.respuesta = "(sin funciones: error)"
            propuestas = []

        res.latencia_ms = int((time.monotonic() - t0) * 1000)
        if con.info.transaction_status == psycopg.pq.TransactionStatus.INERROR:
            await con.rollback()
            await rag.fijar_empresa(con, consulta.empr_id)
        await self._registrar(con, consulta, res)
        return propuestas

    # ------------------------------------------------------------- registro
    async def _registrar(self, con, consulta: Consulta, res: Resultado) -> None:
        """Guarda la corrida completa (R8). Es el insumo del ciclo de mejora.

        Una fila en interaccion y una en tool_llamada por cada tool, en la misma
        transaccion: o queda la corrida entera o no queda nada.
        """
        sql = """
            INSERT INTO agente.interaccion
                (interaccion_id, empr_id, usr_id, usuario_nick, canal, pregunta,
                 respuesta, fragmentos_rag, tools_llamadas, modelo,
                 tokens_prompt, tokens_respuesta, latencia_ms, error,
                 agente, disparador, costo_usd, controles, incidentes)
            VALUES (%(id)s, %(empr_id)s, %(usr_id)s, %(nick)s, %(canal)s, %(pregunta)s,
                    %(respuesta)s, %(frags)s, %(tools)s, %(modelo)s,
                    %(tp)s, %(tr)s, %(lat)s, %(error)s,
                    %(agente)s, %(disparador)s, %(costo)s, %(controles)s, %(incidentes)s)
            ON CONFLICT (interaccion_id) DO NOTHING
        """
        sql_tool = """
            INSERT INTO agente.tool_llamada
                (interaccion_id, empr_id, orden, tool, argumentos, status,
                 contenido, latencia_ms, error)
            VALUES (%(id)s, %(empr_id)s, %(orden)s, %(tool)s, %(args)s, %(status)s,
                    %(contenido)s, %(lat)s, %(error)s)
        """
        # Lo que vio el modelo de cada tool, en el mismo orden que las llamadas.
        # Si la corrida se corto a mitad, puede haber menos contenidos que
        # llamadas: esas quedan sin contenido.
        filas_tools = [
            {"id": res.interaccion_id, "empr_id": consulta.empr_id, "orden": n,
             "tool": t["tool"],
             "args": json.dumps(t.get("argumentos") or {}, ensure_ascii=False),
             "status": t["status"],
             "contenido": res.contenidos_tools[n - 1] if n <= len(res.contenidos_tools) else None,
             "lat": t.get("latencia_ms"), "error": t.get("error")}
            for n, t in enumerate(res.tools_llamadas, start=1)
        ]
        try:
            async with con.cursor() as cur:
                await cur.execute(sql, {
                    "id": res.interaccion_id, "empr_id": consulta.empr_id,
                    "usr_id": consulta.usr_id, "nick": consulta.usuario_nick,
                    "canal": consulta.canal, "pregunta": consulta.pregunta,
                    "respuesta": res.respuesta,
                    "frags": json.dumps(res.fragmentos, ensure_ascii=False),
                    "tools": json.dumps(res.tools_llamadas, ensure_ascii=False),
                    "modelo": res.modelo, "tp": res.tokens_prompt,
                    "tr": res.tokens_respuesta, "lat": res.latencia_ms,
                    "error": res.error,
                    "agente": consulta.agente.clave if consulta.agente else None,
                    "disparador": consulta.disparador,
                    "costo": res.costo_usd,
                    "controles": json.dumps(res.controles, ensure_ascii=False),
                    "incidentes": json.dumps(res.incidentes, ensure_ascii=False),
                })
                if filas_tools:
                    await cur.executemany(sql_tool, filas_tools)
            await con.commit()
        except psycopg.Error as e:
            # Que falle el registro no puede tumbar una respuesta que ya esta
            # lista. Se pierde la traza de esa interaccion, no la respuesta.
            log.error("No se pudo registrar la corrida %s: %s", res.interaccion_id, e)
            await con.rollback()
