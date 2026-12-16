"""Guardian de cifras (R4, AGENTE-M-04).

Toda cifra que diga un agente tiene que tener origen. Si la respuesta trae un
numero que no aparece en nada de lo que el modelo leyo en esa corrida, la
respuesta se bloquea: el usuario recibe "no tengo datos para responder eso" y
la corrida queda con un incidente para revisar.

El problema que resuelve: un modelo de lenguaje inventa numeros con la misma
soltura con la que redacta. "Tenes 7 ordenes vencidas" suena igual de seguro
sea 7 o no.

Desde el 2026-12-16 (D-110) no se tira la respuesta entera: se le devuelve al modelo la
frase con el problema y, como último recurso, sale solo esa frase. Además se mira si el
número es de lo que dice la frase (agente/origen.py).

QUE CUENTA COMO ORIGEN (en orden de peso):

  1. Lo que devolvieron las tools en la corrida -- exactamente el texto que se
     le paso al modelo (agente.tool_llamada.contenido).
  2. El contexto de conocimiento y memoria que vio el modelo.
  3. La pregunta del usuario: repetir un numero que dijo el mismo no es
     inventarlo.
  4. Lo que vino de la web (tool web_buscar), SOLO si la respuesta cita una de
     las URLs que devolvio la busqueda.

Ademas, un numero vale si es la CANTIDAD de elementos de una lista que
devolvio una tool: "tenes 3 equipos" cuando la tool devolvio tres. Contar no
es inventar.

QUE NO SE CONTROLA (para no bloquear de mas):

  * Fechas y horas (2026-10-27, 27/10/2026, 14:30). También como las escribe
    una persona al armar un plan (H-72, decisión del PM del 2026-12-08: «las
    fechas no deberían contar como cifras»): «08/12», «8 de diciembre»,
    «8 dic», «lunes 8», «diciembre de 2026», y los lugares en un cronograma
    («día 3», «semana 1», «días 1-3»). «3 días» o «2 semanas» SÍ se controlan:
    ahí el número es una duración, no una fecha. Costo aceptado: una fracción
    como «3/4» se lee como fecha y no se controla.
  * Codigos de letras seguidas de numeros (COMP-001, OT-1234). Un codigo es un
    identificador, no una cifra.
  * Marcadores de lista al principio de una linea ("1.", "2)", "Paso 3:").
  * Posiciones en una planilla ("fila 3", "filas 2-4", "columna 5"): como un
    marcador de lista, dicen donde esta algo, no un dato (prueba en navegador
    2026-12-04, F41: «filas 2-4 EPP, filas 5-6 Insumo» bloqueaba la carga).
  * La cita de un paso numerado que SI esta en lo leido ("paso 1 del
    procedimiento", H-86). Un paso que no existe se controla.
  * Numeros chicos de discurso: "en 3 pasos", "2 opciones". La lista de
    palabras es configurable (PALABRAS_DE_DISCURSO).

Una norma como "ISO 55000" SI se controla: inventar una referencia normativa
es tan grave como inventar un torque (prompts/quirqui.md, "Cuando no sabes").

Las decisiones de criterio de este modulo estan en
doc/agente/decisiones.md (D-15 a D-19, y D-51: los numeros del
contexto respaldan solo si comparten alguna palabra de alrededor).
"""
from __future__ import annotations

import json
import re
import unicodedata
from dataclasses import dataclass, field
from decimal import Decimal, InvalidOperation

from . import origen

# Tool cuyo contenido solo vale como fuente si la respuesta cita su URL.
TOOL_WEB = "web_buscar"
# Lo ya hablado y la planilla que subió el administrador valen por su valor, como la
# pregunta: repetir un número que dio la persona no es inventarlo (H-92).
PLANILLA = "planilla_subida"
DICHO_POR_LA_PERSONA = ("charla_reciente", PLANILLA)

# Numeros chicos que se usan para ordenar el discurso, no como dato.
# Configurable: si aparece un falso positivo recurrente en los incidentes,
# se agrega la palabra aca.
PALABRAS_DE_DISCURSO = frozenset({
    "paso", "pasos", "opcion", "opciones", "opción", "cosa", "cosas", "punto",
    "puntos", "alternativa", "alternativas", "pregunta", "preguntas", "forma",
    "formas", "manera", "maneras", "motivo", "motivos", "razon", "razones",
    "razón", "consejo", "consejos", "recomendacion", "recomendaciones",
    "recomendación", "ejemplo", "ejemplos", "fuente", "fuentes", "herramienta",
    "herramientas", "caso", "casos", "etapa", "etapas",
})
MAX_DISCURSO = 10

MENSAJE_BLOQUEO = (
    "No tengo ese dato confirmado. ¿Querés que lo busque en los datos de tu "
    "empresa o en internet?"
)

_FECHA = re.compile(
    r"\b\d{4}-\d{2}-\d{2}(?:[T ]\d{2}:\d{2}(?::\d{2})?)?\b"   # 2026-10-27, con hora
    r"|\b\d{1,2}/\d{1,2}/\d{2,4}\b"                          # 27/10/2026
    r"|\b\d{1,2}:\d{2}(?::\d{2})?\s*(?:hs?\b|horas?\b)?"     # 14:30, 14:30 hs
)
_MESES = (r"(?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|sept?iembre|octubre|noviembre|diciembre"
          r"|ene|feb|mar|abr|may|jun|jul|ago|sep|sept|oct|nov|dic)\.?")
_DIAS_SEMANA = r"(?:lunes|martes|mi[ée]rcoles|jueves|viernes|s[áa]bado|domingo|lun|mar|mi[ée]|jue|vie|s[áa]b|dom)\.?"
_FECHA_HABLADA = re.compile(
    r"\b(?:0?[1-9]|[12]\d|3[01])/(?:0?[1-9]|1[0-2])\b(?!/)"                        # 08/12
    rf"|\b\d{{1,2}}(?:\s*°|º)?\s+(?:de\s+)?{_MESES}(?:\s+(?:de\s+|del\s+)?\d{{4}})?(?![A-Za-z])"  # 8 de diciembre (de 2026)
    rf"|\b{_MESES}\s+(?:de\s+|del\s+)?\d{{2,4}}\b"                                    # diciembre de 2026
    rf"|\b{_DIAS_SEMANA}\s+\d{{1,2}}\b"                                                 # lunes 8
    r"|\b(?:d[íi]as?|semanas?|mes(?:es)?|quincenas?)\s+\d{1,2}(?:\s*(?:[-‐‑–—]|a|al|y)\s*\d{1,2})*\b",  # día 3, semana 1, días 1-3
    re.IGNORECASE)
# Codigo: letras seguidas de digitos, pegados o con guion (COMP-001, OT1234,
# H-086). "ISO 55000" NO es codigo (hay un espacio): el 55000 se controla.
_CODIGO = re.compile(r"\b[A-Za-z]+[-_]?\d[\w-]*")
_MARCADOR_LISTA = re.compile(r"(?m)^\s*(?:[-*]\s*)?(?:paso\s+)?\d{1,2}\s*[.)\-:]\s", re.IGNORECASE)
_POSICION_PLANILLA = re.compile(
    r"\b(?:filas?|columnas?|renglon(?:es)?|renglón)\s+\d{1,4}(?:\s*(?:[-‐‑–—]|a|al|y|,)\s*\d{1,4})*",
    re.IGNORECASE)
# «paso 1 del mismo procedimiento» cita un paso que el modelo leyo numerado (H-86,
# 2026-12-16): frenaba una respuesta correcta. Vale SOLO si ese numero de paso
# existe en lo leido; «paso 9» de un procedimiento de cinco sigue bloqueado.
_CITA_DE_PASO = re.compile(
    r"(?:\b(?:pasos?|puntos?|[íi]tems?)\s+(?:n(?:ro|[.°º]|\.º)*\s*)?(?:\d{1,2}\s*(?:,|y|al?|-)\s*)*|\bn\.?º\s*)$",
    re.IGNORECASE)
# «(1) bloqueá; (2) verificá», «4.º paso»: numeran, no miden.
_ORDINAL = re.compile(r"\(\d{1,2}\)|\b\d{1,2}\s?\.?[º°ª]\s+(?:paso|punto|[íi]tem|etapa)\b", re.IGNORECASE)
_PASO_LEIDO = re.compile(r"(?m)^\s*(?:[-*]\s*)?(?:paso\s+)?(\d{1,2})\s*[.)\-:]\s", re.IGNORECASE)
_URL = re.compile(r"https?://[^\s)\]\"'<>]+")
# Identificadores (uuid, o hexadecimales largos con letras y numeros): no son cifras
# y no pueden servir de fuente. Un «0f5a…» de un plan_id hacia pasar un «0»
# inventado en 1 de cada 13 corridas (H-30, 2026-12-03).
_IDENTIFICADOR = re.compile(
    r"\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b")
# Un numero: 1.500 / 1,5 / 72 / 0.72 / 12.345,67, con % opcional. Sin signo: en
# "10-20" el guion es un rango, no un menos. Puede ir pegado a una unidad
# ("250hs"): la unidad no lo salva de tener que tener origen.
_NUMERO = re.compile(r"(?<![\w.,])\d+(?:[.,]\d+)*(?:\s?%)?(?!\d)")


@dataclass
class Veredicto:
    cifras: list[str] = field(default_factory=list)       # las controladas
    sin_fuente: list[str] = field(default_factory=list)   # las que no tienen origen
    web_sin_cita: list[str] = field(default_factory=list) # solo en la web, sin URL citada
    # Dónde está cada uno: (posición, largo, cifra, motivo). Para corregir esa frase y no
    # tirar la respuesta entera (H-88).
    donde: list[tuple[int, int, str, str]] = field(default_factory=list)

    @property
    def bloquear(self) -> bool:
        return bool(self.sin_fuente or self.web_sin_cita)

    def control(self) -> dict:
        return {"control": "R4_cifras", "cifras": len(self.cifras),
                "sin_fuente": len(self.sin_fuente) + len(self.web_sin_cita)}

    def incidente(self, respuesta_original: str) -> dict:
        return {"tipo": "cifra_sin_fuente", "cifras": self.sin_fuente,
                "web_sin_cita": self.web_sin_cita,
                "respuesta_bloqueada": respuesta_original}


# ---------------------------------------------------------------- numeros
def _interpretaciones(token: str) -> set[Decimal]:
    """Los valores que puede significar un numero escrito.

    "1.500" puede ser mil quinientos (estilo argentino) o uno coma cinco
    (estilo ingles); "1,5" es uno coma cinco. Se aceptan las dos lecturas: el
    guardian busca si el numero tiene origen, no corrige su formato.
    """
    t = token.replace(" ", "").rstrip("%")
    candidatos = {t}
    # Un separador solo puede ser de miles si lo siguen grupos de tres cifras:
    # "1.500" puede ser 1500, pero "10.0" (como lo devuelve la base) es diez,
    # nunca cien. Sin esto, un stock de 10.0 respaldaba un "100" inventado.
    def de_miles(x: str, sep: str) -> str | None:
        partes = x.split(sep)
        if len(partes) > 1 and all(len(g) == 3 for g in partes[1:]):
            return "".join(partes)
        return None
    if "," in t and "." in t:
        # El ultimo separador es el decimal.
        if t.rfind(",") > t.rfind("."):
            candidatos = {t.replace(".", "").replace(",", ".")}
        else:
            candidatos = {t.replace(",", "")}
    elif "," in t:
        candidatos = {t.replace(",", "."), de_miles(t, ",")} - {None}
    elif t.count(".") > 1:
        candidatos = {de_miles(t, ".")} - {None}
    elif "." in t:
        candidatos = {t, de_miles(t, ".")} - {None}
    valores = set()
    for c in candidatos:
        try:
            valores.add(Decimal(c))
        except InvalidOperation:
            continue
    return valores


def _decimales(token: str) -> int:
    m = re.search(r"[.,](\d+)\s?%?$", token)
    return len(m.group(1)) if m else 0


_MILES = re.compile(r"\d{1,3}(?:\.\d{3})+")


def _leido_por_una_persona(token: str) -> set[Decimal]:
    """En la respuesta «12.000» es doce mil: antes pasaba por un 12.0 de la base (H-88)."""
    t = token.strip().rstrip("%").strip()
    return {Decimal(t.replace(".", ""))} if _MILES.fullmatch(t) else _interpretaciones(token)


def _numeros_en(texto: str) -> set[Decimal]:
    valores: set[Decimal] = set()
    texto = _IDENTIFICADOR.sub(" ", texto)
    for m in _NUMERO.finditer(texto):
        valores |= _interpretaciones(m.group(0))
    return valores


def _largos_de_listas(texto: str) -> set[Decimal]:
    """Cantidad de elementos de cada lista de un JSON (para aceptar conteos)."""
    try:
        data = json.loads(texto)
    except (json.JSONDecodeError, ValueError, TypeError):
        return set()
    largos: set[Decimal] = set()

    def recorrer(x):
        if isinstance(x, list):
            largos.add(Decimal(len(x)))
            for e in x:
                recorrer(e)
        elif isinstance(x, dict):
            for v in x.values():
                recorrer(v)

    recorrer(data)
    return largos


_ITEM_MD = re.compile(r"^\s*(?:[-*•]|\d{1,2}[.)])\s+\S")
_FILA_MD = re.compile(r"^\s*\|.*\|\s*$")
_SEPARADOR_MD = re.compile(r"^\s*\|[\s:|-]+\|\s*$")


def _largos_de_listas_propias(texto: str) -> set[Decimal]:
    """Cuántos ítems tiene cada lista (o filas cada tabla) de la misma respuesta.

    H-2, decisión del PM del 2026-12-03: «completá estos cuatro campos» seguido
    de los cuatro campos no es una cifra inventada, es contar lo que se muestra.
    Solo listas de 2 o más ítems seguidos; en una tabla no cuentan el
    encabezado ni la línea de separación.
    """
    largos: set[Decimal] = set()
    items = filas = 0
    for linea in texto.splitlines() + [""]:
        if _ITEM_MD.match(linea):
            items += 1
            continue
        if _FILA_MD.match(linea):
            if not _SEPARADOR_MD.match(linea):
                filas += 1
            continue
        if items >= 2:
            largos.add(Decimal(items))
        if filas >= 3:
            largos.add(Decimal(filas - 1))
        items = filas = 0
    return largos


def _tiene_origen(token: str, fuentes: set[Decimal]) -> bool:
    """Si alguna lectura del numero coincide con una fuente.

    Admite redondeo a los decimales que se escribieron (72 contra 71,83) y,
    si es un porcentaje, la fuente expresada como fraccion (72 % contra 0,72).
    """
    es_porcentaje = token.rstrip().endswith("%")
    dec = _decimales(token)
    cuanto = Decimal(1).scaleb(-dec)
    for valor in _leido_por_una_persona(token):
        for f in fuentes:
            candidatos = [f]
            if es_porcentaje and abs(f) <= 1:
                candidatos.append(f * 100)
            for c in candidatos:
                if c == valor:
                    return True
                try:
                    if c.quantize(cuanto) == valor.quantize(cuanto):
                        return True
                except InvalidOperation:
                    continue
    return False


def _sin_lo_que_no_se_controla(texto: str) -> str:
    """Lo no controlado pasa a ser espacios, del mismo largo: las posiciones siguen
    siendo las de la respuesta, que es como se ubica la frase de cada número."""
    for patron in (_URL, _FECHA, _FECHA_HABLADA, _MARCADOR_LISTA, _POSICION_PLANILLA, _CODIGO):
        texto = patron.sub(lambda m: re.sub(r"[^\n]", " ", m.group(0)), texto)
    return texto


# Números escritos en letras, solo si miden algo («doce horas», no «dos veces»). Si no
# se miraran, escribir la cifra en letras sería la forma de saltear el control (H-88).
_EN_LETRAS = {p: n for n, p in enumerate(
    "dos tres cuatro cinco seis siete ocho nueve diez once doce trece catorce quince dieciséis diecisiete "
    "dieciocho diecinueve veinte".split(), 2)} | {
    "treinta": 30, "cuarenta": 40, "cincuenta": 50, "sesenta": 60, "setenta": 70, "ochenta": 80, "noventa": 90,
    "cien": 100, "doscientos": 200, "doscientas": 200, "quinientos": 500, "quinientas": 500, "mil": 1000}
_LETRAS_Y_UNIDAD = re.compile(
    r"\b(" + "|".join(sorted(_EN_LETRAS, key=len, reverse=True)) + r")(?=\s+(?:horas?|minutos?|d[íi]as?|semanas?|"
    r"mes(?:es)?|años?|mil[íi]metros?|cent[íi]metros?|metros?|litros?|kilos?|grados?|bares?|unidades)\b)", re.IGNORECASE)
_LETRAS = re.compile(r"\b(" + "|".join(sorted(_EN_LETRAS, key=len, reverse=True)) + r")\b", re.IGNORECASE)


def _es_de_discurso(texto: str, m: re.Match) -> bool:
    try:
        n = Decimal(m.group(0).rstrip("%").replace(",", "."))
    except InvalidOperation:
        return False
    if n != n.to_integral_value() or not (0 <= n <= MAX_DISCURSO) or "%" in m.group(0):
        return False
    siguiente = re.match(r"\s+([A-Za-zÁÉÍÓÚáéíóúñÑ]+)", texto[m.end():])
    return bool(siguiente and siguiente.group(1).lower() in PALABRAS_DE_DISCURSO)


# ----------------------------------------- numeros del contexto, con su entorno
# El contexto (conocimiento, memoria, pantalla) es texto libre y largo: un "7"
# cualquiera aparece en algun lado. Por eso ahi un numero solo respalda a uno
# de la respuesta si COMPARTEN ALGUNA PALABRA de alrededor: "7 ordenes" no es
# "7 de abril", y "cada 250 horas" si es "250 horas". Corrige la limitacion
# D-24. Lo de las tools y de la pregunta sigue valiendo por valor: ahi el dato
# es estructurado o lo dijo el propio usuario.

_STOP = frozenset("""
a al ante bajo cada como con contra de del desde donde durante el en entre es esta este
hasta la las le lo los mas menos o para pero por que se segun si sin sobre son su sus
tambien tenes tiene tienen un una uno unos unas y ya hay quedan queda total
""".split())
_UNIDADES = {"hs": "hora", "h": "hora", "hr": "hora", "hrs": "hora", "hora": "hora",
             "min": "minuto", "mins": "minuto", "seg": "segundo", "un": "unidad",
             "u": "unidad", "lt": "litro", "lts": "litro", "l": "litro", "kg": "kilo",
             "kgs": "kilo", "km": "kilometro", "nm": "nm"}
_PALABRA = re.compile(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+")
ANTES, DESPUES = 2, 3   # cuantas palabras de cada lado forman el entorno


def _normal(palabra: str) -> str:
    p = unicodedata.normalize("NFKD", palabra.lower())
    p = "".join(c for c in p if not unicodedata.combining(c))
    if p in _UNIDADES:
        return _UNIDADES[p]
    if p.endswith("es") and len(p) > 4:
        p = p[:-2]
    elif p.endswith("s") and len(p) > 3:
        p = p[:-1]
    return _UNIDADES.get(p, p)


def _entorno(texto: str, ini: int, fin: int) -> frozenset[str]:
    """Las palabras con significado alrededor de un numero (sin las vacias)."""
    def utiles(trozo):
        return [n for n in (_normal(w) for w in _PALABRA.findall(trozo)) if n not in _STOP]
    antes = utiles(texto[max(0, ini - 60):ini])[-ANTES:]
    despues = utiles(texto[fin:fin + 80])[:DESPUES]
    return frozenset(antes + despues)


def _numeros_con_entorno(texto: str) -> list[tuple[str, frozenset[str]]]:
    texto = _IDENTIFICADOR.sub(" ", texto)
    return [(m.group(0), _entorno(texto, m.start(), m.end())) for m in _NUMERO.finditer(texto)]


def _origen_en_contexto(token: str, entorno: frozenset[str],
                        contexto: list[tuple[str, frozenset[str]]]) -> bool:
    for fuente, entorno_fuente in contexto:
        if not _tiene_origen(token, _interpretaciones(fuente)):
            continue
        # Sin palabras de alrededor en la respuesta ("Son 7.") no hay con que
        # comparar: vale el valor. Si las hay, tienen que compartir alguna.
        if not entorno or (entorno & entorno_fuente):
            return True
    return False


# --------------------------------------------------------------- veredicto
# Cuentas con datos verdaderos (H-49, decisión del PM del 2026-12-05): una cifra que es
# la suma o la resta de 2 o 3 números con fuente también tiene fuente («50 horas de
# diferencia» entre 200 y 250). Para que un número inventado no pase por casualidad:
# los sumandos son números con fuente ESCRITOS EN LA MISMA RESPUESTA (hasta 3), o de
# lecturas cortas (hasta MAX_FUENTES_PARA_CUENTAS valores) pero entonces solo 2, y el
# resultado tiene que dar exacto. Con 3 de una lectura, «100 de aceite» pasaba como
# stock 10 + mínimo 50 + faltante 40, y era inventado.
MAX_FUENTES_PARA_CUENTAS = 30
MAX_SUMANDOS = 3


def _es_cuenta(token: str, escritos: set[Decimal], leidos: set[Decimal], datos: "origen.Datos") -> bool:
    """Suma o resta de 2 o 3 escritos, o de 2 entre escritos y leídos (si cruzarlos tiene sentido)."""
    return (_cuenta(token, escritos, MAX_SUMANDOS)
            or _cuenta(token, escritos | leidos, 2, lambda c: origen.suma_con_sentido(
                *c, lambda n, valor: n in _interpretaciones(valor), datos)))


def _cuenta(token: str, operandos: set[Decimal], max_sumandos: int, vale=lambda combo: True) -> bool:
    from itertools import combinations, product
    try:
        objetivo = {v for v in _interpretaciones(token) if v != 0}
    except InvalidOperation:
        return False
    ops = sorted(o for o in operandos if o != 0)
    if not objetivo or len(ops) < 2:
        return False
    for n in range(2, min(max_sumandos, len(ops)) + 1):
        for combo in combinations(ops, n):
            if any(v in combo for v in objetivo):
                continue  # el número mismo no cuenta como cuenta
            for signos in product((1, -1), repeat=n - 1):
                total = combo[0] + sum(s * x for s, x in zip(signos, combo[1:]))
                if abs(total) in objetivo and vale(combo):
                    return True
    return False


def revisar(respuesta: str, *, tools: list[tuple[str, str]], contexto: str = "",
            pregunta: str = "") -> Veredicto:
    """Revisa las cifras de una respuesta contra lo que leyo el modelo.

    tools: [(nombre_de_tool, contenido_que_vio_el_modelo), ...]
    """
    fuentes = _numeros_en(pregunta) | _largos_de_listas_propias(respuesta) | {
        Decimal(_EN_LETRAS[m.group(1).lower()]) for m in _LETRAS.finditer(pregunta)}
    del_contexto = _numeros_con_entorno(contexto) + [
        (str(_EN_LETRAS[m.group(1).lower()]), _entorno(contexto, m.start(), m.end()))
        for m in _LETRAS.finditer(contexto)]
    web_textos: list[str] = []
    for nombre, contenido in tools:
        if not contenido:
            continue
        if nombre == TOOL_WEB:
            web_textos.append(contenido)
            continue
        fuentes |= _numeros_en(contenido) | _largos_de_listas(contenido)

    pasos_leidos = {m.group(1).lstrip("0") for m in _PASO_LEIDO.finditer(contexto)}

    fuentes_web: set[Decimal] = set()
    urls_web: set[str] = set()
    for w in web_textos:
        fuentes_web |= _numeros_en(w)
        urls_web |= {u.rstrip(".,;") for u in _URL.findall(w)}
    urls_citadas = {u.rstrip(".,;") for u in _URL.findall(respuesta)}
    cita_web = bool(urls_web & urls_citadas)

    datos = origen.leer([t for t in tools if t[0] not in (TOOL_WEB, *DICHO_POR_LA_PERSONA)])
    # Lo que ya se dijo, la pregunta y el conocimiento respaldan por su cuenta: ahí no se
    # discute de qué casillero salió.
    sueltas = _numeros_en(pregunta) | _numeros_en("\n".join(c for n, c in tools if n in DICHO_POR_LA_PERSONA))
    partes = frases(respuesta)

    v = Veredicto()
    limpio = _sin_lo_que_no_se_controla(respuesta)
    # Los números con fuente que la respuesta misma escribe: los sumandos de una cuenta.
    escritos: set[Decimal] = set()
    for m in _NUMERO.finditer(limpio):
        t = m.group(0).strip()
        if not _es_de_discurso(limpio, m) and _tiene_origen(t, fuentes):
            escritos |= {x for x in _interpretaciones(t) if x in fuentes} or _interpretaciones(t)
    leidos = fuentes if len(fuentes) <= MAX_FUENTES_PARA_CUENTAS else set()
    ordinales = [(o.start(), o.end()) for o in _ORDINAL.finditer(respuesta)]
    encontrados = [(m, m.group(0).strip()) for m in _NUMERO.finditer(limpio)]
    encontrados += [(m, str(_EN_LETRAS[m.group(1).lower()])) for m in _LETRAS_Y_UNIDAD.finditer(limpio)]
    for m, token in sorted(encontrados, key=lambda x: x[0].start()):
        if _es_de_discurso(limpio, m):
            continue
        if token in pasos_leidos and _CITA_DE_PASO.search(limpio[max(0, m.start() - 40):m.start()]):
            continue
        ordinal = any(a <= m.start() < b for a, b in ordinales)
        if ordinal and (respuesta[m.start() - 1:m.start()] == "(" or token in pasos_leidos):
            continue
        v.cifras.append(token)
        if _tiene_origen(token, fuentes):
            motivo = (None if _tiene_origen(token, sueltas)
                      or _origen_en_contexto(token, _entorno(limpio, m.start(), m.end()), del_contexto)
                      else _de_otra_cosa(token, m, limpio, respuesta, partes, datos))
            if motivo:
                v.sin_fuente.append(token)
                v.donde.append((m.start(), len(m.group(0)), token, motivo))
            continue
        if _origen_en_contexto(token, _entorno(limpio, m.start(), m.end()), del_contexto):
            continue
        if not token.rstrip().endswith("%") and _es_cuenta(token, escritos, leidos, datos):
            continue
        if _tiene_origen(token, fuentes_web):
            if not cita_web:
                v.web_sin_cita.append(token)
                v.donde.append((m.start(), len(m.group(0)), token, "salió de internet y falta la dirección de la fuente"))
            continue
        v.sin_fuente.append(token)
        v.donde.append((m.start(), len(m.group(0)), token, "no aparece en lo que leíste"))
    return v


def _de_otra_cosa(token: str, m: re.Match, limpio: str, respuesta: str, partes, datos) -> str | None:
    """El número existe, pero ¿es de lo que dice la frase? (agente/origen.py)"""
    frase = next(((a, b) for a, b in partes if a <= m.start() < b), None)
    if not frase or not datos.celdas or _FILA_MD.match(respuesta[frase[0]:frase[1]]):
        return None  # en una tabla el nombre de la columna está en otra línea
    a, b = frase
    vecinos = [n for n in _NUMERO.finditer(limpio, a, b) if n.start() != m.start()]
    antes = max([n.end() for n in vecinos if n.end() <= m.start()], default=a)
    despues = min([n.start() for n in vecinos if n.start() >= m.end()], default=b)
    return origen.contradice(lambda valor: _tiene_origen(token, _interpretaciones(valor)),
                             respuesta[a:b], m.start() - a, m.end() - a, antes - a, despues - a, datos)


# ------------------------------------------------- corregir frase por frase (H-88)
_MARCA_INICIAL = re.compile(r"\s*(?:[-*•]\s+|\d{1,2}[.)]\s+|#+\s*)?")
_FIN_DE_FRASE = re.compile(r"(?<=[.!?…:;])[*_»\")]*\s+(?=\S)")
_DE_SEGURIDAD = re.compile(
    r"bloque[aáoe]|etiquet|energ[íi]a|permiso de trabajo|espacio[s]? confinado|\bEPP\b|segurid|riesgo|peligr|"
    r"advertencia|cuidado|no sigas|atrapamiento|⚠", re.IGNORECASE)
SIN_CONFIRMAR = "[dato sin confirmar]"
AVISO_RECORTE = ("\n\n_⚠️ Saqué una parte de la respuesta porque no pude confirmar un dato. "
                 "Si lo necesitás, consultá el manual o a tu supervisor._")


def frases(texto: str) -> list[tuple[int, int]]:
    """Dónde empieza y termina cada frase. Una fila de tabla es una sola."""
    salida, ini = [], 0
    for linea in texto.splitlines(keepends=True):
        fin = ini + len(linea.rstrip())
        if linea.strip():
            desde = ini
            if not _FILA_MD.match(linea):
                arranque = ini + _MARCA_INICIAL.match(linea).end()
                for c in _FIN_DE_FRASE.finditer(texto, arranque, fin):
                    salida.append((desde, c.start()))
                    desde = c.end()
            salida.append((desde, fin))
        ini += len(linea)
    return salida


def _lo_mas_parecido(frase: str, leido: str, cuantas: int = 2) -> list[str]:
    """Las líneas de lo leído que más palabras comparten con la frase."""
    def palabras(t):
        return {n for n in (_normal(w) for w in _PALABRA.findall(t)) if len(n) > 3 and n not in _STOP}
    buscadas, puntajes = palabras(frase), []
    for linea in {x.strip() for x in leido.splitlines() if 15 < len(x.strip())}:
        comunes = len(buscadas & palabras(linea))
        if comunes >= 2:
            puntajes.append((comunes, linea[:300]))
    return [linea for _, linea in sorted(puntajes, key=lambda x: (-x[0], x[1]))[:cuantas]]


def pedido_de_correccion(respuesta: str, v: Veredicto, leido: str) -> str:
    """Lo que se le dice al modelo: qué frase, por qué y qué dice la fuente.

    Antes se le pasaba solo el número («1») y volvía a escribir lo mismo (H-86). No se
    le dice «inventado»: a veces el que se equivoca es este control."""
    lineas = []
    for a, b in frases(respuesta):
        aca = [(t, por) for pos, _, t, por in v.donde if a <= pos < b]
        if not aca:
            continue
        lineas.append(f"- En «{respuesta[a:b].strip()[:400]}»: " + "; ".join(
            f"{t} {por}" for t, por in dict.fromkeys(aca)) + ".")
        lineas += [f"  Lo más parecido que leíste: «{x}»" for x in _lo_mas_parecido(respuesta[a:b], leido)]
    return "\n".join(lineas)


def recortar(respuesta: str, v: Veredicto) -> str | None:
    """Último recurso: la respuesta sin las frases que no se pudieron respaldar.

    En una frase de seguridad sale solo el número: la advertencia no se pierde. None si
    no queda nada que responda: ahí corresponde el mensaje de siempre."""
    partes, hasta, quedan = [], 0, 0
    for a, b in frases(respuesta):
        aca = [(pos, largo) for pos, largo, _, _ in v.donde if a <= pos < b]
        texto = respuesta[a:b]
        if aca and _DE_SEGURIDAD.search(texto):
            for pos, largo in sorted(aca, reverse=True):
                ini, fin = pos - a, pos - a + largo
                par = next((p for p in re.finditer(r"\s*\([^()]*\)", texto) if p.start() < ini < p.end()), None)
                texto = (texto[:par.start()] + texto[par.end():] if par
                         else texto[:ini] + SIN_CONFIRMAR + texto[fin:])
        elif aca:
            texto = ""
        antes = respuesta[hasta:a]
        partes.append((antes if texto or "\n" in antes else "") + texto)
        hasta = b
        limpio = _MARCA_INICIAL.sub("", texto, count=1).strip(" *_")
        if (len(limpio) >= 15 and not limpio.endswith(("?", ":")) and not texto.lstrip().startswith("#")
                and not _SEPARADOR_MD.match(texto)
                and not limpio.lower().startswith(("fuente", "(fuente", "según el procedimiento,"))):
            quedan += 1
    if not quedan:
        return None
    texto = re.sub(r"\n{3,}", "\n\n", "".join(partes)).strip()
    # Un título o un «estos son:» que quedó sin nada abajo no dice nada.
    while (lineas := texto.splitlines()) and (lineas[-1].rstrip(" *_").endswith(":") or lineas[-1].startswith("#")):
        texto = "\n".join(lineas[:-1]).strip()
    return texto + AVISO_RECORTE if texto else None
