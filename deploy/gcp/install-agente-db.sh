#!/bin/bash
# install-agente-db.sh
# Instala la base del motor de los agentes (Quirqui, Kuntur, Faustino) en una
# VM Rocky Linux 9 del MCP (ADR-A14): PostgreSQL 16 + pgvector, base
# agente_minero con los scripts db/agente/001..NNN, los usuarios agente_orq y
# agente_cur, y las dos pruebas de la base.
#
# Escucha SOLO en localhost: el motor corre en la misma VM. No abre puertos.
#
# Las contraseñas de los dos usuarios se piden por teclado (no quedan en el
# historial ni en el repo). Guardarlas en el gestor de contraseñas: van en
# /etc/trazalog/agente.env (AGENTE_DB_PASSWORD y AGENTE_DB_CURADOR_PASSWORD).
#
# Se puede correr dos veces: lo que ya está, lo saltea. Si la base ya existe
# NO vuelve a aplicar los scripts (para eso, aplicarlos a mano uno por uno).
#
# PRE:  el repo traz-tools clonado (por defecto /opt/trazalog/traz-tools).
# USO:  sudo bash deploy/gcp/install-agente-db.sh [ruta-del-repo]
# Doc:  doc/despliegue/despliegue-v3.5-agentes-demo-prod.md, paso 5.2.

set -euo pipefail

REPO="${1:-/opt/trazalog/traz-tools}"
PGVER=16
PGBIN="/usr/pgsql-$PGVER/bin"
PGDATA="/var/lib/pgsql/$PGVER/data"
DB=agente_minero

log() { echo "[install-agente-db] $*"; }
die() { echo "[ERROR] $*" >&2; exit 1; }
psql_pg() { sudo -u postgres "$PGBIN/psql" -X -v ON_ERROR_STOP=1 "$@"; }

[ "$(id -u)" -eq 0 ] || die "Correr con sudo"
[ -d "$REPO/db/agente" ] || die "No encuentro $REPO/db/agente — pasar la ruta del repo como primer argumento"
grep -q 'release 9' /etc/redhat-release 2>/dev/null || die "Pensado para Rocky Linux 9 (este servidor: $(cat /etc/redhat-release 2>/dev/null))"

# ── Que no haya otro PostgreSQL escuchando en 5432 ────────────────
if ss -ltn | grep -q ':5432 ' && ! systemctl is-active -q "postgresql-$PGVER"; then
  die "Ya hay algo escuchando en el puerto 5432 que no es postgresql-$PGVER. Parar y consultar antes de seguir."
fi

# ── Paquetes ──────────────────────────────────────────────────────
if ! rpm -q pgdg-redhat-repo >/dev/null 2>&1; then
  log "Agregando el repositorio oficial de PostgreSQL..."
  dnf install -y "https://download.postgresql.org/pub/repos/yum/reporpms/EL-9-x86_64/pgdg-redhat-repo-latest.noarch.rpm"
fi
dnf -qy module disable postgresql >/dev/null 2>&1 || true
log "Instalando PostgreSQL $PGVER y pgvector..."
# contrib trae pgcrypto, que pide 001-extensiones.sql
dnf install -y "postgresql$PGVER-server" "postgresql$PGVER-contrib" "pgvector_$PGVER"

# ── Inicializar y arrancar ────────────────────────────────────────
if [ ! -f "$PGDATA/PG_VERSION" ]; then
  log "Inicializando el cluster en $PGDATA..."
  "$PGBIN/postgresql-$PGVER-setup" initdb
fi
# Solo localhost (es el valor de fábrica; se deja explícito)
if ! grep -qE "^listen_addresses *= *'localhost'" "$PGDATA/postgresql.conf"; then
  echo "listen_addresses = 'localhost'" >> "$PGDATA/postgresql.conf"
fi
systemctl enable --now "postgresql-$PGVER"

psql_pg -tAc "SELECT 1 FROM pg_available_extensions WHERE name = 'vector'" | grep -q 1 \
  || die "pgvector no quedó disponible (paquete pgvector_$PGVER)"
log "pgvector disponible"

# ── Base y scripts ────────────────────────────────────────────────
if psql_pg -tAc "SELECT 1 FROM pg_database WHERE datname = '$DB'" | grep -q 1; then
  log "AVISO: la base $DB ya existe — NO se vuelven a aplicar los scripts"
else
  psql_pg -c "CREATE DATABASE $DB"
  log "Aplicando db/agente en orden..."
  for f in $(ls "$REPO"/db/agente/[0-9]*.sql | grep -v rollback | sort); do
    log "  $(basename "$f")"
    psql_pg -q -d "$DB" -f "$f" >/dev/null || die "Paró en $(basename "$f"). La base quedó a medias: ver el error, y para empezar de cero: DROP DATABASE $DB"
  done
  log "Scripts aplicados hasta $(ls "$REPO"/db/agente/[0-9]*.sql | grep -v rollback | sort | tail -1 | xargs basename)"
fi

# ── Usuarios (nunca superusuario: se saltearía el aislamiento entre empresas) ──
crear_usuario() {  # $1 usuario  $2 rol
  if psql_pg -tAc "SELECT 1 FROM pg_roles WHERE rolname = '$1'" | grep -q 1; then
    log "El usuario $1 ya existe — no se cambia su contraseña"
    return
  fi
  local p1 p2
  read -rsp "Contraseña para $1: " p1; echo
  read -rsp "Repetirla: " p2; echo
  [ -n "$p1" ] && [ "$p1" = "$p2" ] || die "Las contraseñas de $1 no coinciden o están vacías"
  # La contraseña viaja por el entorno, no en la línea de comandos. El SQL va por la
  # entrada estándar porque psql no reemplaza variables en lo que recibe con -c.
  AGENTE_PW="$p1" sudo --preserve-env=AGENTE_PW -u postgres "$PGBIN/psql" -X -q -1 \
    -v ON_ERROR_STOP=1 -d "$DB" -v rol="$2" -v usr="$1" <<'SQL'
\getenv pw AGENTE_PW
CREATE ROLE :"usr" LOGIN PASSWORD :'pw';
GRANT :"rol" TO :"usr";
SQL
  log "Usuario $1 creado (rol $2)"
}
crear_usuario agente_orq agente_app
crear_usuario agente_cur agente_curador

# ── Acceso con contraseña desde la misma VM ───────────────────────
LINEA="host    $DB    agente_orq,agente_cur    127.0.0.1/32    scram-sha-256"
if ! grep -qF "$LINEA" "$PGDATA/pg_hba.conf"; then
  cp -p "$PGDATA/pg_hba.conf" "$PGDATA/pg_hba.conf.antes-agente"
  # Va ANTES de las líneas existentes: pg_hba usa la primera que coincide
  sed -i "0,/^\(local\|host\)/s##$LINEA\n&#" "$PGDATA/pg_hba.conf"
  systemctl reload "postgresql-$PGVER"
  log "pg_hba.conf: agregado el acceso de agente_orq y agente_cur (copia en pg_hba.conf.antes-agente)"
fi

# ── Pruebas de la base ────────────────────────────────────────────
# Como postgres: la de estructura lee el catálogo entero y la de aislamiento crea
# particiones de prueba, y ella misma pasa a agente_app (SET ROLE) para sus controles.
log "Corriendo las pruebas de la base..."
for t in test-estructura test-aislamiento; do
  SALIDA=$(psql_pg -d "$DB" -f "$REPO/db/agente/tests/$t.sql" 2>&1) \
    || { echo "$SALIDA" | grep -E "FALLA|ERROR"; die "Falló $t.sql"; }
  log "  $t ok"
done

log ""
log "=== install-agente-db.sh COMPLETADO ==="
log "Base $DB lista en 127.0.0.1:5432. Siguiente: el motor (paso 5.2.5 del procedimiento)."
