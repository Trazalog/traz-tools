"""Corre el examen y muestra cuánto se equivoca el control de cifras.

    python tests/examen_cifras/medir.py
"""
import sys
from pathlib import Path

sys.path[:0] = [str(Path(__file__).parent), str(Path(__file__).parents[2])]

from armar import CASOS, F, P  # noqa: E402

from agente import guardian  # noqa: E402


def medir():
    falsas, pasaron = [], []
    for nombre, deberia, _origen, respuesta, leyo in CASOS:
        v = guardian.revisar(respuesta, tools=leyo.get("tools", []), contexto=leyo.get("contexto", ""),
                             pregunta=leyo.get("pregunta", ""))
        if deberia == P and v.bloquear:
            falsas.append((nombre, v.sin_fuente + v.web_sin_cita))
        if deberia == F and not v.bloquear:
            pasaron.append((nombre, respuesta))
    return falsas, pasaron


if __name__ == "__main__":
    falsas, pasaron = medir()
    buenas = sum(c[1] == P for c in CASOS)
    print(f"Falsas alarmas: {len(falsas)} de {buenas} respuestas buenas")
    for n, c in falsas:
        print(f"   - {n}: frenó {c}")
    print(f"Se escaparon:   {len(pasaron)} de {len(CASOS) - buenas} respuestas malas")
    for n, r in pasaron:
        print(f"   - {n}: {r}")
