<#
  Laboratuvar yardımcısı (ana makinede çalışır): DC01 sanal makinesine 01-05 betiklerini
  VirtualBox Guest Additions üzerinden kopyalar ve sırayla çalıştırır.
  Parolalar repoda değil, yerel bir dosyadan okunur (ANAHTAR=deger satırları).
  Kullanım: .\dc-kur.ps1 [-Adim 1|2] [-SifreDosyasi D:\Bitirme\lab-sifreler.txt]
    Adım 1: sabit IP + AD ormanı (sunucu yeniden başlar)
    Adım 2: DNS/DHCP, OU/kullanıcılar, GPO, dosya sunucusu
#>
param([ValidateSet(1,2)][int]$Adim = 1, [string]$SifreDosyasi = 'D:\Bitirme\lab-sifreler.txt', [string]$Vm = 'dc01')
$ErrorActionPreference = 'Stop'
$vb = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
function Get-Sifre($ad) { ((Get-Content $SifreDosyasi | Select-String "^$ad=").Line -split '=', 2)[1] }
$admin = Get-Sifre 'DC_ADMIN'
$kaynak = Join-Path $PSScriptRoot '..\powershell' | Resolve-Path
$hedef = 'C:\Kurulum'

function Invoke-Misafir([string]$Kullanici, [string[]]$Arguman, [switch]$YenidenBaslar) {
    & $vb guestcontrol $Vm run --username $Kullanici --password $admin --wait-stdout --wait-stderr `
        --exe 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -- powershell.exe -NoProfile -ExecutionPolicy Bypass @Arguman
    # AD kurulumu sunucuyu yeniden başlattığı için bağlantı kopar; o adımda çıkış kodu anlamsızdır
    if ($LASTEXITCODE -ne 0 -and -not $YenidenBaslar) { throw "Misafir komutu başarısız: $($Arguman[1]) (çıkış $LASTEXITCODE)" }
}

if ($Adim -eq 1) {
    & $vb guestcontrol $Vm mkdir --username Administrator --password $admin --parents $hedef
    Get-ChildItem $kaynak -File | ForEach-Object {
        & $vb guestcontrol $Vm copyto --username Administrator --password $admin --target-directory "$hedef\" $_.FullName
    }
    Invoke-Misafir 'Administrator' @('-File', "$hedef\01-ag-ve-ad.ps1", '-DsrmParola', (Get-Sifre 'DSRM')) -YenidenBaslar
    Write-Host 'Adım 1 bitti; DC yeniden başlıyor. Açıldıktan sonra: .\dc-kur.ps1 -Adim 2'
} else {
    $k = 'Administrator'  # yerleşik hesap UAC süzgecine takılmaz
    Invoke-Misafir $k @('-File', "$hedef\02-dns-dhcp.ps1")
    Invoke-Misafir $k @('-File', "$hedef\03-ou-kullanici.ps1", '-VarsayilanParola', (Get-Sifre 'DOMAIN_KULLANICI_VARSAYILAN'), '-Csv', "$hedef\kullanicilar.csv")
    Invoke-Misafir $k @('-File', "$hedef\04-gpo.ps1")
    Invoke-Misafir $k @('-File', "$hedef\05-dosya-sunucusu.ps1")
    Write-Host 'Adım 2 bitti.'
}
