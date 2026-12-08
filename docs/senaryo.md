# Senaryo

Hayali bir orta ölçekli üretim tesisi: ofis çalışanları, bir üretim hattı (tank dolum süreci), bir depo ve misafirler aynı binada. Üretim hattı bir PLC ve bir operatör ekranıyla (HMI) yönetiliyor.

**Problem:** Ofis ve üretim ağı ayrılmazsa, ofisteki bir bilgisayara bulaşan zararlı yazılım PLC'ye komut göndererek üretimi durdurabilir ya da tehlikeli bir duruma sokabilir.

**Demo hikâyesi:** Ofisteki bir bilgisayar ele geçirilir ve PLC'ye Modbus yazma komutu göndermeye çalışır.
1. Düz ağda saldırı başarılı olur: pompa uzaktan çalıştırılır.
2. Segmentli ağda aynı saldırı güvenlik duvarına takılır, Suricata alarm üretir, izleme panosu ve Telegram uyarısı tetiklenir.
