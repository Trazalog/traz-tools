# Hallazgos de las pruebas de los agentes

## Objetivo

- 📌 Es el registro de los **problemas encontrados al probar los agentes** (Quirqui, Kuntur y Faustino): en el recorrido automático, al preparar los datos o en la prueba manual del PM.
- 🕐 Hay que leerlo **antes de planificar arreglos**. Todo lo que aparezca se anota acá: **no se arregla en el mismo cambio en que se encuentra**, salvo que impida seguir probando.
- 🚫 **No cubre** los pedidos nuevos ni las opiniones de producto: esas salen de la planilla de opiniones y las decide el PM. El guion de la prueba está en [guion-prueba-agentes.md](guion-prueba-agentes.md).

## Audiencia

- 👤 **El PM**, para decidir qué se arregla y cuándo.
- 🛠️ Quien programa o prueba los agentes.

## Referencias

| Documento | Para qué sirve |
|---|---|
| [guion-prueba-agentes.md](guion-prueba-agentes.md) | El guion que sigue el PM, con las funciones F01… que citan estos hallazgos |
| [decisiones.md](decisiones.md) | Las decisiones de criterio de los agentes (por ejemplo, D-15 a D-19 del control de cifras) |
| [instalar-y-operar.md](instalar-y-operar.md) | Cómo se instala y se opera el motor de los agentes |

## Cómo se usa

- 🔢 Cada hallazgo tiene un identificador **H-n** que no cambia nunca.
- 🚦 Estados: 🔴 abierto · 🟡 en discusión (hace falta una decisión del PM) · ✅ resuelto (con la fecha y la entrega).
- 📍 **Origen**: 🤖 recorrido automático, 🌱 al preparar los datos, 👤 prueba del PM.
- 🧪 Cuando se arregla, el arreglo lleva su prueba automática y acá se anota cuál es.

## Abiertos

| ID | Estado | Qué pasa | Dónde se ve | Origen | Propuesta |
|---|---|---|---|---|---|
| H-42 | 🟡 menor | **La tarjeta del depósito muestra «establecimiento (número): 142»** en vez del nombre «Planta Central» | F18 | 🤖 | Que la tarjeta busque el nombre del establecimiento en la base de desarrollo. Se entiende igual por la charla de arriba |
| H-5 | 🟡 en discusión | **Las respuestas tardan entre 10 y 150 segundos** con el modelo gratuito (`nemotron-3-ultra:free`). Las de Kuntur con varias consultas son las más lentas | todo el guion | 🤖 2026-11-26 | Probar un modelo pago para comparar tiempo y costo |
| H-6 | 🟡 mejorado, a mirar | **Se escapan palabras técnicas e inglesas.** Kuntur decía `valores_fijos`, `esta_id`, `pema_id`, `alm_reorder` y ponía palabras entre acentos graves; Quirqui usaba «mantle» y «bowl liner» | F18, F38, F41 | 🤖 2026-11-26 · 👤 2026-12-03 | ✅ 2026-12-03: el motor cambia en las respuestas y en los planes los nombres de herramientas, campos (`…_id`) e indicadores por palabras y saca los acentos graves (`sin_nombres_internos`, `planes.sin_campos_id`); las tarjetas de carga usan etiquetas en castellano; las instrucciones piden castellano. Queda abierto por si aparece otro nombre que no está en la lista |
| H-7 | 🟡 en discusión | **Quirqui contesta con conocimiento general del modelo, sin fuente**, cuando no tiene nada registrado ("Conocimiento general de chancadoras…"). Lo aclara, pero lo dice con la misma seguridad que lo registrado | F30 | 🤖 2026-11-26 | Decidir si tiene que decir "no lo tengo registrado" y ofrecer buscar en internet, o si puede usar lo general avisando |
| H-8 | 🟡 en discusión | **La empresa 191 estaba unida en AssetPlanner a la empresa 8 (CSJ-CIENAGUITA)**, con datos que no son de prueba. Con el ingreso real, Quirqui le mostraba esos equipos y esas órdenes a la empresa de prueba. La preparación de la prueba la pasó a su propia empresa, la 191, en `core.empresas.empr_id_mysql` de DEV | — | 🌱 2026-11-26 | Confirmar que nadie usaba la 191 para ver los datos de la 8. Para volver atrás: `UPDATE core.empresas SET empr_id_mysql = 8 WHERE empr_id = 191;` en la base de Tools de DEV |
| H-9 | 🟡 en discusión | **El Tablero de inicio no tiene caso de uso**, así que Quirqui no puede explicarlo (dice que no lo tiene registrado, y ya no inventa). Quedó relevado el caso `DNATO-UC-029` con su ayuda, en borrador | F08 | 🌱 2026-11-26 | Validarlo con la hoja de DocTest (`npm run hoja:validacion -- dnato`). Después se generan las ayudas y se cargan |

## Lo que no es un error (para no anotarlo de nuevo)

- 🌐 **La búsqueda en internet está apagada** en la prueba local (`AGENTE_WEB_URL` vacío). Quirqui dice que no tiene el dato.
- ⏰ **Los procesos que corren solos no están prendidos** en la prueba local: la revisión diaria de metas (`agente.coach`), las mediciones y los avisos. Necesitan la llave de máquina de la empresa, que todavía no se da de alta en local.
- 🔁 **Dnato, al entrar, manda a `traz-v3/traz-tools`**, que en esta máquina da error. Es del entorno: el guion dice qué dirección escribir.
- 🖥️ **Con el servidor chico de PHP (`php -S`) Quirqui dice «No se pudo obtener la autorización»**: ese servidor atiende un pedido por vez, y Tools le pide el permiso a Dnato en el mismo servidor, así que se queda esperando. Con Apache no pasa. Si se prueba con `php -S`, Dnato tiene que ir en otro puerto y Tools tiene que conocerlo con la variable `DNATO_OAUTH_URL`.

## Resueltos

| ID | Qué pasaba | Cómo se resolvió | Prueba |
|---|---|---|---|
| H-10 | La carga de conocimiento se cortaba entera: el modelo gratuito de vectores rechazaba un fragmento inocente de la ayuda de Almacenes («content safety screening», 422) | ✅ 2026-11-26: la carga parte el lote hasta aislar el fragmento y lo saltea con un aviso (rama `feat/AGENTE-PRUEBAS-01`) | `tests/test_ingesta_lotes.py` |
| H-11 | Lo que un experto le contaba a Faustino nunca llegaba a Quirqui: no había forma de aprobarlo (la función existía, pero nadie la llamaba) | ✅ 2026-11-26: comando del curador `python -m agente.curar listar / aprobar` | `tests/test_curar.py` |
| H-12 | 👤 **Quirqui decía «No hay órdenes de trabajo» a la minera** (F07, ronda 1). El Dnato local le pregunta a qué empresa de AssetPlanner pertenece quien entra al integrador del puerto 8290; con ese integrador apagado, el permiso salía sin empresa de AssetPlanner y Quirqui no veía nada | ✅ 2026-12-02: `levantar.sh` prende un puente liviano 8290 → 8301 (la copia de prueba) si el 8290 está libre, en vez de prender otra máquina Java. Hay que salir y volver a entrar a Tools | Manual: consulta de la empresa 191 por el 8290 |
| H-13 | 👤 **Las tablas de las respuestas se veían como texto cortado** (F05, F06): el panel no sabía armar tablas | ✅ 2026-12-02: el panel arma las tablas con barras como tabla de verdad, con su propio desplazamiento | Manual (código del panel) |
| H-14 | 👤 **Con el alta de un artículo abierta, no se podía tocar a Quirqui, y si se abría antes, explicaba el listado de atrás** (F09) | ✅ 2026-12-02: el botón y el panel van por encima de las ventanas emergentes, se puede escribir con una abierta, y el panel le manda al motor el título de la ventana (campo `ventana`, solo texto simple) | `tests/test_pantalla.py` (ventana) |
| H-15 | 👤 **F10 no se podía hacer**: el guion pedía el motivo «Incompleta» y el panel no lo ofrecía (el motor sí lo aceptaba) | ✅ 2026-12-02: botón **Incompleta** en el pulgar abajo | Manual |
| H-17 | 👤 **Con el panel abierto, al entrar a Artículos no aparecían las sugerencias** (F02, ronda 2): se buscaban solo al abrir el panel | ✅ 2026-12-02: se buscan también cada vez que cambia la pantalla con el panel abierto | Manual (código del panel) |
| H-1 | **«Feedback del agente» y «Capturar conocimiento» los veía cualquiera que tuviera a Quirqui** | ✅ 2026-12-03: los dos salieron de Tools; ahora están en la Consola de Trazalog de Dnato, que controla empresa y rol en cada pedido (plan de H-18). Prueba: `tests/test_trazalog.py` (rutas del experto y del curador) | 🌱 |
| H-3 | **Un usuario común podía leer el feedback negativo de toda la empresa** | ✅ 2026-12-03: se retiró `GET /admin/feedback`; el feedback se ve solo en la consola, con el rol Curador Trazalog. Prueba: `test_feedback_de_todas_las_empresas_solo_para_el_curador` | 🌱 |
| H-18 | 👤 **Faustino estaba planteado para el cliente** (F22, ronda 2) | ✅ 2026-12-03: Faustino, los documentos, los temas, la validación cruzada, la curaduría y el feedback están en la **Consola de Trazalog** de Dnato, para los roles Experto Trazalog y Curador Trazalog de la empresa de Trazalog ([plan](plan-faustino-consola-trazalog.md), ADR-016). Probado en navegador simulando al PM | — |
| H-22 | 👤 **Errores de la consola encontrados al probarla en el navegador** (2026-12-03): el nombre del usuario arriba decía «validacion»; con un motor viejo aparecía «Not Found»; en Documentos aparecían temas de otras industrias y después la lista quedaba vacía (los comentarios con doble barra rompían la página, que Dnato junta en una sola línea); «Subió» mostraba el usuario en vez del nombre; la curadora no veía lo que opinaron los otros expertos; Feedback mostraba asteriscos; el mensaje de «sin acceso» le pedía a un cliente elegir la empresa de Trazalog | ✅ 2026-12-03, todo arreglado y vuelto a probar en el navegador. Pruebas: `test_la_bandeja_muestra_lo_que_opinaron_otros_expertos` y las de `test_trazalog.py` | 👤 |
| H-23 | 👤 **Un pulgar abajo con su motivo quedaba como dos calificaciones** («Sin motivo» e «Incompleta») en Feedback: el permiso de Tools no trae el número de usuario y la base no reconocía que era la misma | ✅ 2026-12-03: se actualiza la calificación que ya existe. Prueba: `test_el_pulgar_abajo_y_su_motivo_son_una_sola_calificacion` | 👤 |
| H-24 | 👤 **Al tocar el pulgar abajo, los motivos quedaban debajo del borde del panel** y había que bajar a mano (lo mismo en «No lo quiero» de un plan) | ✅ 2026-12-03: el panel baja solo hasta los motivos | 👤 |
| H-4 | **Kuntur decía que no podía dar de alta depósitos, establecimientos ni valores** en la prueba local | ✅ 2026-12-03: las tres altas van por el integrador en el modo de prueba, siempre con confirmación del administrador. Probado en el navegador: establecimiento «Planta Central» y dos depósitos grabados en DEV. Prueba: `test_modo_mi_las_altas_de_configuracion_van_por_post` | 🤖 |
| H-25 | 👤 **Los agentes no recordaban la charla**: cada pregunta llegaba sola, y una respuesta corta («Sí, en Mina Angaco») perdía el hilo (F40) | ✅ 2026-12-03: se pasan las últimas 3 vueltas del mismo usuario con el mismo agente, de los últimos 30 minutos. Prueba: `test_la_segunda_pregunta_ve_la_charla_anterior` | 👤 |
| H-26 | 👤 **Kuntur perdía lo que ya había pasado**: después de cargar un establecimiento pedía su número para el depósito (F18); con «Pedir cambios» buscaba el plan en Tareas y se quedaba sin vueltas (F36); si el control de cifras frenaba la primera respuesta, la tarjeta del plan o de la carga no se mostraba aunque el texto decía «te la dejé» (F36, F40) | ✅ 2026-12-03: Kuntur recibe las cargas confirmadas del día con su resultado y los planes que esperan respuesta; las tarjetas sanas vuelven en el reintento. Pruebas: `test_kuntur_sabe_lo_que_devolvio_una_carga_confirmada`, `test_kuntur_sabe_que_planes_esperan_respuesta`, `test_si_el_reintento_pasa_la_tarjeta_de_carga_vuelve` | 👤 |
| H-31 | 👤 **Kuntur no nombraba al experto** al usar lo que contó (F59) y decía «vuestras chancadoras» | ✅ 2026-12-03: instrucciones de Quirqui y Kuntur (nombrar al experto o al documento; nunca «vuestro»). Vuelto a probar: «Según Ernesto Vidal…» | 👤 |
| H-32 | 👤 **En un ancho de celular el panel se cortaba unos píxeles a la izquierda** cuando la página tiene barra de desplazamiento (F47) | ✅ 2026-12-03: el ancho máximo es el visible | 👤 |
| H-27 | 👤 **Faustino sacó 3 frases que decían lo mismo** de una sola respuesta | ✅ 2026-12-03: regla «No se repite» en sus instrucciones. Vuelto a probar con las 3 respuestas del guion: 3 frases distintas | 👤 |
| H-29 | 👤 **La carga masiva ponía un solo tipo de artículo para todas las filas** (F41) | ✅ 2026-12-03: la carga acepta un valor distinto por fila. Vuelto a probar: EPP en tres filas, Insumo en dos. Prueba: `test_un_valor_distinto_segun_la_fila` | 👤 |
| H-30 | **Una cifra inventada podía pasar el control si en los datos había un identificador** (los números internos al azar de un plan o una carga): un «0f5a…» habilitaba un «0». Era la prueba automática que fallaba 1 de cada 13 veces, y también pasaba en uso real | ✅ 2026-12-03: el control no toma números de los identificadores (lo hace más estricto). 20 corridas seguidas sin fallas. Prueba: `test_un_identificador_no_sirve_de_fuente_para_una_cifra` | 🤖 |
| H-28 | 👤 **«Medir espesores cada 14-30 días» pasó sin fuente** (F59) | ✅ 2026-12-03, probablemente la misma causa que H-30: en ese momento había planes pendientes con sus identificadores en los datos. Con el control corregido, la frase sola se bloquea | 👤 |
| H-33 | **Kuntur contestó «problema técnico»** en el recorrido completo: el proveedor de la IA devolvió un corte pasajero (502) y el motor solo reintentaba el «demasiados pedidos» | ✅ 2026-12-03: también reintenta los cortes pasajeros (502, 503, 504). Prueba: `test_llm_reintentos.py` | 🤖 |
| H-34 | **El recorrido automático no pasaba por Faustino**: seguía usando las direcciones de antes de mudarlo a la consola de Trazalog | ✅ 2026-12-03: el recorrido entrevista al experto de Trazalog en la consola, la curadora aprueba y se controlan los permisos de la consola. Recorrido completo (bloques A, C, D, E, F, G, H, I) sin errores | 🤖 |
| H-2 | 🤖 **El control de cifras bloqueaba «completá estos cuatro campos obligatorios»** (F09): el número no salía de ningún dato | ✅ 2026-12-03, decisión tuya («solo listas»): un número igual a la cantidad de ítems de una lista, o de filas de una tabla, de la misma respuesta no se toma como inventado. Vuelto a probar en el navegador: Quirqui explica el alta con sus cuatro campos. Prueba: `test_contar_los_items_de_la_lista_que_se_muestra_no_es_inventar` | 🤖 |
| H-16 | 👤 **El experto no veía «Capturar conocimiento»**: el armado del menú de Tools perdía los hijos habilitados que venían después de uno no habilitado | ✅ 2026-12-03: **aprobado por vos** el arreglo de la rama ([análisis de impacto](analisis-impacto-menu-H16.md)) | 👤 |
| H-19 | 👤 **El orden de los temas de Faustino no se calculaba nunca** | ✅ 2026-12-03, decisión tuya (otro criterio): el orden sube con las preguntas que Quirqui y Kuntur no supieron contestar en los últimos 30 días, asignadas al tema con el que comparten más palabras (`python -m agente.agenda`, una vez por día, con el usuario curador). Contar órdenes de trabajo de todos los clientes queda descartado: necesitaba un servicio nuevo del núcleo. Vuelto a probar en el navegador: tras una pregunta sin respuesta sobre la chancadora, «Chancadoras» y «Chancado y molienda» dicen «Sube por preguntas que los agentes no supieron responder». Pendiente menor: el texto de arriba de la pantalla Temas todavía menciona el mantenimiento de los clientes | 👤 |
| H-21 | 👤 **«No se pudo guardar la meta»** (F33): el integrador de desarrollo no tenía el servicio de metas | ✅ 2026-12-03, decisión tuya («lo instalo yo»): instalado `ToolsKPIDataService.dbs` de `develop-v3.5` en el integrador de desarrollo (10.142.0.13, EI 6.5, despliegue en caliente). La versión anterior quedó guardada en el servidor, en `~/respaldo-kpi-2026-12-03/` del usuario rodolfo: para volver atrás, borrar el nuevo y copiar ese. Los indicadores siguen andando. Vuelto a probar en el navegador **sin** desvíos: Kuntur propone, «Meta cargada» y la meta aparece en el Tablero. La copia de prueba ya no necesita la línea de `.htaccess` | 👤 |
| H-20 | 👤 **A veces Kuntur contestaba «No tengo ese dato confirmado» en vez de proponer la meta** (F32) | ✅ 2026-12-03, cerrado por vos: con las instrucciones nuevas salió bien a la primera en las últimas pruebas. Si vuelve a pasar, se reabre | 👤 |
| H-35 | 👤 **Metas ocupaba mucho lugar, debajo de los gráficos, con el formulario siempre a la vista** (pedido tuyo del 2026-12-03) | ✅ 2026-12-03: panel compacto **arriba** de los indicadores, una meta por renglón corto, y el formulario aparece recién al tocar **«+»**. La ayuda del Tablero (DNATO-UC-029, validado por vos) ya lo describe así | 👤 |
| H-36 | 🤖 **Quirqui no podía repetir cifras de una respuesta suya anterior** (F07): citó «punto de pedido 100, faltan 90» de la tabla de F06 y el control lo bloqueó | ✅ 2026-12-03: lo ya dicho en la charla (que pasó el control al mostrarse) vale como fuente. Vuelto a probar en el navegador. Prueba: `test_las_cifras_de_la_charla_anterior_valen_como_fuente` | 🤖 |
| H-37 | 🤖 **Los lotes «sin vencimiento» aparecían como «fecha 3000-12-31, placeholder»** (F05) | ✅ 2026-12-03: esos lotes no le llegan a la IA. Vuelto a probar en el navegador. Prueba: `test_los_lotes_sin_vencimiento_no_llegan_a_la_ia` | 🤖 |
| H-38 | 🤖 **Las sugerencias decían «Quedan 10.0»** (F02) | ✅ 2026-12-03: «Quedan 10». Vuelto a probar en el navegador. Prueba: `test_las_sugerencias_escriben_las_cantidades_como_una_persona` | 🤖 |
| H-39 | 🤖 **Al aceptar la práctica general, la respuesta quedaba vacía** (F12): Quirqui dio frecuencias y normas de memoria y el control de cifras lo bloqueó | ✅ 2026-12-03: la cuenta sin cifras ni normas de memoria (las busca en internet con cita o remite al fabricante). Vuelto a probar en el navegador el 2026-12-04. Prueba: `test_la_practica_general_se_cuenta_sin_cifras_de_memoria` | 🤖 |
| H-40 | 🤖 **Al abrir Quirqui desde el menú «Agente Minero» y achicarlo con ⤡, el menú de la izquierda quedaba achicado** (F13/F48) | ✅ 2026-12-04: el panel recuerda cómo estaba el menú antes de agrandarse. Además el guion ya no dice «casi a todo el ancho»: agrandado llega hasta 960 píxeles (en una pantalla grande, la mitad) | 🤖 |
| H-41 | 🤖 **Destildar un sonido no se guardaba ni pasaba el ícono a 🔇** (F49), y la casilla destildada casi no se veía | ✅ 2026-12-04: Tools le aplica iCheck a todas las casillas y avisa el cambio de otra forma; el panel escucha las dos. La casilla destildada tiene borde marcado. Vuelto a probar en el navegador, también después de recargar | 🤖 |
| H-43 | 🤖 **Validación cruzada quedaba en blanco** al opinar sobre la última frase, sin decir que no queda nada (F29) | ✅ 2026-12-04: muestra «No hay nada esperando tu opinión. ¡Gracias!», el mismo cartel que al entrar sin nada | 🤖 |
| H-44 | 🤖 **En Curaduría, una frase con «Depende» decía «Revisado por el experto» y no avisaba que conviene revisarla** (F30). El motor no cambia el estado con «Depende», a propósito | ✅ 2026-12-04: si otro experto opinó dice «Con opiniones de otros expertos», y con «Depende» o «No coincido» aparece un recuadro naranja. Vuelto a probar en el navegador | 🤖 |
| H-45 | 🤖 **«visto 1 veces, en 1 empresas»** en Aprendido en los clientes (F54) | ✅ 2026-12-04: «visto una vez, en una empresa». Vuelto a probar en el navegador | 🤖 |
| H-46 | 🤖 **Quirqui le decía al operario «confianza 0.90»** al citar lo que contó el experto (F57) | ✅ 2026-12-04: al motor le llega «confianza alta/media/baja» en vez del número. Prueba automática nueva | 🤖 |

## Glosario

| Término | Qué es |
|---|---|
| **Control de cifras** | La revisión que hace el motor antes de mostrar una respuesta: todo número tiene que salir de un dato que el agente leyó. Si no, la respuesta se bloquea |
| **Curador** | La persona que aprueba lo que contaron los expertos para que pase al conocimiento compartido. En la base usa un usuario propio, porque el del motor no puede escribir ese conocimiento |
| **Modo de prueba (`mi`)** | El motor habla directo con una copia del integrador de WSO2 en esta máquina, en vez de pasar por el gateway |
| **AssetPlanner** | El sistema donde hoy viven los equipos y las órdenes de trabajo de Mantenimiento |
| **Llave de máquina** | La credencial con la que los procesos automáticos de los agentes consultan los datos de una empresa sin que haya nadie conectado |
