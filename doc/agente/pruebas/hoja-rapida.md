# Hoja rápida · Probar los agentes en tu máquina

## Objetivo

Los pasos mínimos para levantar la prueba de los agentes (Quirqui, Kuntur, Faustino) y empezar a probar, sin tener que preguntar cada vez. Es para el PM. Se lee cada vez que querés probar.
No explica qué probar ni qué tiene que aparecer: eso está en el [guion de prueba](../guion-prueba-agentes.md). Lo que se hace a mano la primera vez en una máquina nueva está en el guion, §9.

---

## 🚀 Cada vez que querés probar (3 pasos)

```mermaid
flowchart LR
  V["🔐 VPN a DEV"] --> A["🌐 Apache"] --> T["🤖 todo.sh<br/>(unos 10 minutos)"] --> P["👤 probar en<br/>el navegador"]
```

1. 🔐 **Levantá la VPN a desarrollo** (la de siempre).
2. 🌐 **En la terminal local**, prendé Apache (te pide tu contraseña). Si ya estaba prendido, no pasa nada:
   ```
   sudo /opt/lampp/lampp startapache
   ```
3. 🤖 **En la terminal local**, dejá todo listo con un solo comando:
   ```
   cd /mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba && \
     scripts/dev/agentes-prueba/todo.sh
   ```
   Hace todo solo:
   - revisa que Apache y la VPN estén;
   - trae lo último de Tools (`develop-v3.5`) y de la consola de Dnato;
   - vuelve los datos al punto de partida (las empresas, los usuarios y el conocimiento de ejemplo);
   - prende la base de agentes, el integrador de prueba y el motor, y espera a que contesten.

   Termina con **🎉 Listo para probar** y las direcciones. Si algo falla, dice qué falta y frena.
   La terminal queda libre: el motor sigue prendido de fondo.

---

## 🌐 Entrar

| Para | Dirección | Con quién |
|---|---|---|
| **Tools** (Quirqui, Kuntur) | Primero `http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/main/login`. Te lleva a una página con error («Access forbidden»): es esperable. Escribí `http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/` | Usuarios de clientes |
| **Consola de Trazalog** (Faustino, curaduría, entrevista inicial) | `http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/consola` | Ernesto o Carla |

- 🔑 **Clave** de los usuarios nuevos, **en la terminal local**: `grep PRUEBA_CLAVE ~/.agentes-prueba.env`. El administrador de la minera mantiene la suya: `grep AGENTE_TEST_PASSWORD ~/.agente-minero.env`.
- 🪟 **Dos usuarios a la vez**: uno en una ventana normal y otro en una **ventana privada** (Ctrl + Shift + N).
- 🔁 **Si ya tenías Tools abierto** antes de correr `todo.sh`: salí y volvé a entrar.

| Usuario | Quién es | Para probar |
|---|---|---|
| `agente.minero.test@trazalog.local` | Administrador de la **minera** (191) | Quirqui y Kuntur con datos |
| `operario.minero@trazalog.local` | Operario de la minera | Solo Quirqui |
| `admin.electrica@trazalog.local` | Laura, administradora de **Eléctrica del Sur** (230, empresa nueva) | La **entrevista inicial obligatoria** de Kuntur |
| `experto.trazalog@trazalog.local` | Ernesto, experto de Trazalog | Consola: entrevistas de Faustino |
| `curadora.trazalog@trazalog.local` | Carla, curadora de Trazalog | Consola: curaduría y preguntas de la entrevista inicial |

La lista completa está en el guion, §2.

## 📝 Qué probar y dónde opinar

- 📖 **Qué hacer y qué tiene que aparecer**: el [guion de prueba](../guion-prueba-agentes.md), bloque por bloque.
- ✅ **Dónde marcar lo que ves**: la [planilla de opiniones](https://claude.ai/artifact/MnrnGVZMpAzGiskEeh8eP9) en claude.ai. Lo que marcás se guarda solo.

---

## 🧰 Otros comandos

Todos **en la terminal local**, dentro de `/mnt/win/dev/git/traz-v35/traz-tools-agentes-prueba`:

| Querés | Comando |
|---|---|
| Ver qué está prendido | `scripts/dev/agentes-prueba/todo.sh estado` |
| Empezar de cero (datos como al principio y lo último del código) | `scripts/dev/agentes-prueba/todo.sh` |
| Solo volver a prender lo que se apagó, **sin tocar los datos** (por ejemplo, después de reiniciar la máquina) | `scripts/dev/agentes-prueba/todo.sh prender` |
| Apagar todo al terminar | `scripts/dev/agentes-prueba/todo.sh parar` |
| Probar otra rama de Tools en vez de `develop-v3.5` | `RAMA_PRUEBA=feat/LA-RAMA scripts/dev/agentes-prueba/todo.sh` |
| Ver qué dijo el motor (si algo anda mal) | `tail -50 ~/.local/share/agentes-prueba/motor.log` |

## 🆘 Si algo sale mal

| Pasa esto | Qué hacer |
|---|---|
| `todo.sh` dice **❌ Apache está apagado** | Paso 2 y volvé a correr `todo.sh` |
| `todo.sh` dice **❌ No llego a la base de DEV** | Levantá la VPN y volvé a correr `todo.sh` |
| `todo.sh` dice **❌ No pude poner la copia de prueba…** | Hay cambios a mano en la copia de prueba que chocan con lo nuevo. Avisame |
| Al entrar dice **«Error de inicio de sesión en BPM»** | Entrá por la dirección de esta hoja (la copia de Dnato de la prueba), no por la de tu copia principal de Dnato. Si igual pasa, avisame (H-74) |
| En el panel dice **«⚠️ No pude traer las sugerencias»**, o Quirqui no contesta | El motor está apagado (pasa siempre después de reiniciar la máquina): `todo.sh prender` y tocá **Reintentar** |
| No aparece el botón redondo de Quirqui | `todo.sh estado`. Si el motor está apagado: `todo.sh prender`. Si está prendido: salí y volvé a entrar a Tools |
| Tarda mucho en contestar | Hasta 2 minutos y medio es normal. Pasados 4, recargá la página y repetí |
| Algo no coincide con el guion | Anotalo en la planilla. Si querés repetir desde cero: `todo.sh` |

Más casos en el guion, §8.

## 🚫 Qué no toca

- Tu integrador instalado (puerto 8290), tu Dnato de siempre (`/mnt/win/dev/git/traz-comp-dnato`) ni producción.
- En DEV solo toca las empresas de prueba: la minera (191), Eléctrica del Sur y la de Trazalog. El detalle está en el guion, §9.
- Las claves quedan en `~/.agentes-prueba.env` y `~/.agente-minero.env`, fuera del repositorio.
