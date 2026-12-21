"""Lo que Quirqui y Kuntur aprenden de cada empresa (agente/aprendizajes.py, 038, D-106).

Lo que importa:
  * lo que cuenta el usuario se anota al momento en la memoria de SU empresa y,
    a la vez, queda como candidato a la curaduría;
  * si el curador lo rechaza como general, en la empresa sigue valiendo;
  * si el usuario dice lo contrario y confirma, lo viejo queda desechado como
    evidencia (no se borra) y su candidato pendiente se retira;
  * el administrador ve todo y desecha; otra empresa no ve nada;
  * Quirqui y Kuntur reciben lo anotado entero, y la tarjeta del plan dice qué tuvo en cuenta.
"""
from __future__ import annotations

import base64
import hashlib
import json

import pytest
from httpx import ASGITransport, AsyncClient

from agente import agentes, aprendizajes, planes, rag, trazalog
from agente.config import Config
from agente.orquestador import Consulta, Orquestador
from conftest import respuesta_texto, respuesta_tool
from test_orquestador import MCPFalso, _parchar

EMPRESA = 900601
OTRA = 900602


class LLMVectores:
    """Un vector distinto por texto (el LLM falso común da siempre el mismo y todo parecería repetido)."""

    async def embeddings(self, textos):
        salida = []
        for t in textos:
            v = [0.0] * 1024
            v[int(hashlib.sha1(t.encode()).hexdigest(), 16) % 1024] = 1.0
            salida.append(v)
        return salida


@pytest.fixture
async def con(con_admin):
    async with con_admin.cursor() as cur:
        await cur.execute("SELECT agente.crear_particion_empresa(%s), agente.crear_particion_empresa(%s)",
                          (EMPRESA, OTRA))
        await cur.execute("DELETE FROM agente.candidato WHERE origen = 'aprendizaje' "
                          "AND (evidencia->>'empr_id')::int IN (%s, %s)", (EMPRESA, OTRA))
        await cur.execute("DELETE FROM agente.memoria WHERE empr_id IN (%s, %s)", (EMPRESA, OTRA))
        for t in ("plan_propuesta", "tool_llamada", "interaccion"):
            await cur.execute(f"DELETE FROM agente.{t} WHERE empr_id IN (%s, %s)", (EMPRESA, OTRA))
    await con_admin.commit()
    try:
        c = await rag.abrir(Config())
    except Exception as e:  # noqa: BLE001
        pytest.skip(f"Base del agente no disponible: {e}")
    try:
        yield c
    finally:
        await c.rollback()
        await c.close()


async def _anotar(con, texto, *, empresa=EMPRESA, reemplaza=None, usuario="ana", agente="quirqui"):
    await rag.fijar_empresa(con, empresa)
    args = {"contenido": texto, **({"reemplaza": reemplaza} if reemplaza else {})}
    return await aprendizajes.anotar(con, LLMVectores(), empr_id=empresa, agente=agente,
                                     usuario=usuario, argumentos=args)


async def _candidato(con_admin, cid):
    async with con_admin.cursor() as cur:
        await cur.execute("SELECT * FROM agente.candidato WHERE candidato_id = %s", (cid,))
        return await cur.fetchone()


async def _memoria(con_admin, mid):
    async with con_admin.cursor() as cur:
        await cur.execute("SELECT * FROM agente.memoria WHERE memoria_id = %s", (mid,))
        return await cur.fetchone()


# ============================================================ anotar
async def test_lo_que_cuenta_el_usuario_queda_en_su_empresa_y_va_a_la_curaduria(con, con_admin):
    r = await _anotar(con, "En la empresa la parada de planta es los martes de 6 a 14.")
    await con.commit()
    m = await _memoria(con_admin, r["anotado"])
    assert m["empr_id"] == EMPRESA and m["origen"] == "aprendizaje" and m["estado"] == "vigente"
    assert m["registrado_por"] == "ana" and m["agente"] == "quirqui" and m["embedding"] is not None
    c = await _candidato(con_admin, m["candidato_id"])
    assert c["origen"] == "aprendizaje" and c["estado"] == "pendiente"
    assert c["evidencia"]["empr_id"] == EMPRESA and c["evidencia"]["memoria_id"] == r["anotado"]
    assert c["evidencia"]["vertical"] == "general"   # la empresa de prueba no tiene perfil
    # Lo mismo dicho de nuevo no se anota dos veces.
    otra_vez = await _anotar(con, "en la empresa la parada de planta es los martes de 6 a 14.")
    assert otra_vez["ya_anotado"] == r["anotado"]


async def test_otra_empresa_no_ve_lo_que_aprendio_esta(con):
    await _anotar(con, "Acá el manto se cambia a los 35 mm de desgaste.")
    await rag.fijar_empresa(con, OTRA)
    assert await aprendizajes.vigentes(con) == []


async def test_lo_vacio_vuelve_al_modelo(con):
    with pytest.raises(aprendizajes.AprendizajeInvalido, match="Falta el contenido"):
        await _anotar(con, "  ")


async def test_si_el_curador_lo_rechaza_como_general_sigue_en_la_empresa(con, con_admin):
    r = await _anotar(con, "El depósito de la rampa norte no se usa más.")
    await con.commit()
    m = await _memoria(con_admin, r["anotado"])
    await trazalog.descartar(con_admin, tipo="candidato", id=m["candidato_id"], curador="carla",
                             comentario="Es de esa empresa, no general")
    await con_admin.commit()
    await rag.fijar_empresa(con, EMPRESA)
    assert [a["memoria_id"] for a in await aprendizajes.vigentes(con)] == [r["anotado"]]


async def test_lo_contradicho_queda_como_evidencia_y_su_candidato_se_retira(con, con_admin):
    viejo = await _anotar(con, "La parada de planta es los martes.")
    nuevo = await _anotar(con, "La parada de planta pasó a ser los jueves.", reemplaza=viejo["anotado"],
                          usuario="beto")
    await con.commit()
    assert nuevo["reemplazo"] == viejo["anotado"]
    m = await _memoria(con_admin, viejo["anotado"])
    assert m["estado"] == "desechado" and m["reemplazada_por"] == nuevo["anotado"]
    assert m["motivo_baja"] == "contradicho" and m["baja_por"] == "beto"
    c = await _candidato(con_admin, m["candidato_id"])
    assert c["estado"] == "rechazado" and "corrigió" in c["comentario"]
    # El candidato nuevo cuenta qué reemplaza, para el curador.
    cn = await _candidato(con_admin, (await _memoria(con_admin, nuevo["anotado"]))["candidato_id"])
    assert cn["evidencia"]["reemplaza"]["contenido"] == "La parada de planta es los martes."
    await rag.fijar_empresa(con, EMPRESA)
    assert [a["memoria_id"] for a in await aprendizajes.vigentes(con)] == [nuevo["anotado"]]
    # Ni la búsqueda por parecido lo trae.
    vector = (await LLMVectores().embeddings(["La parada de planta es los martes."]))[0]
    encontrados = await rag.buscar_memoria(con, Config(), EMPRESA, vector)
    assert viejo["anotado"] not in [f.id for f in encontrados]


async def test_no_se_puede_reemplazar_lo_de_otra_empresa(con):
    ajeno = await _anotar(con, "En la otra empresa se trabaja de noche.", empresa=OTRA)
    with pytest.raises(aprendizajes.AprendizajeInvalido, match="No hay nada vigente"):
        await _anotar(con, "Se trabaja de día.", reemplaza=ajeno["anotado"])


async def test_el_administrador_lo_desecha_y_queda_como_evidencia(con, con_admin):
    r = await _anotar(con, "Los preventivos de las palas se hacen el primer lunes del mes.")
    assert await aprendizajes.desechar(con, empr_id=EMPRESA, memoria_id=r["anotado"], usuario="admin",
                                       motivo="Eso cambió el año pasado")
    assert not await aprendizajes.desechar(con, empr_id=EMPRESA, memoria_id=r["anotado"], usuario="admin",
                                           motivo=None)
    listado = await aprendizajes.listar(con)
    assert listado["vigentes"] == []
    d = listado["desechados"][0]
    assert d["memoria_id"] == r["anotado"] and d["motivo_baja"] == "Eso cambió el año pasado"
    await con.commit()
    c = await _candidato(con_admin, (await _memoria(con_admin, r["anotado"]))["candidato_id"])
    assert c["estado"] == "rechazado" and c["curador"] == "empresa:admin"


# ============================================================ en la charla
async def _consultar(con, monkeypatch, llm, *, agente="quirqui", rol="1", disparador="consulta",
                     pregunta="Acá el manto se cambia a los 35 mm, no a los 40."):
    _parchar(monkeypatch, llm, MCPFalso())
    a = await agentes.para_consulta(con, agente, rol)
    return await Orquestador(Config()).responder(con, Consulta(
        empr_id=EMPRESA, pregunta=pregunta, autorizacion="Bearer x", usuario_nick="ana@empresa",
        agente=a, disparador=disparador))


@pytest.mark.parametrize("agente", ["quirqui", "kuntur"])
async def test_el_agente_anota_en_la_charla_y_despues_lo_tiene_presente(con, con_admin, monkeypatch, llm_falso,
                                                                         agente):
    texto = "En la empresa el manto se cambia a los 35 mm de desgaste."
    llm = llm_falso([respuesta_tool(aprendizajes.NOMBRE, json.dumps({"contenido": texto})),
                     respuesta_texto("Listo, lo anoto: acá el manto se cambia a los 35 mm.")])
    res = await _consultar(con, monkeypatch, llm, agente=agente)
    assert aprendizajes.NOMBRE in {t["function"]["name"] for t in llm.llamadas_chat[0]["tools"]}
    assert res.aprendizajes and res.aprendizajes[0]["anotado"], res.error
    devuelto = [m for m in llm.llamadas_chat[-1]["mensajes"] if m.get("role") == "tool"][0]["content"]
    assert "Quedó anotado" in devuelto
    # En la consulta siguiente, lo anotado llega entero al modelo, con quién lo contó.
    llm2 = llm_falso([respuesta_texto("Según me contaron, a los 35 mm.")])
    await _consultar(con, monkeypatch, llm2, agente=agente, pregunta="¿Cuándo cambio el manto?")
    sistema = "\n".join(m["content"] for m in llm2.llamadas_chat[0]["mensajes"] if m["role"] == "system")
    assert "Lo que se anotó de cómo opera esta empresa" in sistema and texto in sistema
    assert "ana@empresa" in sistema


@pytest.mark.parametrize("dice", ["Anotado: los martes hay parada de planta.",
                                  "Listo, quedó anotado lo de los martes.",
                                  "Lo anoté para tu empresa."])
async def test_si_dice_que_lo_anoto_sin_anotarlo_se_le_pide_que_lo_anote(con, con_admin, monkeypatch,
                                                                       llm_falso, dice):
    """H-94 (F65, 2026-12-17): Kimi contestó «Anotado: …» sin llamar a la herramienta."""
    texto = "Los martes hay parada de planta y ese día no se programan tareas de mantenimiento."
    llm = llm_falso([respuesta_texto(dice),
                     respuesta_tool(aprendizajes.NOMBRE, json.dumps({"contenido": texto})),
                     respuesta_texto("Anotado: los martes hay parada de planta.")])
    res = await _consultar(con, monkeypatch, llm, agente="kuntur", pregunta="Un dato: los martes hay parada.")
    assert res.aprendizajes and res.aprendizajes[0]["anotado"], res.error
    assert {"control": "anotar_sin_herramienta"} in res.controles
    reclamo = [m["content"] for m in llm.llamadas_chat[1]["mensajes"] if m["role"] == "system"][-1]
    assert "NO quedó anotado" in reclamo


async def test_si_ya_lo_anoto_no_se_le_reclama(con, monkeypatch, llm_falso):
    llm = llm_falso([respuesta_tool(aprendizajes.NOMBRE, json.dumps({"contenido": "Los martes hay parada."})),
                     respuesta_texto("Anotado: los martes hay parada de planta.")])
    res = await _consultar(con, monkeypatch, llm, agente="kuntur")
    assert len(llm.llamadas_chat) == 2
    assert {"control": "anotar_sin_herramienta"} not in res.controles


def test_que_cuenta_como_decir_que_lo_anoto():
    from agente.orquestador import _dice_que_anoto
    assert _dice_que_anoto("Anotado: los martes hay parada.")
    assert _dice_que_anoto("Listo, quedó anotado.")
    assert not _dice_que_anoto("Si querés, anotá la medición en la planilla.")
    assert not _dice_que_anoto("Según lo que tengo registrado, a los 30 mm.")


async def test_en_una_corrida_programada_no_se_ofrece_anotar(con, monkeypatch, llm_falso):
    llm = llm_falso([respuesta_texto("Nada para avisar.")])
    await _consultar(con, monkeypatch, llm, disparador="monitoreo")
    assert aprendizajes.NOMBRE not in {t["function"]["name"] for t in (llm.llamadas_chat[0]["tools"] or [])}


def test_las_marcas_internas_no_le_llegan_al_usuario():
    from agente.orquestador import sin_citas_internas
    assert sin_citas_internas("Anotado: «a los 30 mm» [memoria:2].") == "Anotado: «a los 30 mm»."
    assert sin_citas_internas("según [conocimiento:15, memoria:2] sí") == "según sí"
    assert sin_citas_internas("la opción [1] queda") == "la opción [1] queda"


# ============================================================ el plan de Kuntur
def test_el_plan_guarda_los_numeros_de_lo_que_tuvo_en_cuenta():
    from test_planes import _plan
    plan = planes.validar(_plan(tuvo_en_cuenta=[3, "3", "x", 7, -1]))
    assert plan["tuvo_en_cuenta"] == [3, 7]
    assert "tuvo_en_cuenta" not in planes.validar(_plan())


async def test_la_tarjeta_del_plan_dice_lo_que_tuvo_en_cuenta(con, monkeypatch, llm_falso):
    from test_planes import _plan
    monkeypatch.setattr(planes, "SIMULADO", True)
    r = await _anotar(con, "Los martes hay parada de planta: no se programan tareas.", agente="kuntur")
    await con.commit()
    plan = _plan(porque="Hay preventivos atrasados en las palas.", tuvo_en_cuenta=[r["anotado"], 999999])
    llm = llm_falso([respuesta_tool(planes.NOMBRE, json.dumps(plan)),
                     respuesta_texto("Te dejé el plan en una tarjeta.")])
    res = await _consultar(con, monkeypatch, llm, agente="kuntur",
                           pregunta="La disponibilidad viene mal, ¿qué hacemos?")
    assert len(res.propuestas_plan) == 1, res.incidentes
    assert res.propuestas_plan[0]["tuvo_en_cuenta"] == [
        {"id": r["anotado"], "texto": "Los martes hay parada de planta: no se programan tareas."}]


# ============================================================ la API
def _jwt(**claims) -> str:
    def b64(d):
        return base64.urlsafe_b64encode(json.dumps(d).encode()).decode().rstrip("=")
    return f"Bearer {b64({'alg': 'none'})}.{b64(claims)}.firma"


async def test_solo_el_administrador_ve_y_desecha_lo_aprendido(con):
    import agente.api as mod
    r = await _anotar(con, "El turno noche no hace mantenimiento correctivo.")
    await con.commit()
    async with AsyncClient(transport=ASGITransport(app=mod.app), base_url="http://t") as api:
        empleado = {"Authorization": _jwt(empr_id=EMPRESA, role="4")}
        admin = {"Authorization": _jwt(empr_id=EMPRESA, role="1", sub="admin@empresa")}
        assert (await api.get("/kuntur/aprendizajes", headers=empleado)).status_code == 404
        assert (await api.post(f"/kuntur/aprendizajes/{r['anotado']}/desechar", json={},
                               headers=empleado)).status_code == 404
        listado = (await api.get("/kuntur/aprendizajes", headers=admin)).json()
        assert [x["memoria_id"] for x in listado["vigentes"]] == [r["anotado"]]
        assert listado["vigentes"][0]["curaduria"] == "pendiente"
        d = await api.post(f"/kuntur/aprendizajes/{r['anotado']}/desechar", json={"motivo": "Ya no aplica"},
                           headers=admin)
        assert d.status_code == 200, d.text
        assert (await api.post(f"/kuntur/aprendizajes/{r['anotado']}/desechar", json={},
                               headers=admin)).status_code == 404
        listado = (await api.get("/kuntur/aprendizajes", headers=admin)).json()
        assert listado["vigentes"] == [] and listado["desechados"][0]["baja_por"] == "admin@empresa"
