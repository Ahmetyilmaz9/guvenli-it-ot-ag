# Windows 11 istemci: etki alanı, GPO ve AGDLP doğrulaması

PC01 (Windows 11 Enterprise, OFIS bölgesi) 11 Aralık 2026'da kuruldu ve `fabrika.local` etki alanına
[`scripts/powershell/06-istemci-katil.ps1`](../../scripts/powershell/06-istemci-katil.ps1) ile katıldı.

## Adres ve etki alanı

| Kontrol | Sonuç |
|---|---|
| IP adresi | 10.10.20.101, DC01'in DHCP sunucusundan, pfSense DHCP relay üzerinden ([`configs/pfsense/dhcp-relay.php`](../../configs/pfsense/dhcp-relay.php)) |
| DNS | 10.10.30.10 (DC01), DHCP seçeneğiyle |
| Bilgisayar hesabı | `CN=PC01,OU=Ofis,OU=Bilgisayarlar,OU=Fabrika,DC=fabrika,DC=local`. Hesap `redircmp` sayesinde varsayılan Computers yerine doğrudan Ofis OU'suna düştü |

## GPO (gpresult, FABRIKA\ekaya oturumu)

```
USER SETTINGS
    CN=Elif Kaya,OU=Muhasebe,OU=Kullanicilar,OU=Fabrika,DC=fabrika,DC=local
    Group Policy was applied from:      dc01.fabrika.local
    Applied Group Policy Objects
        BT - Ekran Kilidi 10 dk
    The user is a part of the following security groups
        GG_Muhasebe
        DL_Muhasebe_RW
        DL_Ortak_RW
```

| Politika | Kapsam | İstemcide görülen değer |
|---|---|---|
| BT - Ekran Kilidi 10 dk | Kullanıcı (`OU=Kullanicilar`) | `ScreenSaveTimeOut=600`, `ScreenSaverIsSecure=1` |
| BT - USB Depolama Engeli | Bilgisayar (`OU=Ofis`) | `RemovableStorageDevices\Deny_All=1` |

Kullanıcının erişim belirtecinde AGDLP zinciri görülüyor: `GG_Muhasebe` → `DL_Muhasebe_RW`, `DL_Ortak_RW`.

## Paylaşım yetkileri (iki kullanıcıyla dosya yazma denemesi)

| Kullanıcı | Bölüm | Muhasebe | Uretim | Ortak |
|---|---|---|---|---|
| ekaya | Muhasebe | ✅ yazma | ❌ erişim yok | ✅ yazma |
| bcelik | Satis | ❌ erişim yok | ❌ erişim yok | ✅ yazma |

Paylaşım adları herkese görünür (`net view`). Erişim tabanlı numaralandırma (ABE) ise paylaşımın *içinde*
yetkisi olmayan dosya ve klasörleri gizler.

## Sertleştirme notu

VirtualBox'ın gözetimsiz kurulumu yerel yönetici için otomatik oturum açmayı açık bırakmıştı. Parola,
kayıt defterinde (`Winlogon\DefaultPassword`) düz metin olarak duruyordu. Kurulumdan sonra:

- `AutoAdminLogon` 0 yapıldı ve `DefaultPassword` silindi.
- `DontDisplayLastUserName=1` ayarlandı; oturum açma ekranı son kullanıcının adını göstermiyor.

Bu iki ayar gerçek ortamda GPO ile tüm istemcilere dağıtılmalıdır.
