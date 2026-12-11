<#
  02 - DNS ileticisi ve DHCP kapsamları
  Ofis, misafir ve OT istemcileri adreslerini DC'den alır; pfSense bu bölgelerde DHCP Relay yapar.
  Ofis istemcileri DNS olarak DC'yi, misafir ve OT ise pfSense'i kullanır (kurumsal DNS'i görmezler).
#>
$ErrorActionPreference = 'Stop'

# Dış adresler pfSense üzerinden çözülsün
Set-DnsServerForwarder -IPAddress 10.10.30.1 -PassThru | Out-Null

# DHCP: AD'de yetkilendir, kurulum uyarısını kapat
Add-DhcpServerInDC -DnsName 'dc01.fabrika.local' -IPAddress 10.10.30.10 -ErrorAction SilentlyContinue
Set-ItemProperty HKLM:\SOFTWARE\Microsoft\ServerManager\Roles\12 -Name ConfigurationState -Value 2
Add-DhcpServerSecurityGroup -ErrorAction SilentlyContinue
Restart-Service DHCPServer

$kapsamlar = @(
    @{ Ad = 'Ofis';    Ag = '10.10.20.0'; Bas = '10.10.20.100'; Son = '10.10.20.200'; Gw = '10.10.20.1'; Dns = '10.10.30.10'; Alan = 'fabrika.local' },
    @{ Ad = 'Misafir'; Ag = '10.10.40.0'; Bas = '10.10.40.100'; Son = '10.10.40.200'; Gw = '10.10.40.1'; Dns = '10.10.40.1';  Alan = $null },
    @{ Ad = 'OT';      Ag = '10.10.70.0'; Bas = '10.10.70.100'; Son = '10.10.70.200'; Gw = '10.10.70.1'; Dns = '10.10.70.1';  Alan = $null }
)
foreach ($k in $kapsamlar) {
    if (-not (Get-DhcpServerv4Scope -ScopeId $k.Ag -ErrorAction SilentlyContinue)) {
        Add-DhcpServerv4Scope -Name $k.Ad -StartRange $k.Bas -EndRange $k.Son -SubnetMask 255.255.255.0 -LeaseDuration 1.00:00:00
    }
    Set-DhcpServerv4OptionValue -ScopeId $k.Ag -Router $k.Gw -DnsServer $k.Dns -Force
    if ($k.Alan) { Set-DhcpServerv4OptionValue -ScopeId $k.Ag -DnsDomain $k.Alan }
}
Get-DhcpServerv4Scope | Format-Table ScopeId, Name, StartRange, EndRange, State -AutoSize
