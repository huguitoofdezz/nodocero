#!/usr/bin/env bash
# Nodo Cero - Telemetria Green IT. Se ejecuta cada 5 minutos (temporizador systemd).
# Anade una fila por contenedor a telemetria.csv:
#   fecha,contenedor,estado,cpu_pct,mem_mib,carga_1min
# cpu_pct es el % de UN nucleo (100 = un nucleo completo), como lo muestra docker stats.
set -euo pipefail

CSV="${CSV:-/var/log/nodocero/telemetria.csv}"
mkdir -p "$(dirname "$CSV")"
[[ -s "$CSV" ]] || echo "fecha,contenedor,estado,cpu_pct,mem_mib,carga_1min" > "$CSV"

FECHA="$(date '+%F %T')"
CARGA="$(cut -d' ' -f1 /proc/loadavg)"

# Estadisticas de los contenedores en marcha
declare -A CPU MEM
while IFS=';' read -r nombre cpu mem; do
  CPU[$nombre]="${cpu%\%}"
  # mem viene como "123.4MiB / 3.8GiB": convertir la primera parte a MiB
  usado="${mem%% /*}"
  case "$usado" in
    *GiB) MEM[$nombre]="$(awk -v v="${usado%GiB}" 'BEGIN{printf "%.1f", v*1024}')" ;;
    *MiB) MEM[$nombre]="${usado%MiB}" ;;
    *KiB) MEM[$nombre]="$(awk -v v="${usado%KiB}" 'BEGIN{printf "%.1f", v/1024}')" ;;
    *)    MEM[$nombre]="0" ;;
  esac
done < <(docker stats --no-stream --format '{{.Name}};{{.CPUPerc}};{{.MemUsage}}')

# Una fila por contenedor (tambien los parados, con 0)
docker ps -a --filter "name=^nc-" --format '{{.Names}};{{.State}}' | while IFS=';' read -r nombre estado; do
  echo "$FECHA,$nombre,$estado,${CPU[$nombre]:-0},${MEM[$nombre]:-0},$CARGA" >> "$CSV"
done
