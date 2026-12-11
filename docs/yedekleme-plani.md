# Yedekleme planı (3-2-1)

**3** kopya, **2** farklı ortam, **1** kopya tesis dışında.

| Ne | Nasıl | Sıklık | Nereye | Saklama |
|---|---|---|---|---|
| DC01 (AD, DNS, DHCP, GPO, dosya paylaşımları) | Windows Server Backup, tam yedek + sistem durumu | Her gece 23:00 | DC'deki ayrı yedek diski (E:) | 14 gün |
| Dosya paylaşımları | Gölge kopyalar (VSS) | Günde 2 kez | Aynı birim | 7 gün |
| pfSense ayarı | `config.xml` dışa aktarma (parolalar temizlenmiş kopya repoda) | Her değişiklikten sonra | Git deposu (tesis dışı) | Sınırsız (sürüm geçmişi) |
| Zabbix veritabanı | `pg_dump` (cron) | Her gece 01:00 | mon01 yerel + ana makine | 7 gün |
| Docker Compose ve scriptler | Git | Her değişiklikte | GitHub (tesis dışı) | Sınırsız |

## Hedefler

- **RTO (geri dönüş süresi):** DC için 60 dakikadan az
- **RPO (göze alınan veri kaybı):** 24 saatten az

Ölçülen değerler: [`tests/yedekten-donus.md`](tests/yedekten-donus.md).

## Tatbikat

Her ay bir kez yedekten geri dönüş denenir. Yedeği alınıp hiç geri yüklenmemiş bir sistem, yedeği olmayan sistem sayılır.
