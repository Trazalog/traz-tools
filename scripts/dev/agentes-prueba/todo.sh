#!/usr/bin/env bash
# Deja la prueba manual de los agentes lista en un solo paso.
#
# Se corre en: terminal local, con la conexión segura (VPN) a DEV levantada.
#
#   scripts/dev/agentes-prueba/todo.sh            trae lo nuevo, vuelve los datos al punto de partida y prende todo
#   scripts/dev/agentes-prueba/todo.sh prender    solo prende lo que falte (no toca los datos ni el código)
#   scripts/dev/agentes-prueba/todo.sh parar      apaga el motor, el integrador de prueba y el puente
#   scripts/dev/agentes-prueba/todo.sh estado     muestra qué está prendido
#
# Variables opcionales:
#   RAMA_PRUEBA       rama de Tools que se prueba (por defecto develop-v3.5)
#   PRUEBA_TOOLS_DIR  copia de prueba de Tools (por defecto, la que tiene este script)
#
# Qué hace (doc/agente/pruebas/hoja-rapida.md):
#   1. revisa Apache, la VPN y los archivos de claves;
#   2. pone la copia de prueba de Tools en origin/$RAMA_PRUEBA y trae lo nuevo de
#      la copia de Dnato con la consola (sin cambiar de rama);
#   3. corre preparar_prueba.py --borrar (datos como al empezar);
#   4. prende levantar.sh en segundo plano y espera a que el motor conteste.
#
# No toca el MI del PM (puerto 8290), ni el Dnato de siempre, ni producción.
set -euo pipefail

# La copia de prueba cambia de versión en el paso 2: este script se corre desde
# una copia temporal para no cambiarse a sí mismo mientras corre.
if [ -z "${_TODO_COPIA:-}" ]; then
    tmp=$(mktemp)
    cp "$0" "$tmp"
    _TODO_COPIA=1 _TODO_ORIGEN="${PRUEBA_TOOLS_DIR:-$(cd "$(dirname "$0")/../../.." && pwd)}" exec bash "$tmp" "$@"
fi
trap 'rm -f "$0"' EXIT

TOOLS=${_TODO_ORIGEN}
DNATO=${PRUEBA_DNATO_DIR:-$(dirname "$TOOLS")/traz-comp-dnato-faustino}
RAMA=${RAMA_PRUEBA:-develop-v3.5}
DATOS=${PRUEBA_DATOS_DIR:-$HOME/.local/share/agentes-prueba}
LOG_MOTOR=$DATOS/motor.log
URL_TOOLS=http://traz-comp.local/traz-v35/traz-tools-agentes-prueba/
URL_CONSOLA=http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/consola
URL_LOGIN=http://traz-comp.local/traz-v35/traz-comp-dnato-faustino/main/login  # la copia de Dnato de la prueba (H-74)

ok()   { echo "✅ $*"; }
mal()  { echo "❌ $*" >&2; exit 1; }
arriba() { ss -ltn 2>/dev/null | grep -q ":$1 "; }
pid_motor() { ss -ltnp 2>/dev/null | grep ':8099 ' | grep -o 'pid=[0-9]*' | head -1 | cut -d= -f2; }
motor_ok() { curl -sf -m 3 http://127.0.0.1:8099/salud >/dev/null; }

estado() {
    for x in "80:Apache" "55432:Base de agentes de prueba" "8301:Integrador de prueba" "8290:Puente o integrador para Dnato" "8099:Motor de los agentes"; do
        p=${x%%:*}; n=${x#*:}
        if arriba "$p"; then echo "✅ $n ($p)"; else echo "⚪ $n ($p): apagado"; fi
    done
    motor_ok && echo "✅ El motor contesta" || echo "⚪ El motor no contesta"
    echo "   Tools de prueba: $(git -C "$TOOLS" log --oneline -1 2>/dev/null)"
    echo "   Dnato (consola): $(git -C "$DNATO" log --oneline -1 2>/dev/null)"
}

parar_motor() {
    p=$(pid_motor)
    if [ -n "$p" ]; then
        kill "$p"
        for _ in $(seq 1 20); do arriba 8099 || break; sleep 0.5; done
        echo "Motor apagado."
    fi
}

prender() {
    mkdir -p "$DATOS"
    if motor_ok; then
        ok "El motor ya estaba prendido"
        return
    fi
    (cd "$TOOLS" && nohup scripts/dev/agentes-prueba/levantar.sh > "$LOG_MOTOR" 2>&1 &)
    echo -n "Prendiendo el integrador de prueba y el motor (hasta 2 minutos)"
    for _ in $(seq 1 80); do
        motor_ok && break
        echo -n .; sleep 2
    done
    echo
    motor_ok || mal "El motor no arrancó. Mirá $LOG_MOTOR"
    grep '^✅' "$LOG_MOTOR" || true
}

case "${1:-todo}" in
    estado) estado; exit 0 ;;
    parar)
        parar_motor
        (cd "$TOOLS" && scripts/dev/agentes-prueba/levantar.sh parar) || true
        exit 0 ;;
    prender) prender; echo; estado; exit 0 ;;
    todo) ;;
    *) mal "No conozco «$1». Usá: todo.sh [prender|parar|estado]" ;;
esac

# 1. Lo que este script no puede hacer solo
arriba 80 || mal "Apache está apagado. Prendelo con: sudo /opt/lampp/lampp startapache  (y volvé a correr este script)"
ok "Apache prendido"
timeout 4 bash -c '</dev/tcp/10.142.0.13/5432' 2>/dev/null || mal "No llego a la base de DEV (10.142.0.13). ¿Está levantada la VPN?"
ok "VPN a DEV"
[ -f "$HOME/.agentes-prueba.env" ] && [ -f "$HOME/.agente-minero.env" ] || mal "Faltan ~/.agentes-prueba.env o ~/.agente-minero.env (ver doc/agente/guion-prueba-agentes.md §9)"
[ -d "$DNATO/.git" ] || [ -f "$DNATO/.git" ] || mal "No está la copia de Dnato con la consola en $DNATO (ver doc/agente/guion-prueba-agentes.md §9, paso 3)"

# 2. Código al día. Los cambios locales sin guardar en git se conservan (checkout
#    sin --force: si chocan con lo nuevo, frena y avisa).
parar_motor
git -C "$TOOLS" fetch -q origin
# Si este script se copió suelto a la copia de prueba (antes de que su rama se
# uniera), se saca para que no frene el cambio de versión: ya corre desde la
# copia temporal.
if ! git -C "$TOOLS" ls-files --error-unmatch scripts/dev/agentes-prueba/todo.sh >/dev/null 2>&1 \
   && git -C "$TOOLS" cat-file -e "origin/$RAMA:scripts/dev/agentes-prueba/todo.sh" 2>/dev/null; then
    rm -f "$TOOLS/scripts/dev/agentes-prueba/todo.sh"
fi
git -C "$TOOLS" checkout -q -B prueba/agentes "origin/$RAMA" \
    || mal "No pude poner la copia de prueba en origin/$RAMA (¿cambios locales que chocan?). Mirá: git -C $TOOLS status"
ok "Tools de prueba en origin/$RAMA: $(git -C "$TOOLS" log --oneline -1)"
git -C "$DNATO" pull -q --ff-only \
    || mal "No pude traer lo nuevo de Dnato. Mirá: git -C $DNATO status"
ok "Dnato con la consola al día ($(git -C "$DNATO" rev-parse --abbrev-ref HEAD))"

# 3. Datos como al empezar
(cd "$TOOLS" && set -a && . "$HOME/.agente-minero.env" && . "$HOME/.agentes-prueba.env" && set +a \
    && .venv-agente/bin/python scripts/dev/agentes-prueba/preparar_prueba.py --borrar) \
    > "$DATOS/preparar.log" 2>&1 || { tail -20 "$DATOS/preparar.log" >&2; mal "Falló la preparación de los datos. Mirá $DATOS/preparar.log"; }
ok "Datos en el punto de partida"
sed -n '/Punto de partida/,$p' "$DATOS/preparar.log" | head -25

# 4. Prender todo
prender

cat <<FIN

🎉 Listo para probar.
   Tools:    $URL_TOOLS   (entrar antes por $URL_LOGIN)
   Consola:  $URL_CONSOLA
   Clave de los usuarios nuevos:  grep PRUEBA_CLAVE ~/.agentes-prueba.env
   Clave de agente.minero.test:   grep AGENTE_TEST_PASSWORD ~/.agente-minero.env
   Si ya tenías Tools abierto: salí y volvé a entrar.
FIN
