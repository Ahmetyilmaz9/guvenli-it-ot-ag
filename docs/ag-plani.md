# Ağ planı

## Bölgeler

| Bölge   | Ağ             | Ağ geçidi (pfSense) | Sabit adresler |
|---------|----------------|---------------------|----------------|
| Ofis    | 10.10.20.0/24  | 10.10.20.1          | –              |
| Sunucu  | 10.10.30.0/24  | 10.10.30.1          | DC 10.10.30.10, izleme 10.10.30.20 |
| Misafir | 10.10.40.0/24  | 10.10.40.1          | –              |
| OT      | 10.10.70.0/24  | 10.10.70.1          | PLC + HMI 10.10.70.10 |

DHCP: Windows Server (DC), pfSense DHCP Relay ile. Domain: `fabrika.local`.

## Güvenlik duvarı kuralları

Varsayılan: listede olmayan her şey reddedilir ve loglanır.

| # | Kaynak | Hedef | Port / servis | Karar | Gerekçe |
|---|---|---|---|---|---|
| 1 | Ofis | Sunucu | AD, DNS, SMB | İzin | Kimlik doğrulama ve dosya paylaşımı |
| 2 | Ofis | OT | Tümü | Red + log | Ofisteki zararlı yazılım üretimi etkilemesin |
| 3 | Sunucu (izleme) | OT | 502 (Modbus), 10050 | İzin | PLC değerlerini okuma, ajan |
| 4 | Sunucu (izleme) | Tümü | SNMP, 10050 | İzin | İzleme |
| 5 | Misafir | İç ağlar | Tümü | Red | Misafir izolasyonu |
| 6 | Misafir, Ofis | İnternet | HTTP/HTTPS, DNS | İzin | İnternet erişimi |
| 7 | Sunucu | pfSense arayüzü | 443 | İzin | Yönetim yalnız sunucu ağından |
| 8 | OT | pfSense | DNS 53, NTP 123 | İzin | OT internete çıkmaz; ad çözümleme ve saat yalnız pfSense'ten |
