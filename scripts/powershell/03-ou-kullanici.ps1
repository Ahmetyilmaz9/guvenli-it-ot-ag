<#
  03 - OU yapısı, AGDLP grupları ve CSV'den toplu kullanıcı oluşturma
  Kullanım: .\03-ou-kullanici.ps1 -VarsayilanParola '<parola>' [-Csv .\kullanicilar.csv]
  Tekrar çalıştırılabilir: var olan OU, grup ve kullanıcıları atlar.
#>
param([Parameter(Mandatory)][string]$VarsayilanParola, [string]$Csv = "$PSScriptRoot\kullanicilar.csv")
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
$kok = (Get-ADDomain).DistinguishedName   # DC=fabrika,DC=local

function OU([string]$ad, [string]$ust) {
    $dn = "OU=$ad,$ust"
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $ad -Path $ust -ProtectedFromAccidentalDeletion $true
    }
    $dn
}
function Grup([string]$ad, [string]$yol, [string]$kapsam, [string]$aciklama) {
    if (-not (Get-ADGroup -Filter "Name -eq '$ad'" -ErrorAction SilentlyContinue)) {
        New-ADGroup -Name $ad -Path $yol -GroupScope $kapsam -GroupCategory Security -Description $aciklama
    }
}

$fabrika   = OU 'Fabrika' $kok
$kullanici = OU 'Kullanicilar' $fabrika
$gruplar   = OU 'Gruplar' $fabrika
$bilgisayar= OU 'Bilgisayarlar' $fabrika
$servis    = OU 'Servis' $fabrika
$bolumler  = 'Muhasebe','Satis','Uretim','Depo','BT','Yonetim'
foreach ($b in $bolumler) { OU $b $kullanici | Out-Null }
OU 'Ofis' $bilgisayar | Out-Null

# AGDLP: kullanıcılar -> Global grup (GG_) -> Domain Local grup (DL_) -> NTFS izni
foreach ($b in $bolumler) { Grup "GG_$b" $gruplar Global "$b bölümü çalışanları" }
Grup 'DL_Muhasebe_RW' $gruplar DomainLocal 'Muhasebe paylaşımı okuma-yazma'
Grup 'DL_Uretim_RW'   $gruplar DomainLocal 'Üretim paylaşımı okuma-yazma'
Grup 'DL_Ortak_RW'    $gruplar DomainLocal 'Ortak paylaşım okuma-yazma'
Add-ADGroupMember DL_Muhasebe_RW -Members GG_Muhasebe, GG_Yonetim
Add-ADGroupMember DL_Uretim_RW   -Members GG_Uretim, GG_Yonetim
Add-ADGroupMember DL_Ortak_RW    -Members ($bolumler | ForEach-Object { "GG_$_" })

$parola = ConvertTo-SecureString $VarsayilanParola -AsPlainText -Force
$sayac = 0
foreach ($k in Import-Csv $Csv -Encoding UTF8) {
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$($k.Kullanici)'" -ErrorAction SilentlyContinue)) {
        New-ADUser -Name "$($k.Ad) $($k.Soyad)" -GivenName $k.Ad -Surname $k.Soyad `
            -SamAccountName $k.Kullanici -UserPrincipalName "$($k.Kullanici)@fabrika.local" `
            -Department $k.Bolum -Title $k.Unvan -Path "OU=$($k.Bolum),$kullanici" `
            -AccountPassword $parola -Enabled $true -ChangePasswordAtLogon $false
        $sayac++
    }
    Add-ADGroupMember "GG_$($k.Bolum)" -Members $k.Kullanici
}
# Yeni katılan bilgisayarlar varsayılan "Computers" yerine Ofis OU'suna düşsün
redircmp "OU=Ofis,$bilgisayar" | Out-Null
"$sayac yeni kullanıcı oluşturuldu. Toplam: $((Get-ADUser -SearchBase $kullanici -Filter *).Count)"
