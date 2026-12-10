#!/usr/bin/env bash
# Nodo Cero - Green IT: para o arranca los contenedores no criticos (Tarea 13).
# Uso: nodocero-green.sh parar|arrancar|estado
# La lista de contenedores esta en /etc/nodocero/no_criticos.conf (uno por linea).
set -euo pipefail

CONF="${CONF:-/etc/nodocero/no_criticos.conf}"
EVENTOS="${EVENTOS:-/var/log/nodocero/green_eventos.csv}"
mapfile -t CONTENEDORES < <(grep -Ev '^\s*(#|$)' "$CONF")

mkdir -p "$(dirname "$EVENTOS")"
[[ -s "$EVENTOS" ]] || echo "fecha,accion,contenedor,resultado" > "$EVENTOS"

registrar() { echo "$(date '+%F %T'),$1,$2,$3" >> "$EVENTOS"; }

case "${1:-}" in
  parar|arrancar)
    accion="$1"
    for c in "${CONTENEDORES[@]}"; do
      if [[ "$accion" == parar ]]; then docker stop "$c" >/dev/null 2>&1 && r=ok || r=error
      else docker start "$c" >/dev/null 2>&1 && r=ok || r=error; fi
      registrar "$accion" "$c" "$r"
      echo "$accion $c: $r"
    done
    ;;
  estado)
    for c in "${CONTENEDORES[@]}"; do
      printf '%-15s %s\n' "$c" "$(docker inspect -f '{{.State.Status}}' "$c" 2>/dev/null || echo no-existe)"
    done
    ;;
  *) echo "Uso: $0 parar|arrancar|estado" >&2; exit 2 ;;
esac
