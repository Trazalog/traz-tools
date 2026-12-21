"""Los casos de uso y las ayudas se actualizan solos cuando cambian sus archivos (H-89)."""
from __future__ import annotations

import pytest

from agente import sincronizar as sinc
from agente.config import Config
from agente.llm import LLMError
from test_trazalog import cur_con  # noqa: F401  (fixture)

CASO = """id: ZZZ-UC-{n}
titulo: Caso TEST {n}
modulo: ALM
estado: {estado}
flujo_principal:
  - paso: {paso}
    resultado: Se abre la ventana
"""


class Vectores:
    def __init__(self, falla=False):
        self.pedidos, self.falla = [], falla

    async def embeddings(self, textos):
        if self.falla:
            raise LLMError("sin crédito", status=402)
        self.pedidos += textos
        return [[0.1] * 1024 for _ in textos]


@pytest.fixture
async def repo(cur_con, tmp_path):  # noqa: F811
    (tmp_path / "doctest/catalogo/alm").mkdir(parents=True)
    (tmp_path / "ayuda").mkdir()

    def escribir(n, paso="Tocar Agregar", estado="validado"):
        (tmp_path / f"doctest/catalogo/alm/ZZZ-UC-{n}.yaml").write_text(CASO.format(n=n, paso=paso, estado=estado))
    tmp_path_escribir = escribir
    yield tmp_path, tmp_path_escribir
    await cur_con.rollback()
    async with cur_con.cursor() as cur:
        await cur.execute("DELETE FROM agente.fuente WHERE nombre LIKE 'ZZZ-UC-%%'")
    await cur_con.commit()


async def _correr(raiz, llm=None):
    return await sinc.sincronizar(Config(), llm or Vectores(), raiz=raiz, solo="ZZZ-UC-%")


async def _guardado(cur_con):  # noqa: F811
    async with cur_con.cursor() as cur:
        await cur.execute("SELECT f.nombre, c.contenido FROM agente.chunk c JOIN agente.fuente f USING (fuente_id) "
                          "WHERE f.nombre LIKE 'ZZZ-UC-%%' ORDER BY 1")
        filas = await cur.fetchall()
    await cur_con.rollback()
    return {f["nombre"]: f["contenido"] for f in filas}


async def test_si_cambia_el_yaml_cambia_el_conocimiento(cur_con, repo):  # noqa: F811
    raiz, escribir = repo
    escribir("001"), escribir("002")
    assert (await _correr(raiz))["actualizados"] == ["ZZZ-UC-001.yaml", "ZZZ-UC-002.yaml"]

    # Sin cambios no gasta ni toca nada.
    llm = Vectores()
    assert (await _correr(raiz, llm))["actualizados"] == [] and llm.pedidos == []

    escribir("002", paso="Tocar el botón Nuevo")
    llm = Vectores()
    assert (await _correr(raiz, llm))["actualizados"] == ["ZZZ-UC-002.yaml"] and len(llm.pedidos) == 1
    g = await _guardado(cur_con)
    assert "Nuevo" in g["ZZZ-UC-002.yaml"] and "Agregar" not in g["ZZZ-UC-002.yaml"] and len(g) == 2


async def test_lo_borrado_y_lo_que_deja_de_estar_validado_sale(cur_con, repo):  # noqa: F811
    raiz, escribir = repo
    for n in ("001", "002", "003"):
        escribir(n)
    await _correr(raiz)
    (raiz / "doctest/catalogo/alm/ZZZ-UC-001.yaml").unlink()
    escribir("002", estado="borrador")
    assert sorted((await _correr(raiz))["sacados"]) == ["ZZZ-UC-001.yaml", "ZZZ-UC-002.yaml"]
    assert list(await _guardado(cur_con)) == ["ZZZ-UC-003.yaml"]


async def test_si_algo_falla_queda_lo_anterior(cur_con, repo):  # noqa: F811
    raiz, escribir = repo
    for n in "12345":
        escribir(f"00{n}")
    await _correr(raiz)
    antes = await _guardado(cur_con)
    escribir("001", paso="Otro paso")
    (raiz / "doctest/catalogo/alm/ZZZ-UC-002.yaml").write_text("id: [roto")
    r = await _correr(raiz, Vectores(falla=True))
    assert len(r["con_error"]) == 2 and not r["actualizados"] and not r["sacados"]
    assert await _guardado(cur_con) == antes
    # Falta la carpeta entera: no se vacía el conocimiento.
    r = await _correr(raiz / "ayuda")
    assert "parece que falta la carpeta" in r["con_error"][0] and await _guardado(cur_con) == antes


async def test_lo_cargado_a_mano_que_ya_esta_igual_no_se_vuelve_a_vectorizar(cur_con, repo):  # noqa: F811
    raiz, escribir = repo
    escribir("001")
    await _correr(raiz)
    async with cur_con.cursor() as cur:
        await cur.execute("UPDATE agente.fuente SET metadata = '{}' WHERE nombre LIKE 'ZZZ-UC-%%'")
    await cur_con.commit()
    llm = Vectores()
    assert (await _correr(raiz, llm))["actualizados"] == [] and llm.pedidos == []


async def test_el_motor_arranca_y_revisa_solo(monkeypatch):
    """Ninguna prueba arrancaba el motor: un error ahí recién se vio al desplegar."""
    import asyncio
    from dataclasses import replace

    import agente.api as mod
    revisado = asyncio.Event()

    async def una_vez(_cfg):
        revisado.set()
        return {"revisados": 3, "actualizados": [], "sacados": [], "con_error": []}
    monkeypatch.setattr(sinc, "una_vez", una_vez)
    monkeypatch.setattr(sinc, "ultimo", {})
    monkeypatch.setattr(mod, "cfg", replace(mod.cfg, db_curador_user="x", db_curador_password="x",
                                            sincronizar_minutos=10))
    async with mod.app.router.lifespan_context(mod.app):
        await asyncio.wait_for(revisado.wait(), 5)
        await asyncio.sleep(0)
        assert (await mod.salud())["conocimiento_del_sistema"]["revisados"] == 3
