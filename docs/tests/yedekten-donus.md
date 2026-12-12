# Yedekten geri dönüş tatbikatı

[Yedekleme planı](../yedekleme-plani.md) 12 Aralık 2026'da kuruldu. Ardından her sistem için yedekten geri
dönüş denendi. Her senaryoda önce bir arıza oluşturuldu, sonra yedekten geri yüklendi ve sonuç doğrulandı:
dosya özeti (SHA256), kural sayısı ya da tablo sayımı.

## Özet

| Sistem | Senaryo | Yedek kaynağı | Geri dönüş süresi | Doğrulama | Sonuç |
|---|---|---|---|---|---|
| DC01 | Kullanıcı yanlışlıkla silindi | AD Geri Dönüşüm Kutusu | **0,5–1,1 sn** | Aynı OU, aynı grup (`GG_Muhasebe`), hesap etkin | ✅ |
| DC01 | Fidye yazılımı dosyayı bozdu | Gölge kopya (VSS) | **7,4 sn** | SHA256 özeti bozulmadan önceki hâliyle aynı | ✅ |
| DC01 | Paylaşımdaki dosya silindi | Windows Server Backup (E:) | **11,4 sn** | SHA256 özeti aynı | ✅ |
| pfSense | Tüm güvenlik duvarı kuralları silindi | `config.xml` yedeği (ana makinedeki kopya) | **3 sn** | 12 kural geri geldi, yapılandırma özeti yedekle aynı | ✅ |
| mon01 | Zabbix veritabanı kaybı | `pg_dump` yedeği | **34 sn** | 55 konak, 18 438 öğe, 6 913 tetikleyici; canlı veritabanıyla birebir | ✅ |

## Kurulan yedekleme

| Ne | Betik | Zamanlama | Hedef |
|---|---|---|---|
| DC01 tam yedek (BMR + sistem durumu) | [`scripts/powershell/07-yedekleme.ps1`](../../scripts/powershell/07-yedekleme.ps1) | Her gece 23:00 | Ayrı yedek diski E: |
| Gölge kopyalar | aynı betik | 07:00 ve 12:00 | C: (en fazla %10) |
| AD Geri Dönüşüm Kutusu | aynı betik | sürekli | AD |
| Zabbix veritabanı | [`scripts/yedek/zabbix-yedek.sh`](../../scripts/yedek/zabbix-yedek.sh) | Her gece 01:00 (cron) | mon01 `/var/backups/zabbix` + ana makine |
| pfSense yapılandırması | [`scripts/yedek/pfsense-yedek.sh`](../../scripts/yedek/pfsense-yedek.sh) | Her kural değişikliğinden sonra | Ana makine; pfSense ayrıca son 30 sürümü kendisi saklar |

Alınan ilk tam DC yedeği **13 dakika** sürdü. C: biriminde 24,6 GB dolu alan vardı.

## Ayrıntılar

### DC01 ([`scripts/test/dc-geri-yukle.ps1`](../../scripts/test/dc-geri-yukle.ps1))

```
## 1) Silinen kullanıcı: ekaya
   önce: gruplar=GG_Muhasebe
   silindi: True
   geri geldi: CN=Elif Kaya,OU=Muhasebe,OU=Kullanicilar,OU=Fabrika,DC=fabrika,DC=local
   sonra: gruplar=GG_Muhasebe, etkin=True  süre: 0.5 sn  sonuç: BAŞARILI
## 2) Fidye yazılımı: dosya içeriği bozuldu
   bozuk özet: DF26C5D2205821E3
   kaynak gölge kopya: 12/12/2026 17:01:48  süre: 7.4 sn  sonuç: BAŞARILI (özet aynı)
## 3) Silinen dosya: Windows Server Backup
   silindi: True
   kaynak yedek: 12/12/2026 16:47:05  süre: 11.4 sn  sonuç: BAŞARILI (özet aynı)
```

### pfSense

```
## 1) yedek al
pfsense-config-...xml sha256=11968b986f6a88a3 kural=10
LAB kurali (once): 12
## 2) felaket: tum [LAB] kurallari silindi
LAB kurali (felaket sonrasi): 0
## 3) yedekten geri yukle
LAB kurali (geri yukleme sonrasi): 12
config ozeti: yedek=11968b986f6a88a3 canli=11968b986f6a88a3
geri yukleme suresi: 3 sn
```

Yedek ana makineden indirilip `/cf/conf/config.xml` üzerine yazıldı ve kurallar yeniden yüklendi. Bu, web
arayüzündeki *Diagnostics → Backup & Restore* işleminin komut satırı karşılığıdır.

### Zabbix ([`scripts/test/zabbix-geri-yukle.sh`](../../scripts/test/zabbix-geri-yukle.sh))

Yedek, çalışan sisteme dokunmadan geçici bir PostgreSQL konteynerine yüklendi:

```
tablo        canli   geri-yuklenen
konak        55      55
oge          18438   18438
tetikleyici  6913    6913
olay         19      19
kullanici    2       2
geri yükleme süresi: 34 sn
```

## Tatbikatta öğrenilenler

- **Gölge kopyalar dayanıklı değil.** Yedekten önce alınan C: gölge kopyası, 13 dakikalık tam yedek sırasında
  kayboldu. Yoğun yazma altında %10'luk alan doldu ve Windows eski kopyayı sildi. Gölge kopyalar yalnız "son
  birkaç saatin" hızlı geri dönüşü içindir; asıl koruma E: diskindeki yedektir. Gerçek ortamda gölge kopya
  alanı ayrı bir birime alınmalı ve büyütülmelidir.
- **Betik güvenliği.** Gölge kopya bulunamadığında betiğin durması gerekirken yanlış hedefe bağlantı
  oluşturduğu görüldü. Betiğe denetim eklendi ve tatbikat baştan tekrarlandı.
- **AD Geri Dönüşüm Kutusu**, silinen kullanıcıyı parolası ve grup üyelikleriyle geri getiriyor; DC'yi yedekten
  döndürmeye gerek kalmıyor. Özellik orman düzeyinde ve geri alınamaz biçimde açılır.

## Ölçülmeyen: tüm DC'nin çıplak donanımdan geri kurulması

Hedef RTO 60 dakikadır. DC'nin sıfırdan, BMR yedeğinden kurulması (Windows kurulum medyasıyla *System Image
Recovery*) bu tatbikatta denenmedi. Bu işlem DC'yi kapatmayı ve diskini silmeyi gerektirir. Tam yedeğin
13 dakika sürmesi, geri yüklemenin de aynı büyüklükte olacağını düşündürüyor; ama bu ölçülmüş bir değer
değildir. Bir sonraki aylık tatbikatta ayrı bir kopya VM üzerinde denenmelidir.

**RPO:** DC için en fazla 24 saat (gece yedeği). Paylaşımlardaki dosyalar için gölge kopyalarla birkaç saate
iner. Zabbix için 24 saat. pfSense için sıfır, çünkü yedek her değişiklikten sonra alınır.
