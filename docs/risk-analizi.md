# Risk analizi

Yaklaşım: IEC 62443'teki **bölge (zone) ve kanal (conduit)** modeli. Aynı güvenlik ihtiyacı olan varlıklar bir bölgede toplanır, bölgeler arasındaki her geçiş (kanal) güvenlik duvarında tanımlı ve loglu bir kurala bağlanır.

| Bölge | Varlıklar | Güvenlik seviyesi hedefi |
|---|---|---|
| Ofis | Çalışan bilgisayarları | Orta: internete açık, en olası giriş noktası |
| Sunucu | DC (AD, DNS, DHCP, dosya), izleme sunucusu | Yüksek: kimlik ve veri burada |
| Misafir | Ziyaretçi cihazları | Güvenilmez: yalnız internet |
| OT | PLC, operatör ekranı (HMI) | En yüksek: fiziksel süreç, kesinti = üretim kaybı ve iş güvenliği riski |

Olasılık ve etki 1 (düşük) – 3 (yüksek). Risk = olasılık × etki. "Kalan" sütunu, alınan önlemlerden sonraki durumdur.

| # | Tehdit | Olasılık | Etki | Risk | Alınan önlem | Kalan |
|---|---|---|---|---|---|---|
| 1 | Ofisteki bir bilgisayara zararlı yazılım bulaşır, PLC'ye komut gönderir | 3 | 3 | **9** | Ofis → OT trafiği güvenlik duvarında engelli ve loglu; Suricata Modbus yazma girişimini alarm olarak işaretler | 2 |
| 2 | Misafir cihazı iç ağı tarar veya saldırır | 3 | 2 | **6** | Misafir bölgesi yalnız internete çıkar, iç ağlara her şey engelli (testle doğrulandı) | 1 |
| 3 | Yetkisiz kişi Modbus ile güvenlik sınırını değiştirir (tank taşar) | 2 | 3 | **6** | Modbus 502 yalnız izleme sunucusuna (okuma) açık; IDS kuralı; seviye ve taşma alarmı Zabbix'te | 2 |
| 4 | Parola tahmini / kaba kuvvet ile hesap ele geçirme | 2 | 3 | **6** | 12 karakter karmaşık parola, 5 hatalı denemede 15 dk kilit (GPO) | 2 |
| 5 | USB bellekle veri sızdırma veya zararlı getirme | 2 | 2 | **4** | Ofis bilgisayarlarında USB depolama GPO ile engelli | 1 |
| 6 | Yetkisiz çalışanın gizli klasöre erişmesi | 2 | 2 | **4** | AGDLP ile NTFS izinleri; erişimi olmayan klasörü göremez (ABE) | 1 |
| 7 | Domain controller'ın kaybı (disk arızası, fidye yazılımı) | 1 | 3 | **3** | Zamanlanmış tam yedek ikinci diske; geri dönüş tatbikatı yapıldı, süre ölçüldü | 2 |
| 8 | Güvenlik duvarı ayarlarının kaybı | 1 | 3 | **3** | Ayar yedeği (temizlenmiş) sürüm kontrolünde; tek komutla kurallar yeniden yazılabiliyor | 1 |
| 9 | Arızanın geç fark edilmesi | 2 | 2 | **4** | Zabbix ile cihaz, servis ve PLC izleme; tetikleyiciler ve uyarılar | 1 |
| 10 | Varsayılan parolalarla kalan cihazlar (PLC web arayüzü vb.) | 3 | 3 | **9** | OpenPLC ve diğer servislerin varsayılan parolaları değiştirildi; parolalar repoda yok | 1 |

## Bilinçli olarak kabul edilen riskler (sınırlılıklar)

- **Tek DC:** Gerçek ortamda en az iki domain controller önerilir. Laboratuvarda RAM kısıtı nedeniyle tek DC kullanıldı.
- **OT'nin geçici internet erişimi:** Kurulum için açılan kural, kurulum bitince kapatılır (bkz. kural tablosu).
- **SCADA ve PLC aynı bölgede:** Purdue modelinde ayrı seviyelerdir. Laboratuvarda tek OT bölgesinde birleştirildi.
- **Şifresiz Modbus:** Modbus TCP kimlik doğrulama ve şifreleme içermez. Koruma ağ segmentasyonu ve izleme ile sağlanır, bu da endüstride yaygın kabul gören yaklaşımdır.
