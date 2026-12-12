# Üretim Tesisleri için Güvenli IT/OT Ağ Altyapısı

Orta ölçekli bir üretim tesisinin ağ ve sunucu altyapısının sanal ortamda kurulup test edildiği bitirme projesi. Ofis (IT) ağı ile üretim (OT) ağı güvenlik duvarıyla ayrılır, sistem izlenir, saldırılar tespit edilir ve yedekten geri dönüş ölçülür.

> Durum: geliştiriliyor (Aralık 2026)

## Rapor ve sunum

- [Bitirme raporu](https://claude.ai/artifact/RHfbwYMdDKTXXUDXDL52eF): özet, arka plan, risk analizi, tasarım, uygulama, test sonuçları, değerlendirme
- [Sunum](https://claude.ai/artifact/TAGei79YrPB3m69tKtpMG6): 14 slayt, konuşmacı notlarıyla

## Mimari

| Bölge   | Ağ             | İçerik                          |
|---------|----------------|---------------------------------|
| WAN     | VirtualBox NAT | pfSense dış bacak               |
| Ofis    | 10.10.20.0/24  | Windows 11 istemci              |
| Sunucu  | 10.10.30.0/24  | Domain controller, izleme sunucusu |
| Misafir | 10.10.40.0/24  | Yalnız internet                 |
| OT      | 10.10.70.0/24  | OpenPLC + Flask HMI (Modbus TCP) |

```mermaid
flowchart TB
    NET((İnternet)) --- FW[pfSense<br/>WAN: VirtualBox NAT]
    FW -- "OFIS 10.10.20.0/24" --- PC[Windows 11 istemci]
    FW -- "SUNUCU 10.10.30.0/24" --- DC[DC01 - AD, DNS, DHCP, GPO, dosya]
    FW -- "SUNUCU" --- MON[MON01 - Zabbix + Grafana + Suricata]
    FW -- "MISAFIR 10.10.40.0/24" --- GUEST[Misafir cihazlar]
    FW -- "OT 10.10.70.0/24" --- PLC[PLC01 - OpenPLC + HMI]
    MON -. "SPAN: IP'siz dinleme" .- PLC
    PC -. "engelli" .-x PLC
    GUEST -. "engelli" .-x DC
```

Saldırı senaryosu sonuçları: [docs/tests/saldiri-demosu.md](docs/tests/saldiri-demosu.md). Kural özeti: ofis yalnızca sunucu bölgesine ve internete çıkar; misafir yalnızca internete çıkar; OT'ye ofisten ve misafirden erişim kapalıdır (ayrıntı: [docs/tests/erisim-testi.md](docs/tests/erisim-testi.md)).

Anahtarlama katmanı (VLAN, trunk, STP, LACP, ACL) Packet Tracer'da ([test sonuçları](docs/tests/packet-tracer-testi.md)), güvenlik ve sunucu katmanı VirtualBox üzerinde kurulmuştur.

## Yönetim arayüzleri (ana makineden)

| Arayüz | Adres | Not |
|---|---|---|
| Grafana panosu | http://127.0.0.1:3000 | "Fabrika IT/OT İzleme" panosu |
| Zabbix | http://127.0.0.1:8080 | |
| pfSense | https://127.0.0.1:8443 | |

VirtualBox port yönlendirmesi pfSense WAN'ına gelir. pfSense yalnız ana makineden (10.0.2.2) gelen istekleri
mon01'e iletir ([`configs/pfsense/yonetim-erisimi.php`](configs/pfsense/yonetim-erisimi.php)). OT'deki HMI
bilerek dışarı açılmaz.

## Bileşenler

- **Güvenlik duvarı:** pfSense CE (bölge tabanlı kurallar)
- **OT saldırı tespiti:** Suricata 7, OT ağını IP'siz kartla pasif dinler; özel Modbus yazma kuralları, alarmlar Zabbix'e
- **Kimlik ve dosya:** Windows Server 2025 (AD DS, DNS, DHCP, GPO, dosya sunucusu)
- **OT simülasyonu:** OpenPLC Runtime (tank seviye kontrolü), Python/Flask HMI, Modbus TCP
- **İzleme:** Zabbix 7 (ICMP, Modbus ile süreç verisi, IDS alarmları) + Grafana panosu
- **Yedekleme:** Windows Server Backup, pfSense ve veritabanı yedekleri

## Klasörler

| Klasör | İçerik |
|---|---|
| `docs/` | Senaryo, ağ planı, kural tablosu, test sonuçları, rapor |
| `packet-tracer/` | Anahtarlama katmanı `.pkt` dosyası ve çıktılar |
| `configs/pfsense/` | pfSense ayar yedeği (parolalar temizlenmiş) |
| `scripts/powershell/` | AD, kullanıcı, GPO kurulum scriptleri |
| `scripts/lab/` | Sanal makinelere betikleri uygulayan yardımcılar |
| `scripts/test/` | Erişim testi betikleri |
| `compose/` | Zabbix, Grafana ve OT servislerinin Docker Compose dosyaları |
| `ot/` | PLC programı ve HMI ekranı |

## Testler

Sonuçlar `docs/tests/` altında: bölgeler arası erişim testi, saldırı senaryosu (düz ağ ve segmentli ağ karşılaştırması), uyarı süreleri ve yedekten geri dönüş süresi ([yedekten-donus.md](docs/tests/yedekten-donus.md)).

> Saldırı testleri yalnızca bu izole laboratuvarda yapılmıştır.
