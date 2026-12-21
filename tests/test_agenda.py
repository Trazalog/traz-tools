"""H-19: el orden de los temas sube con lo que los agentes no supieron contestar."""
from __future__ import annotations

from agente import agenda

TEMAS = [
    {"tema_id": 1, "nombre": "Chancadoras", "tipo_equipo": "chancadora"},
    {"tema_id": 2, "nombre": "Cintas transportadoras", "tipo_equipo": "cinta"},
    {"tema_id": 3, "nombre": "Gas sulfhídrico y atmósferas explosivas", "tipo_equipo": None},
]


def test_cada_pregunta_va_al_tema_con_mas_palabras_en_comun():
    h = agenda.asignar([
        "¿Qué falla antes que el manto en la chancadora?",
        "¿Cada cuánto se alinea una cinta transportadora?",
        "¿Qué detector de gas sulfhídrico conviene?",
    ], TEMAS)
    assert h == {1: 1, 2: 1, 3: 1}


def test_una_pregunta_que_no_es_de_ningun_tema_no_suma():
    assert agenda.asignar(["¿Cuál es la clave del wifi?"], TEMAS) == {}


def test_las_tildes_y_mayusculas_no_importan():
    assert agenda.asignar(["CHANCADORA primaria"], TEMAS) == {1: 1}
