<#
  05 - Dosya sunucusu: departman paylaşımları, AGDLP ile NTFS izinleri, FSRM kotası
  Muhasebe klasörünü yalnız muhasebe ve yönetim görür; üretim çalışanları erişemez.
#>
$ErrorActionPreference = 'Stop'
$kok = 'C:\Paylasim'
$paylasimlar = @(
    @{ Ad = 'Muhasebe'; Grup = 'FABRIKA\DL_Muhasebe_RW' },
    @{ Ad = 'Uretim';   Grup = 'FABRIKA\DL_Uretim_RW' },
    @{ Ad = 'Ortak';    Grup = 'FABRIKA\DL_Ortak_RW' }
)
New-Item -ItemType Directory -Path $kok -Force | Out-Null

foreach ($p in $paylasimlar) {
    $yol = Join-Path $kok $p.Ad
    New-Item -ItemType Directory -Path $yol -Force | Out-Null

    # NTFS: kalıtımı kes, yalnız SYSTEM, Administrators ve ilgili DL grubu
    $acl = New-Object System.Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    $miras = 'ContainerInherit,ObjectInherit'
    foreach ($kim in 'NT AUTHORITY\SYSTEM', 'BUILTIN\Administrators') {
        $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($kim, 'FullControl', $miras, 'None', 'Allow')))
    }
    $acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($p.Grup, 'Modify', $miras, 'None', 'Allow')))
    Set-Acl -Path $yol -AclObject $acl

    # SMB: paylaşım izni geniş, asıl kontrol NTFS'te; erişimi olmayan klasörü görmesin (ABE)
    if (-not (Get-SmbShare -Name $p.Ad -ErrorAction SilentlyContinue)) {
        New-SmbShare -Name $p.Ad -Path $yol -FullAccess 'FABRIKA\Domain Admins' -ChangeAccess 'FABRIKA\Domain Users' `
            -FolderEnumerationMode AccessBased | Out-Null
    }
    # FSRM: her paylaşıma 2 GB sert kota
    if (-not (Get-FsrmQuota -Path $yol -ErrorAction SilentlyContinue)) {
        New-FsrmQuota -Path $yol -Size 2GB -Description "$($p.Ad) kotası" | Out-Null
    }
}
Set-Content (Join-Path $kok 'Muhasebe\2026-butce.txt') 'Örnek gizli muhasebe dosyası'
Set-Content (Join-Path $kok 'Ortak\duyuru.txt') 'Herkese açık duyuru'
Get-SmbShare -Special $false | Format-Table Name, Path, FolderEnumerationMode -AutoSize
Get-FsrmQuota | Format-Table Path, @{n='Limit';e={"{0} GB" -f ($_.Size/1GB)}} -AutoSize
