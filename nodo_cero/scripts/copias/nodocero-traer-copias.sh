#!/usr/bin/env bash
# Nodo Cero - nc-admin trae las copias de nc-srv01 (copia 2, modelo pull) y verifica su integridad.
set -euo pipefail

ORIGEN="${ORIGEN:-hugo@10.10.20.10:/srv/copias/}"
DESTINO="${DESTINO:-/srv/copias/nc-srv01/}"
RETENCION_DIAS="${RETENCION_DIAS:-14}"

mkdir -p "$DESTINO"
rsync -a --chmod=F640 -e "ssh -o BatchMode=yes" "$ORIGEN" "$DESTINO"

cd "$DESTINO"
errores=0
for suma in *.sha256; do
  [[ -e "$suma" ]] || continue
  sha256sum --quiet -c "$suma" || { echo "ERROR de integridad: $suma"; errores=1; }
done

find "$DESTINO" -maxdepth 1 -name '*.tar.gz*' -mtime +"$RETENCION_DIAS" -delete
echo "$(date '+%F %T') copias sincronizadas en $DESTINO (errores=$errores)"
exit "$errores"
