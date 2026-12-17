"""Qué modelo de IA usa cada tipo de tarea (AGENTE-MODELOS-01).

La lista vive en agente/modelos-ia.toml (versionada). Cada tipo de tarea tiene
un modelo principal, sus respaldos (si el principal se cae o tarda, se pasa al
siguiente), cuánto "razona" y el tope de la respuesta.

AGENTE_MODELO, si está seteada, pisa la lista: ese modelo para todo, sin
respaldos (pruebas puntuales). Ver doc/agente/modelos-ia.md.
"""
from __future__ import annotations

import tomllib
from dataclasses import dataclass, field
from pathlib import Path

# Tipos de tarea. Los nombres son los de las secciones [tareas.*] del archivo.
CONSULTA_DATOS = "consulta_datos"
CARGA_PLANILLA = "carga_planilla"
PLAN_Y_METAS = "plan_y_metas"
ENTREVISTA_PREGUNTAS = "entrevista_preguntas"
ENTREVISTA_ORDENAR = "entrevista_ordenar"
TAREAS = (CONSULTA_DATOS, CARGA_PLANILLA, PLAN_Y_METAS, ENTREVISTA_PREGUNTAS, ENTREVISTA_ORDENAR)

RAZONAMIENTO = {
    "apagado": {"enabled": False},
    # exclude: lo que piensa no vuelve en la respuesta (se cobra igual, pero no viaja).
    "bajo": {"effort": "low", "exclude": True},
    "medio": {"effort": "medium", "exclude": True},
    "alto": {"effort": "high", "exclude": True},
}

# Agentes que configuran la empresa: lo suyo es plan_y_metas (o carga_planilla).
AGENTES_DE_PLAN = {"kuntur"}


class ListaInvalida(ValueError):
    """El archivo de modelos tiene un error: el motor no arranca con una lista rota."""


@dataclass(frozen=True)
class Eleccion:
    tarea: str
    modelos: list[str]          # el principal primero, después los respaldos
    razonamiento: str
    max_tokens: int
    segundos_max: float
    sin_guardar_datos: bool = True

    @property
    def parametro_razonamiento(self) -> dict | None:
        return RAZONAMIENTO.get(self.razonamiento)


@dataclass
class Lista:
    tareas: dict[str, dict]
    segundos_max: float = 60.0
    sin_guardar_datos: bool = True
    revisado: str = ""
    ruta: Path | None = None
    _mtime: float = field(default=0.0, repr=False)


_cache: dict[Path, Lista] = {}


def leer(ruta: Path) -> Lista:
    """Lee y valida el archivo. Se vuelve a leer solo si cambió."""
    ruta = Path(ruta)
    mtime = ruta.stat().st_mtime
    if ruta in _cache and _cache[ruta]._mtime == mtime:
        return _cache[ruta]
    try:
        datos = tomllib.loads(ruta.read_text(encoding="utf-8"))
    except tomllib.TOMLDecodeError as e:
        raise ListaInvalida(f"{ruta.name}: {e}") from e
    comun = datos.get("comun", {})
    tareas = datos.get("tareas", {})
    for t in TAREAS:
        if t not in tareas:
            raise ListaInvalida(f"{ruta.name}: falta la tarea [tareas.{t}]")
    for nombre, t in tareas.items():
        if not isinstance(t.get("modelo"), str) or not t["modelo"].strip():
            raise ListaInvalida(f"{ruta.name}: [tareas.{nombre}] sin modelo")
        if not isinstance(t.get("respaldos", []), list):
            raise ListaInvalida(f"{ruta.name}: [tareas.{nombre}] respaldos tiene que ser una lista")
        if t.get("razonamiento", "apagado") not in RAZONAMIENTO:
            raise ListaInvalida(f"{ruta.name}: [tareas.{nombre}] razonamiento "
                                f"«{t.get('razonamiento')}» (va {' | '.join(RAZONAMIENTO)})")
    lista = Lista(tareas=tareas, segundos_max=float(comun.get("segundos_max", 60)),
                  sin_guardar_datos=bool(comun.get("proveedores_sin_guardar_datos", True)),
                  revisado=str(datos.get("revisado", "")), ruta=ruta, _mtime=mtime)
    _cache[ruta] = lista
    return lista


def para(cfg, tarea: str | None) -> Eleccion:
    """El modelo (y sus respaldos) para un tipo de tarea."""
    lista = leer(cfg.modelos_ia)
    t = lista.tareas.get(tarea or CONSULTA_DATOS) or lista.tareas[CONSULTA_DATOS]
    tope = int(t.get("max_tokens", cfg.max_tokens))
    if cfg.modelo:  # forzado por entorno: ese y nada más
        modelos = [cfg.modelo]
    else:
        modelos = [t["modelo"]] + [m for m in t.get("respaldos", []) if m != t["modelo"]]
    return Eleccion(tarea=tarea or CONSULTA_DATOS, modelos=modelos,
                    razonamiento=t.get("razonamiento", "apagado"), max_tokens=tope,
                    segundos_max=lista.segundos_max, sin_guardar_datos=lista.sin_guardar_datos)


def tarea_de(consulta) -> str:
    """Qué tipo de tarea es una corrida del orquestador."""
    clave = consulta.agente.clave if consulta.agente else ""
    if clave in AGENTES_DE_PLAN:
        return CARGA_PLANILLA if consulta.planilla_id else PLAN_Y_METAS
    return CONSULTA_DATOS


def resumen(cfg) -> dict:
    """Para /salud: qué modelo usa cada tarea."""
    if cfg.modelo:
        return {"forzado_por_AGENTE_MODELO": cfg.modelo}
    lista = leer(cfg.modelos_ia)
    return {"revisado": lista.revisado,
            **{n: [t["modelo"], *t.get("respaldos", [])] for n, t in lista.tareas.items()}}
