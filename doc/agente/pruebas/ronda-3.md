# Prueba de los agentes · ronda 3 (no llegó a hacerse)

## Objetivo

- 📌 Es el **registro de la ronda 3** de la prueba manual de los agentes: por qué el PM no la llegó a hacer y qué la reemplazó.
- 🕐 Sirve para entender, en la ronda 4, por qué el guion cambió tanto desde la ronda 2.
- 🚫 **No cubre** el guion en sí ([guion-prueba-agentes.md](../guion-prueba-agentes.md)) ni el detalle de los errores ([hallazgos.md](../hallazgos.md)). La ronda anterior está en [ronda-2.md](ronda-2.md).

- La planilla de la ronda 3 (https://claude.ai/artifact/C3Q4WCQw9fHqZHxJ1Ptboc) quedó **sin opiniones**: se miró el 2026-12-03 y la colección `opiniones` estaba vacía.

## Qué pasó

- 🔄 Al preparar la ronda 3 (2026-12-02) apareció **H-18**: Faustino y la curaduría estaban armados para la gente del cliente, cuando el diseño dice que son de **Trazalog**. Los bloques D y E quedaron suspendidos.
- ✅ El PM aprobó el plan [plan-faustino-consola-trazalog.md](../plan-faustino-consola-trazalog.md), ADR-016, la vuelta a la consola después de ingresar y el pedido de **poder retomar una entrevista**.
- 🛠️ Se hizo la **Consola de Trazalog** en Dnato (Entrevistas, Documentos, Temas, Validación cruzada, Curaduría y Feedback) y se sacaron de Tools «Capturar conocimiento» y «Feedback del agente».
- 🧑‍💻 En lugar de la ronda 3 del PM, el 2026-12-03 **se recorrió el guion en un navegador haciendo de PM**, con la IA real, en un servidor local (`php -S 127.0.0.1:8088`), con los usuarios de prueba.

## Lo que se encontró al recorrerlo, y qué se hizo

| Dónde | Qué pasó | Qué se hizo |
|---|---|---|
| Consola, arriba | El nombre del usuario decía «validacion» | Arreglado (H-22) |
| Consola, todas | Con el motor viejo prendido aparecía «Not Found» | Mensaje claro: el motor es viejo, hay que reiniciarlo (H-22) |
| Documentos | Aparecían temas de otras industrias; después la lista quedó vacía por comentarios que rompían la página | Arreglado (H-22) |
| Documentos | «Subió» mostraba el usuario y no el nombre | Arreglado en el motor (H-22) |
| Temas | Pasar un tema al primer lugar pedía tocar ↑ muchas veces | Botón **⤒** |
| Entrevistas | Al empezar o revisar, la pantalla quedaba abajo; no había atajo para enviar | Sube sola; **Ctrl + Enter** envía |
| Curaduría | La curadora no veía lo que opinaron los otros expertos | Se muestra, con aviso si alguien dijo «Depende» o «No coincido» (H-22) |
| Curaduría | La pestaña «Aprendido en los clientes» siempre vacía en la prueba local | La preparación siembra una práctica de ejemplo |
| Feedback | Asteriscos en la respuesta; un pulgar con su motivo aparecía dos veces | Arreglado (H-22, H-23) |
| Consola, sin acceso | A un cliente le pedía «elegir la empresa de Trazalog» | Mensaje nuevo |
| Panel de Tools | Los motivos del pulgar abajo quedaban fuera de la vista | El panel baja solo (H-24) |
| Temas | El orden no se recalcula nunca con lo que pasa en los clientes | **H-19, decisión del PM** |
| Kuntur, metas | A veces bloquea la propuesta de meta | **H-20, decisión del PM**; el guion avisa que se repita |
| Tools, metas | «No se pudo guardar la meta»: DEV no tiene el servicio | **H-21**: hay que instalar el paquete en el integrador de desarrollo |

## Lo que se probó y anduvo

- 🖥️ Consola: ingreso del experto y de la curadora (vuelve sola a la consola), temas (alta, ↑, ⤒, Liberar, Archivar, ver archivados, Volver a la agenda), entrevista completa con «Seguir más tarde» y **Retomar**, ordenar en 3 frases, Está bien / No va, Cerrar, subida de Word y Excel, validación cruzada, curaduría de frases, documentos y lo aprendido en los clientes, Feedback, y los dos rechazos (experto en Curaduría, cliente en la consola).
- 🐾 Tools: menú del operario y del administrador sin las opciones viejas, **Agente Minero** abre el panel agrandado, sugerencias, Quirqui citando a **Ernesto Vidal** y las **8 horas de curado** del Word aprobado, pulgar abajo que llega a la consola, y Kuntur proponiendo la meta (a la segunda).
