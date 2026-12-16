"""De qué casillero salió cada número (H-88, punto 4; aprobado por el PM el 2026-12-16).

El control de cifras miraba si el número existía en lo leído. «Tenés 100 filtros en
stock» pasaba, porque 100 existe: es el punto de pedido. Acá se busca de qué fila (el
filtro) y de qué columna (el punto de pedido) salió, y se avisa solo si la frase dice
OTRA cosa: otra fila, u otra columna pegada al número. Si no hay con qué saberlo, no
opina: queda el control de siempre.

Lo averigua el programa y no el modelo: pedirle a la IA que anote el origen depende de
que lo anote bien, y suma texto y espera en cada respuesta.
"""
from __future__ import annotations

import json
import re
import unicodedata
from dataclasses import dataclass

# Columnas que no son un dato para contarle a nadie.
_INTERNAS = re.compile(r"^(?:id|.*_id|id_.*|.*Id|barcode|case_id|calculado_en|fec_.*|fecha.*|f_.*)$")
# Con qué otras palabras nombra una persona cada columna.
_SINONIMOS = {
    "stock": [["stock"], ["existencia"]],
    "punto_pedido": [["punto", "pedido"], ["minimo"]],
    "faltante": [["faltan"], ["falta"], ["faltante"]],
    "objetivo": [["objetivo"], ["meta"], ["llegar"], ["apuntar"], ["contra"]],
    "meta": [["meta"], ["objetivo"], ["llegar"], ["contra"]],
}
# Columnas que no son «el valor de hoy»: si el número es de una de estas, hay que decirlo.
_REFERENCIA = {"objetivo", "meta"}
_VACIAS = {"de", "del", "la", "el", "los", "las", "en", "por", "para", "con", "demo", "test", "y", "a", "al", "un", "una"}
_FILA = re.compile(r"\{[^{}]*\}")
_PALABRA = re.compile(r"[a-zñ]+-?\d[\w-]*|[a-zñ]{3,}")   # palabras y códigos (H01, AMT-CH01)


@dataclass
class Celda:
    tabla: int
    fila: int
    columna: str
    valor: str


@dataclass
class Datos:
    celdas: list[Celda]
    nombres: dict[tuple[int, int], set[str]]   # palabras que identifican cada fila
    textos: str = ""                           # los nombres tal cual («Aceite hidráulico 20L»)


def _palabras(texto: str) -> list[str]:
    t = unicodedata.normalize("NFKD", (texto or "").lower())
    t = "".join(c for c in t if not unicodedata.combining(c))
    salida = []
    for p in _PALABRA.findall(t):
        if p in _VACIAS:
            continue
        if any(c.isdigit() for c in p):
            salida.append(p)
            continue
        if p.endswith("es") and len(p) > 5 and p[-3] not in "aeiou":
            p = p[:-2]
        elif p.endswith("s") and len(p) > 4:
            p = p[:-1]
        salida.append(p)
    return salida


def _filas(contenido: str) -> list[dict]:
    """Los objetos con datos sueltos, aunque el texto haya quedado cortado."""
    try:
        data = json.loads(contenido)
    except (ValueError, TypeError):
        salida = []
        for m in _FILA.finditer(contenido or ""):
            try:
                salida.append(json.loads(m.group(0)))
            except ValueError:
                continue
        return salida
    salida = []

    def recorrer(x):
        if isinstance(x, list):
            for e in x:
                recorrer(e)
        elif isinstance(x, dict):
            if any(not isinstance(v, (dict, list)) for v in x.values()):
                salida.append(x)
            for v in x.values():
                recorrer(v)
    recorrer(data)
    return salida


def leer(tools: list[tuple[str, str]]) -> Datos:
    """Las celdas numéricas de lo que devolvieron las herramientas."""
    d = Datos([], {})
    for t, (_, contenido) in enumerate(tools):
        for i, fila in enumerate(_filas(contenido)):
            textos = []
            for k, v in fila.items():
                if isinstance(v, bool) or isinstance(v, (dict, list)) or v is None:
                    continue
                if re.fullmatch(r"-?\d+(?:\.\d+)?", str(v).strip()):
                    d.celdas.append(Celda(t, i, k, str(v).strip()))
                elif k in ("descripcion", "titulo", "nombre", "equipo", "articulo", "deposito") or re.fullmatch(r"[A-Za-z]+-?\d[\w-]*", str(v)):
                    textos.append(str(v))
            d.nombres[(t, i)] = set(_palabras(" ".join(textos)))
            d.textos += " " + " ".join(textos).lower() + " "
    return d


def _nombra(columna: str, palabras: list[str]) -> bool:
    formas = _SINONIMOS.get(columna) or [_palabras(columna.replace("_", " "))]
    return any(f and all(any(p == x or (len(x) > 4 and p.startswith(x[:5])) for p in palabras) for x in f)
               for f in formas)


def _pegada(columna: str, antes: str, despues: str) -> bool:
    """«100 en stock», «stock: 100», «el stock de filtros es 100». Que la columna esté
    cerca no alcanza: «el stock está bajo: comprá 90» habla de otra cosa."""
    formas = _SINONIMOS.get(columna) or [_palabras(columna.replace("_", " "))]
    plano = unicodedata.normalize("NFKD", (antes + "\0" + despues).lower())
    plano = "".join(c for c in plano if not unicodedata.combining(c))
    a, b = plano.split("\0")
    for f in formas:
        if not f:
            continue
        nombre = r"\s+(?:de\s+)?".join(re.escape(x) for x in f)
        if re.search(rf"\b{nombre}\w*(?:\s+(?:actual|hoy|del?\s+(?:l[ao]s?\s+)?\w+(?:\s+de\s+\w+)?))?"
                     r"\s*(?:\s(?:es|son|de|en|a)|[:=|])?\s*\**\s*$", a):
            return True
        if re.match(rf"\W*(?:\w+\s+){{0,4}}?en\s+(?:el\s+)?{nombre}\b", b) and not re.match(r"[^.]*\bpara\b.*\ben\b", b):
            return True
    return False


def contradice(token_es, frase: str, ini: int, fin: int, antes_desde: int, despues_hasta: int,
               datos: Datos) -> str | None:
    """El motivo, si la frase dice del número algo distinto de lo que dice su casillero.

    token_es(valor) dice si ese valor puede ser el número escrito. ini/fin ubican el
    número en la frase; antes_desde y despues_hasta, hasta dónde llegan los números vecinos.
    """
    suyas = [c for c in datos.celdas if not _INTERNAS.match(c.columna) and token_es(c.valor)]
    if not suyas:
        return None
    # «Aceite hidráulico 20L»: el 20 es parte del nombre, no un dato.
    pedazo = re.compile(r"\S*$").search(frase[:ini]).group(0) + frase[ini:fin] + re.match(r"\w*", frase[fin:]).group(0)
    if re.search(rf"(?<![\w.,]){re.escape(pedazo.lower().lstrip('(«*'))}(?![\w.,]*\d)", datos.textos):
        return None
    toda = set(_palabras(frase))
    antes, despues = frase[antes_desde:ini], frase[fin:despues_hasta]
    cerca = set(_palabras(antes + " " + despues))

    # 1. La fila: la frase nombra otra y ninguna de las que tienen este número.
    def nombrada(f, donde):
        otras = set().union(*[n for g, n in datos.nombres.items() if g != f and g[0] == f[0]] or [set()])
        return bool((datos.nombres.get(f, set()) - otras) & donde)
    mias = {(c.tabla, c.fila) for c in suyas}
    if not any(nombrada(f, toda) or not datos.nombres.get(f) for f in mias):
        ajena = next((f for f in datos.nombres if f not in mias and f[0] in {m[0] for m in mias}
                      and nombrada(f, cerca)), None)
        if ajena:
            c = suyas[0]
            return f"es el dato «{c.columna.replace('_', ' ')}» de otro renglón, no del que nombra la frase"
    candidatas = [c for c in suyas if nombrada((c.tabla, c.fila), toda)] or suyas

    # 2. La columna: el número está pegado al nombre de otra columna de la misma fila.
    if any(_nombra(c.columna, list(toda)) and (c.columna in _REFERENCIA or _pegada(c.columna, antes, despues))
           for c in candidatas):
        return None
    motivos = []
    for c in candidatas:
        otras = [o for o in datos.celdas if (o.tabla, o.fila) == (c.tabla, c.fila) and o.columna != c.columna
                 and not _INTERNAS.match(o.columna)]
        if any(token_es(o.valor) and _pegada(o.columna, antes, despues) for o in otras):
            return None
        pegada = next((o for o in otras if _pegada(o.columna, antes, despues)), None)
        if pegada:
            motivos.append(f"es «{c.columna.replace('_', ' ')}» y la frase lo da como "
                           f"«{pegada.columna.replace('_', ' ')}», que vale {pegada.valor}")
        elif c.columna in _REFERENCIA and any(o.columna == "valor" for o in otras):
            motivos.append(f"es «{c.columna}», no el valor de hoy")
        else:
            return None
    return motivos[0] if motivos else None


def suma_con_sentido(a, b, es, datos: Datos) -> bool:
    """Sumar o restar dos datos leídos tiene sentido en la misma fila (pedido menos stock)
    o en la misma columna (faltante más faltante); cruzar las dos cosas, no."""
    ca = [c for c in datos.celdas if es(a, c.valor)]
    cb = [c for c in datos.celdas if es(b, c.valor)]
    if not ca or not cb:
        return True  # alguno no salió de una tabla: no se puede saber
    return any((x.tabla, x.fila) == (y.tabla, y.fila) or (x.tabla == y.tabla and x.columna == y.columna)
               for x in ca for y in cb)
