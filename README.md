# Üretim Tesisleri için Güvenli IT/OT Ağ Altyapısı

Orta ölçekli bir üretim tesisinin ağ ve sunucu altyapısının sanal ortamda kurulup test edildiği bitirme projesi. Ofis (IT) ağı ile üretim (OT) ağı güvenlik duvarıyla ayrılır, sistem izlenir, saldırılar tespit edilir ve yedekten geri dönüş ölçülür.

> Durum: geliştiriliyor (Aralık 2026)

## Mimari

| Bölge   | Ağ             | İçerik                          |
|---------|----------------|---------------------------------|
| WAN     | VMware NAT     | pfSense dış bacak               |
| Ofis    | 10.10.20.0/24  | Windows 11 istemci              |
| Sunucu  | 10.10.30.0/24  | Domain controller, izleme sunucusu |
| Misafir | 10.10.40.0/24  | Yalnız internet                 |
| OT      | 10.10.70.0/24  | OpenPLC + FUXA HMI              |

Anahtarlama katmanı (VLAN, trunk, STP, LACP) Packet Tracer'da, güvenlik ve sunucu katmanı VMware Workstation üzerinde kurulmuştur.

## Bileşenler

- **Güvenlik duvarı:** pfSense CE + Suricata
- **Kimlik ve dosya:** Windows Server 2025 (AD DS, DNS, DHCP, GPO, dosya sunucusu)
- **OT simülasyonu:** OpenPLC Runtime, FUXA HMI, Modbus TCP
- **İzleme:** Zabbix + Grafana, Telegram uyarıları
- **Yedekleme:** Windows Server Backup, pfSense ve veritabanı yedekleri

## Klasörler

| Klasör | İçerik |
|---|---|
| `docs/` | Senaryo, ağ planı, kural tablosu, test sonuçları, rapor |
| `packet-tracer/` | Anahtarlama katmanı `.pkt` dosyası ve çıktılar |
| `configs/pfsense/` | pfSense ayar yedeği (parolalar temizlenmiş) |
| `scripts/powershell/` | AD, kullanıcı, GPO kurulum scriptleri |
| `compose/` | Zabbix, Grafana ve OT servislerinin Docker Compose dosyaları |
| `ot/` | PLC programı ve HMI ekranı |

## Testler

Sonuçlar `docs/tests/` altında: bölgeler arası erişim testi, saldırı senaryosu (düz ağ ve segmentli ağ karşılaştırması), uyarı süreleri ve yedekten geri dönüş süresi.

> Saldırı testleri yalnızca bu izole laboratuvarda yapılmıştır.
