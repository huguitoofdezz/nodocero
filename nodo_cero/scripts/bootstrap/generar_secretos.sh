#!/usr/bin/env bash
# Nodo Cero - Crea variables/secretos.yml con contrasenas aleatorias para los servicios
# (MySQL, Nextcloud, Grafana). Se ejecuta en nc-admin. No sobrescribe un secretos.yml existente.
# Para ver una contrasena: grep grafana variables/secretos.yml
set -euo pipefail
cd "$(dirname "$0")/../.."
DEST=variables/secretos.yml
if [[ -f "$DEST" ]]; then echo "$DEST ya existe; no se modifica."; exit 0; fi
umask 077
python3 - "$DEST" <<'PY'
import re, secrets, string, sys
alfabeto = string.ascii_letters + string.digits
texto = open("variables/secretos.yml.example", encoding="utf-8").read()
texto = re.sub(r'"CAMBIAR-[^"]*"', lambda m: '"' + "".join(secrets.choice(alfabeto) for _ in range(24)) + '"', texto)
open(sys.argv[1], "w", encoding="utf-8").write(texto)
PY
chmod 600 "$DEST"
echo "Creado $DEST con contrasenas aleatorias (permisos 600, fuera de Git)."
