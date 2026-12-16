#!/usr/bin/env bash
# Nodo Cero - Matriz de pruebas del firewall (apartado 3.4 del rediseño).
# Se ejecuta en nc-admin como el usuario administrador, sin sudo:
#   bash ~/nodocero/nodo_cero/scripts/pruebas/matriz_firewall.sh
# Cada prueba indica lo que DEBERÍA pasar segun la política y lo que pasa de verdad.
# El resultado se guarda tambien en ~/pruebas_firewall.log (evidencia para la memoria).
set -uo pipefail

LOG="${LOG:-$HOME/pruebas_firewall.log}"
SRV=10.10.20.10; ADM=10.10.40.10; FW_SRV=10.10.20.1; FW_ADM=10.10.40.1
correctas=0; fallos=0

# Abre una conexión TCP con 5 s de límite: éxito = el firewall la deja pasar
tcp() { timeout 5 bash -c "</dev/tcp/$1/$2"; }
# Ejecuta la prueba desde nc-srv01 (red de servidores)
desde_srv() { ssh -o BatchMode=yes -o ConnectTimeout=5 nc-srv01 "$1"; }

prueba() {  # prueba "descripción" PERMITIDO|DENEGADO comando...
  local desc="$1" esperado="$2" real r; shift 2
  if "$@" >/dev/null 2>&1; then real=PERMITIDO; else real=DENEGADO; fi
  if [[ "$real" == "$esperado" ]]; then r=OK; correctas=$((correctas+1)); else r=FALLO; fallos=$((fallos+1)); fi
  printf '%-48s %-10s %-10s %s\n' "$desc" "$esperado" "$real" "$r" | tee -a "$LOG"
}

{ echo; echo "=== Matriz de pruebas del firewall - $(date '+%F %T') ==="
  printf '%-48s %-10s %-10s %s\n' "PRUEBA (origen -> destino)" "ESPERADO" "REAL" "RESULTADO"; } | tee -a "$LOG"

# Administracion (nc-admin, VLAN 40)
prueba "Admin -> nc-srv01 SSH (22)"                PERMITIDO tcp $SRV 22
prueba "Admin -> nc-fw SSH (22)"                   PERMITIDO tcp $FW_ADM 22
prueba "Admin -> nc-srv01 web (8443)"              PERMITIDO curl -skf -m 10 -o /dev/null https://$SRV:8443
prueba "Admin -> Internet (HTTPS)"                 PERMITIDO curl -sf -m 15 -o /dev/null https://deb.debian.org

# Servidores (nc-srv01, VLAN 20)
prueba "Servidores -> Internet (HTTPS)"            PERMITIDO desde_srv "curl -sf -m 15 -o /dev/null https://deb.debian.org"
prueba "Servidores -> nc-admin metricas (9100)"    PERMITIDO desde_srv "curl -sf -m 5 -o /dev/null http://$ADM:9100/metrics"
prueba "Servidores -> nc-fw metricas (9100)"       PERMITIDO desde_srv "curl -sf -m 5 -o /dev/null http://$FW_SRV:9100/metrics"
prueba "Servidores -> nc-admin SSH (22)"           DENEGADO  desde_srv "timeout 5 bash -c '</dev/tcp/$ADM/22'"
prueba "Servidores -> nc-fw SSH (22)"              DENEGADO  desde_srv "timeout 5 bash -c '</dev/tcp/$FW_SRV/22'"

echo "Resumen: $correctas correctas, $fallos fallos" | tee -a "$LOG"
echo "Nota: las pruebas desde la red de usuarios (VLAN 10) y desde la WAN se hacen aparte" | tee -a "$LOG"
[[ $fallos -eq 0 ]]
