#!/usr/bin/env bash
# Nodo Cero - Copia la clave SSH del bastion a los equipos del laboratorio.
# Ejecutar en nc-admin como hugo (sin sudo). Pide la contrasena de cada equipo una vez.
set -euo pipefail

# Nombres de los equipos para SSH (no necesita sudo)
mkdir -p ~/.ssh && chmod 700 ~/.ssh
if ! grep -q "Host nc-srv01" ~/.ssh/config 2>/dev/null; then
  cat >> ~/.ssh/config <<'CFG'
# Nodo Cero
Host nc-fw
    HostName 10.10.40.1
Host nc-admin
    HostName 10.10.40.10
Host nc-srv01
    HostName 10.10.20.10
CFG
  chmod 600 ~/.ssh/config
fi

for equipo in nc-fw nc-srv01 nc-admin; do
  echo "== $equipo =="
  ssh-copy-id -o StrictHostKeyChecking=accept-new "$equipo"
done

echo
echo "Comprobacion:"
for equipo in nc-fw nc-srv01 nc-admin; do
  printf '%-10s ' "$equipo"; ssh -o BatchMode=yes "$equipo" hostname || echo "FALLO"
done
