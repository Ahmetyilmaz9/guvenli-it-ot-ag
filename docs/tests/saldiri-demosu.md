# Saldırı demosu: ofisten PLC'ye yetkisiz Modbus yazma

**Soru:** Ofis ağındaki bir bilgisayar ele geçirilirse, saldırgan fabrikadaki PLC'nin güvenlik kilidini
değiştirebilir mi?

**Kurgu:** Saldırgan Kali (10.10.20.100, OFIS bölgesi), Modbus TCP ile plc01'e (10.10.70.10:502, OT bölgesi)
bağlanmaya çalışır. Saldırı betiği [`scripts/test/modbus-saldiri.py`](../../scripts/test/modbus-saldiri.py)
şunları yapar:

1. Tank güvenlik sınırını (holding register 1) 850'den 1000'e çıkarır.
2. Boşaltma vanasını kapatır (bobin 1).
3. Pompayı çalıştırır (bobin 0).

Betiğin hiçbir bağımlılığı yok, yalnız Python standart kütüphanesini kullanır. Normalde PLC, tank 850'ye
ulaşınca pompayı durdurur. Sınır 1000 olunca tank taşar.

Test 11 Aralık 2026'da yapıldı. Saatler Türkiye saatidir.

## Sonuç özeti

| Aşama | Ağ durumu | Modbus 502 | Saldırı | İzleme |
|---|---|---|---|---|
| 1 | Segmentli (proje tasarımı) | `filtered` | **Engellendi**, bağlantı zaman aşımı | pfSense kaydı: *Ofisten OT'ye erisim YASAK* |
| 2 | Düz ağ (geçici `[DEMO]` kuralı) | `open` | **Başarılı**, sınır 1000, pompa açık | Zabbix alarmı **6 saniyede** |
| 3 | Segmentli (kural kaldırıldı) | `filtered` | **Engellendi** | — |

## Aşama 1: segmentli ağ

```
## nmap
502/tcp  filtered mbap
8000/tcp filtered http-alt
8080/tcp filtered http-proxy
## modbus
ENGELLENDI: 10.10.70.10:502 bağlantısı kurulamadı (timed out)
```

pfSense güvenlik duvarı kaydında her deneme, OFIS arayüzündeki (em1) engelleme kuralına takılıyor:

```
filterlog: ...,em1,match,block,in,4,...,tcp,60,10.10.20.100,10.10.70.10,45942,502,0,S,...
```

## Aşama 2: segmentasyon olmasaydı

pfSense'e OFIS'ten OT'ye izin veren geçici bir kural eklendi
([`duz-ag-kurali.sh ac`](../../scripts/test/duz-ag-kurali.sh)). Bu, bölgelerin ayrılmadığı düz bir fabrika
ağını taklit eder.

```
## nmap
502/tcp  open  mbap
8000/tcp open  http-alt
8080/tcp open  http-proxy
## modbus
seviye=0 ust_sinir=850 pompa=0 vana=0 alarm=0 tasma=0
YAZILDI: ust_sinir=1000, vana=0, pompa=1
seviye=0 ust_sinir=1000 pompa=1 vana=0 alarm=0 tasma=0
```

Zabbix olay geçmişi ([`zabbix-durum.py`](../../scripts/test/zabbix-durum.py) çıktısı):

| Saat | Olay |
|---|---|
| 19:05:19 | Saldırı: Modbus yazma |
| 19:05:25 | **BAŞLADI** PLC güvenlik sınırı değiştirildi (olası yetkisiz Modbus yazma) |
| 19:06:10 | **BAŞLADI** Tank yüksek seviye |
| 19:06:15 | **BAŞLADI** Tank taşma seviyesinde |
| 19:06:51 | ÇÖZÜLDÜ Tank taşma seviyesinde |
| 19:07:35 | ÇÖZÜLDÜ Tank yüksek seviye |
| 19:07:44 | Müdahale: sınır 850, pompa kapalı, vana açık (`modbus-saldiri.py onar`) |
| 19:07:50 | ÇÖZÜLDÜ PLC güvenlik sınırı değiştirildi |

Tank yaklaşık 55 saniyede taştı. İzleme sistemi saldırıyı taşmadan **50 saniye önce** bildirdi. Bu, operatörün
müdahale için zamanı olduğunu gösteriyor.

## Aşama 3: kural kaldırıldı

`duz-ag-kurali.sh kapat` ile geçici kural silindi (pfSense'te etkin `[DEMO]` kuralı: 0). Saldırı yeniden
denendi:

```
502/tcp  filtered mbap
ENGELLENDI: 10.10.70.10:502 bağlantısı kurulamadı (timed out)
```

## Değerlendirme

- **Önleme:** Bölge tabanlı güvenlik duvarı kuralları, ofisten OT'ye tüm erişimi kesiyor. Modbus protokolünde
  kimlik doğrulama olmadığı için PLC'yi koruyan tek katman ağ ayrımıdır.
- **Tespit:** Ağ ayrımı aşılsa bile (yanlış kural, ele geçirilmiş mühendislik istasyonu) Zabbix güvenlik
  sınırındaki değişikliği 5 saniyelik okuma aralığıyla yakalıyor.
- **Sınır:** Zabbix yalnız *sonucu* (değişen değeri) görüyor, kimin yazdığını görmüyor. Yazma isteğini ağ
  üzerinde yakalamak için Suricata ile Modbus yazma kuralı sonraki adımdır.

## Tekrar üretme

```sh
# Kali (OFIS ağı):
sh kali-demo.sh 1-segmentli saldir
# pfSense kabuğu:
sh duz-ag-kurali.sh ac
# Kali:
sh kali-demo.sh 2-duz-ag saldir; sleep 80; sh kali-demo.sh 3-sonuc oku; sh kali-demo.sh 4-onar onar
# pfSense:
sh duz-ag-kurali.sh kapat
```
