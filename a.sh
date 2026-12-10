#!/usr/bin/env bash
# Nodo Cero - Prepara nc-admin como nodo de control de Ansible (sustituye a preparar_entorno_ansible.sh).
# Uso: sudo bash preparar_bastion.sh  (o desde la consola del instalador: chroot /target bash /root/a.sh)
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo." >&2; exit 1; }
USUARIO="${SUDO_USER:-hugo}"
CASA="$(getent passwd "$USUARIO" | cut -d: -f6)"
REPO="https://github.com/huguitoofdezz/nodocero.git"

apt-get update
apt-get install -y ansible git openssh-client python3

# Nombres de los equipos del laboratorio
if ! grep -q "nodocero" /etc/hosts; then
  cat >> /etc/hosts <<'EOF'
# nodocero
10.10.40.1   nc-fw
10.10.40.10  nc-admin
10.10.20.10  nc-srv01
EOF
fi

# Clave SSH del administrador
if [[ ! -f "$CASA/.ssh/id_ed25519" ]]; then
  runuser -u "$USUARIO" -- mkdir -p "$CASA/.ssh"
  runuser -u "$USUARIO" -- ssh-keygen -t ed25519 -N "" -C "$USUARIO@nc-admin" -f "$CASA/.ssh/id_ed25519"
fi

# Repositorio
if [[ ! -d "$CASA/nodocero/.git" ]]; then
  runuser -u "$USUARIO" -- git clone "$REPO" "$CASA/nodocero"
else
  runuser -u "$USUARIO" -- git -C "$CASA/nodocero" pull --ff-only
fi

ansible --version | head -n 1
echo "Bastion preparado. Siguiente paso: bash $CASA/nodocero/nodo_cero/scripts/bootstrap/repartir_claves.sh"
