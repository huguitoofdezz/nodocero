#!/usr/bin/env bash
# Nodo Cero - Copia de seguridad de nc-srv01 (copia 1 de la estrategia 3-2-1).
#   - Volcado completo de MySQL (mysqldump --single-transaction)
#   - Configuracion de /opt/nodocero (compose, Nginx, certificados, web)
#   - Datos de Nextcloud (volumen Docker), con modo mantenimiento durante la copia
# Genera <equipo>-<fecha>.tar.gz + .sha256 en RUTA_COPIAS y borra las de mas de RETENCION_DIAS.
set -euo pipefail

RUTA_COPIAS="${RUTA_COPIAS:-/srv/copias}"
RETENCION_DIAS="${RETENCION_DIAS:-7}"
RUTA_NODOCERO="${RUTA_NODOCERO:-/opt/nodocero}"
RUTA_LOGS="${RUTA_LOGS:-/var/log/nodocero}"
VOL_NEXTCLOUD="nodocero_nextcloud_datos"

FECHA="$(date +%Y%m%d-%H%M)"
NOMBRE="$(hostname -s)-$FECHA"
TMP="$(mktemp -d)"
LOG="$RUTA_LOGS/copias.log"
mkdir -p "$RUTA_COPIAS" "$RUTA_LOGS"

log() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }
mantenimiento() {
  docker ps --format '{{.Names}}' | grep -qx nc-nextcloud || return 0
  docker exec -u www-data nc-nextcloud php occ maintenance:mode "--$1" >/dev/null || true
}
limpiar() { mantenimiento off; rm -rf "$TMP"; }
trap limpiar EXIT

log "INICIO copia $NOMBRE"

# Esperar a que MySQL este sano (tras un arranque, el temporizador puede lanzarse pronto)
for _ in $(seq 1 36); do
  [[ "$(docker inspect -f '{{.State.Health.Status}}' nc-mysql 2>/dev/null)" == "healthy" ]] && break
  sleep 5
done

# 1. Base de datos
docker exec nc-mysql sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --single-transaction --routines --events --all-databases' \
  | gzip > "$TMP/mysql-todas.sql.gz"
log "mysqldump correcto ($(du -h "$TMP/mysql-todas.sql.gz" | cut -f1))"

# 2. Configuracion
tar -C / -czf "$TMP/config-nodocero.tar.gz" "${RUTA_NODOCERO#/}"

# 3. Datos de Nextcloud
VOL_RUTA="$(docker volume inspect -f '{{.Mountpoint}}' "$VOL_NEXTCLOUD" 2>/dev/null || true)"
if [[ -n "$VOL_RUTA" ]]; then
  mantenimiento on
  tar -C "$VOL_RUTA" -czf "$TMP/nextcloud-datos.tar.gz" .
  mantenimiento off
  log "datos de Nextcloud copiados"
else
  log "AVISO: no existe el volumen $VOL_NEXTCLOUD, se omite"
fi

# 4. Paquete final y suma de verificacion
tar -C "$TMP" -cf "$RUTA_COPIAS/$NOMBRE.tar" .
gzip -f "$RUTA_COPIAS/$NOMBRE.tar"
( cd "$RUTA_COPIAS" && sha256sum "$NOMBRE.tar.gz" > "$NOMBRE.tar.gz.sha256" )
chgrp copias "$RUTA_COPIAS/$NOMBRE".tar.gz* 2>/dev/null || true
chmod 0640 "$RUTA_COPIAS/$NOMBRE".tar.gz*

# 5. Retencion
find "$RUTA_COPIAS" -maxdepth 1 -name "$(hostname -s)-*.tar.gz*" -mtime +"$RETENCION_DIAS" -delete

log "FIN copia $NOMBRE ($(du -h "$RUTA_COPIAS/$NOMBRE.tar.gz" | cut -f1))"
