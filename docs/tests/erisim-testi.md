# Bölgeler arası erişim testi

Tarih: 2026-12-11. Araç: `scripts/test/erisim-testi.sh` (Kali, önce ofis sonra misafir bölgesine bağlanarak). Yöntem: hedefe 2 ICMP paketi, DNS için google.com çözümlemesi.

## Ofis bölgesinden

| Kaynak | Hedef | Beklenen | Gerçek | Sonuç |
|---|---|---|---|---|
| Ofis (10.10.20.100/24) | Sunucu ağ geçidi (10.10.30.1) | ERİŞİLDİ | ERİŞİLDİ | ✔ |
| Ofis (10.10.20.100/24) | OT ağ geçidi (10.10.70.1) | ENGELLENDİ | ENGELLENDİ | ✔ |
| Ofis (10.10.20.100/24) | Misafir ağ geçidi (10.10.40.1) | ENGELLENDİ | ENGELLENDİ | ✔ |
| Ofis (10.10.20.100/24) | İnternet (1.1.1.1) | ERİŞİLDİ | ERİŞİLDİ | ✔ |
| Ofis (10.10.20.100/24) | İnternet DNS (google.com) | ERİŞİLDİ | ERİŞİLDİ | ✔ |

## Misafir bölgesinden

| Kaynak | Hedef | Beklenen | Gerçek | Sonuç |
|---|---|---|---|---|
| Misafir (10.10.40.100/24) | Ofis ağ geçidi (10.10.20.1) | ENGELLENDİ | ENGELLENDİ | ✔ |
| Misafir (10.10.40.100/24) | Sunucu ağ geçidi (10.10.30.1) | ENGELLENDİ | ENGELLENDİ | ✔ |
| Misafir (10.10.40.100/24) | OT ağ geçidi (10.10.70.1) | ENGELLENDİ | ENGELLENDİ | ✔ |
| Misafir (10.10.40.100/24) | İnternet (1.1.1.1) | ERİŞİLDİ | ERİŞİLDİ | ✔ |
| Misafir (10.10.40.100/24) | İnternet DNS (google.com) | ERİŞİLDİ | ERİŞİLDİ | ✔ |

Sonuç: 10/10 test beklendiği gibi. Ofisten OT'ye ve misafir bölgesinden tüm iç ağlara erişim engelli; engellenen denemeler pfSense'te loglanıyor.
