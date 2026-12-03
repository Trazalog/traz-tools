"""API HTTP del orquestador (FastAPI).

Endpoints:
    GET  /salud            estado del servicio, config y bloques de los prompts sin definir
    GET  /agentes          los agentes que el usuario puede usar, con nombre y avatar
    POST /consulta         la consulta del usuario -> respuesta del agente elegido
    POST /sugerencias      el siguiente paso que Quirqui propone en una pantalla
    POST /sugerencias/respuesta  el usuario ve o descarta una propuesta
    POST /feedback         calificacion de una respuesta (pulgar arriba/abajo)
    GET  /admin/feedback   feedback negativo agrupado, para el ciclo de mejora
    GET  /kuntur/configuracion             la entrevista de configuracion: pregunta que sigue o tarjeta
    POST /kuntur/configuracion/iniciar     empezar o revisar la configuracion
    POST /kuntur/configuracion/responder   responder la pregunta que sigue
    POST /kuntur/configuracion/confirmar   guardar la configuracion propuesta
    GET  /kuntur/avisos                    metas en riesgo o sin cumplirse que Kuntur ya aviso
    POST /kuntur/avisos/silenciar          "no insistas" (o volver a avisar)
    POST /kuntur/cargas/confirmar          el administrador toco "Cargar": se ejecuta con su token (ADR-A12)
    POST /kuntur/cargas/descartar          "Ahora no"
    GET  /kuntur/funciones                 funciones de Tools que la empresa no usa (AGENTE-CO-08)
    POST /kuntur/funciones/respuesta       "ver como" o "no me interesa" (vale para toda la empresa)
    /trazalog/*                            consola de Trazalog: Faustino y la curaduria (solo
                                           expertos y curadores de Trazalog; ver mas abajo)

Los avisos (la campanita y el push) ya no estan aca: son los de Tools
(ADR-015, esquema ntf); el monitoreo publica con agente/avisos.py.

El empr_id NO es un parametro de entrada: se deriva del JWT que manda el
frontend. Aceptarlo por body seria darle a cualquiera la llave de los datos de
cualquier empresa.
"""
from __future__ import annotations

import base64
import binascii
import json
import logging
import uuid

import psycopg
from fastapi import Depends, FastAPI, Header, HTTPException
from typing import Literal

from pydantic import BaseModel, Field, field_validator

from . import agentes, cargas, configuracion, entrevistador, mediciones, planes, planillas, rag, trazalog
from .config import Config, cargar
from .llm import OpenRouter
from .orquestador import AGENTE_POR_DEFECTO, Consulta, Orquestador
from .prompt import cargar as cargar_prompt
from .prompt import pendientes as prompt_pendientes

log = logging.getLogger("agente")

cfg: Config = cargar()
app = FastAPI(title="Agentes de IA de Trazalog", version="0.2.0")
orquestador = Orquestador(cfg)


# ---------------------------------------------------------------- identidad
def _claims(token: str) -> dict:
    """Lee los claims del JWT SIN validar la firma.

    Esto no es un descuido: la validacion la hace el APIM antes de que el
    request llegue hasta acá (ADR-008/ADR-009). El orquestador solo necesita
    saber de que empresa es la consulta para elegir la particion de memoria; el
    acceso a los datos del cliente va por MCP con el mismo token, y ahi si se
    valida de nuevo. Aun asi, este servicio NO debe quedar expuesto sin el
    gateway adelante.
    """
    partes = token.split(".")
    if len(partes) != 3:
        raise HTTPException(401, "El token no tiene formato JWT")
    cuerpo = partes[1] + "=" * (-len(partes[1]) % 4)
    try:
        return json.loads(base64.urlsafe_b64decode(cuerpo))
    except (binascii.Error, json.JSONDecodeError, ValueError) as e:
        raise HTTPException(401, "No se pudieron leer los claims del token") from e


class Identidad(BaseModel):
    empr_id: int
    usr_id: int | None = None
    nick: str | None = None
    # Nivel de Dnato, tal cual viene en el claim "role" ("1" = administrador).
    rol: str | None = None
    # Rol en la consola de Trazalog: "experto" o "curador" (claim rol_trazalog).
    # Lo agrega Dnato en la etapa 2 del plan; None para los usuarios del cliente.
    rol_trazalog: str | None = None
    autorizacion: str


async def identidad(authorization: str = Header(default="")) -> Identidad:
    if not authorization.lower().startswith("bearer "):
        raise HTTPException(401, "Falta el header Authorization: Bearer <token>")
    claims = _claims(authorization[7:].strip())

    crudo = claims.get("empr_id")
    if crudo in (None, ""):
        raise HTTPException(403, "El token no trae empr_id")
    try:
        empr_id = int(crudo)
    except (TypeError, ValueError):
        raise HTTPException(403, f"empr_id invalido en el token: {crudo!r}") from None

    usr = claims.get("usr_id") or claims.get("uid")
    return Identidad(
        empr_id=empr_id,
        usr_id=int(usr) if str(usr or "").isdigit() else None,
        nick=claims.get("preferred_username") or claims.get("sub"),
        rol=str(claims["role"]) if claims.get("role") not in (None, "") else None,
        rol_trazalog=str(claims["rol_trazalog"]).strip().lower() if claims.get("rol_trazalog") else None,
        autorizacion=authorization,
    )


async def conexion():
    con = await rag.abrir(cfg)
    try:
        yield con
    finally:
        await con.close()


# ------------------------------------------------------------------ modelos
class ConsultaIn(BaseModel):
    pregunta: str = Field(min_length=1, max_length=4000)
    canal: str = "chat_tools"
    agente: str = Field(default=AGENTE_POR_DEFECTO, pattern=r"^[a-z][a-z0-9_]{1,30}$")
    # La pantalla de Tools donde esta el usuario (AGENTE-AS-01).
    # Forma de URL de CodeIgniter y nada mas: termina dentro de un mensaje de
    # sistema, asi que no puede traer texto libre.
    pantalla: str | None = Field(
        default=None, max_length=300,
        pattern=r"^/?[A-Za-z0-9_\-]+(?:/[A-Za-z0-9_\-.%=]*)*(?:\?[A-Za-z0-9_\-.%=&]*)?$")
    # El titulo de la ventana emergente abierta sobre esa pantalla (por ejemplo
    # el alta de un articulo). Prueba del PM 2026-12-02, F09: sin esto Quirqui
    # explicaba el listado de atras. Termina en un mensaje de sistema: solo
    # letras, numeros, espacios y puntuacion simple.
    ventana: str | None = Field(default=None, max_length=80,
                                pattern=r"^[0-9A-Za-zÁÉÍÓÚÜÑáéíóúüñ ,.:()/\-]{1,80}$")
    # La planilla que el administrador subio a Kuntur (POST /kuntur/planillas).
    # Solo cuenta para Kuntur; para los demas agentes se ignora.
    planilla_id: str | None = Field(default=None, pattern=r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")


class ConsultaOut(BaseModel):
    interaccion_id: str
    agente: str
    respuesta: str
    fragmentos: list[dict]
    tools_llamadas: list[dict]
    modelo: str
    latencia_ms: int
    # Metas que propuso Kuntur (AGENTE-CO-03): el panel las muestra como tarjeta
    # y el administrador decide si las carga. Vacio para los demas agentes.
    propuestas_meta: list[dict] = []
    # Cargas de configuracion que propuso Kuntur (ADR-A12): tarjeta con "Cargar".
    propuestas_carga: list[dict] = []
    # Planes de accion que propuso Kuntur (ADR-A13): tarjeta con "Aceptar".
    propuestas_plan: list[dict] = []


class SugerenciasIn(BaseModel):
    pantalla: str = Field(
        max_length=300,
        pattern=r"^/?[A-Za-z0-9_\-]+(?:/[A-Za-z0-9_\-.%=]*)*(?:\?[A-Za-z0-9_\-.%=&]*)?$")


class RespuestaPropuestaIn(BaseModel):
    propuesta_id: int
    estado: str = Field(pattern=r"^(aceptada|descartada)$")


class RespuestaConfigIn(BaseModel):
    pregunta: str = Field(pattern=r"^[a-z_]{1,40}$")
    valores: list[str] = Field(default_factory=list, max_length=10)
    texto: str | None = Field(default=None, max_length=1000)


class CargaIn(BaseModel):
    carga_id: str = Field(pattern=r"^[0-9a-f-]{36}$")


class PlanIn(BaseModel):
    plan_id: str = Field(pattern=r"^[0-9a-f-]{36}$")


class DescartePlanIn(BaseModel):
    plan_id: str = Field(pattern=r"^[0-9a-f-]{36}$")
    motivo: str = Field(pattern=r"^(no_es_prioridad|ya_lo_hacemos|no_aplica|otro)$")
    texto: str | None = Field(default=None, max_length=1000)


class SilenciarIn(BaseModel):
    objetivo_id: int
    silenciado: bool = True


class FeedbackIn(BaseModel):
    interaccion_id: str
    util: bool
    comentario: str | None = Field(default=None, max_length=2000)
    # Los mismos valores que el CHECK de agente.feedback (005): un motivo
    # desconocido se rechaza con 422 en vez de romper en la base con 500.
    motivo: Literal["respuesta_incorrecta", "incompleta", "no_entendio",
                    "datos_desactualizados", "lenta", "otro"] | None = None

    @field_validator("motivo", mode="before")
    @classmethod
    def _motivo_vacio(cls, v):
        # El panel manda "" cuando la persona no eligió motivo.
        return None if v == "" else v


# --- entrevistador -------------------------------------------------------
class IniciarIn(BaseModel):
    experto_id: int
    tema_id: int


class ResponderIn(BaseModel):
    sesion_id: str
    respuesta: str = Field(min_length=1, max_length=8000)


class ValidarIn(BaseModel):
    hecho_id: int
    aprobado: bool
    contenido: str | None = Field(default=None, max_length=4000)


class OpinarIn(BaseModel):
    hecho_id: int
    experto_id: int
    veredicto: str
    comentario: str | None = Field(default=None, max_length=2000)


class ExpertoIn(BaseModel):
    nombre: str = Field(min_length=2, max_length=200)
    especialidad: str | None = Field(default=None, max_length=200)
    usr_id: int | None = None


# ---------------------------------------------------------------- endpoints
@app.get("/salud")
async def salud() -> dict:
    problemas = cfg.validar()
    # Por archivo de prompt: {"quirqui.md": ["(A) Cómo te presentás", ...]}.
    sin_definir: dict[str, list[str]] = {}
    if cfg.prompts_dir.is_dir():
        for archivo in sorted(cfg.prompts_dir.glob("*.md")):
            pend = prompt_pendientes(cargar_prompt(archivo))
            if pend:
                sin_definir[archivo.name] = pend
    return {
        "estado": "ok" if not problemas else "config_incompleta",
        "modelo": cfg.modelo,
        "modelo_embeddings": cfg.modelo_embeddings,
        "mcp_modo": cfg.mcp_modo,
        "problemas_config": problemas,
        # Que quede visible: salir a produccion con los textos de ejemplo del
        # prompt es un error facil de cometer y dificil de notar.
        "prompt_bloques_sin_definir": sin_definir,
    }


def _agente_publico(a: agentes.Agente) -> dict:
    """Lo que la interfaz necesita para mostrar a un agente. Nada de su prompt."""
    return {"clave": a.clave, "nombre": a.nombre, "rol": a.rol, "avatar": a.avatar}


@app.get("/agentes")
async def listar_agentes(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Los agentes conversacionales que ESTE usuario puede usar.

    Un empleado no recibe a Kuntur en esta lista: para el, el Coach no existe
    (R1). Faustino tampoco aparece: se usa desde la pantalla de entrevistas.
    """
    return {"agentes": [
        _agente_publico(a) for a in await agentes.listar(con)
        if a.activo and a.rol != "entrevistador" and a.puede_usarlo(ident.rol)
    ]}


@app.post("/consulta", response_model=ConsultaOut)
async def consulta(
    entrada: ConsultaIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> ConsultaOut:
    # Se resuelve y se verifica el acceso ANTES de gastar un token. Un agente
    # inexistente y uno al que el usuario no accede responden lo mismo (404):
    # que un empleado no pueda ni confirmar que el Coach existe (R1).
    try:
        agente = await agentes.para_consulta(con, entrada.agente, ident.rol)
    except (agentes.AgenteDesconocido, agentes.AccesoDenegado) as e:
        raise HTTPException(404, "No existe ese agente") from e
    except agentes.AgenteNoDisponible as e:
        raise HTTPException(409, str(e)) from e

    res = await orquestador.responder(con, Consulta(
        empr_id=ident.empr_id, pregunta=entrada.pregunta,
        autorizacion=ident.autorizacion, usr_id=ident.usr_id,
        usuario_nick=ident.nick, canal=entrada.canal, agente=agente,
        pantalla=entrada.pantalla, ventana=entrada.ventana,
        planilla_id=entrada.planilla_id if agente.clave == "kuntur" else None,
    ))
    return ConsultaOut(
        interaccion_id=res.interaccion_id, agente=agente.clave, respuesta=res.respuesta,
        fragmentos=res.fragmentos, tools_llamadas=res.tools_llamadas,
        modelo=res.modelo, latencia_ms=res.latencia_ms, propuestas_meta=res.propuestas_meta,
        propuestas_carga=res.propuestas_carga, propuestas_plan=res.propuestas_plan,
    )


# ------------------------------------------------- Kuntur: configuracion y avisos
async def _admin_de_kuntur(con: psycopg.AsyncConnection, ident: Identidad) -> str:
    """Solo un administrador que puede usar a Kuntur (R1). Para cualquier otro,
    lo mismo que si Kuntur no existiera. Devuelve el usuario y fija el RLS."""
    try:
        await agentes.para_consulta(con, "kuntur", ident.rol)
    except (agentes.AgenteDesconocido, agentes.AccesoDenegado) as e:
        raise HTTPException(404, "No existe ese agente") from e
    except agentes.AgenteNoDisponible as e:
        raise HTTPException(409, str(e)) from e
    await rag.fijar_empresa(con, ident.empr_id)
    return ident.nick or str(ident.usr_id or "")


@app.get("/kuntur/configuracion")
async def kuntur_configuracion(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    await _admin_de_kuntur(con, ident)
    return configuracion.estado(await configuracion.perfil(con, ident.empr_id),
                                await configuracion.entrevista(con, ident.empr_id))


@app.post("/kuntur/configuracion/iniciar")
async def kuntur_configuracion_iniciar(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    usuario = await _admin_de_kuntur(con, ident)
    return await configuracion.iniciar(con, ident.empr_id, usuario)


@app.post("/kuntur/configuracion/responder")
async def kuntur_configuracion_responder(
    entrada: RespuestaConfigIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    usuario = await _admin_de_kuntur(con, ident)
    try:
        return await configuracion.contestar(con, ident.empr_id, usuario, entrada.pregunta,
                                             entrada.valores, entrada.texto)
    except configuracion.RespuestaInvalida as e:
        raise HTTPException(400, str(e)) from e


@app.post("/kuntur/configuracion/confirmar")
async def kuntur_configuracion_confirmar(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    usuario = await _admin_de_kuntur(con, ident)
    try:
        return await configuracion.confirmar(con, ident.empr_id, usuario)
    except configuracion.RespuestaInvalida as e:
        raise HTTPException(400, str(e)) from e


@app.get("/kuntur/avisos")
async def kuntur_avisos(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    await _admin_de_kuntur(con, ident)
    return {"avisos": await configuracion.avisos_activos(con, ident.empr_id)}


@app.post("/kuntur/avisos/silenciar")
async def kuntur_avisos_silenciar(
    entrada: SilenciarIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    usuario = await _admin_de_kuntur(con, ident)
    if not await configuracion.silenciar(con, ident.empr_id, entrada.objetivo_id, usuario,
                                         silenciado=entrada.silenciado):
        raise HTTPException(404, "Kuntur no avisó nada de esa meta")
    return {"objetivo_id": entrada.objetivo_id, "silenciado": entrada.silenciado}


@app.get("/kuntur/mediciones")
async def kuntur_mediciones(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Lo que Kuntur le pidio medir a Quirqui en esta empresa (R11): activas y
    terminadas, con sus ultimos resultados y el avance del plan (AGENTE-CO-06)."""
    await _admin_de_kuntur(con, ident)
    return {"mediciones": await mediciones.listar(con)}


@app.post("/kuntur/mediciones/{medicion_id}/cancelar")
async def kuntur_mediciones_cancelar(
    medicion_id: int,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """El administrador cancela una medicion (R11). Solo las de su empresa (RLS)."""
    await _admin_de_kuntur(con, ident)
    if not await mediciones.cancelar(con, medicion_id):
        raise HTTPException(404, "No hay una medición activa con ese número")
    await con.commit()
    return {"medicion_id": medicion_id, "estado": "cancelada"}


class PlanillaIn(BaseModel):
    nombre: str = Field(min_length=1, max_length=200)
    # El archivo tal cual, en base64 (CSV o Excel .xlsx). Hasta 5 MB.
    contenido_base64: str = Field(min_length=4, max_length=7_000_000)


@app.post("/kuntur/planillas")
async def kuntur_planillas(
    entrada: PlanillaIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """El administrador sube su planilla como la tiene (lote 2). Se guarda por
    empresa; despues se le pregunta a Kuntur con su planilla_id."""
    usuario = await _admin_de_kuntur(con, ident)
    try:
        contenido = base64.b64decode(entrada.contenido_base64, validate=True)
    except (binascii.Error, ValueError) as e:
        raise HTTPException(400, "El archivo no vino bien codificado") from e
    try:
        p = await planillas.guardar(con, empr_id=ident.empr_id, usuario=usuario,
                                    nombre=entrada.nombre, contenido=contenido)
    except planillas.PlanillaInvalida as e:
        raise HTTPException(400, str(e)) from e
    await con.commit()
    await rag.fijar_empresa(con, ident.empr_id)
    return p.resumen()


@app.post("/kuntur/cargas/confirmar")
async def kuntur_cargas_confirmar(
    entrada: CargaIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """ADR-A12: se ejecuta exactamente lo que se guardo, con el token de ESTE
    administrador. Un token de maquina no llega aca: no tiene rol de administrador."""
    usuario = await _admin_de_kuntur(con, ident)
    try:
        return await cargas.confirmar(con, cfg, empr_id=ident.empr_id, carga_id=entrada.carga_id,
                                      usuario=usuario, autorizacion=ident.autorizacion)
    except cargas.CargaInvalida as e:
        raise HTTPException(409, str(e)) from e


@app.post("/kuntur/cargas/descartar")
async def kuntur_cargas_descartar(
    entrada: CargaIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    usuario = await _admin_de_kuntur(con, ident)
    try:
        return await cargas.descartar(con, empr_id=ident.empr_id, carga_id=entrada.carga_id, usuario=usuario)
    except cargas.CargaInvalida as e:
        raise HTTPException(409, str(e)) from e


# ------------------------------------------------- Kuntur: plan de accion (ADR-A13)
@app.get("/kuntur/planes")
async def kuntur_planes(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Los planes que esperan respuesta del administrador."""
    await _admin_de_kuntur(con, ident)
    abiertos = await planes.pendientes(con)
    await con.commit()
    await rag.fijar_empresa(con, ident.empr_id)
    return {"planes": abiertos}


@app.post("/kuntur/planes/aceptar")
async def kuntur_planes_aceptar(
    entrada: PlanIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """ADR-A13: se crea en Tareas exactamente lo que se guardo, con el token de ESTE administrador."""
    usuario = await _admin_de_kuntur(con, ident)
    try:
        return await planes.aceptar(con, cfg, empr_id=ident.empr_id, plan_id=entrada.plan_id,
                                    usuario=usuario, autorizacion=ident.autorizacion)
    except planes.PlanNoDisponible as e:
        raise HTTPException(409, str(e)) from e


@app.post("/kuntur/planes/descartar")
async def kuntur_planes_descartar(
    entrada: DescartePlanIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    usuario = await _admin_de_kuntur(con, ident)
    try:
        return await planes.descartar(con, empr_id=ident.empr_id, plan_id=entrada.plan_id, usuario=usuario,
                                      motivo=entrada.motivo, texto=entrada.texto)
    except planes.PlanNoDisponible as e:
        raise HTTPException(409, str(e)) from e
@app.get("/kuntur/funciones")
async def kuntur_funciones(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Hasta 3 funciones de Tools que la empresa no usa, con la evidencia
    (AGENTE-CO-08). Solo administradores (R1): para otro, Kuntur no existe."""
    await _admin_de_kuntur(con, ident)
    agente = await agentes.obtener(con, "kuntur")
    propuestas = await orquestador.recomendar_funciones(con, Consulta(
        empr_id=ident.empr_id, pregunta="(funciones de Tools sin usar)",
        autorizacion=ident.autorizacion, usr_id=ident.usr_id, usuario_nick=ident.nick,
        agente=agente, pantalla="kuntur/funciones",
    ))
    return {"funciones": propuestas}


@app.post("/kuntur/funciones/respuesta")
async def kuntur_funciones_respuesta(
    entrada: RespuestaPropuestaIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """"Ver como" (aceptada) o "no me interesa" (descartada). Lo descartado no
    se le recomienda a ningun administrador de la empresa por unos dias."""
    usuario = await _admin_de_kuntur(con, ident)
    async with con.cursor() as cur:
        await cur.execute(
            """
            UPDATE agente.propuesta SET estado = %s, fec_respuesta = now()
            WHERE propuesta_id = %s AND usuario = %s AND tipo = 'funcion_sin_usar'
              AND estado = 'pendiente'
            RETURNING propuesta_id, estado, accion
            """, (entrada.estado, entrada.propuesta_id, usuario))
        fila = await cur.fetchone()
    await con.commit()
    if not fila:
        raise HTTPException(404, "No existe esa recomendación pendiente")
    return dict(fila)


@app.post("/sugerencias")
async def sugerir(
    entrada: SugerenciasIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """El siguiente paso en la pantalla, para Quirqui (AGENTE-AS-02)."""
    try:
        agente = await agentes.para_consulta(con, AGENTE_POR_DEFECTO, ident.rol)
    except (agentes.AgenteDesconocido, agentes.AccesoDenegado, agentes.AgenteNoDisponible):
        return {"propuestas": []}
    propuestas = await orquestador.sugerir(con, Consulta(
        empr_id=ident.empr_id, pregunta=f"(siguiente paso en {entrada.pantalla})",
        autorizacion=ident.autorizacion, usr_id=ident.usr_id, usuario_nick=ident.nick,
        agente=agente, pantalla=entrada.pantalla,
    ))
    return {"propuestas": propuestas}


@app.post("/sugerencias/respuesta")
async def responder_propuesta(
    entrada: RespuestaPropuestaIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """El usuario la vio (aceptada) o la descarto. Solo las suyas: el RLS
    corta por empresa y el WHERE por usuario."""
    await rag.fijar_empresa(con, ident.empr_id)
    usuario = ident.nick or str(ident.usr_id or "")
    async with con.cursor() as cur:
        await cur.execute(
            """
            UPDATE agente.propuesta SET estado = %s, fec_respuesta = now()
            WHERE propuesta_id = %s AND usuario = %s AND estado = 'pendiente'
            RETURNING propuesta_id, estado, accion
            """, (entrada.estado, entrada.propuesta_id, usuario))
        fila = await cur.fetchone()
    await con.commit()
    if not fila:
        raise HTTPException(404, "No existe esa propuesta pendiente para este usuario")
    return dict(fila)


@app.post("/feedback")
async def feedback(
    entrada: FeedbackIn,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    await rag.fijar_empresa(con, ident.empr_id)
    # El JOIN contra interaccion filtrando por empr_id evita que alguien
    # califique la interaccion de otra empresa mandando un id ajeno.
    sql = """
        INSERT INTO agente.feedback (interaccion_id, util, comentario, motivo, usr_id)
        SELECT i.interaccion_id, %(util)s, %(comentario)s, %(motivo)s, %(usr_id)s
        FROM agente.interaccion i
        WHERE i.interaccion_id = %(id)s AND i.empr_id = %(empr_id)s
        ON CONFLICT (interaccion_id, usr_id)
        DO UPDATE SET util = EXCLUDED.util,
                      comentario = EXCLUDED.comentario,
                      motivo = EXCLUDED.motivo,
                      fec_alta = now()
        RETURNING feedback_id
    """
    async with con.cursor() as cur:
        await cur.execute(sql, {
            "id": entrada.interaccion_id, "empr_id": ident.empr_id,
            "util": entrada.util, "comentario": entrada.comentario,
            "motivo": entrada.motivo, "usr_id": ident.usr_id,
        })
        fila = await cur.fetchone()
    await con.commit()
    if not fila:
        raise HTTPException(404, "No existe esa interaccion para esta empresa")
    return {"feedback_id": fila["feedback_id"]}


@app.get("/admin/feedback")
async def admin_feedback(
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
    limite: int = 50,
) -> dict:
    """Feedback negativo sin triar, agrupado por motivo."""
    await rag.fijar_empresa(con, ident.empr_id)
    async with con.cursor() as cur:
        await cur.execute(
            """
            SELECT coalesce(motivo, 'sin_motivo') AS motivo, count(*) AS cantidad
            FROM agente.v_feedback_negativo WHERE empr_id = %s
            GROUP BY 1 ORDER BY 2 DESC
            """,
            (ident.empr_id,),
        )
        resumen = await cur.fetchall()
        await cur.execute(
            "SELECT * FROM agente.v_feedback_negativo WHERE empr_id = %s LIMIT %s",
            (ident.empr_id, min(limite, 200)),
        )
        detalle = await cur.fetchall()
    return {"resumen": resumen, "detalle": detalle}


# =========================================================================
# Entrevistador — la captura de conocimiento experto (E4)
# =========================================================================
# Estos endpoints NO llevan empr_id: el conocimiento que se captura es del
# dominio, no de una empresa. Por eso tampoco se fija el contexto de RLS acá.
# La restricción de quién puede usarlos es de rol, y la aplica Tools.

@app.get("/entrevista/agenda")
async def entrevista_agenda(
    modulo: str | None = None,
    vertical: str | None = None,
    limite: int = 15,
    ident: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Los temas pendientes, del más al menos prioritario.

    `vertical_empresa` es la industria que declaró la empresa de quien entra
    (entrevista de Kuntur): la pantalla la propone como filtro inicial. Es lo
    único de la empresa que se lee acá, y con el RLS de esa empresa.
    """
    if vertical is not None and vertical not in rag.VERTICALES:
        raise HTTPException(400, f"vertical invalida: {vertical}")
    temas = await entrevistador.agenda(con, limite=min(limite, 50), modulo=modulo,
                                       vertical=vertical)
    vertical_empresa = None
    if ident.empr_id:
        await rag.fijar_empresa(con, ident.empr_id)
        vertical_empresa = (await configuracion.perfil(con, ident.empr_id) or {}).get("vertical")
    return {"vertical_empresa": vertical_empresa, "temas": [
        {"tema_id": t.tema_id, "nombre": t.nombre, "descripcion": t.descripcion,
         "modulo": t.modulo, "prioridad": t.prioridad,
         "origen_prioridad": t.origen_prioridad}
        for t in temas
    ]}


@app.post("/entrevista/iniciar")
async def entrevista_iniciar(
    entrada: IniciarIn,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    try:
        async with OpenRouter(cfg) as llm:
            return await entrevistador.iniciar(con, cfg, llm, entrada.experto_id, entrada.tema_id)
    except ValueError as e:
        raise HTTPException(400, str(e)) from e


@app.post("/entrevista/responder")
async def entrevista_responder(
    entrada: ResponderIn,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    try:
        async with OpenRouter(cfg) as llm:
            return await entrevistador.responder(con, cfg, llm, entrada.sesion_id, entrada.respuesta)
    except ValueError as e:
        raise HTTPException(400, str(e)) from e


@app.post("/entrevista/estructurar")
async def entrevista_estructurar(
    sesion_id: str,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Convierte la conversación en hechos para que el experto los revise."""
    try:
        async with OpenRouter(cfg) as llm:
            hechos = await entrevistador.estructurar(con, cfg, llm, sesion_id)
        return {"sesion_id": sesion_id, "hechos": hechos}
    except ValueError as e:
        raise HTTPException(400, str(e)) from e


@app.post("/entrevista/validar")
async def entrevista_validar(
    entrada: ValidarIn,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    try:
        return await entrevistador.validar(
            con, entrada.hecho_id, aprobado=entrada.aprobado, contenido=entrada.contenido
        )
    except ValueError as e:
        raise HTTPException(404, str(e)) from e


@app.post("/entrevista/cerrar")
async def entrevista_cerrar(
    sesion_id: str,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    try:
        return await entrevistador.cerrar_sesion(con, sesion_id)
    except ValueError as e:
        raise HTTPException(404, str(e)) from e


@app.get("/entrevista/para-validar")
async def entrevista_para_validar(
    experto_id: int,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Hechos de OTROS expertos esperando una segunda opinión."""
    return {"hechos": await entrevistador.para_validar(con, experto_id)}


@app.post("/entrevista/opinar")
async def entrevista_opinar(
    entrada: OpinarIn,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    if entrada.veredicto not in ("coincide", "discrepa", "matiza", "no_opina"):
        raise HTTPException(400, f"Veredicto invalido: {entrada.veredicto}")
    try:
        return await entrevistador.opinar(
            con, entrada.hecho_id, entrada.experto_id, entrada.veredicto, entrada.comentario
        )
    except psycopg.errors.RaiseException as e:
        # El trigger no deja que un experto valide sus propios hechos.
        raise HTTPException(400, str(e).split("CONTEXT")[0].strip()) from e


@app.get("/entrevista/expertos")
async def entrevista_expertos(
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    async with con.cursor() as cur:
        await cur.execute(
            "SELECT experto_id, nombre, especialidad FROM agente.experto "
            "WHERE activo ORDER BY nombre"
        )
        return {"expertos": [dict(f) for f in await cur.fetchall()]}


@app.post("/entrevista/expertos")
async def entrevista_alta_experto(
    entrada: ExpertoIn,
    _: Identidad = Depends(identidad),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Da de alta un experto, o reactiva uno con el mismo nombre."""
    async with con.cursor() as cur:
        await cur.execute(
            """
            INSERT INTO agente.experto (nombre, especialidad, usr_id)
            VALUES (%s, %s, %s)
            ON CONFLICT (nombre) DO UPDATE
                SET especialidad = EXCLUDED.especialidad,
                    usr_id = EXCLUDED.usr_id,
                    activo = true
            RETURNING experto_id, nombre, especialidad
            """,
            (entrada.nombre.strip(), entrada.especialidad, entrada.usr_id),
        )
        fila = await cur.fetchone()
    await con.commit()
    return dict(fila)


# =========================================================================
# Consola de Trazalog — Faustino y la curaduría (plan aprobado 2026-12-02)
# =========================================================================
# doc/agente/plan-faustino-consola-trazalog.md. Los usan los expertos y
# curadores DE TRAZALOG desde Dnato, no los usuarios del cliente. La lógica
# está en agente/trazalog.py.
_ROLES_TRAZALOG = {"experto": {"experto", "curador"}, "curador": {"curador"}}


def solo_trazalog(rol: str):
    """Dependencia: exige que quien llama sea de Trazalog y tenga el rol.

    Dos condiciones, las dos sobre el JWT que emite Dnato (que valida el APIM):
      - la empresa es la de Trazalog (AGENTE_EMPRESA_TRAZALOG; en DEV, 9000);
      - el claim `rol_trazalog` es "experto" o "curador". El curador puede todo
        lo del experto.
    Dnato agrega el claim `rol_trazalog` en la etapa 2 del plan, a partir de
    los roles "Experto Trazalog" y "Curador Trazalog". Hasta entonces ningún
    token real pasa este control, y está bien: es lo seguro.
    """
    permitidos = _ROLES_TRAZALOG[rol]

    async def _dep(ident: Identidad = Depends(identidad)) -> Identidad:
        if ident.empr_id != cfg.empresa_trazalog:
            raise HTTPException(403, "La consola de Trazalog es solo para la empresa de Trazalog")
        if ident.rol_trazalog not in permitidos:
            raise HTTPException(403, f"Hace falta el rol {rol.capitalize()} Trazalog")
        if ident.usr_id is None:
            raise HTTPException(403, "El permiso no dice qué usuario sos")
        return ident

    return _dep


async def conexion_curador():
    """Conexión con el usuario de base curador (cambio a ADR-A4, decisión B).

    Solo la piden los recursos de curaduría, que ya exigen el rol curador.
    """
    if not cfg.dsn_curador:
        raise HTTPException(503, "Falta configurar AGENTE_DB_CURADOR_USER y AGENTE_DB_CURADOR_PASSWORD")
    con = await psycopg.AsyncConnection.connect(cfg.dsn_curador, row_factory=rag.dict_row)
    try:
        yield con
    finally:
        await con.close()


def _quien(ident: Identidad) -> str:
    return ident.nick or f"usuario {ident.usr_id}"


async def _experto(con, ident: Identidad) -> dict:
    return await trazalog.experto_de(con, ident.usr_id, ident.nick)


def _invalido(e: Exception) -> HTTPException:
    if isinstance(e, PermissionError):
        return HTTPException(403, str(e))
    return HTTPException(400, str(e))


class TemaIn(BaseModel):
    nombre: str = Field(min_length=2, max_length=200)
    descripcion: str | None = Field(default=None, max_length=2000)
    modulo: str = "general"
    vertical: str = "general"
    tipo_equipo: str | None = Field(default=None, max_length=100)
    situacion: str | None = Field(default=None, max_length=100)
    tema_padre_id: int | None = None


class TemaCambiosIn(BaseModel):
    nombre: str | None = Field(default=None, min_length=2, max_length=200)
    descripcion: str | None = Field(default=None, max_length=2000)
    modulo: str | None = None
    vertical: str | None = None
    tipo_equipo: str | None = Field(default=None, max_length=100)
    situacion: str | None = Field(default=None, max_length=100)
    tema_padre_id: int | None = None


class OrdenIn(BaseModel):
    # None = liberar: vuelve el orden que propone el sistema.
    prioridad_manual: float | None = None


class ArchivarIn(BaseModel):
    archivar: bool = True


class DocumentoIn(BaseModel):
    nombre: str = Field(min_length=1, max_length=200)
    # El archivo tal cual, en base64. Hasta 10 MB.
    contenido_base64: str = Field(min_length=4, max_length=14_000_000)
    vertical: str = "general"
    modulo: str = "general"
    tema_id: int | None = None


class IniciarTrazalogIn(BaseModel):
    tema_id: int


class OpinarTrazalogIn(BaseModel):
    hecho_id: int
    veredicto: Literal["coincide", "discrepa", "matiza", "no_opina"]
    comentario: str | None = Field(default=None, max_length=2000)


class CuradoIn(BaseModel):
    tipo: Literal["hecho", "documento", "candidato"]
    id: int
    # Aprobar: texto corregido (opcional). Descartar: el porqué (opcional).
    texto: str | None = Field(default=None, max_length=4000)


@app.get("/trazalog/yo")
async def trazalog_yo(
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Quién entró y con qué rol: la consola arma el menú con esto.

    Trae también las industrias y los módulos válidos, para que Dnato arme las
    listas sin repetirlos (la lógica queda en el motor)."""
    return {"rol": ident.rol_trazalog, "nick": ident.nick, "experto": await _experto(con, ident),
            "industrias": list(trazalog.VERTICALES), "modulos": list(trazalog.MODULOS)}


# --- temas -----------------------------------------------------------------
@app.get("/trazalog/temas")
async def trazalog_temas(
    incluir_archivados: bool = False,
    vertical: str | None = None,
    _: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Los temas en el orden en que Faustino los pregunta, con el porqué."""
    return {"temas": await trazalog.listar_temas(con, incluir_archivados=incluir_archivados,
                                                 vertical=vertical)}


@app.post("/trazalog/temas")
async def trazalog_alta_tema(
    entrada: TemaIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    try:
        return await trazalog.alta_tema(con, entrada.model_dump(), por=_quien(ident))
    except trazalog.Invalido as e:
        raise _invalido(e) from e


@app.put("/trazalog/temas/{tema_id}")
async def trazalog_editar_tema(
    tema_id: int,
    entrada: TemaCambiosIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    try:
        return await trazalog.editar_tema(con, tema_id, entrada.model_dump(exclude_unset=True),
                                          por=_quien(ident))
    except trazalog.Invalido as e:
        raise _invalido(e) from e


@app.post("/trazalog/temas/{tema_id}/archivar")
async def trazalog_archivar_tema(
    tema_id: int,
    entrada: ArchivarIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Archivar saca el tema de la agenda (no borra lo capturado); false lo vuelve."""
    try:
        return await trazalog.archivar_tema(con, tema_id, por=_quien(ident), archivar=entrada.archivar)
    except trazalog.Invalido as e:
        raise _invalido(e) from e


@app.post("/trazalog/temas/{tema_id}/orden")
async def trazalog_orden_tema(
    tema_id: int,
    entrada: OrdenIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Fija el orden a mano (más alto, antes) o lo libera con null."""
    try:
        return await trazalog.fijar_orden(con, tema_id, entrada.prioridad_manual, por=_quien(ident))
    except trazalog.Invalido as e:
        raise _invalido(e) from e


# --- documentos --------------------------------------------------------------
@app.post("/trazalog/documentos")
async def trazalog_subir_documento(
    entrada: DocumentoIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """PDF, Word (.docx) o Excel (.xlsx). Queda en la bandeja del curador."""
    try:
        return await trazalog.subir_documento(
            con, nombre=entrada.nombre, contenido=trazalog.decodificar(entrada.contenido_base64),
            vertical=entrada.vertical, modulo=entrada.modulo, tema_id=entrada.tema_id,
            por=_quien(ident))
    except trazalog.Invalido as e:
        raise _invalido(e) from e


@app.get("/trazalog/documentos")
async def trazalog_documentos(
    _: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    return {"documentos": await trazalog.listar_documentos(con)}


# --- entrevistas (el experto es quien entra) ---------------------------------
@app.get("/trazalog/entrevista/agenda")
async def trazalog_agenda(
    limite: int = 15,
    vertical: str | None = None,
    _: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    temas = await entrevistador.agenda(con, limite=min(limite, 100), vertical=vertical)
    return {"temas": [t.__dict__ for t in temas]}


@app.get("/trazalog/entrevista/abiertas")
async def trazalog_entrevistas_abiertas(
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Las entrevistas sin terminar del experto que entra, para retomarlas."""
    yo = await _experto(con, ident)
    return {"entrevistas": await trazalog.entrevistas_abiertas(con, yo["experto_id"])}


@app.get("/trazalog/entrevista/{sesion_id}")
async def trazalog_entrevista(
    sesion_id: uuid.UUID,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Retomar: la charla hasta ahora y los hechos ya ordenados. 403 si es de otro."""
    yo = await _experto(con, ident)
    try:
        return await trazalog.entrevista(con, str(sesion_id), yo["experto_id"])
    except (ValueError, PermissionError) as e:
        raise _invalido(e) from e


@app.post("/trazalog/entrevista/iniciar")
async def trazalog_iniciar(
    entrada: IniciarTrazalogIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    yo = await _experto(con, ident)
    try:
        async with OpenRouter(cfg) as llm:
            return await entrevistador.iniciar(con, cfg, llm, yo["experto_id"], entrada.tema_id)
    except ValueError as e:
        raise HTTPException(400, str(e)) from e


@app.post("/trazalog/entrevista/responder")
async def trazalog_responder(
    entrada: ResponderIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    yo = await _experto(con, ident)
    try:
        await trazalog.sesion_es_de(con, entrada.sesion_id, yo["experto_id"])
        async with OpenRouter(cfg) as llm:
            return await entrevistador.responder(con, cfg, llm, entrada.sesion_id, entrada.respuesta)
    except (ValueError, PermissionError) as e:
        raise _invalido(e) from e


@app.post("/trazalog/entrevista/estructurar")
async def trazalog_estructurar(
    sesion_id: str,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    yo = await _experto(con, ident)
    try:
        await trazalog.sesion_es_de(con, sesion_id, yo["experto_id"])
        async with OpenRouter(cfg) as llm:
            hechos = await entrevistador.estructurar(con, cfg, llm, sesion_id)
        return {"sesion_id": sesion_id, "hechos": hechos}
    except (ValueError, PermissionError) as e:
        raise _invalido(e) from e


@app.post("/trazalog/entrevista/validar")
async def trazalog_validar(
    entrada: ValidarIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """El experto revisa lo que el sistema entendió de SU entrevista."""
    yo = await _experto(con, ident)
    try:
        await trazalog.hecho_es_de(con, entrada.hecho_id, yo["experto_id"])
        return await entrevistador.validar(con, entrada.hecho_id, aprobado=entrada.aprobado,
                                           contenido=entrada.contenido)
    except (ValueError, PermissionError) as e:
        raise _invalido(e) from e


@app.post("/trazalog/entrevista/cerrar")
async def trazalog_cerrar(
    sesion_id: str,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    yo = await _experto(con, ident)
    try:
        await trazalog.sesion_es_de(con, sesion_id, yo["experto_id"])
        return await entrevistador.cerrar_sesion(con, sesion_id)
    except (ValueError, PermissionError) as e:
        raise _invalido(e) from e


# --- validación cruzada --------------------------------------------------------
@app.get("/trazalog/validacion")
async def trazalog_para_validar(
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    """Lo que contaron OTROS expertos y espera una segunda opinión."""
    yo = await _experto(con, ident)
    return {"hechos": await entrevistador.para_validar(con, yo["experto_id"])}


@app.post("/trazalog/validacion/opinar")
async def trazalog_opinar(
    entrada: OpinarTrazalogIn,
    ident: Identidad = Depends(solo_trazalog("experto")),
    con: psycopg.AsyncConnection = Depends(conexion),
) -> dict:
    yo = await _experto(con, ident)
    try:
        return await entrevistador.opinar(con, entrada.hecho_id, yo["experto_id"],
                                          entrada.veredicto, entrada.comentario)
    except psycopg.errors.RaiseException as e:
        # El trigger no deja que un experto opine sobre lo suyo.
        await con.rollback()
        raise HTTPException(400, str(e).split("CONTEXT")[0].strip()) from e


# --- curaduría (solo curador) ----------------------------------------------------
@app.get("/trazalog/curaduria")
async def trazalog_bandeja(
    _: Identidad = Depends(solo_trazalog("curador")),
    con: psycopg.AsyncConnection = Depends(conexion_curador),
) -> dict:
    """Una sola bandeja: entrevistas, documentos y lo que propusieron Quirqui y Kuntur."""
    return await trazalog.bandeja(con)


@app.post("/trazalog/curaduria/aprobar")
async def trazalog_aprobar(
    entrada: CuradoIn,
    ident: Identidad = Depends(solo_trazalog("curador")),
    con: psycopg.AsyncConnection = Depends(conexion_curador),
) -> dict:
    """Pasa a la base de conocimiento de su industria. Un curador puede aprobar
    lo que subió él mismo (decisión C): queda registrado quién subió y quién aprobó."""
    try:
        async with OpenRouter(cfg) as llm:
            return await trazalog.aprobar(con, cfg, llm, tipo=entrada.tipo, id=entrada.id,
                                          curador=_quien(ident), texto=entrada.texto)
    except ValueError as e:
        await con.rollback()
        raise _invalido(e) from e


@app.post("/trazalog/curaduria/descartar")
async def trazalog_descartar(
    entrada: CuradoIn,
    ident: Identidad = Depends(solo_trazalog("curador")),
    con: psycopg.AsyncConnection = Depends(conexion_curador),
) -> dict:
    try:
        return await trazalog.descartar(con, tipo=entrada.tipo, id=entrada.id,
                                        curador=_quien(ident), comentario=entrada.texto)
    except ValueError as e:
        raise _invalido(e) from e


@app.get("/trazalog/feedback")
async def trazalog_feedback(
    limite: int = 50,
    _: Identidad = Depends(solo_trazalog("curador")),
    con: psycopg.AsyncConnection = Depends(conexion_curador),
) -> dict:
    """Feedback negativo de TODAS las empresas (decisión D). Solo lectura."""
    return await trazalog.feedback_todas(con, limite=limite)
