#!/bin/sh
# mon01 kurulumu (root olarak, Ubuntu 24.04): Docker + izleme yığını + sabit IP.
# Kullanım: DB_PAROLA=... GRAFANA_PAROLA=... sh mon-kur.sh [ip-ayarla]
#   ip-ayarla: ağı sunucu bölgesine (10.10.30.20/24, ağ geçidi 10.10.30.1, DNS 10.10.30.10) alır.
set -eu
REPO=https://github.com/Ahmetyilmaz9/guvenli-it-ot-ag.git

if [ "${1:-}" = "ip-ayarla" ]; then
  nic=$(ip -o link | awk -F': ' '$2 != "lo" {print $2; exit}')
  cat > /etc/netplan/50-sunucu.yaml <<EOF
network:
  version: 2
  ethernets:
    $nic:
      dhcp4: false
      addresses: [10.10.30.20/24]
      routes: [{to: default, via: 10.10.30.1}]
      nameservers: {addresses: [10.10.30.10, 10.10.30.1], search: [fabrika.local]}
EOF
  rm -f /etc/netplan/50-cloud-init.yaml
  chmod 600 /etc/netplan/50-sunucu.yaml
  netplan apply
  exit 0
fi

: "${DB_PAROLA:?DB_PAROLA gerekli}" "${GRAFANA_PAROLA:?GRAFANA_PAROLA gerekli}"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q docker.io docker-compose-v2 git
systemctl enable --now docker

# 2. ağ kartı varsa OT sensörü olarak IP'siz aç (Suricata dinler)
ids=${SURICATA_ARAYUZ:-enp0s8}
if ip link show "$ids" >/dev/null 2>&1; then
  printf 'network:\n  version: 2\n  ethernets:\n    %s:\n      dhcp4: false\n      dhcp6: false\n      link-local: []\n' "$ids" > /etc/netplan/60-ids.yaml
  chmod 600 /etc/netplan/60-ids.yaml
  netplan apply
fi

[ -d /opt/guvenli-it-ot-ag ] || git clone -q "$REPO" /opt/guvenli-it-ot-ag
cd /opt/guvenli-it-ot-ag/compose/izleme
umask 077
printf 'DB_PAROLA=%s\nGRAFANA_PAROLA=%s\nZABBIX_ADMIN_PAROLA=%s\n' "$DB_PAROLA" "$GRAFANA_PAROLA" "${ZABBIX_ADMIN_PAROLA:-zabbix}" > .env
docker compose --env-file .env up -d
docker compose ps
