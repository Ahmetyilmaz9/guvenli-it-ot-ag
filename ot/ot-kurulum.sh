#!/bin/bash
# OT makinesi (plc01, 10.10.70.10): OpenPLC Runtime + tank programı + HMI
# Kullanım (root): bash ot-kurulum.sh <DOSYA_SUNUCUSU_URL> <OPENPLC_WEB_PAROLASI>
set -euo pipefail
SRC="${1:-http://10.0.2.2:8099/guvenli-it-ot-ag/ot}"
OPW="${2:?OpenPLC web parolasi gerekli}"
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq git sqlite3 python3-venv python3-pip curl >/dev/null

# OpenPLC Runtime (kaynaktan; ilk kurulum ~10 dk)
if [ ! -d /opt/OpenPLC_v3 ]; then
  git clone --depth 1 https://github.com/thiagoralves/OpenPLC_v3.git /opt/OpenPLC_v3
  cd /opt/OpenPLC_v3 && ./install.sh linux
fi
cd /opt/OpenPLC_v3/webserver

# Tank programını derle ve etkin program yap
curl -fsSo st_files/tank.st "$SRC/tank.st"
echo tank.st > active_program
bash ./scripts/compile_program.sh tank.st
sqlite3 openplc.db "DELETE FROM Programs WHERE File='tank.st';
  INSERT INTO Programs (Name, Description, File, Date_upload) VALUES ('Tank dolum', 'Tank seviye sureci + guvenlik kilidi', 'tank.st', strftime('%s','now'));
  UPDATE Settings SET Value='true' WHERE Key='Start_run_mode';
  UPDATE Settings SET Value='502' WHERE Key='Modbus_port';
  UPDATE Users SET password='$OPW' WHERE username='openplc';"
systemctl restart openplc

# HMI (Flask + pymodbus), port 8000
mkdir -p /opt/hmi && cd /opt/hmi
curl -fsSo hmi.py "$SRC/hmi/hmi.py"
curl -fsSo index.html "$SRC/hmi/index.html"
[ -d venv ] || python3 -m venv venv
venv/bin/pip install -q flask "pymodbus>=3.6,<4"
cat > /etc/systemd/system/hmi.service <<'EOF'
[Unit]
Description=Tank hatti HMI
After=network-online.target openplc.service

[Service]
Environment=PLC_IP=127.0.0.1
WorkingDirectory=/opt/hmi
ExecStart=/opt/hmi/venv/bin/python hmi.py
Restart=always

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now hmi

# Saat: OT internete çıkamaz; tek kaynak pfSense'in OT ağ geçidi (kural: OT -> pfSense UDP 123)
mkdir -p /etc/systemd/timesyncd.conf.d
printf '[Time]\nNTP=10.10.70.1\nFallbackNTP=\n' > /etc/systemd/timesyncd.conf.d/fabrika.conf
systemctl restart systemd-timesyncd
sleep 5
ss -ltnp | grep -E ':502|:8080|:8000' || true
echo "OT kurulumu bitti"
