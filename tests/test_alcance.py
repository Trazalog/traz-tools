"""El agente cubre DOS areas: mantenimiento y almacenes.

Correccion de alcance del 2026-09-02. El prompt y las tools se habian escrito
pensando solo en mantenimiento, pero la capa MCP expone las dos: 11 tools man_*
y 9 alm_*. Estos tests evitan que el sesgo vuelva.

Panol y Tareas quedan para una version posterior; cuando existan sus tools, hay
que sumarlas aca.
"""
from __future__ import annotations

from pathlib import Path

import pytest

from agente.mcp_client import _ALTAS_CONFIG_DEV, _RUTAS_DEV, _TOOLS_DEV
from agente.prompt import cargar

RAIZ = Path(__file__).resolve().parent.parent
PROMPT = RAIZ / "prompts" / "quirqui.md"


def test_el_prompt_nombra_las_dos_areas():
    """Si el prompt solo habla de mantenimiento, el agente ignora almacenes."""
    p = cargar(PROMPT).lower()
    assert "mantenimiento" in p
    assert "almacenes" in p, "El prompt tiene que declarar Almacenes como area propia"
    # Los conceptos concretos de almacenes, no solo la palabra.
    for termino in ("stock", "dep", "vencimiento", "materiales"):
        assert termino in p, f"El prompt no menciona '{termino}', propio de almacenes"


def test_el_prompt_pide_cruzar_las_areas():
    """Lo mas valioso del agente esta en el cruce, no en cada area por separado.

    Una OT que no se puede ejecutar porque falta el repuesto es un problema de
    las dos a la vez.
    """
    p = cargar(PROMPT).lower()
    assert "cruz" in p, "El prompt tiene que decir explicitamente que cruce las areas"


def test_hay_tools_de_las_dos_areas():
    nombres = [t["function"]["name"] for t in _TOOLS_DEV]
    man = [n for n in nombres if n.startswith("man_")]
    alm = [n for n in nombres if n.startswith("alm_")]
    assert man, "Faltan tools de mantenimiento"
    assert alm, "Faltan tools de almacenes: el agente no podria responder sobre stock"


def test_las_tools_de_almacenes_cubren_lo_esencial():
    """Stock, vencimientos y pedidos son las tres que mas se van a usar."""
    nombres = {t["function"]["name"] for t in _TOOLS_DEV}
    for tool in ("alm_get_stock", "alm_get_vencimientos", "alm_get_pedidos_materiales"):
        assert tool in nombres, f"Falta {tool}"


def test_toda_tool_declarada_tiene_ruta():
    """Una tool sin ruta se declara al modelo y despues falla al llamarla."""
    for t in _TOOLS_DEV:
        nombre = t["function"]["name"]
        assert nombre in _RUTAS_DEV or nombre in _ALTAS_CONFIG_DEV, f"{nombre} se declara pero no tiene ruta REST"


def test_toda_tool_tiene_descripcion_util():
    """La descripcion es lo unico que el modelo lee para decidir si la llama."""
    for t in _TOOLS_DEV:
        d = t["function"]["description"]
        assert len(d) > 30, f"{t['function']['name']} tiene una descripcion muy vaga: {d!r}"


@pytest.mark.parametrize("modulo", ["man", "alm", "general"])
def test_la_ingesta_acepta_los_tres_modulos(modulo):
    """Se puede ingestar conocimiento de cualquiera de las dos areas."""
    from agente.ingesta import main
    with pytest.raises(SystemExit) as e:
        main(["--modulo", modulo, "--dry-run"])
    # Falla por falta de archivos, no por el modulo: el argumento es valido.
    assert e.value.code == 2


def test_la_ingesta_rechaza_un_modulo_inventado():
    from agente.ingesta import main
    with pytest.raises(SystemExit):
        main(["archivo.md", "--modulo", "panol", "--dry-run"])


def test_los_lotes_sin_vencimiento_no_llegan_a_la_ia():
    """Prueba en navegador 2026-12-03 (F05): «Sin vencimiento real (fecha 3000-12-31, placeholder)»."""
    from agente.mcp_client import depurar
    datos = {"vencimientos": {"lote": [
        {"lote_id": 1584, "fec_vencimiento": "2026-11-30", "estado_vencimiento": "VENCIDO"},
        {"lote_id": 1585, "fec_vencimiento": "3000-12-31", "estado_vencimiento": "ACTIVO"},
    ]}}
    lotes = depurar("alm_get_vencimientos", datos)["vencimientos"]["lote"]
    assert [l["lote_id"] for l in lotes] == [1584]
    assert depurar("alm_get_stock", datos) is datos


def test_las_sugerencias_escriben_las_cantidades_como_una_persona():
    """Prueba en navegador 2026-12-03 (F02): «Quedan 10.0 y el punto de pedido es 50.»."""
    from agente import sugerencias
    c = sugerencias.stock_bajo({"materias": {"materia": [
        {"id": 1, "titulo": "Aceite", "stock": "10.0", "punto_pedido": "50.0", "estado": "AC"}]}})
    assert c[0].detalle == "Quedan 10 y el punto de pedido es 50."
    assert sugerencias._cantidad("2.50") == "2,5"


def test_la_practica_general_se_cuenta_sin_cifras_de_memoria():
    """Prueba en navegador 2026-12-03 (F12): al decir «sí», contó «cada 12 meses» e
    «IEC 60422» de memoria, el control de cifras lo bloqueó y no contó nada."""
    p = cargar(PROMPT)
    assert "sin cifras ni normas" in p


def test_la_confianza_del_conocimiento_va_en_palabras():
    """Prueba en navegador 2026-12-04 (F57): Quirqui le dijo al operario «confianza 0.90»."""
    from agente.rag import Fragmento, armar_contexto
    f = Fragmento("conocimiento", 1, "Los mantos se miden cada 200 horas.", 0.1,
                  {"fuente": "experto Ernesto Vidal", "confianza": 0.9})
    texto = armar_contexto([f])
    assert "confianza alta" in texto
    assert "0.90" not in texto


def test_las_tools_de_indicadores_tienen_ruta_en_desarrollo():
    """Prueba en navegador 2026-12-04 (F32): «kpi_get_valor: tool desconocida en modo 'mi'».
    Tambien fallaban la revision diaria de metas (kpi_get_objetivos) y las mediciones."""
    nombres = {t["function"]["name"] for t in _TOOLS_DEV}
    for tool in ("kpi_get_valor", "kpi_get_historico", "kpi_get_objetivos", "kpi_get_desvios",
                 "pan_get_herramientas", "pan_get_herramienta", "pan_get_movimientos", "pan_get_certificaciones",
                 "man_get_ot", "alm_get_pedido_material", "core_get_empresa_actual"):
        assert tool in _RUTAS_DEV and tool in nombres, tool


def test_el_modelo_sabe_la_fecha_de_hoy():
    """Prueba en navegador 2026-12-04 (F32): propuso una meta «para fin de mes» en 2025-08-31."""
    from datetime import date
    from agente.orquestador import fecha_de_hoy
    assert fecha_de_hoy(date(2026, 12, 4)).startswith("Hoy es viernes 4 de diciembre de 2026 (2026-12-04)")


@pytest.mark.parametrize("archivo", ["quirqui.md", "kuntur.md"])
def test_las_cantidades_se_escriben_como_una_persona(archivo):
    """Prueba en navegador 2026-12-04 (F32): «faltante 40.0» y «el sistema solo acepta
    fechas a partir de 2026-12-04»."""
    p = cargar(RAIZ / "prompts" / archivo)
    assert "«40», no «40.0»" in p


def test_kuntur_no_muestra_numeros_internos():
    """Prueba en navegador 2026-12-04 (F40): «Depósito Central (el número del establecimiento 104)»."""
    assert "Los números internos del sistema no se muestran" in cargar(RAIZ / "prompts" / "kuntur.md")
