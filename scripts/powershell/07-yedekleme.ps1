<#
  07 - DC01 yedekleme altyapısı (docs/yedekleme-plani.md)
  - Ayrı yedek diski E: (ham diskse biçimlendirir)
  - Windows Server Backup: çıplak donanım kurtarma (BMR) + sistem durumu, her gece 23:00, hedef E:
  - Gölge kopyalar (VSS): C: için 07:00 ve 12:00, en fazla %10 alan
  - AD Geri Dönüşüm Kutusu: silinen nesne öznitelikleri ve grup üyelikleriyle geri getirilebilir
  Kullanım: .\07-yedekleme.ps1 [-SimdiYedekle]
  Tekrar çalıştırılabilir.
#>
param([switch]$SimdiYedekle)
$ErrorActionPreference = 'Stop'

# 1) Yedek diski
$ham = Get-Disk | Where-Object PartitionStyle -eq 'RAW' | Select-Object -First 1
if ($ham) {
    $ham | Initialize-Disk -PartitionStyle GPT -PassThru |
        New-Partition -UseMaximumSize -DriveLetter E |
        Format-Volume -FileSystem NTFS -NewFileSystemLabel 'YEDEK' -Confirm:$false | Out-Null
    'E: yedek birimi oluşturuldu'
}
if (-not (Get-Volume -DriveLetter E -ErrorAction SilentlyContinue)) { throw 'E: yedek birimi yok' }

# 2) Windows Server Backup
if (-not (Get-WindowsFeature Windows-Server-Backup).Installed) {
    Install-WindowsFeature Windows-Server-Backup -IncludeManagementTools | Out-Null
}
Import-Module WindowsServerBackup
if (-not (Get-WBPolicy -ErrorAction SilentlyContinue)) {
    $p = New-WBPolicy
    Add-WBBareMetalRecovery -Policy $p          # kritik birimler (C:) dahil, paylaşımlar da C:\Paylasim'da
    Add-WBSystemState -Policy $p
    Add-WBBackupTarget -Policy $p -Target (New-WBBackupTarget -VolumePath 'E:') | Out-Null
    Set-WBSchedule -Policy $p -Schedule ([datetime]'23:00') | Out-Null
    Set-WBPolicy -Policy $p -Force
    'Yedekleme politikası: her gece 23:00, BMR + sistem durumu -> E:'
}

# 3) Gölge kopyalar
vssadmin add shadowstorage /for=C: /on=C: /maxsize=10% 2>$null | Out-Null
vssadmin resize shadowstorage /for=C: /on=C: /maxsize=10% | Out-Null
foreach ($saat in '07:00', '12:00') {
    $ad = "Golge kopya $($saat.Replace(':',''))"
    if (-not (Get-ScheduledTask -TaskName $ad -ErrorAction SilentlyContinue)) {
        $eylem = New-ScheduledTaskAction -Execute 'vssadmin.exe' -Argument 'create shadow /for=C:'
        Register-ScheduledTask -TaskName $ad -Action $eylem -Trigger (New-ScheduledTaskTrigger -Daily -At $saat) `
            -User 'SYSTEM' -RunLevel Highest | Out-Null
    }
}
'Gölge kopya görevleri: 07:00, 12:00'

# 4) AD Geri Dönüşüm Kutusu (geri alınamaz bir orman özelliğidir, bilerek açılır)
$rb = Get-ADOptionalFeature -Filter "Name -eq 'Recycle Bin Feature'"
if (-not $rb.EnabledScopes) {
    Enable-ADOptionalFeature 'Recycle Bin Feature' -Scope ForestOrConfigurationSet -Target (Get-ADForest).Name -Confirm:$false
    'AD Geri Dönüşüm Kutusu açıldı'
}

if ($SimdiYedekle) {
    vssadmin create shadow /for=C: | Select-String 'Shadow Copy ID'
    $t = Get-Date
    Start-WBBackup -Policy (Get-WBPolicy) | Out-Null
    $s = Get-WBSummary
    "Yedek bitti: {0:N1} dk, son başarılı yedek {1}, sonuç {2}" -f ((Get-Date) - $t).TotalMinutes, $s.LastSuccessfulBackupTime, $s.LastBackupResultHR
}
