#!/usr/bin/env bash
# Nodo Cero - Prueba de restauracion (fase 6 del roadmap).
# Se ejecuta en nc-admin como el usuario administrador, sin sudo:
#   1. Toma la copia mas reciente de /srv/copias/nc-srv01 y verifica su SHA256.
#   2. Extrae el volcado de MySQL y lo envia a nc-srv01.
#   3. Lo restaura en un contenedor MySQL TEMPORAL (no toca la base de datos real).
#   4. Compara tablas y usuarios de Nextcloud entre la copia restaurada y produccion.
#   5. Borra el contenedor y los ficheros temporales.
# Deja el resultado en ~/restauraciones.log (evidencia para la memoria).
set -euo pipefail

ORIGEN="${ORIGEN:-/srv/copias/nc-srv01}"
SERVIDOR="${SERVIDOR:-nc-srv01}"
IMAGEN="${IMAGEN:-mysql:8.4}"
LOG="${LOG:-$HOME/restauraciones.log}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

log() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }

COPIA="$(ls -1t "$ORIGEN"/*.tar.gz 2>/dev/null | head -n1 || true)"
[[ -n "$COPIA" ]] || { log "ERROR: no hay copias en $ORIGEN"; exit 1; }
log "INICIO prueba de restauracion con $(basename "$COPIA")"

# 1. Integridad
( cd "$ORIGEN" && sha256sum --quiet -c "$(basename "$COPIA").sha256" )
log "SHA256 correcto"

# 2. Volcado de MySQL
tar -C "$TMP" -xzf "$COPIA" ./mysql-todas.sql.gz
log "volcado extraido ($(du -h "$TMP/mysql-todas.sql.gz" | cut -f1))"
ssh "$SERVIDOR" "mkdir -p /tmp/nc-restauracion"
scp -q "$TMP/mysql-todas.sql.gz" "$SERVIDOR:/tmp/nc-restauracion/"

# 3 y 4. Restaurar en un contenedor temporal y comparar (todo en nc-srv01)
ssh "$SERVIDOR" IMAGEN="$IMAGEN" bash -s <<'REMOTO' | tee -a "$LOG"
set -euo pipefail
C=nc-restauracion
CLAVE="$(head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')"
docker rm -f "$C" >/dev/null 2>&1 || true
docker run -d --name "$C" -e MYSQL_ROOT_PASSWORD="$CLAVE" "$IMAGEN" \
  --innodb-buffer-pool-size=128M --skip-log-bin --innodb-flush-log-at-trx-commit=2 >/dev/null
trap 'docker rm -f '"$C"' >/dev/null 2>&1 || true; rm -rf /tmp/nc-restauracion' EXIT

# Esperar al servidor definitivo (el temporal del arranque no escucha por TCP)
for i in $(seq 1 120); do
  docker exec -e MYSQL_PWD="$CLAVE" "$C" mysqladmin -h 127.0.0.1 -uroot ping --silent >/dev/null 2>&1 && break
  [[ $i -eq 120 ]] && { echo "ERROR: el MySQL temporal no arranco en 10 minutos"; exit 1; }
  sleep 5
done

INICIO=$(date +%s)
# Las consultas van en la MISMA sesion que la importacion: el volcado reemplaza
# los usuarios de MySQL y la clave temporal deja de valer despues.
RESTAURADO="$( { zcat /tmp/nc-restauracion/mysql-todas.sql.gz
  echo "SELECT CONCAT('tablas=', COUNT(*)) FROM information_schema.tables WHERE table_schema='nextcloud';"
  echo "SELECT CONCAT('usuarios=', COUNT(*)) FROM nextcloud.oc_users;"
  echo "SELECT CONCAT('ficheros=', COUNT(*)) FROM nextcloud.oc_filecache;"
} | docker exec -i -e MYSQL_PWD="$CLAVE" "$C" mysql -h 127.0.0.1 -uroot -N )"
DURACION=$(( $(date +%s) - INICIO ))

PRODUCCION="$(docker exec nc-mysql sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -N -e "
  SELECT CONCAT(\"tablas=\", COUNT(*)) FROM information_schema.tables WHERE table_schema=\"nextcloud\";
  SELECT CONCAT(\"usuarios=\", COUNT(*)) FROM nextcloud.oc_users;
  SELECT CONCAT(\"ficheros=\", COUNT(*)) FROM nextcloud.oc_filecache;"')"

echo "restaurado: $(echo $RESTAURADO)  (importacion en ${DURACION} s)"
echo "produccion: $(echo $PRODUCCION)"
# Tablas y usuarios deben coincidir; ficheros puede crecer si alguien sube algo despues de la copia
if [[ "$(echo "$RESTAURADO" | grep -E 'tablas|usuarios')" == "$(echo "$PRODUCCION" | grep -E 'tablas|usuarios')" ]]; then
  echo "RESULTADO: RESTAURACION CORRECTA"
else
  echo "RESULTADO: DIFERENCIAS ENTRE LA COPIA Y PRODUCCION"; exit 1
fi
REMOTO

log "FIN prueba de restauracion"
