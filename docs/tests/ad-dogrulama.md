# Active Directory kurulum doğrulaması

DC01 (Windows Server 2025, 10.10.30.10) üzerinde `scripts/powershell/01-05` betikleri
[`scripts/lab/dc-kur.ps1`](../../scripts/lab/dc-kur.ps1) ile otomatik uygulandı. Aşağıdaki çıktılar
kurulumdan sonra DC üzerinde PowerShell ile alınmıştır (11 Aralık 2026).

## Etki alanı ve ağ

| Kontrol | Sonuç |
|---|---|
| Etki alanı | `fabrika.local` (NetBIOS `FABRIKA`), işlev düzeyi Windows2025Domain |
| DC IP adresi | 10.10.30.10/24, ağ geçidi pfSense 10.10.30.1 |
| Ağ geçidine erişim | ✅ |
| Dış ad çözümleme (DNS iletici → pfSense) | ✅ `www.google.com` çözüldü |
| İç DNS kayıtları | dc01, mon01 (10.10.30.20), plc01 (10.10.70.10), pfsense |

## DHCP kapsamları

| Kapsam | Aralık | Durum |
|---|---|---|
| Ofis 10.10.20.0/24 | .100 – .200 | Active |
| Misafir 10.10.40.0/24 | .100 – .200 | Active |
| OT 10.10.70.0/24 | .100 – .200 | Active |

Sunucu, Active Directory'de yetkilendirilmiş DHCP sunucusudur. pfSense, Ofis, Misafir ve OT bölgelerindeki
DHCP isteklerini bu sunucuya aktarır (relay, [`configs/pfsense/dhcp-relay.php`](../../configs/pfsense/dhcp-relay.php)).
Doğrulama: PC01 ve Kali adreslerini DC'den aldı ([istemci doğrulaması](istemci-dogrulama.md)).

## OU yapısı ve kullanıcılar

`OU=Fabrika` altında 12 OU (Kullanicilar/<bölüm>, Gruplar, Bilgisayarlar/Ofis, Servis). CSV'den 20 kullanıcı:

| Bölüm | Kullanıcı |
|---|---|
| Muhasebe | 4 |
| Satis | 3 |
| Uretim | 5 |
| Depo | 3 |
| BT | 2 |
| Yonetim | 3 |

## AGDLP yetkilendirme

Kullanıcı → Global grup (`GG_<bölüm>`) → Domain Local grup (`DL_<paylaşım>_RW`) → NTFS izni.

Örnek: `DL_Muhasebe_RW` üyeleri `GG_Muhasebe`, `GG_Yonetim`. `C:\Paylasim\Muhasebe` NTFS izinleri
(devralma kapalı): SYSTEM ve Administrators tam denetim, `FABRIKA\DL_Muhasebe_RW` Değiştirme.
Paylaşımlar erişim tabanlı numaralandırma (ABE) ile yayımlandı; kullanıcı yetkisi olmayan klasörü görmez.

## Güvenlik politikaları

| Politika | Değer |
|---|---|
| En kısa parola | 12 karakter |
| En uzun parola ömrü | 90 gün |
| Hesap kilitleme | 5 hatalı denemede, 15 dakika |
| GPO "BT - USB Depolama Engeli" | `OU=Ofis` bilgisayarlarına bağlı |
| GPO "BT - Ekran Kilidi 10 dk" | `OU=Kullanicilar`'a bağlı |

## Dosya sunucusu kotaları (FSRM)

`Muhasebe`, `Uretim`, `Ortak` paylaşımlarının her birinde 2 GB sabit kota.
