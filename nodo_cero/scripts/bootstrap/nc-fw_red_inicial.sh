#!/usr/bin/env bash
# Nodo Cero - Configuracion de red inicial de nc-fw (fase 1).
# Configura las interfaces internas, activa el reenvio IPv4 y carga un firewall nftables
# equivalente al que despues gestionara Ansible (roles/firewall).
# Uso: sudo bash nc-fw_red_inicial.sh
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Ejecuta con sudo." >&2; exit 1; }

WAN=enp0s3; SRV=enp0s8; ADM=enp0s9; USR=enp0s10
IP_SRV01=10.10.20.10; IP_ADMIN=10.10.40.10

for i in "$WAN" "$SRV" "$ADM"; do
  ip link show "$i" >/dev/null 2>&1 || { echo "No existe la interfaz $i. Revisa los adaptadores de la VM." >&2; exit 1; }
done

# 1. Interfaces internas (se anaden solo si no estan ya)
if ! grep -q "Nodo Cero" /etc/network/interfaces; then
  cp /etc/network/interfaces /etc/network/interfaces.orig
  cat >> /etc/network/interfaces <<EOF

# --- Nodo Cero: redes internas ---
auto $SRV
iface $SRV inet static
    address 10.10.20.1/24

auto $ADM
iface $ADM inet static
    address 10.10.40.1/24

allow-hotplug $USR
iface $USR inet static
    address 10.10.10.1/24
EOF
fi
ifup "$SRV" || true
ifup "$ADM" || true

# 2. Reenvio IPv4
echo "net.ipv4.ip_forward = 1" > /etc/sysctl.d/90-nodocero-router.conf
sysctl -q --system

# 3. Firewall
cp /etc/nftables.conf /etc/nftables.conf.orig 2>/dev/null || true
cat > /etc/nftables.conf <<EOF
#!/usr/sbin/nft -f
# Nodo Cero - nc-fw (version inicial, fase 1). Ansible la sustituira en la fase 3.
flush ruleset

define WAN = "$WAN"
define SRV = "$SRV"
define ADM = "$ADM"
define USR = "$USR"

table inet filtro {
  chain input {
    type filter hook input priority filter; policy drop;
    iif lo accept
    ct state established,related accept
    ct state invalid drop
    meta l4proto { icmp, ipv6-icmp } accept
    iifname \$ADM tcp dport 22 accept
    iifname \$WAN tcp dport 22 accept comment "temporal: gestion durante la instalacion"
    ip saddr $IP_SRV01 tcp dport 9100 accept comment "Prometheus -> node_exporter"
  }
  chain forward {
    type filter hook forward priority filter; policy drop;
    ct state established,related accept
    ct state invalid drop
    ct status dnat accept
    iifname \$ADM accept
    iifname \$SRV oifname \$WAN accept
    iifname \$SRV oifname \$ADM ip saddr $IP_SRV01 ip daddr $IP_ADMIN tcp dport 9100 accept
    iifname \$USR oifname \$WAN accept
    iifname \$USR oifname \$SRV tcp dport { 8443, 8444, 8445 } accept
  }
  chain output {
    type filter hook output priority filter; policy accept;
  }
}

table ip nat {
  chain prerouting {
    type nat hook prerouting priority dstnat;
    iifname \$WAN tcp dport 2222 dnat to $IP_ADMIN:22
    iifname \$WAN tcp dport { 8443, 8444, 8445 } dnat to $IP_SRV01
  }
  chain postrouting {
    type nat hook postrouting priority srcnat;
    oifname \$WAN masquerade
  }
}
EOF
nft -c -f /etc/nftables.conf
systemctl enable --now nftables
nft -f /etc/nftables.conf

echo
echo "== Interfaces =="; ip -br a
echo "== Rutas ==";      ip route
echo "== Prueba HTTPS =="; curl -sI https://deb.debian.org | head -n 1 || echo "Sin respuesta HTTPS: revisa la red NAT"
