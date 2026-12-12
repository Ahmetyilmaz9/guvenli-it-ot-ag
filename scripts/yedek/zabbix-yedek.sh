#!/bin/sh
# mon01: Zabbix veritabanı yedeği (root, cron her gece 01:00). 7 günden eski yedekler silinir.
# İsteğe bağlı ikinci kopya: KOPYA_URL=http://<sunucu>/in sh zabbix-yedek.sh  (HTTP PUT ile gönderir)
# Kurulum: sh zabbix-yedek.sh kur   -> /etc/cron.d/zabbix-yedek
set -eu
if [ "${1:-}" = "kur" ]; then
  echo "0 1 * * * root $(readlink -f "$0") >> /var/log/zabbix-yedek.log 2>&1" > /etc/cron.d/zabbix-yedek
  echo "cron kuruldu: her gece 01:00"; exit 0
fi
H=/var/backups/zabbix
mkdir -p "$H"; chmod 700 "$H"
D="$H/zabbix-$(date +%F-%H%M).sql.gz"
docker exec izleme-postgres-1 pg_dump -U zabbix -d zabbix --no-owner --no-privileges | gzip > "$D"
find "$H" -name 'zabbix-*.sql.gz' -mtime +7 -delete
echo "$(date '+%F %T') yedek: $D $(du -h "$D" | cut -f1) sha256=$(sha256sum "$D" | cut -c1-16)"
if [ -n "${KOPYA_URL:-}" ]; then curl -fsS -T "$D" "$KOPYA_URL/$(basename "$D")" && echo "ikinci kopya gönderildi"; fi
