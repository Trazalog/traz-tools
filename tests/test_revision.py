"""Revisión periódica de modelos (AGENTE-MODELOS-01, parte 2)."""
from __future__ import annotations

import datetime as dt
import json
import tomllib

import pytest

from agente import modelos, revision
from agente.llm import Respuesta
from agente.revision import Corrida


def _banco(caso: str) -> dict:
    return json.loads((revision.BANCO / f"{caso}.json").read_text(encoding="utf-8"))


def test_hay_un_caso_grabado_por_cada_caso_y_cubren_todas_las_tareas():
    for c in revision.CASOS:
        b = _banco(c.clave)
        assert b["caso"] == c.clave and b["mensajes"]
    assert {c.tarea for c in revision.CASOS} == set(modelos.TAREAS)


def test_lo_grabado_no_tiene_credenciales():
    for p in revision.BANCO.glob("*.json"):
        t = p.read_text(encoding="utf-8")
        assert "Bearer" not in t and "eyJ" not in t, p.name


class _IA:
    """Contesta lo que se le dice, vuelta por vuelta."""

    def __init__(self, vueltas):
        self.vueltas = list(vueltas)
        self.pedidos = []

    async def chat(self, mensajes, tools=None, tarea=None):
        self.pedidos.append(mensajes)
        texto, llamadas = self.vueltas.pop(0)
        return Respuesta(texto=texto, tool_calls=llamadas, modelo="m", tokens_prompt=1,
                         tokens_respuesta=1, costo_usd=0.001, proveedor="P")


def _llamada(nombre, args="{}"):
    return {"id": "c1", "type": "function", "function": {"name": nombre, "arguments": args}}


@pytest.mark.asyncio
async def test_reproducir_contesta_las_herramientas_con_lo_grabado():
    b = _banco("quirqui_stock")
    grabado = b["herramientas"]["alm_get_stock"][0]["contenido"]
    ia = _IA([("", [_llamada("alm_get_stock")]),
              ("Tenés 3 artículos bajo el punto de pedido: Filtro de aire, Aceite hidráulico y Neumático.", [])])
    c = await revision.reproducir(ia, b, "m")
    assert ia.pedidos[1][-1]["content"] == grabado
    assert c.vistas == [("alm_get_stock", grabado)] and not c.error
    assert c.fallas == []


@pytest.mark.asyncio
async def test_una_herramienta_no_grabada_devuelve_sin_datos_y_una_del_motor_ok():
    b = {"caso": "plan_chancadoras", "mensajes": [{"role": "user", "content": "x"}], "herramientas": {}}
    assert "Sin datos" in revision._respuesta_grabada(b, "man_get_ots", "{}")
    assert json.loads(revision._respuesta_grabada(b, "kuntur_proponer_plan", "{}"))["ok"]


@pytest.mark.asyncio
async def test_si_no_cierra_queda_como_error():
    b = _banco("quirqui_stock")
    ia = _IA([("", [_llamada("alm_get_stock")])] * revision.MAX_VUELTAS)
    c = await revision.reproducir(ia, b, "m")
    assert "no cerró" in c.error and not c.aprobada


def test_controles_de_cada_caso():
    q = Corrida(caso="quirqui_stock", modelo="m", texto="Solo el filtro de aire.")
    assert "no consultó el stock" in revision.controlar(_banco("quirqui_stock"), q)
    p = Corrida(caso="planilla_preguntar", modelo="m", texto="¿Qué tipo es cada uno?",
                llamadas=[{"nombre": "kuntur_carga_masiva", "args": "{}"}])
    assert "propuso la carga sin el dato que faltaba" in revision.controlar(_banco("planilla_preguntar"), p)
    args = json.dumps({"filas": [{"tipo": "EPP"}] * 3 + [{"tipo": "Insumo"}] * 2})
    ok = Corrida(caso="planilla_cargar", modelo="m", texto="Te dejé la carga en la tarjeta.",
                 llamadas=[{"nombre": "kuntur_carga_masiva", "args": args}])
    assert revision.controlar(_banco("planilla_cargar"), ok) == []
    dos = Corrida(caso="entrevista_pregunta", modelo="m", texto="¿Cada cuánto? ¿Y quién mide?")
    assert any("preguntas" in f for f in revision.controlar(_banco("entrevista_pregunta"), dos))
    hechos = json.dumps([{"contenido": "Se mide cada 250 horas."}, {"contenido": "Cambio a los 40 mm."},
                         {"contenido": "Bloqueo y etiquetado."}])
    o = Corrida(caso="entrevista_ordenar", modelo="m", texto=hechos)
    assert "perdió el dato 8" in revision.controlar(_banco("entrevista_ordenar"), o)


def _c(caso, ok=True, costo=0.01, seg=5.0):
    return Corrida(caso=caso, modelo="", costo=costo, segundos=seg, nota=5 if ok else 2)


def test_proponer_elige_el_mas_barato_que_aprobo_y_respaldos_de_otra_empresa():
    actual = {t: {"modelo": "viejo/a", "respaldos": ["viejo/b"]} for t in modelos.TAREAS}
    res = {
        "caro/x": [_c("quirqui_stock", costo=0.05)],
        "barato/y": [_c("quirqui_stock", costo=0.001)],
        "barato/y2": [_c("quirqui_stock", costo=0.002)],     # misma empresa que y: no va de respaldo
        "medio/z": [_c("quirqui_stock", costo=0.01)],
        "malo/w": [_c("quirqui_stock", ok=False, costo=0.0001)],
        "lento/v": [_c("quirqui_stock", costo=0.0001, seg=500)],
    }
    p = revision.proponer(res, actual, 60)
    assert p[modelos.CONSULTA_DATOS]["modelos"] == ["barato/y", "medio/z", "caro/x"]
    assert p[modelos.CONSULTA_DATOS]["cambia"]
    assert "ningún candidato" in p[modelos.PLAN_Y_METAS]["aviso"]
    assert p[modelos.PLAN_Y_METAS]["modelos"] == ["viejo/a", "viejo/b"]


def test_por_calidad_gana_la_mejor_nota_aunque_sea_mas_cara():
    actual = {t: {"modelo": "viejo/a", "respaldos": []} for t in modelos.TAREAS}
    bueno = _c("plan_chancadoras", costo=0.2)
    justo = _c("plan_chancadoras", costo=0.001)
    justo.nota = 4
    res = {"cara/buena": [bueno], "barata/justa": [justo]}
    p = revision.proponer(res, actual, 60, {modelos.PLAN_Y_METAS: "calidad"})
    assert p[modelos.PLAN_Y_METAS]["modelos"][0] == "cara/buena"
    assert revision.proponer(res, actual, 60)[modelos.PLAN_Y_METAS]["modelos"][0] == "barata/justa"


def test_las_herramientas_del_motor_no_devuelven_lo_grabado_de_otro_modelo():
    b = {"herramientas": {"kuntur_proponer_plan": [{"args": "{}", "contenido": "el plan no vino bien armado"}]}}
    assert "bien armado" not in revision._respuesta_grabada(b, "kuntur_proponer_plan", '{"x": 1}')


def test_un_modelo_que_falla_una_repeticion_no_queda():
    actual = {t: {"modelo": "viejo/a", "respaldos": []} for t in modelos.TAREAS}
    res = {"duda/x": [_c("quirqui_stock"), _c("quirqui_stock", ok=False)]}
    assert revision.proponer(res, actual, 60)[modelos.CONSULTA_DATOS]["modelos"] == ["viejo/a"]


def test_reescribir_lista_cambia_solo_modelos_y_fecha(tmp_path):
    ruta = tmp_path / "m.toml"
    original = modelos.leer(revision.AQUI / "modelos-ia.toml").ruta.read_text(encoding="utf-8")
    ruta.write_text(original, encoding="utf-8")
    nuevo = revision.reescribir_lista(ruta, {modelos.CONSULTA_DATOS: {
        "modelos": ["a/uno", "b/dos", "c/tres"], "cambia": True}}, dt.date(2027, 1, 15))
    d = tomllib.loads(nuevo)
    assert d["revisado"] == "2027-01-15"
    assert d["tareas"]["consulta_datos"]["modelo"] == "a/uno"
    assert d["tareas"]["consulta_datos"]["respaldos"] == ["b/dos", "c/tres"]
    assert d["tareas"]["plan_y_metas"] == tomllib.loads(original)["tareas"]["plan_y_metas"]
    assert nuevo.count("#") == original.count("#")   # los comentarios quedan


def test_elegir_candidatos_filtra_y_toma_los_mas_nuevos_por_empresa():
    hoy = dt.date(2026, 12, 17)

    def m(mid, dias, salida=1.0, tools=True):
        return {"id": mid, "created": int(dt.datetime(2026, 12, 17).timestamp()) - dias * 86400,
                "pricing": {"prompt": "0.0000001", "completion": str(salida / 1e6)},
                "supported_parameters": ["tools"] if tools else []}
    cat = [m("acme/v3", 10), m("acme/v2", 50), m("acme/v1", 90), m("acme/v4:free", 1, 0),
           m("acme/img-image", 1), m("acme/sin-tools", 1, tools=False), m("acme/caro", 1, 99),
           m("otro/x", 1), m("acme/viejo", 900), m("fuera/y", 1)]
    conf = {"proveedores": ["acme", "otro"], "por_proveedor": 2, "dias_max": 300,
            "precio_max_salida": 16, "excluir": [":free", "image"], "siempre": []}
    ids = [c["id"] for c in revision.elegir_candidatos(cat, conf, {"acme/viejo"}, hoy)]
    assert sorted(ids) == ["acme/v2", "acme/v3", "acme/viejo", "otro/x"]
    assert ids[0] == "acme/viejo"          # los de la lista actual, primero
    conf["dias_min"] = 20                  # acme/v3 (10 días) y otro/x (1 día) son muy nuevos
    assert "acme/v3" not in [c["id"] for c in revision.elegir_candidatos(cat, conf, set(), hoy)]
