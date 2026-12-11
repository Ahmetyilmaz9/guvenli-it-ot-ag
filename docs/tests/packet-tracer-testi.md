# Packet Tracer anahtarlama testi

Dosya: [`packet-tracer/fabrika-topoloji.pkt`](../../packet-tracer/fabrika-topoloji.pkt) (Cisco Packet Tracer 9.0.1)

![Topoloji](../img/packet-tracer-topoloji.jpg)

## Topoloji

| Cihaz | Model | Görev |
|---|---|---|
| CORE (Multilayer Switch0) | Cisco 3560-24PS | VLAN'lar arası yönlendirme, DHCP, STP kökü, erişim listeleri |
| ACCESS1 (Switch0) | Cisco 2960-24TT | Ofis katı: PC0 (VLAN 20), PC1 (VLAN 40) |
| ACCESS2 (Switch1) | Cisco 2960-24TT | Sunucu/üretim: Server0 (VLAN 30), PC2 = PLC (VLAN 70) |

| Bağlantı | Tür |
|---|---|
| CORE Fa0/21-22 ↔ ACCESS1 Gi0/1-2 | LACP EtherChannel (Port-channel 1), 802.1Q trunk |
| CORE Gi0/1 ↔ ACCESS2 Gi0/1 | 802.1Q trunk |
| ACCESS1 Fa0/24 ↔ ACCESS2 Fa0/24 | Yedek trunk, Rapid-PVST bloklar |

Ayar dosyaları: [`CORE.txt`](../../packet-tracer/CORE.txt), [`ACCESS1.txt`](../../packet-tracer/ACCESS1.txt), [`ACCESS2.txt`](../../packet-tracer/ACCESS2.txt)

## Uygulanan özellikler

- 4 VLAN: 20 OFIS, 30 SUNUCU, 40 MISAFIR, 70 OT
- Rapid-PVST, CORE tüm VLAN'larda kök köprü (öncelik 4096); uç portlarda PortFast
- LACP EtherChannel ile çift bağlantı (bant genişliği + yedeklilik)
- CORE üzerinde SVI'lar ile VLAN'lar arası yönlendirme
- CORE üzerinde DHCP havuzları (OFIS, MISAFIR, OT); sunucu sabit IP 10.10.30.10
- Genişletilmiş erişim listeleri:
  - `OFIS_KURAL`: ofis → OT ve ofis → misafir yasak
  - `MISAFIR_KURAL`: misafir → tüm iç ağlar yasak (yalnızca DHCP serbest)

## Test sonuçları (Simple PDU / ICMP)

![PDU testi](../img/packet-tracer-pdu-testi.jpg)

| Kaynak | Hedef | Beklenen | Sonuç |
|---|---|---|---|
| PC0 (Ofis, DHCP 10.10.20.100) | Server0 (Sunucu 10.10.30.10) | Geçer | ✅ Successful |
| PC0 (Ofis) | PC2 (OT 10.10.70.100) | Engellenir | ✅ Failed |
| PC0 (Ofis) | PC1 (Misafir 10.10.40.100) | Engellenir | ✅ Failed |
| PC1 (Misafir) | Server0 (Sunucu) | Engellenir | ✅ Failed |
| PC2 (OT) | Server0 (Sunucu) | Geçer (yönlendirme çalışıyor kanıtı) | ✅ Successful |

Not: Her PDU'nun ilk gönderimi ARP çözümlemesi nedeniyle düşer; sonuçlar ikinci gönderime aittir.

Bu çalışma, sanal laboratuvardaki pfSense kurallarının (bkz. [erisim-testi.md](erisim-testi.md)) aynısını
katman 3 anahtar üzerinde erişim listeleriyle uygular: gerçek bir fabrikada bölgeler arası trafik hem
çekirdek anahtarda hem güvenlik duvarında süzülebilir.
