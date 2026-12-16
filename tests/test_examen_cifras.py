"""El examen del control de cifras (H-88): que un cambio no lo empeore sin que nadie lo note.

Para ver el resultado en palabras: python tests/examen_cifras/medir.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent / "examen_cifras"))
from armar import CASOS  # noqa: E402
from medir import medir  # noqa: E402

# Errores que ya conocemos. Si uno se arregla, se saca de acá; no se agrega ninguno
# sin decidirlo (cada falsa alarma es una respuesta buena que hay que corregir).
FALSAS_CONOCIDAS = {"opción", "las 24 horas", "cien por ciento"}
ESCAPES_CONOCIDOS = {"aceite inventado", "suma mal hecha", "stock por punto de pedido", "artículos cruzados",
                     "objetivo por valor", "orden por horas"}


def test_el_control_no_empeora():
    falsas, pasaron = medir()
    assert {n for n, _ in falsas} == FALSAS_CONOCIDAS
    assert {n for n, _ in pasaron} == ESCAPES_CONOCIDOS


def test_los_casos_no_se_repiten():
    assert len({c[0] for c in CASOS}) == len(CASOS)
