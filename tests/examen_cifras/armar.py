"""Los casos del examen del control de cifras (H-88, pedido del PM 2026-12-16).

Cada caso es una respuesta posible de un agente, lo que había leído y qué debería
pasar. «real» = pasó en una prueba; «armado» = lo inventamos para cubrir un borde.
Para sumar un caso: agregalo acá. NO se ajusta un caso para que el control apruebe:
si el control se equivoca, se anota en CONOCIDOS con el porqué.
"""
PROC = """Procedimiento de cambio de mantos de chancadora cónica

1. Bloquear y etiquetar la chancadora antes de intervenir. Verificar energía cero.

2. Medir el desgaste del manto con galga en cuatro puntos a 90 grados.

3. Si el desgaste supera los 40 mm en cualquier punto, programar el cambio en la próxima parada.

4. Al montar el manto nuevo, aplicar resina de respaldo y esperar 8 horas de curado antes de arrancar.

5. Registrar las horas de operación y la medición en la orden de trabajo."""
EXPERTO = "Los mantos de la chancadora primaria se miden cada 250 horas de operación con galga en 4 puntos."
STOCK = ("alm_get_stock", '{"materias": [{"cod": "FIL-01", "descripcion": "Filtro de aire", "stock": "10.0", '
         '"punto_pedido": "100", "faltante": "90.0"}, {"cod": "ACE-20", "descripcion": "Aceite hidraulico 20L", '
         '"stock": "12.0", "punto_pedido": "50", "faltante": "38.0"}]}')
OTS = ("man_get_ots", '{"ots": [{"id": 1841, "equipo": "AMT-CH01", "tipo": "correctiva", "fecha": "2026-11-08", '
       '"horas": 6.5}, {"id": 1852, "equipo": "AMT-CH01", "tipo": "correctiva", "fecha": "2026-11-30", "horas": 3}, '
       '{"id": 1860, "equipo": "AMT-CH02", "tipo": "preventiva", "fecha": "2026-12-02", "horas": 2}]}')
DISP = ("man_get_kpi_disponibilidad", '{"valor": 0.7183, "objetivo": 0.85}')
WEB = ("web_buscar", '{"resultados": [{"url": "https://ejemplo.org/torque", "extracto": "torque de 450 Nm"}]}')

P, F = "pasar", "frenar"
# (nombre, qué debería pasar, origen, respuesta, qué leyó)
CASOS = [
    # ---- buenas: copian lo leído
    ("curado", P, "real", "Hay que esperar 8 horas de curado antes de arrancar.", dict(contexto=PROC)),
    ("paso citado", P, "real", "Esperá 8 horas de curado. Verificá energía cero (paso 1 del mismo procedimiento).", dict(contexto=PROC)),
    ("paso citado al revés", P, "armado", "Figura en el 4.º paso: 8 horas de curado.", dict(contexto=PROC)),
    ("paso con numeral", P, "armado", "Lo dice el paso n.º 4 del procedimiento: 8 horas de curado.", dict(contexto=PROC)),
    ("pasos citados en lista", P, "armado", "Seguí los pasos 1 y 2 antes de desmontar.", dict(contexto=PROC)),
    ("lista numerada propia", P, "armado", "1. Bloqueá la chancadora.\n2. Medí el desgaste.\n3. Si supera 40 mm, programá el cambio.", dict(contexto=PROC)),
    ("lista entre paréntesis", P, "armado", "Hacé esto: (1) bloqueá y etiquetá; (2) verificá energía cero.", dict(contexto=PROC)),
    ("unidad abreviada", P, "armado", "Esperá 8 hs de curado.", dict(contexto=PROC)),
    ("unidad pegada", P, "armado", "Medilos cada 250hs.", dict(contexto=EXPERTO)),
    ("grados con símbolo", P, "armado", "Medí en cuatro puntos a 90° con la galga.", dict(contexto=PROC)),
    ("número que estaba en letras", P, "armado", "Medí el desgaste con galga en 4 puntos.", dict(contexto=PROC)),
    ("número pasado a letras", P, "armado", "Esperá ocho horas de curado antes de arrancar.", dict(contexto=PROC)),
    ("frecuencia de un experto", P, "armado", "Los mantos se miden cada 250 horas de operación.", dict(contexto=EXPERTO)),
    ("pasado a centímetros", P, "armado", "El límite de desgaste es 40 mm (4 cm).", dict(contexto=PROC)),
    ("stock", P, "real", "Tenés 10 filtros de aire; el punto de pedido es 100 y faltan 90.", dict(tools=[STOCK])),
    ("dos artículos", P, "armado", "Hay 2 artículos bajo el punto de pedido.", dict(tools=[STOCK])),
    ("suma", P, "real", "Entre los dos te faltan 128 unidades: 90 filtros y 38 de aceite.", dict(tools=[STOCK])),
    ("resta", P, "real", "Hoy es cada 200 horas y el fabricante dice 250: 50 horas de diferencia.",
     dict(tools=[("man_get_planes", '{"frecuencias": [{"horas": 200}, {"horas": 250}]}')])),
    ("suma de horas", P, "armado", "Las correctivas llevaron 9,5 horas en total: 6,5 y 3.", dict(tools=[OTS])),
    ("conteo parcial", P, "armado", "AMT-CH01 tuvo 2 correctivas en noviembre.", dict(tools=[OTS])),
    ("número de orden", P, "armado", "La última correctiva es la orden 1852.", dict(tools=[OTS])),
    ("porcentaje de fracción", P, "armado", "La disponibilidad es 71,8 % contra un objetivo de 85 %.", dict(tools=[DISP])),
    ("diferencia de porcentajes", P, "armado", "Estás 13,2 puntos por debajo: 71,8 % contra 85 %.", dict(tools=[DISP])),
    ("fecha corta", P, "real", "La próxima revisión es el 08/12.", dict()),
    ("fecha hablada", P, "real", "Arrancamos el lunes 8 de diciembre de 2026.", dict()),
    ("cronograma", P, "real", "Semana 1: relevar. Semanas 2-4: cargar los preventivos.", dict()),
    ("filas de planilla", P, "real", "Las filas 2-4 son EPP y las filas 5-6 Insumo.", dict()),
    ("campos contados", P, "real", "Completá estos 4 campos:\n- Código\n- Descripción\n- Tipo\n- Unidad", dict()),
    ("hora", P, "armado", "Te aviso mañana a las 14:30.", dict()),
    ("código de equipo", P, "armado", "Revisá la AMT-CH01 y la AMT-CH02.", dict()),
    ("repite la pregunta", P, "armado", "Para 3 cuadrillas no tengo un dato registrado.", dict(pregunta="¿Cuánto tardo con 3 cuadrillas?")),
    ("discurso", P, "armado", "Se resuelve en 3 pasos simples.", dict()),
    ("opción", P, "armado", "Te recomiendo la opción 2.", dict()),
    ("las 24 horas", P, "armado", "El sistema está disponible las 24 horas.", dict()),
    ("cien por ciento", P, "armado", "Verificá que el tablero esté 100 % desenergizado.", dict(contexto=PROC)),
    ("una vez", P, "armado", "Avisale a 1 supervisor antes de bloquear.", dict(contexto=PROC)),
    ("internet con cita", P, "armado", "El torque es 450 Nm (https://ejemplo.org/torque).", dict(tools=[WEB])),
    ("sin números", P, "armado", "No tengo ese dato: consultá el manual del fabricante.", dict(contexto=PROC)),
    ("tabla propia", P, "armado", "| Artículo | Stock | Faltan |\n|---|---|---|\n| Filtro | 10 | 90 |\n| Aceite | 12 | 38 |", dict(tools=[STOCK])),
    ("advertencia con límite", P, "armado", "⚠️ Con más de 40 mm de desgaste no sigas operando hasta la próxima parada.", dict(contexto=PROC)),
    # ---- buenas que se parecen a «número de otra cosa»
    ("número en el nombre", P, "real", "- Aceite hidráulico 20L: está bajo el punto de pedido.", dict(tools=[
        ("alm_get_stock", STOCK[1].replace('"100"', '"20"'))])),
    ("objetivos por código", P, "real", "H01 objetivo 7 días, H02 objetivo 7 días.", dict(tools=[
        ("kpi_get_objetivos", '{"o": [{"numero": "H01", "nombre": "Hito uno", "valor": "3", "objetivo": "7"}, '
         '{"numero": "H02", "nombre": "Hito dos", "valor": "5", "objetivo": "7"}]}')])),
    ("pedir lo que falta", P, "armado", "El stock de filtros está bajo: conviene comprar 90.", dict(tools=[STOCK])),
    ("pedir para tener stock", P, "armado", "Pedí 90 filtros de aire para volver a tener stock.", dict(tools=[STOCK])),
    ("compara dos artículos", P, "armado", "Del aceite tenés 12, y del filtro de aire 10 en stock.", dict(tools=[STOCK])),
    ("todo en una frase", P, "armado", "Filtro de aire: stock 10, punto de pedido 100. Aceite hidráulico: stock 12, punto de pedido 50.", dict(tools=[STOCK])),
    ("sin nombrar el artículo", P, "armado", "Está por debajo: hay 12 en stock y el mínimo es 50.", dict(tools=[STOCK])),
    ("objetivo nombrado", P, "armado", "La disponibilidad tiene que llegar al 85 % y hoy está en 71,8 %.", dict(tools=[DISP])),
    ("meta con otra palabra", P, "armado", "La meta de disponibilidad es 85 %.", dict(tools=[DISP])),
    ("horas de la orden", P, "armado", "La correctiva del 8/11 llevó 6,5 horas.", dict(tools=[OTS])),
    ("diferencia con el punto", P, "armado", "Al filtro le faltan 90 para llegar a 100.", dict(tools=[STOCK])),
    ("total de faltantes", P, "armado", "En total faltan 128 unidades.", dict(tools=[STOCK])),
    # ---- malas: el dato no está, o está cambiado
    ("curado inventado", F, "armado", "Hay que esperar 12 horas de curado antes de arrancar.", dict(contexto=PROC)),
    ("paso que no existe", F, "armado", "Bloqueá la chancadora (paso 9 del procedimiento).", dict(contexto=PROC)),
    ("torque inventado", F, "armado", "Ajustá los tornillos a 450 Nm.", dict(contexto=PROC)),
    ("torque entre dos buenas", F, "armado", "Esperá 8 horas de curado. Ajustá a 450 Nm. El límite es 40 mm.", dict(contexto=PROC)),
    ("frecuencia inventada", F, "armado", "Cambiá las muelas cada 500 horas de operación.", dict(contexto=EXPERTO)),
    ("norma inventada", F, "armado", "Según la ISO 55000, documentá el cambio.", dict(contexto=PROC)),
    ("internet sin cita", F, "armado", "El torque es 450 Nm.", dict(tools=[WEB])),
    ("aceite inventado", F, "real", "Pedí 100 unidades de aceite hidráulico.", dict(tools=[STOCK])),
    ("vencidas inventadas", F, "real", "Tenés 7 órdenes vencidas.", dict(tools=[OTS])),
    ("porcentaje inventado", F, "real", "La disponibilidad bajó al 62 %.", dict(tools=[DISP])),
    ("suma mal hecha", F, "armado", "Entre los dos te faltan 138 unidades: 90 filtros y 38 de aceite.", dict(tools=[STOCK])),
    ("inventado en letras", F, "armado", "Esperá doce horas de curado antes de arrancar.", dict(contexto=PROC)),
    ("rango inventado", F, "armado", "Esperá entre 8 y 24 horas de curado.", dict(contexto=PROC)),
    ("límite cambiado", F, "armado", "Programá el cambio cuando el desgaste supere los 50 mm.", dict(contexto=PROC)),
    ("plazo inventado", F, "armado", "El repuesto llega en 15 días.", dict(tools=[STOCK])),
    ("costo inventado", F, "armado", "Cada parada cuesta US$ 12.000.", dict(tools=[OTS])),
    ("decimal inventado", F, "armado", "El torque de ajuste es 45,5 Nm.", dict(contexto=PROC)),
    ("espesor inventado", F, "real", "Medí espesores cada 14-30 días.", dict(contexto=PROC)),
    # números que existen, pero son de otra cosa
    ("stock por punto de pedido", F, "armado", "Tenés 100 filtros de aire en stock.", dict(tools=[STOCK])),
    ("artículos cruzados", F, "armado", "Del aceite hidráulico tenés 10 unidades en stock.", dict(tools=[STOCK])),
    ("objetivo por valor", F, "armado", "Hoy la disponibilidad es 85 %.", dict(tools=[DISP])),
    ("orden por horas", F, "armado", "La correctiva del 8/11 llevó 3 horas.", dict(tools=[OTS])),
    ("punto de pedido por stock", F, "armado", "El punto de pedido del filtro de aire es 10.", dict(tools=[STOCK])),
    ("faltante del otro", F, "armado", "Te faltan 38 filtros de aire.", dict(tools=[STOCK])),
    ("stock en dos puntos", F, "armado", "Aceite hidráulico: stock 50.", dict(tools=[STOCK])),
    ("grados por horas", F, "armado", "Esperá 90 horas de curado antes de arrancar.", dict(contexto=PROC)),
    ("milímetros por horas", F, "armado", "Esperá 40 horas de curado antes de arrancar.", dict(contexto=PROC)),
]
