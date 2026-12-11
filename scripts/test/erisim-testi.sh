#!/bin/bash
# Bölgeler arası erişim testi. Kaynak makinede çalışır, sonucu Markdown tablo satırları olarak basar.
# Kullanım: curl -s http://10.0.2.2:8099/lab/erisim-testi.sh | bash -s <KAYNAK_BOLGE>
SRC="${1:-?}"
IP=$(ip -4 -br a | awk '$1!="lo"{print $3; exit}')
t() { # hedef_ad hedef_ip beklenen
  if ping -c 2 -W 1 "$2" >/dev/null 2>&1; then r="ERİŞİLDİ"; else r="ENGELLENDİ"; fi
  [ "$r" = "$3" ] && ok="✔" || ok="✘"
  echo "| $SRC ($IP) | $1 ($2) | $3 | $r | $ok |"
}
dns() {
  if getent hosts google.com >/dev/null 2>&1; then r="ERİŞİLDİ"; else r="ENGELLENDİ"; fi
  [ "$r" = "$1" ] && ok="✔" || ok="✘"
  echo "| $SRC ($IP) | İnternet DNS (google.com) | $1 | $r | $ok |"
}
echo "| Kaynak | Hedef | Beklenen | Gerçek | Sonuç |"
echo "|---|---|---|---|---|"
case "$SRC" in
  Ofis)
    t "Sunucu ağ geçidi" 10.10.30.1 ERİŞİLDİ
    t "OT ağ geçidi" 10.10.70.1 ENGELLENDİ
    t "Misafir ağ geçidi" 10.10.40.1 ENGELLENDİ
    t "İnternet" 1.1.1.1 ERİŞİLDİ
    dns ERİŞİLDİ ;;
  Misafir)
    t "Ofis ağ geçidi" 10.10.20.1 ENGELLENDİ
    t "Sunucu ağ geçidi" 10.10.30.1 ENGELLENDİ
    t "OT ağ geçidi" 10.10.70.1 ENGELLENDİ
    t "İnternet" 1.1.1.1 ERİŞİLDİ
    dns ERİŞİLDİ ;;
esac
