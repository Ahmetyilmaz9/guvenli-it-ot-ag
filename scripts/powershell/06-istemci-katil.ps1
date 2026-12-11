<#
  06 - Ofis istemcisini fabrika.local etki alanına katma (istemcide, yönetici PowerShell ile)
  Kullanım: .\06-istemci-katil.ps1 -Parola '<FABRIKA\Administrator parolası>'
  Ön koşul: istemci adresini DHCP relay üzerinden DC'den almış olmalı (DNS = 10.10.30.10).
  Bilgisayar hesabı redircmp ayarı sayesinde OU=Ofis,OU=Bilgisayarlar,OU=Fabrika altına düşer
  ve oraya bağlı GPO'lar (USB depolama engeli) uygulanır.
#>
param([Parameter(Mandatory)][string]$Parola, [string]$Kullanici = 'FABRIKA\Administrator')
$ErrorActionPreference = 'Stop'

$dns = (Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object ServerAddresses).ServerAddresses
"DNS sunucuları: $($dns -join ', ')"
if (-not (Resolve-DnsName fabrika.local -ErrorAction SilentlyContinue)) { throw 'fabrika.local çözülemiyor: DNS DC olmalı' }

if ((Get-CimInstance Win32_ComputerSystem).PartOfDomain) { 'Zaten etki alanında.'; return }
$kimlik = New-Object PSCredential($Kullanici, (ConvertTo-SecureString $Parola -AsPlainText -Force))
Add-Computer -DomainName fabrika.local -Credential $kimlik -Force
'Etki alanına katıldı, yeniden başlatılıyor...'
Restart-Computer -Force
