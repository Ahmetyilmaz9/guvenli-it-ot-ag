#!/bin/sh
# Zabbix yedeğinden geri dönüş tatbikatı (mon01, root). Çalışan sisteme dokunmaz:
# yedeği geçici bir PostgreSQL konteynerine yükler ve tablo sayımlarını canlı veritabanıyla karşılaştırır.
# Kullanım: sh zabbix-geri-yukle.sh [yedek.sql.gz]   (verilmezse en yenisi)
set -eu
Y=${1:-$(ls -t /var/backups/zabbix/zabbix-*.sql.gz | head -n 1)}
echo "yedek: $Y"
bas=$(date +%s)
docker rm -f geri-pg >/dev/null 2>&1 || true
docker run -d --name geri-pg -e POSTGRES_PASSWORD=tatbikat -e POSTGRES_DB=zabbix postgres:16-alpine >/dev/null
until docker exec geri-pg pg_isready -U postgres -d zabbix >/dev/null 2>&1; do sleep 1; done
sleep 2
gunzip -c "$Y" | docker exec -i geri-pg psql -q -U postgres -d zabbix -v ON_ERROR_STOP=1 >/dev/null
sure=$(( $(date +%s) - bas ))
SQL="select 'konak', count(*) from hosts where status in (0,1) union all select 'oge', count(*) from items union all select 'tetikleyici', count(*) from triggers union all select 'olay', count(*) from events union all select 'kullanici', count(*) from users"
echo "tablo        canli   geri-yuklenen"
docker exec izleme-postgres-1 psql -U zabbix -d zabbix -At -F ' ' -c "$SQL" > /tmp/c.txt
docker exec geri-pg psql -U postgres -d zabbix -At -F ' ' -c "$SQL" > /tmp/g.txt
paste /tmp/c.txt /tmp/g.txt | awk '{printf "%-12s %-7s %s\n", $1, $2, $4}'
docker rm -f geri-pg >/dev/null
echo "geri yükleme süresi: ${sure} sn"
