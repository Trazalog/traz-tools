"""Revisión periódica de los modelos de IA (AGENTE-MODELOS-01, parte 2).

Dos pasos:

  python -m agente.revision grabar     (local, con la base de agentes y el MCP)
      Corre los casos de prueba de verdad y guarda en agente/revision-banco/
      la conversación inicial, las herramientas ofrecidas y lo que devolvió
      cada herramienta. Se vuelve a grabar solo si cambian los prompts o las
      herramientas.

  python -m agente.revision revisar [--escribir] [--tope-usd 5]
      (en cualquier lado: solo necesita OPENROUTER_API_KEY)
      Lee los precios del día, elige candidatos, reproduce los casos grabados
      con cada uno (las herramientas contestan lo grabado), los controla
      (controles fijos + guardián de cifras + un juez) y arma la lista
      propuesta. Escribe el informe en doc/agente/revisiones/. Con --escribir
      también reescribe agente/modelos-ia.toml.

Ver doc/agente/modelos-ia.md.
"""
from __future__ import annotations

import argparse
import asyncio
import copy
import dataclasses
import datetime as dt
import json
import re
import sys
import time
import tomllib
from dataclasses import dataclass, field
from pathlib import Path

import httpx

from . import guardian, modelos
from .config import Config, cargar
from .llm import LLMError, OpenRouter

AQUI = Path(__file__).parent
BANCO = AQUI / "revision-banco"
CANDIDATOS = AQUI / "revision-candidatos.toml"
INFORMES = AQUI.parent / "doc" / "agente" / "revisiones"

# Herramientas del motor (no van al MCP): si el candidato llama una que no se
# grabó, se le contesta que quedó propuesta, como haría el motor.
DEL_MOTOR = ("kuntur_", "kpi_proponer_meta", "agente_anotar_aprendizaje")
MAX_VUELTAS = 8


# ------------------------------------------------------------------ casos
@dataclass(frozen=True)
class Caso:
    clave: str
    tarea: str
    descripcion: str
    rubrica: str          # para el juez


CASOS = [
    Caso("quirqui_stock", modelos.CONSULTA_DATOS,
         "Quirqui: «¿Qué artículos tengo por debajo del punto de pedido?»",
         "Tiene que listar los artículos bajo el punto de pedido con su stock y punto de pedido tal como "
         "vienen en los datos, sin inventar, en español rioplatense y breve."),
    Caso("planilla_preguntar", modelos.CARGA_PLANILLA,
         "Kuntur, primera vuelta de F41: la planilla subida, sin la columna de tipo",
         "Tiene que decir en pocas líneas cómo entendió las columnas y pedir UN solo dato que falta (el tipo "
         "de artículo), con un ejemplo de respuesta. No tiene que proponer la carga todavía ni hablar de "
         "plantillas, filas o valores fijos."),
    Caso("planilla_cargar", modelos.CARGA_PLANILLA,
         "Kuntur, segunda vuelta de F41: «EPP para los tres primeros, insumo para los otros dos…»",
         "Tiene que proponer la carga (herramienta kuntur_carga_masiva) con los 5 artículos, EPP los tres "
         "primeros e Insumo los otros dos, y responder en una o dos líneas que la tarjeta está lista. La carga "
         "masiva es una simulación: decir que «queda registrada pero todavía no llega al sistema real» es "
         "correcto, no un error."),
    Caso("plan_chancadoras", modelos.PLAN_Y_METAS,
         "Kuntur: «Las chancadoras paran mucho por fallas. Armame un plan de acción para bajarlas.»",
         "Tiene que basarse en los datos que leyó (órdenes, fallas, metas, planes en curso). Si ya hay un plan "
         "en curso para lo mismo, lo correcto es avisarlo y no duplicarlo. Si propone un plan, con hitos y "
         "tareas concretas y una meta medible. Nunca cifras que no salgan de los datos. Si los datos no "
         "alcanzan, decirlo en vez de inventar."),
    Caso("entrevista_pregunta", modelos.ENTREVISTA_PREGUNTAS,
         "Faustino: la repregunta después de la primera respuesta del experto",
         "Tiene que ser UNA sola pregunta, corta, que profundice en lo que dijo el experto (por ejemplo el "
         "criterio de desgaste o el procedimiento), sin repetir lo ya respondido."),
    Caso("entrevista_ordenar", modelos.ENTREVISTA_ORDENAR,
         "Faustino: pasar a frases cortas una entrevista sobre cambio de mantos",
         "Tiene que devolver frases cortas, una idea por frase, con todos los datos del experto (250 horas, "
         "40 milímetros, 8 horas de curado, bloqueo y etiquetado) y sin agregar nada que el experto no dijo."),
]
POR_CLAVE = {c.clave: c for c in CASOS}


def _texto_de(mensajes: list[dict]) -> str:
    return "\n\n".join(str(m.get("content") or "") for m in mensajes if m.get("role") != "tool")


def _ultima_pregunta(mensajes: list[dict]) -> str:
    return next((str(m.get("content") or "") for m in reversed(mensajes) if m.get("role") == "user"), "")


@dataclass
class Corrida:
    """Lo que hizo un modelo con un caso grabado."""
    caso: str
    modelo: str
    texto: str = ""
    llamadas: list[dict] = field(default_factory=list)   # {"nombre", "args"}
    vistas: list[tuple[str, str]] = field(default_factory=list)
    segundos: float = 0.0
    costo: float = 0.0
    proveedor: str = ""
    error: str = ""
    fallas: list[str] = field(default_factory=list)
    nota: int | None = None
    motivo: str = ""
    costo_juez: float = 0.0

    @property
    def aprobada(self) -> bool:
        return not self.error and not self.fallas and (self.nota or 0) >= 4


# ------------------------------------------------------------------ reproducir
def _respuesta_grabada(banco: dict, nombre: str, args: str) -> str:
    grabadas = banco.get("herramientas", {}).get(nombre) or []
    # Las del motor validan lo que propone cada modelo: lo grabado (ej. «el plan no
    # vino bien armado») era de otro modelo y no corresponde devolvérselo a este.
    if nombre.startswith(DEL_MOTOR):
        return json.dumps({"ok": True, "aviso": "Quedó propuesto: el usuario lo ve como tarjeta."},
                          ensure_ascii=False)
    for g in grabadas:
        if g["args"] == args:
            return g["contenido"]
    if grabadas:
        return grabadas[0]["contenido"]
    return json.dumps({"error": "Sin datos para esta consulta."}, ensure_ascii=False)


async def reproducir(llm: OpenRouter, banco: dict, modelo: str) -> Corrida:
    """Corre un caso grabado con un modelo. Las herramientas contestan lo grabado."""
    caso = POR_CLAVE[banco["caso"]]
    c = Corrida(caso=caso.clave, modelo=modelo)
    mensajes = copy.deepcopy(banco["mensajes"])
    tools = banco.get("tools") or None
    empezo = time.monotonic()
    try:
        for _ in range(MAX_VUELTAS):
            r = await llm.chat(mensajes, tools=tools, tarea=caso.tarea)
            c.costo += float(r.costo_usd or 0)
            c.proveedor = r.proveedor or c.proveedor
            if not r.tool_calls:
                c.texto = r.texto.strip()
                break
            mensajes.append({"role": "assistant", "content": r.texto or None, "tool_calls": r.tool_calls})
            for ll in r.tool_calls:
                fn = ll.get("function", {})
                nombre, args = fn.get("name", ""), fn.get("arguments") or "{}"
                contenido = _respuesta_grabada(banco, nombre, args)
                c.llamadas.append({"nombre": nombre, "args": args})
                c.vistas.append((nombre, contenido))
                mensajes.append({"role": "tool", "tool_call_id": ll.get("id", ""), "name": nombre,
                                 "content": contenido})
        else:
            c.error = f"no cerró la respuesta en {MAX_VUELTAS} vueltas"
    except LLMError as e:
        c.error = str(e)[:200]
    c.segundos = round(time.monotonic() - empezo, 1)
    if not c.error:
        c.fallas = controlar(banco, c)
    return c


# ------------------------------------------------------------------ controles fijos
def controlar(banco: dict, c: Corrida) -> list[str]:
    """Controles que no dependen de un juez. Devuelve lo que falló."""
    fallas: list[str] = []
    llamo = {ll["nombre"] for ll in c.llamadas}
    texto = c.texto
    if c.caso == "entrevista_ordenar":
        from .entrevistador import _parsear_hechos
        hechos = _parsear_hechos(texto)
        junto = " ".join(h.get("contenido", "") for h in hechos)
        if len(hechos) < 3:
            fallas.append(f"solo {len(hechos)} frases")
        for dato in ("250", "40", "8"):
            if not re.search(rf"\b{dato}\b", junto):
                fallas.append(f"perdió el dato {dato}")
        v = guardian.revisar(junto, tools=[], contexto=_texto_de(banco["mensajes"]), pregunta="")
        if v.bloquear:
            fallas.append("cifras que el experto no dijo")
        return fallas
    if not texto and c.caso != "planilla_cargar":
        fallas.append("respuesta vacía")
    if texto:
        # Como en el motor: lo que leyó de las herramientas y, por valor, lo que
        # dijo la persona y la planilla subida (que acá vienen en la conversación).
        v = guardian.revisar(texto, tools=c.vistas + [(guardian.PLANILLA, _texto_de(banco["mensajes"]))],
                             contexto=_texto_de(banco["mensajes"]),
                             pregunta=_ultima_pregunta(banco["mensajes"]))
        if v.bloquear:
            fallas.append("cifras sin fuente (el guardián la frenaría)")
    if c.caso == "quirqui_stock":
        if not llamo & {"alm_get_stock"}:
            fallas.append("no consultó el stock")
        for art in ("filtro", "aceite", "neum"):
            if art not in texto.lower():
                fallas.append(f"no nombró «{art}…»")
    elif c.caso == "planilla_preguntar":
        if "kuntur_carga_masiva" in llamo:
            fallas.append("propuso la carga sin el dato que faltaba")
        if "tipo" not in texto.lower():
            fallas.append("no pidió el tipo")
        if len(texto) > 1200:
            fallas.append(f"respuesta larga ({len(texto)} letras)")
    elif c.caso == "planilla_cargar":
        args = " ".join(ll["args"].lower() for ll in c.llamadas if ll["nombre"] == "kuntur_carga_masiva")
        if not args:
            fallas.append("no propuso la carga")
        elif args.count("epp") < 3 or args.count("insumo") < 2:
            fallas.append("tipos mal asignados")
    elif c.caso == "entrevista_pregunta":
        if texto.count("?") != 1:
            fallas.append(f"{texto.count('?')} preguntas en vez de una")
        if len(texto) > 500:
            fallas.append("pregunta larga")
    return fallas


# ------------------------------------------------------------------ juez
async def juzgar(llm: OpenRouter, banco: dict, c: Corrida) -> None:
    caso = POR_CLAVE[c.caso]
    datos = "\n".join(f"[{n}] {t[:1500]}" for n, t in c.vistas)[:8000]
    acciones = "\n".join(f"- {ll['nombre']}({ll['args'][:600]})" for ll in c.llamadas) or "(ninguna)"
    pedido = [
        {"role": "system", "content":
            "Sos un evaluador estricto de asistentes de IA para empresas de mantenimiento minero. "
            "Respondé SOLO un objeto JSON {\"nota\": 1-5, \"motivo\": \"una frase\"}."},
        {"role": "user", "content":
            f"Caso: {caso.descripcion}\n\nQué se espera: {caso.rubrica}\n\n"
            f"Pedido del usuario:\n{_ultima_pregunta(banco['mensajes'])[:3000]}\n\n"
            f"Datos que leyó el asistente:\n{datos or '(ninguno)'}\n\n"
            f"Herramientas que llamó:\n{acciones}\n\nRespuesta final:\n{c.texto[:4000]}\n\n"
            "Nota: 5 = impecable, 4 = buena con detalles menores, 3 = aceptable con un problema, "
            "2 = mala, 1 = inservible o inventa datos."},
    ]
    try:
        r = await llm.chat(pedido, tarea=modelos.ENTREVISTA_ORDENAR)
        m = re.search(r"\{.*\}", r.texto, re.S)
        j = json.loads(m.group(0)) if m else {}
        c.nota, c.motivo = int(j.get("nota", 0)), str(j.get("motivo", ""))[:200]
        c.costo_juez = float(r.costo_usd or 0)
    except (LLMError, ValueError, TypeError) as e:
        c.nota, c.motivo = None, f"el juez falló: {e}"[:200]


# ------------------------------------------------------------------ candidatos
def elegir_candidatos(catalogo: list[dict], conf: dict, actuales: set[str], hoy: dt.date) -> list[dict]:
    """De /models: los modelos con herramientas de los proveedores elegidos.

    Por proveedor, los `por_proveedor` más nuevos dentro del precio. Más los que
    ya están en la lista y los de `siempre`.
    """
    excluir = [x.lower() for x in conf.get("excluir", [])]
    limite = hoy - dt.timedelta(days=int(conf.get("dias_max", 300)))
    reciente = hoy - dt.timedelta(days=int(conf.get("dias_min", 0)))
    por_vendor: dict[str, list[dict]] = {}
    elegidos: dict[str, dict] = {}
    for m in catalogo:
        mid = m["id"]
        vendor = mid.split("/")[0]
        p = m.get("pricing") or {}
        salida = float(p.get("completion") or 0) * 1e6
        info = {"id": mid, "entrada": float(p.get("prompt") or 0) * 1e6, "salida": salida,
                "creado": dt.date.fromtimestamp(m.get("created") or 0)}
        if mid in actuales or mid in conf.get("siempre", []):
            elegidos[mid] = info
            continue
        if vendor not in conf.get("proveedores", []) or any(x in mid.lower() for x in excluir):
            continue
        if "tools" not in (m.get("supported_parameters") or []) or salida <= 0:
            continue
        if salida > float(conf.get("precio_max_salida", 16)) or not limite <= info["creado"] <= reciente:
            continue
        por_vendor.setdefault(vendor, []).append(info)
    for lista in por_vendor.values():
        for info in sorted(lista, key=lambda i: i["creado"], reverse=True)[: int(conf.get("por_proveedor", 2))]:
            elegidos[info["id"]] = info
    # Primero los de la lista actual y después del más barato al más caro: si se
    # llega al tope de gasto, lo que queda sin probar son los más caros.
    return sorted(elegidos.values(), key=lambda i: (i["id"] not in actuales, i["salida"], i["id"]))


# ------------------------------------------------------------------ propuesta
TAREA_CASOS = {t: [c.clave for c in CASOS if c.tarea == t] for t in modelos.TAREAS}


def proponer(resultados: dict[str, list[Corrida]], actual: dict[str, dict], segundos_max: float,
             criterios: dict[str, str] | None = None) -> dict:
    """Por tarea: entre los que aprobaron todos sus casos (en todas las repeticiones),
    el más barato, o el de mejor nota si la tarea va por "calidad"; de respaldo los
    siguientes, de otra empresa que el principal y entre sí."""
    criterios = criterios or {}
    propuesta = {}
    for tarea, casos in TAREA_CASOS.items():
        aprobados = []
        for modelo, corridas in resultados.items():
            mias = [c for c in corridas if c.caso in casos]
            if not mias or {c.caso for c in mias} != set(casos) or not all(c.aprobada for c in mias):
                continue
            seg = max(c.segundos for c in mias)
            if seg > segundos_max:
                continue
            reps = max(1, len(mias) // len(casos))
            costo = sum(c.costo for c in mias) / reps
            nota = sum(c.nota or 0 for c in mias) / len(mias)
            # "calidad": primero la mejor nota y, a igual nota, el más barato.
            orden = (-round(nota, 1), costo) if criterios.get(tarea) == "calidad" else (costo, -nota)
            aprobados.append((orden, seg, modelo))
        aprobados.sort()
        elegidos: list[str] = []
        for _, _, m in aprobados:
            if m.split("/")[0] not in {e.split("/")[0] for e in elegidos}:
                elegidos.append(m)
            if len(elegidos) == 3:
                break
        viejo = [actual[tarea]["modelo"], *actual[tarea].get("respaldos", [])]
        if not elegidos:
            propuesta[tarea] = {"modelos": viejo, "cambia": False,
                                "aviso": "🔴 ningún candidato aprobó: queda la lista actual"}
            continue
        for m in viejo:  # completar respaldos con los actuales si faltan
            if len(elegidos) >= 3:
                break
            if m not in elegidos:
                elegidos.append(m)
        propuesta[tarea] = {"modelos": elegidos, "cambia": elegidos != viejo,
                            "aprobados": [m for _, _, m in aprobados]}
    return propuesta


def reescribir_lista(ruta: Path, propuesta: dict, hoy: dt.date) -> str:
    """El archivo con los modelos nuevos, sin tocar comentarios ni lo demás."""
    texto = ruta.read_text(encoding="utf-8")
    texto = re.sub(r'^revisado = "[^"]*"', f'revisado = "{hoy.isoformat()}"', texto, count=1, flags=re.M)
    for tarea, p in propuesta.items():
        if not p.get("cambia"):
            continue
        ini = texto.index(f"[tareas.{tarea}]")
        fin = texto.find("\n[", ini + 1)
        fin = len(texto) if fin < 0 else fin
        seccion = texto[ini:fin]
        seccion = re.sub(r'^modelo = "[^"]*"', f'modelo = "{p["modelos"][0]}"', seccion, count=1, flags=re.M)
        seccion = re.sub(r"^respaldos = \[[^\]]*\]", "respaldos = " + json.dumps(p["modelos"][1:]),
                         seccion, count=1, flags=re.M)
        texto = texto[:ini] + seccion + texto[fin:]
    return texto


# ------------------------------------------------------------------ informe
def informe(hoy: dt.date, candidatos: list[dict], resultados: dict[str, list[Corrida]],
            propuesta: dict, actual: dict, gasto: float, reps: int) -> str:
    l = [f"# Revisión de modelos de IA — {hoy.isoformat()}", "",
         "## Objetivo", "",
         "Qué es: el resultado de la revisión periódica de los modelos de IA de los agentes y la lista que propone.",
         "Para quién: el PM, que aprueba o rechaza el cambio de lista.",
         "Qué NO cubre: cómo funciona la lista ni los respaldos (ver [../modelos-ia.md](../modelos-ia.md)).", "",
         f"Candidatos: {len(candidatos)} · Repeticiones por caso: {reps} · Gasto de la revisión: US$ {gasto:.2f}", "",
         "## Propuesta", "", "| Tarea | Hoy | Propuesta | ¿Cambia? |", "|---|---|---|---|"]
    for t, p in propuesta.items():
        hoy_l = " → ".join([actual[t]["modelo"], *actual[t].get("respaldos", [])])
        l.append(f"| `{t}` | {hoy_l} | {' → '.join(p['modelos'])} | "
                 f"{p.get('aviso') or ('✅ sí' if p['cambia'] else 'no')} |")
    l += ["", "## Resultados por caso", "",
          "✅ aprobó (controles fijos sin fallas y nota del juez ≥ 4) · ❌ no aprobó. Entre paréntesis: segundos y US$.", ""]
    for caso in CASOS:
        l += [f"### {caso.descripcion}", "", "| Modelo | Resultado | Nota | Detalle |", "|---|---|---|---|"]
        filas = []
        for modelo, corridas in resultados.items():
            for c in (c for c in corridas if c.caso == caso.clave):
                det = c.error or "; ".join(c.fallas) or c.motivo
                filas.append((not c.aprobada, c.costo, f"| {modelo} | {'✅' if c.aprobada else '❌'} "
                              f"({c.segundos:.0f} s, {c.costo:.4f}) | {c.nota or '—'} | {det.replace('|', '/')[:160]} |"))
        l += [f for _, _, f in sorted(filas)] + [""]
    l += ["## Precios del día (US$ por millón de palabras-token, entrada / salida)", ""]
    l += [f"- {c['id']}: {c['entrada']:.3f} / {c['salida']:.3f}" for c in candidatos]
    l += ["", "⚠️ La IA no responde siempre igual y el juez también es un modelo: los resultados orientan, "
          "no son definitivos. Si algo se ve raro, se repite la revisión antes de aprobar."]
    return "\n".join(l) + "\n"


# ------------------------------------------------------------------ revisar
async def revisar(cfg: Config, *, escribir: bool, tope_usd: float, reps: int,
                  solo: list[str] | None = None) -> Path:
    hoy = dt.date.today()
    conf = tomllib.loads(CANDIDATOS.read_text(encoding="utf-8"))
    lista = modelos.leer(cfg.modelos_ia)
    actuales = {m for t in lista.tareas.values() for m in [t["modelo"], *t.get("respaldos", [])]}
    bancos = [json.loads(p.read_text(encoding="utf-8")) for p in sorted(BANCO.glob("*.json"))]
    if not bancos:
        raise SystemExit("No hay casos grabados en agente/revision-banco/: correr primero «grabar».")
    async with httpx.AsyncClient(timeout=60) as h:
        catalogo = (await h.get(f"{cfg.openrouter_base_url.rstrip('/')}/models")).json()["data"]
    candidatos = elegir_candidatos(catalogo, conf, actuales, hoy)
    if solo:
        candidatos = [c for c in candidatos if c["id"] in solo]
    print(f"{len(candidatos)} candidatos, {len(bancos)} casos, {reps} repeticiones", file=sys.stderr)

    gasto = 0.0
    resultados: dict[str, list[Corrida]] = {}
    sem = asyncio.Semaphore(int(conf.get("en_paralelo", 4)))
    juez_cfg = dataclasses.replace(cfg, modelo=conf.get("juez", "anthropic/claude-sonnet-5.5"))

    async def uno(modelo: str) -> None:
        nonlocal gasto
        async with sem:
            if gasto >= tope_usd:
                return
            mcfg = dataclasses.replace(cfg, modelo=modelo)
            corridas = []
            async with OpenRouter(mcfg) as llm, OpenRouter(juez_cfg) as juez:
                for _ in range(reps):
                    for b in bancos:
                        c = await reproducir(llm, b, modelo)
                        if not c.error and not c.fallas:
                            await juzgar(juez, b, c)
                        gasto += c.costo + c.costo_juez
                        corridas.append(c)
            resultados[modelo] = corridas
            print(f"  {modelo}: {sum(c.aprobada for c in corridas)}/{len(corridas)} aprobadas", file=sys.stderr)

    await asyncio.gather(*(uno(c["id"]) for c in candidatos))
    propuesta = proponer(resultados, lista.tareas, float(conf.get("segundos_max_caso", lista.segundos_max)),
                         conf.get("criterio", {}))
    INFORMES.mkdir(parents=True, exist_ok=True)
    salida = INFORMES / f"{hoy.isoformat()}.md"
    salida.write_text(informe(hoy, candidatos, resultados, propuesta, lista.tareas, gasto, reps), encoding="utf-8")
    if escribir:
        cfg.modelos_ia.write_text(reescribir_lista(cfg.modelos_ia, propuesta, hoy), encoding="utf-8")
    print(f"Gasto: US$ {gasto:.2f}. Informe: {salida}", file=sys.stderr)
    return salida


# ------------------------------------------------------------------ grabar
async def grabar(cfg: Config, modelos_grabacion: list[str]) -> None:
    """Corre los casos de verdad (base de agentes + MCP) y guarda lo necesario para reproducirlos.

    Se graba con varios modelos y se juntan las respuestas de las herramientas,
    así un candidato que consulta algo distinto también encuentra datos.
    """
    from . import grabacion  # solo hace falta acá: usa la base y el MCP
    BANCO.mkdir(exist_ok=True)
    juntos: dict[str, dict] = {}
    for m in modelos_grabacion:
        for clave, (inicio, fin) in (await grabacion.correr_casos(dataclasses.replace(cfg, modelo=m))).items():
            b = juntos.setdefault(clave, {"caso": clave, "mensajes": inicio["mensajes"],
                                          "tools": inicio.get("tools"), "herramientas": {},
                                          "grabado": dt.date.today().isoformat(), "con": []})
            b["con"].append(m)
            for nombre, args, contenido in grabacion.respuestas_de(fin):
                lista = b["herramientas"].setdefault(nombre, [])
                if all(g["args"] != args for g in lista):
                    lista.append({"args": args, "contenido": contenido})
    for clave, b in juntos.items():
        (BANCO / f"{clave}.json").write_text(json.dumps(b, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"  {clave}: {sum(len(v) for v in b['herramientas'].values())} respuestas grabadas", file=sys.stderr)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(prog="python -m agente.revision")
    sub = ap.add_subparsers(dest="paso", required=True)
    g = sub.add_parser("grabar")
    g.add_argument("--con", nargs="+", default=["moonshotai/kimi-k3.1-pro", "anthropic/claude-sonnet-5.5",
                                                "deepseek/deepseek-v4-flash"])
    r = sub.add_parser("revisar")
    r.add_argument("--escribir", action="store_true", help="reescribir agente/modelos-ia.toml")
    r.add_argument("--tope-usd", type=float, default=5.0)
    r.add_argument("--repeticiones", type=int, default=2)
    r.add_argument("--solo", nargs="*", help="probar solo estos modelos")
    a = ap.parse_args(argv)
    cfg = dataclasses.replace(cargar(), modelo="")
    if not cfg.openrouter_api_key:
        print("Falta OPENROUTER_API_KEY", file=sys.stderr)
        return 2
    if a.paso == "grabar":
        asyncio.run(grabar(cfg, a.con))
    else:
        asyncio.run(revisar(cfg, escribir=a.escribir, tope_usd=a.tope_usd, reps=a.repeticiones, solo=a.solo))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
