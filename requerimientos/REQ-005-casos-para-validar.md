# REQ-005 · Los 4 casos, explicados en criollo

Para que Rodolfo valide. Están escritos sin palabras técnicas: qué hace el súper usuario, qué
ve en pantalla y qué tiene que pasar en los casos raros.

---

## Caso 1 — Armar y mantener los planes

**¿Para qué sirve?** El súper usuario crea los planes que va a vender la plataforma (por ejemplo
"Gratis" y "Equipo"), les pone precio, cuántos usuarios permite y cuántas consultas de IA, y los
puede copiar, cambiar o dar de baja.

**Lo que hace el súper usuario:**

1. Abre **Planes** y ve una tabla: una fila por plan, con cuántos usuarios permite, cuántas
   consultas de IA trae, y si es gratuito o de prueba.
2. Toca **"＋ Nuevo plan"**, escribe el código, el nombre, el orden (dónde aparece), cuántos
   usuarios y cuántas consultas de IA, y guarda. El plan aparece en la tabla.
3. Puede **cambiar el precio** (por ejemplo a "Consultar").
4. Puede **copiar** un plan: se crea una copia igual, con otro código, y sin la marca de "plan
   base".
5. Puede **dar de baja** un plan que no usa ninguna empresa.

**Casos raros que también se prueban:**

- 🚫 **Un plan que tiene empresas no se puede dar de baja**: avisa "este plan lo usa 1 empresa,
  cambiala de plan antes".
- ⭐ **Solo puede haber un plan base**: si marca otro, el anterior deja de serlo y la pantalla
  lo avisa.
- 📅 **Un plan gratuito o de prueba puede tener vencimiento** (por ejemplo "vence a los 30 días").
  Un plan pago no puede tener vencimiento.
- 🔁 **No puede haber dos planes con el mismo código**: avisa y no lo crea.
- 🔢 **El tope de usuarios tiene que ser mayor que 0, o "ilimitado"**.
- 👤 **El administrador de una empresa no puede entrar** a esta pantalla.

**Reglas que se controlan:** solo entra el súper usuario; el código de plan es único; hay un solo
plan base; no se da de baja un plan en uso; el vencimiento es solo para gratuitos; cada cambio
queda registrado (quién y cuándo).

---

## Caso 2 — Qué trae cada plan (la matriz)

**¿Para qué sirve?** Decidir, para cada plan, qué funcionalidades incluye (equipos, órdenes de
trabajo, stock, etc.) y cuántos usuarios/consultas de IA permite, con casillas que se guardan
solas.

**Lo que hace el súper usuario:**

1. Abre **Planes** y ve una matriz: los planes en filas y las funcionalidades en columnas,
   agrupadas por área (Mantenimiento, Almacenes, Herramientas de IA…).
2. Toca una **casilla** para que un plan incluya o no una funcionalidad. Se guarda sola.
3. Cambia el **tope de usuarios** o la **cuota de IA** en la fila. Se guarda solo.

**Casos raros que también se prueban:**

- ⚠️ **Si le saca algo a un plan que tienen empresas**, primero avisa: "esto afecta a 1 empresa
  (Fulano). ¿Continuar?" Si confirma, se guarda y **se manda un correo** a los administradores de
  esa empresa.
- ↩️ **Si cancela el aviso**, no se guarda nada.
- 📉 **Si baja el tope por debajo de lo que la empresa ya usa**, avisa y lo aplica (no podrán
  invitar gente hasta bajar del tope).
- ✅ **Si agrega algo**, o cambia un plan que no tiene empresas, **no avisa** y guarda directo.
- 📧 **Si el correo no sale**, el cambio igual queda hecho y la pantalla lo avisa.
- 🚫 **Una funcionalidad sin publicar no se puede marcar** (no tiene casilla).

**Reglas que se controlan:** cada casilla/tope/cuota se guarda sola y queda registrada; recortar un
plan con empresas avisa y manda correo; cancelar no guarda nada; ampliar no avisa; si el correo
falla el cambio queda; solo se pueden marcar funcionalidades publicadas.

---

## Caso 3 — Catálogo: textos y publicar

**¿Para qué sirve?** El súper usuario administra la lista de todo lo que la plataforma sabe hacer
(las opciones del menú y las herramientas de IA): les pone los textos, el ícono y decide cuáles
están publicadas (se ven en las empresas) y cuáles no.

**Lo que hace el súper usuario:**

1. Abre **Catálogo y menú global** y ve una tabla con todas las funcionalidades: nombre, tipo, en
   qué planes está, cuánta gente las pidió ("Me interesa") y si están publicadas o no.
2. Puede **buscar** y filtrar por estado (todas, sin publicar, publicadas, despublicadas).
3. Toca una funcionalidad y abre su **ficha**: completa el nombre, el ícono, el tipo, un texto de
   presentación y una ayuda.
4. Toca **Guardar**, y después **Publicar**. Recién ahí aparece en la matriz de planes.
5. Puede **despublicar** una funcionalidad: deja de verse en el menú de todas las empresas.

**Casos raros que también se prueban:**

- 📝 **No se puede publicar si falta algún dato** (nombre, ícono, tipo, texto o ayuda): avisa.
- 🔄 **Si vuelve a publicar** algo que había despublicado, conserva los textos y los planes que
  tenía.
- 💬 **"Me interesa"** se muestra desglosado por empresa.
- 👤 **El administrador de una empresa no puede entrar** al catálogo.

**Reglas que se controlan:** solo entra el súper usuario; publicar exige todos los datos; al
publicar aparece en Planes; despublicar la saca de todas las empresas sin borrarla; volver a
publicar conserva todo; cada cambio queda registrado.

---

## Caso 4 — La estructura del menú

**¿Para qué sirve?** El súper usuario arma el orden y la forma del menú que ven las empresas en la
plataforma: qué va primero, qué va adentro de qué, y da de alta opciones nuevas.

**Lo que hace el súper usuario:**

1. Abre la pestaña **Estructura del menú** y ve un árbol: por cada área, la opción principal y sus
   opciones adentro. (El área de **Herramientas de IA** aclara que sus herramientas no entran al
   menú.)
2. **Arrastra** las opciones para reordenarlas y toca **"Guardar orden"**.
3. Toca **"＋ Nueva opción"**, completa el área, el nombre de la opción, el texto, la dirección, de
   qué opción depende, el ícono y el tipo. La opción **queda sin publicar** (no aparece en el menú
   hasta que la publique en el Catálogo).

**Casos raros que también se prueban:**

- 🚫 **Una opción no se puede mover a otra área** (de "Mantenimiento" a "Almacenes", no).
- 🔁 **No se puede repetir una opción dentro del área**: avisa.
- 🚫 **No se le puede poner un "padre" de otra área**.
- ✏️ **Se puede editar una opción ya publicada** (por ejemplo cambiar su dirección).
- 🔢 **El orden se respeta aunque haya más de 9 opciones**.

**Reglas que se controlan:** solo entra el súper usuario; la combinación área + opción no se
repite; una opción no cambia de área; el padre es de la misma área; lo nuevo queda sin publicar;
el orden guardado es el que se ve; cada cambio queda registrado.

---

## Una aclaración de entorno

Según lo que vimos en DEV (la base de prueba): el plan **Gratis** es el plan base, y hay una
empresa de prueba (MinTest) que lo tiene asignado. Eso permite probar los avisos de "esto afecta a
una empresa" de los casos 2 y 3. Más adelante (otro requerimiento) las empresas se asignan a
planes de verdad.
