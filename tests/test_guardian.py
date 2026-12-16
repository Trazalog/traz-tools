"""Guardian de cifras (R4, AGENTE-M-04).

Decision del PM: si una cifra no tiene origen, se BLOQUEA la respuesta y el
usuario recibe "no tengo datos". Una cifra de internet vale solo si se cita la
fuente.

Dos capas: el criterio (sin base, rapido, con los bordes) y el bloqueo de
punta a punta en el orquestador.
"""
from __future__ import annotations

import json

import pytest

from agente import guardian, rag
from agente.config import Config
from agente.guardian import revisar
from agente.orquestador import Consulta, Orquestador
from conftest import respuesta_texto, respuesta_tool
from test_orquestador import TOOL_EQUIPOS, MCPFalso, _parchar


def _tool(nombre: str, data) -> tuple[str, str]:
    return (nombre, json.dumps(data, ensure_ascii=False))


def _bloquea(respuesta: str, **kw) -> bool:
    return revisar(respuesta, tools=kw.pop("tools", []), **kw).bloquear


# ============================================================== bloquea
@pytest.mark.parametrize("respuesta", [
    "Tenés 7 órdenes vencidas.",
    "Cambiá el filtro cada 250 horas.",
    "Cambiá el filtro cada 250hs.",               # pegado a la unidad
    "El torque de ajuste es 45,5 Nm.",
    "Según la ISO 55000, documentalo.",           # una norma inventada es una cifra inventada
    "La disponibilidad bajó al 61 %.",
])
def test_una_cifra_sin_origen_se_bloquea(respuesta):
    assert _bloquea(respuesta, tools=[_tool("man_get_ots", {"ots": [{"id": 1}, {"id": 2}]})])


def test_una_cifra_de_la_web_sin_citar_la_url_se_bloquea():
    web = _tool("web_buscar", {"resultados": [
        {"url": "https://ejemplo.org/vicuna", "extracto": "invertirá 7100 millones"}]})
    v = revisar("Vicuña va a invertir 7100 millones.", tools=[web])
    assert v.bloquear and v.web_sin_cita == ["7100"]


# ================================================================ pasa
def test_una_cifra_que_devolvio_una_tool_pasa():
    assert not _bloquea("Quedan 12 unidades.", tools=[_tool("alm_get_stock", {"cantidad": 12})])


def test_un_conteo_de_lo_que_devolvio_la_tool_pasa():
    """Contar no es inventar: la tool devolvio tres, el modelo dice tres."""
    data = {"equipos": [{"cod": "A"}, {"cod": "B"}, {"cod": "C"}]}
    assert not _bloquea("Tenés 3 equipos.", tools=[_tool("man_get_equipos", data)])


@pytest.mark.parametrize("respuesta,fuente", [
    ("La disponibilidad es 72 %.", 0.7183),     # fraccion -> porcentaje, redondeado
    ("La disponibilidad es 71,8 %.", 71.83),    # redondeo a un decimal
    ("La disponibilidad es 72%.", 72),
])
def test_porcentajes_y_redondeos(respuesta, fuente):
    assert not _bloquea(respuesta, tools=[_tool("man_get_kpi_disponibilidad", {"valor": fuente})])


def test_la_cantidad_a_reponer_que_calculo_el_sistema_pasa():
    """Decision 36: el faltante lo calcula la consulta de stock (minimo - stock),
    el agente lo copia. Asi una cantidad a reponer bien sacada se muestra, y una
    inventada (el "100 de aceite" de la prueba real) se sigue bloqueando."""
    stock = _tool("alm_get_stock", {"materias": {"materia": [
        {"descripcion": "Aceite hidraulico 20L", "stock": "10.0",
         "punto_pedido": "50", "faltante": "40.0"}]}})
    assert not _bloquea("Pedir 40 unidades de aceite hidraulico.", tools=[stock])
    assert _bloquea("Pedir 100 unidades de aceite hidraulico.", tools=[stock])


@pytest.mark.parametrize("respuesta", ["Quedan 1.500 unidades.", "Quedan 1500 unidades."])
def test_separador_de_miles_argentino(respuesta):
    assert not _bloquea(respuesta, tools=[_tool("alm_get_stock", {"cantidad": 1500})])


def test_un_redondeo_que_cambia_el_numero_no_pasa():
    """72 contra 71,83 es redondeo; 75 contra 71,83 es otro numero."""
    assert _bloquea("La disponibilidad es 75 %.",
                    tools=[_tool("man_get_kpi_disponibilidad", {"valor": 71.83})])


def test_una_cifra_del_conocimiento_recuperado_pasa():
    contexto = "[conocimiento:4] (fuente: manual OEM)\nCambiar el filtro cada 250 horas."
    assert not _bloquea("Según el manual, cada 250 horas.", contexto=contexto)


def test_repetir_un_numero_de_la_pregunta_pasa():
    assert not _bloquea("Con 4 técnicos podés cubrirlo así...",
                        pregunta="Tengo 4 técnicos, ¿cómo organizo los turnos?")


def test_una_cifra_de_la_web_citando_la_url_pasa():
    web = _tool("web_buscar", {"resultados": [
        {"url": "https://ejemplo.org/vicuna", "extracto": "invertirá 7100 millones"}]})
    assert not _bloquea("Vicuña va a invertir 7100 millones (https://ejemplo.org/vicuna).",
                        tools=[web])


@pytest.mark.parametrize("respuesta", [
    "La OT se cargó el 27/10/2026 a las 14:30 hs.",
    "Programada para 2026-11-03.",
    "Revisá el COMP-001 y la OT1234.",
    "Te propongo 3 pasos:\n1. Revisá la bomba\n2. Cargá la lectura",
    "Hay 2 opciones.",
    "Sin cifras: revisá el equipo antes de intervenirlo.",
])
def test_lo_que_no_es_una_cifra_no_se_controla(respuesta):
    v = revisar(respuesta, tools=[])
    assert not v.bloquear, (v.cifras, v.sin_fuente)


def test_un_numero_grande_de_discurso_si_se_controla():
    """'3 pasos' es discurso; '45 pasos' ya es un dato que alguien tiene que respaldar."""
    assert _bloquea("Son 45 pasos.")


def test_una_tool_web_no_valida_cifras_como_si_fuera_una_tool_de_datos():
    """El mismo numero, devuelto por la web, exige la cita; devuelto por una
    tool de datos, no."""
    assert _bloquea("Son 7100.", tools=[_tool("web_buscar", {"t": "7100", "url": "https://a.org"})])
    assert not _bloquea("Son 7100.", tools=[_tool("alm_get_stock", {"t": 7100})])


# ======================================== numeros del contexto (D-24 / D-51)
CALENDARIO_DE_AYUDA = ("Ayuda de Trazalog — Planificación\nOT Equipo Tarea Fecha\n"
                       "3201 BOMB-001 Cambio de sellos Mensual 1\n3\n7\nPv 3206 BOMB-001\n8")


def test_un_numero_suelto_del_contexto_no_respalda_un_dato_inventado():
    """El caso real que aparecio con las ayudas cargadas: un "7" de un
    calendario de ejemplo respaldaba "tenes 7 ordenes vencidas"."""
    assert _bloquea("Tenés 7 órdenes vencidas.", contexto=CALENDARIO_DE_AYUDA)


@pytest.mark.parametrize("respuesta,contexto", [
    ("Cambiá el filtro cada 250 horas.", "Cambiar el filtro cada 250 horas de operación."),
    ("Cambiá el filtro cada 250hs.", "Cambiar el filtro cada 250 horas."),          # unidad abreviada
    ("El 80 % de las fallas son de rodamientos.", "El 80% de las fallas en bombas son de rodamientos."),
    ("Revisá las órdenes: son 12 órdenes.", "Hay 12 órdenes abiertas en la planta."),  # plural/singular
])
def test_el_mismo_dato_del_contexto_si_respalda(respuesta, contexto):
    assert not _bloquea(respuesta, contexto=contexto)


def test_el_mismo_numero_hablando_de_otra_cosa_no_respalda():
    assert _bloquea("El 80 % del stock está vencido.",
                    contexto="El 80% de las fallas en bombas son de rodamientos.")


def test_las_tools_y_la_pregunta_siguen_valiendo_por_valor():
    """Ahi el dato es estructurado o lo dijo el usuario: no se pide entorno."""
    assert not _bloquea("Tenés 7 órdenes vencidas.", tools=[_tool("man_get_ots", {"vencidas": 7})])
    assert not _bloquea("Con 7 técnicos alcanza.", pregunta="Somos 7 personas, ¿alcanza?")


# ======================================================= en el orquestador
async def _conectar_o_saltear():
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
        await c.rollback()
        await c.close()


@pytest.fixture(autouse=True)
def sin_conocimiento(monkeypatch):
    """Estos tests prueban que cifra tiene origen; no pueden depender de lo que
    haya ingestado en la base. Con conocimiento cargado, un "7" de cualquier
    ayuda respaldaria por coincidencia un "7" inventado (limitacion conocida
    del guardian, D-24)."""
    async def vacio(*_a, **_k):
        return []
    monkeypatch.setattr("agente.orquestador.rag.buscar_conocimiento", vacio)
    monkeypatch.setattr("agente.orquestador.rag.buscar_memoria", vacio)


async def test_el_usuario_recibe_no_tengo_datos_en_vez_del_numero_inventado(con, monkeypatch, llm_falso):
    llm = llm_falso([respuesta_texto("Cada 500 horas de operación.")] * 3)  # insiste en el reintento
    _parchar(monkeypatch, llm, MCPFalso())

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cada cuánto se cambian las muelas?", autorizacion="Bearer t",
    ))

    assert res.respuesta == guardian.MENSAJE_BLOQUEO
    assert "500" not in res.respuesta
    incidente = res.incidentes[0]
    assert incidente["tipo"] == "cifra_sin_fuente"
    assert incidente["cifras"] == ["500"]
    # La respuesta original queda para revisar el caso, no se pierde.
    assert incidente["respuesta_bloqueada"] == "Cada 500 horas de operación."


async def test_una_respuesta_respaldada_por_la_tool_llega_entera(con, monkeypatch, llm_falso):
    llm = llm_falso([respuesta_tool("man_get_equipos"), respuesta_texto("Tenés 3 equipos.")])
    _parchar(monkeypatch, llm, MCPFalso(
        tools=[TOOL_EQUIPOS], salidas={"man_get_equipos": {"equipos": ["A", "B", "C"]}}))

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cuántos equipos tengo?", autorizacion="Bearer t",
    ))

    assert res.respuesta == "Tenés 3 equipos."
    assert res.incidentes == []
    assert {"control": "R4_cifras", "cifras": 1, "sin_fuente": 0} in res.controles


async def test_el_bloqueo_queda_registrado_en_la_corrida(con, monkeypatch, llm_falso):
    llm = llm_falso([respuesta_texto("Tenés 7 órdenes vencidas.")] * 3)  # insiste en el reintento
    _parchar(monkeypatch, llm, MCPFalso())

    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cuántas órdenes vencidas tengo?", autorizacion="Bearer t",
    ))

    await rag.fijar_empresa(con, 900001)
    async with con.cursor() as cur:
        await cur.execute("SELECT respuesta, incidentes FROM agente.interaccion "
                          "WHERE interaccion_id = %s", (res.interaccion_id,))
        fila = await cur.fetchone()
    assert fila["respuesta"] == guardian.MENSAJE_BLOQUEO
    assert fila["incidentes"][0]["respuesta_bloqueada"] == "Tenés 7 órdenes vencidas."


@pytest.mark.asyncio
async def test_si_la_reescribe_sin_la_cifra_se_muestra_la_nueva(con, monkeypatch, llm_falso):
    """Un reintento (2026-11-22): el guardián bloquea, el modelo la rehace sin la cifra."""
    from agente.orquestador import Consulta, Orquestador
    from agente.config import Config
    from test_orquestador import MCPFalso, _parchar
    llm = llm_falso([respuesta_texto("Tenés 7 órdenes vencidas."),
                     respuesta_texto("Tenés órdenes vencidas: revisalas en la pantalla de órdenes.")])
    _parchar(monkeypatch, llm, MCPFalso())
    res = await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cómo vengo con las órdenes?", autorizacion="Bearer t"))
    assert res.respuesta == "Tenés órdenes vencidas: revisalas en la pantalla de órdenes."
    assert any(c.get("control") == "reintento" for c in res.controles)
    assert len(llm.llamadas_chat) == 2


def test_un_identificador_no_sirve_de_fuente_para_una_cifra():
    """H-30 (2026-12-03): un «0f5a…» dentro de un plan_id hacía pasar un «0» inventado."""
    import json
    from agente import guardian
    datos = json.dumps({"plan_propuesto": "b10407ea-5d81-448d-9f8e-0f5a39f85484"})
    v = guardian.revisar("El indicador tiene que bajar a 0.", tools=[("kuntur_proponer_plan", datos)])
    assert v.bloquear


def test_contar_los_items_de_la_lista_que_se_muestra_no_es_inventar():
    """H-2 (decisión del PM, 2026-12-03): «estos 4 campos» y la lista de los 4."""
    from agente import guardian
    r = ("Para dar de alta un artículo completá estos 4 campos obligatorios:\n"
         "- Código\n- Descripción\n- Tipo\n- Unidad de medida\n")
    assert not guardian.revisar(r, tools=[]).bloquear


def test_contar_las_filas_de_la_tabla_que_se_muestra_no_es_inventar():
    from agente import guardian
    r = ("Hay 2 órdenes abiertas:\n\n| OT | Equipo |\n|---|---|\n| A | Cinta |\n| B | Chancadora |\n")
    assert not guardian.revisar(r, tools=[]).bloquear


def test_un_numero_que_no_es_el_largo_de_la_lista_sigue_bloqueado():
    from agente import guardian
    r = "Completá estos 7 campos obligatorios:\n- Código\n- Descripción\n- Tipo\n- Unidad de medida\n"
    assert guardian.revisar(r, tools=[]).bloquear


def test_las_posiciones_en_una_planilla_no_son_cifras():
    """Prueba en navegador 2026-12-04 (F41): «filas 2‑4 EPP, filas 5‑6 Insumo» bloqueaba la carga."""
    from agente import guardian
    for texto in ("tipo: filas 2‑4 «EPP», filas 5‑6 «Insumo»", "la fila 3 no tiene unidad",
                  "filas 2 a 4 y columna 5"):
        assert not guardian.revisar(texto, tools=[]).bloquear, texto
    # Un dato de verdad al lado sigue controlado.
    assert guardian.revisar("filas 2-4: stock mínimo 75", tools=[]).bloquear


def test_una_cuenta_con_datos_verdaderos_pasa():
    """H-49, decisión del PM del 2026-12-05: sumas y restas de 2 o 3 números con fuente."""
    from agente import guardian
    tool = [("man_get_planes", '{"frecuencias": [{"horas": 200}, {"horas": 250}]}')]
    assert not guardian.revisar("Hoy es cada 200 horas y el fabricante dice 250: 50 horas de diferencia.",
                                tools=tool).bloquear
    stock = [("alm_get_stock", '{"faltantes": [{"cantidad": 100}, {"cantidad": 40}, {"cantidad": 7}]}')]
    assert not guardian.revisar("Faltan 100, 40 y 7: en total 147 unidades.", tools=stock).bloquear
    assert not guardian.revisar("Faltan 140 entre las dos primeras.", tools=stock).bloquear  # 2 leídos
    assert guardian.revisar("En total faltan 147 unidades.", tools=stock).bloquear  # 3 sin escribirlos


def test_una_cifra_inventada_sigue_bloqueada_aunque_haya_cuentas():
    from agente import guardian
    tool = [("man_get_planes", '{"frecuencias": [{"horas": 200}, {"horas": 250}]}')]
    assert guardian.revisar("Son 200 y 250 horas: 73 horas de diferencia.", tools=tool).bloquear
    # Con muchos números leídos, solo valen como sumandos los que la respuesta escribe.
    muchos = [("alm_get_stock", "[" + ", ".join(str(n) for n in range(100, 160)) + "]")]
    assert guardian.revisar("Faltan 37 unidades.", tools=muchos).bloquear
    assert not guardian.revisar("Hay 150 y 113: faltan 37 unidades.", tools=muchos).bloquear


# ---- H-72: las fechas no cuentan como cifras (decisión del PM, 2026-12-08)
@pytest.mark.parametrize("texto", [
    "El 08/12 revisamos el transformador y el 21/12 cambiamos el aceite.",
    "Arrancamos el 8 de diciembre y cerramos el 21 de diciembre de 2026.",
    "Lunes 8: inspección. Viernes 12: informe.",
    "Día 1: inspección visual. Días 2-3: termografía. Semana 2: análisis de aceite.",
    "Queda para diciembre de 2026, a más tardar el 3 dic.",
])
def test_las_fechas_no_cuentan_como_cifras(texto):
    v = revisar(texto, tools=[])
    assert not v.bloquear, v.sin_fuente


@pytest.mark.parametrize("texto", [
    "El transformador tiene 3 días de autonomía.",
    "Hacelo en 2 semanas con 450 litros de aceite.",
    "Tenés 17 órdenes vencidas.",
])
def test_las_duraciones_y_cantidades_siguen_controladas(texto):
    assert revisar(texto, tools=[]).bloquear


def test_citar_un_paso_que_existe_no_es_una_cifra():
    """H-86 (PM, 2026-12-16): «(paso 1 del mismo procedimiento)» frenó una respuesta correcta."""
    from agente import guardian
    contexto = ("Procedimiento de cambio de mantos\n\n1. Bloquear y etiquetar la chancadora.\n\n"
                "4. Al montar el manto nuevo, aplicar resina y esperar 8 horas de curado antes de arrancar.")
    r = ("Hay que aplicar resina de respaldo y esperar 8 horas de curado antes de arrancar.\n\n"
         "Verificá energía cero (paso {} del mismo procedimiento).")
    assert not guardian.revisar(r.format(1), tools=[], contexto=contexto).bloquear
    # Un paso que no existe, o una cifra inventada al lado, siguen bloqueados.
    assert guardian.revisar(r.format(9), tools=[], contexto=contexto).bloquear
    assert guardian.revisar("Paso 1: esperar 12 horas de curado.", tools=[], contexto=contexto).bloquear


# ------------------------------------------- corregir frase por frase (H-88)
PROC_88 = ("Procedimiento de cambio de mantos\n\n1. Bloquear y etiquetar la chancadora antes de intervenir.\n\n"
           "2. Al montar el manto nuevo, esperar 8 horas de curado antes de arrancar.\n\n"
           "3. Revisar el ajuste de los tornillos en cada inspección de la chancadora.")


def _recortar(r, contexto=PROC_88):
    from agente import guardian
    return guardian.recortar(r, guardian.revisar(r, tools=[], contexto=contexto))


def test_sale_solo_la_frase_sin_respaldo():
    r = _recortar("Esperá 8 horas de curado antes de arrancar. Ajustá los tornillos a 450 Nm.")
    assert r.startswith("Esperá 8 horas de curado antes de arrancar.") and "450" not in r and "no pude confirmar" in r


def test_en_una_frase_de_seguridad_sale_el_numero_y_no_la_advertencia():
    r = _recortar("Esperá 8 horas de curado.\n\nBloqueá y etiquetá la chancadora (paso 9 del procedimiento).\n"
                  "Es peligroso acercarse a menos de 15 metros.")
    assert "Bloqueá y etiquetá la chancadora." in r and "paso 9" not in r
    assert "a menos de [dato sin confirmar] metros" in r


def test_si_no_queda_nada_que_responda_no_se_recorta():
    assert _recortar("Cambialas cada 500 horas.") is None
    assert _recortar("**Frecuencia**:\n- Cada 500 horas.\n\n¿Querés que busque el plan preventivo?") is None


def test_de_una_lista_y_una_tabla_sale_solo_lo_malo():
    r = _recortar("Para el manto:\n- Esperá 8 horas de curado antes de arrancar.\n- Ajustá a 450 Nm.\n"
                  "- Revisá los tornillos en cada inspección.")
    assert "8 horas" in r and "tornillos" in r and "450" not in r and "- \n" not in r
    r = _recortar("| Tarea | Valor |\n|---|---|\n| Curado antes de arrancar | 8 horas |\n| Torque | 450 Nm |")
    assert "| Curado antes de arrancar | 8 horas |" in r and "Torque" not in r


def test_el_pedido_de_correccion_dice_la_frase_y_la_fuente():
    from agente import guardian
    r = "Esperá 8 horas de curado. Ajustá los tornillos de la chancadora a 450 Nm."
    t = guardian.pedido_de_correccion(r, guardian.revisar(r, tools=[], contexto=PROC_88), PROC_88)
    assert "«Ajustá los tornillos de la chancadora a 450 Nm.»" in t and "450 no aparece" in t
    assert "ajuste de los tornillos en cada inspección" in t
    assert "8 horas de curado. " not in t.split("Lo más parecido")[0]


async def _consultar_88(con, monkeypatch, llm):
    async def fragmentos(*_a, **_k):
        return [rag.Fragmento(origen="conocimiento", id=1, contenido=PROC_88, distancia=0.1, metadata={})]
    monkeypatch.setattr("agente.orquestador.rag.buscar_conocimiento", fragmentos)
    _parchar(monkeypatch, llm, MCPFalso())
    return await Orquestador(Config()).responder(con, Consulta(
        empr_id=900001, pregunta="¿Cuánto espero y con qué torque ajusto?", autorizacion="Bearer t"))


async def test_la_ia_corrige_a_la_segunda_vuelta(con, monkeypatch, llm_falso):
    mala = "Esperá 8 horas de curado antes de arrancar. Ajustá los tornillos a 450 Nm."
    buena = "Esperá 8 horas de curado antes de arrancar. El torque no lo tengo: consultá el manual."
    llm = llm_falso([respuesta_texto(mala), respuesta_texto(mala), respuesta_texto(buena)])
    res = await _consultar_88(con, monkeypatch, llm)
    assert res.respuesta == buena and len(llm.llamadas_chat) == 3
    pedido = llm.llamadas_chat[1]["mensajes"][-1]["content"]
    assert "«Ajustá los tornillos a 450 Nm.»" in pedido


async def test_si_la_ia_insiste_queda_la_parte_buena(con, monkeypatch, llm_falso):
    mala = "Esperá 8 horas de curado antes de arrancar. Ajustá los tornillos a 450 Nm."
    llm = llm_falso([respuesta_texto(mala)] * 3)
    res = await _consultar_88(con, monkeypatch, llm)
    assert res.respuesta.startswith("Esperá 8 horas de curado antes de arrancar.") and "450" not in res.respuesta
    assert {"control": "recorte", "cifras": 1} in res.controles
