<#
  01 - Sabit IP + Active Directory ormanı (fabrika.local)
  DC01 üzerinde yönetici olarak çalışır. Bitince sunucu kendiliğinden yeniden başlar.
  Kullanım: .\01-ag-ve-ad.ps1 -DsrmParola '<parola>'
#>
param([Parameter(Mandatory)][string]$DsrmParola)
$ErrorActionPreference = 'Stop'

# Sabit IP: sunucu bölgesi, ağ geçidi pfSense
$nic = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
Get-NetIPAddress -InterfaceIndex $nic.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Remove-NetIPAddress -Confirm:$false -ErrorAction SilentlyContinue
Remove-NetRoute -InterfaceIndex $nic.ifIndex -DestinationPrefix 0.0.0.0/0 -Confirm:$false -ErrorAction SilentlyContinue
New-NetIPAddress -InterfaceIndex $nic.ifIndex -IPAddress 10.10.30.10 -PrefixLength 24 -DefaultGateway 10.10.30.1 | Out-Null
Set-DnsClientServerAddress -InterfaceIndex $nic.ifIndex -ServerAddresses 127.0.0.1
Rename-NetAdapter -Name $nic.Name -NewName 'SUNUCU' -ErrorAction SilentlyContinue

# Rolleri kur ve ormanı oluştur
Install-WindowsFeature AD-Domain-Services, DNS, DHCP, FS-FileServer, FS-Resource-Manager, GPMC -IncludeManagementTools | Out-Null
Import-Module ADDSDeployment
Install-ADDSForest -DomainName 'fabrika.local' -DomainNetbiosName 'FABRIKA' `
    -SafeModeAdministratorPassword (ConvertTo-SecureString $DsrmParola -AsPlainText -Force) `
    -InstallDns -Force -NoRebootOnCompletion:$false
