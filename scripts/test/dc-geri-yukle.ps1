<#
  DC01 geri dönüş tatbikatı (DC üzerinde, yönetici). 07-yedekleme.ps1 çalışmış ve en az bir yedek alınmış olmalı.
  Üç senaryo, her biri süre ve doğrulamayla:
    1) Yanlışlıkla silinen kullanıcı  -> AD Geri Dönüşüm Kutusu
    2) Fidye yazılımı dosyayı bozdu    -> gölge kopya (VSS)
    3) Silinen dosya                   -> Windows Server Backup
  Kullanım: .\dc-geri-yukle.ps1 [-Kullanici ekaya] [-Dosya C:\Paylasim\Muhasebe\butce-2027.csv]
#>
param([string]$Kullanici = 'ekaya', [string]$Dosya = 'C:\Paylasim\Muhasebe\butce-2027.csv',
      [string]$BeklenenOzet)   # dosyanın sağlam hâlinin SHA256 özeti (verilmezse şimdiki hâli)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory, WindowsServerBackup
function Sure([datetime]$t) { '{0:N1} sn' -f ((Get-Date) - $t).TotalSeconds }
$asil = if ($BeklenenOzet) { $BeklenenOzet } else { (Get-FileHash $Dosya).Hash }
if ((Get-FileHash $Dosya).Hash -ne $asil) { throw 'Dosya beklenen sağlam hâlinde değil; önce yedekten geri yükleyin' }

"## 1) Silinen kullanıcı: $Kullanici"
$once = (Get-ADPrincipalGroupMembership $Kullanici | Where-Object Name -like 'GG_*').Name -join ','
"   önce: gruplar=$once"
Remove-ADUser $Kullanici -Confirm:$false
"   silindi: $(-not (Get-ADUser -Filter "SamAccountName -eq '$Kullanici'"))"
$t = Get-Date
Get-ADObject -Filter "samAccountName -eq '$Kullanici'" -IncludeDeletedObjects | Restore-ADObject
$sonra = (Get-ADPrincipalGroupMembership $Kullanici | Where-Object Name -like 'GG_*').Name -join ','
"   geri geldi: $((Get-ADUser $Kullanici).DistinguishedName)"
"   sonra: gruplar=$sonra, etkin=$((Get-ADUser $Kullanici).Enabled)  süre: $(Sure $t)  sonuç: $(if ($once -eq $sonra) {'BAŞARILI'} else {'FARKLI'})"

"## 2) Fidye yazılımı: dosya içeriği bozuldu"
# Zamanlanmış görevin (07:00/12:00) yaptığı gibi bir gölge kopya; sonra saldırı
vssadmin create shadow /for=C: | Out-Null
Set-Content $Dosya -Value 'SIFRELENDI - fidye notu'
"   bozuk özet: $((Get-FileHash $Dosya).Hash.Substring(0,16))"
$t = Get-Date
$gk = Get-CimInstance Win32_ShadowCopy | Where-Object VolumeName -eq (Get-Volume -DriveLetter C).Path | Sort-Object InstallDate | Select-Object -Last 1
if (-not $gk) { throw 'C: için gölge kopya yok' }
if (Test-Path C:\GolgeKopya) { cmd /c rmdir C:\GolgeKopya }
cmd /c "mklink /d C:\GolgeKopya $($gk.DeviceObject)\" | Out-Null
Copy-Item ("C:\GolgeKopya\" + $Dosya.Substring(3)) $Dosya -Force
cmd /c rmdir C:\GolgeKopya
$h = (Get-FileHash $Dosya).Hash
"   kaynak gölge kopya: $($gk.InstallDate)  süre: $(Sure $t)  sonuç: $(if ($h -eq $asil) {'BAŞARILI (özet aynı)'} else {'FARKLI'})"

"## 3) Silinen dosya: Windows Server Backup"
Remove-Item $Dosya
"   silindi: $(-not (Test-Path $Dosya))"
$t = Get-Date
$set = Get-WBBackupSet | Sort-Object BackupTime | Select-Object -Last 1
Start-WBFileRecovery -BackupSet $set -SourcePath $Dosya -TargetPath (Split-Path $Dosya) -Option OverwriteIfExists -Force | Out-Null
$h = (Get-FileHash $Dosya).Hash
"   kaynak yedek: $($set.BackupTime)  süre: $(Sure $t)  sonuç: $(if ($h -eq $asil) {'BAŞARILI (özet aynı)'} else {'FARKLI'})"
