#!/usr/bin/env bash
# Nodo Cero - Copia la clave SSH del bastion a los equipos del laboratorio.
# Ejecutar en nc-admin como hugo (sin sudo). Pide la contrasena de cada equipo una vez.
set -euo pipefail

for equipo in nc-fw nc-srv01 nc-admin; do
  echo "== $equipo =="
  ssh-copy-id -o StrictHostKeyChecking=accept-new "$equipo"
done

echo
echo "Comprobacion:"
for equipo in nc-fw nc-srv01 nc-admin; do
  printf '%-10s ' "$equipo"; ssh -o BatchMode=yes "$equipo" hostname || echo "FALLO"
done
