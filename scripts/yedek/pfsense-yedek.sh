#!/bin/sh
# pfSense: config.xml yedeğini ikinci bir ortama gönder (her kural değişikliğinden sonra).
# pfSense ayrıca son 30 sürümü /cf/conf/backup/ altında kendisi saklar.
# Kullanım: KOPYA_URL=http://<sunucu>/in sh pfsense-yedek.sh
set -eu
Y="pfsense-config-$(date +%Y%m%d-%H%M).xml"
cp /cf/conf/config.xml "/tmp/$Y"
echo "$Y sha256=$(sha256 -q "/tmp/$Y" | cut -c1-16) kural=$(grep -c '<rule>' "/tmp/$Y")"
[ -n "${KOPYA_URL:-}" ] && curl -fsS -T "/tmp/$Y" "$KOPYA_URL/$Y" && echo "gönderildi"
rm -f "/tmp/$Y"
