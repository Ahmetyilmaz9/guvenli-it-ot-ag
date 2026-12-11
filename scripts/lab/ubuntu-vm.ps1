<#
  Laboratuvar yardımcısı (ana makinede): Ubuntu 24.04 bulut imajından sanal makine kurar.
  Kurulum programı çalışmaz; ilk açılışta cloud-init sabit IP'yi, kullanıcıyı ve rol betiğini uygular.
  Parolalar yerel dosyadan okunur; cloud-init tohumu VM klasöründe kalır (repoya girmez).
  Kullanım:
    .\ubuntu-vm.ps1 -Ad mon01 -Ip 10.10.30.20 -Ag sunucu -RamMB 2560 -Rol izleme
    .\ubuntu-vm.ps1 -Ad plc01 -Ip 10.10.70.10 -Ag ot      -RamMB 1024 -Rol plc
#>
param(
    [Parameter(Mandatory)][string]$Ad,
    [Parameter(Mandatory)][string]$Ip,
    [Parameter(Mandatory)][string]$Ag,
    [int]$RamMB = 2048,
    [int]$DiskGB = 30,
    [int]$Cpu = 2,
    [ValidateSet('izleme', 'plc', 'yok')][string]$Rol = 'yok',
    [string]$Imaj = 'D:\Bitirme\ISO\cloud\ubuntu-24.04-server-cloudimg-amd64.vmdk',
    [string]$VmKok = 'D:\Bitirme\VM',
    [string]$SifreDosyasi = 'D:\Bitirme\lab-sifreler.txt'
)
# VBoxManage ilerlemeyi stderr'e yazar; PowerShell 5.1 bunu hata sanmasın
$ErrorActionPreference = 'Continue'
$vb = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
function Get-Sifre($k) { ((Get-Content $SifreDosyasi | Select-String "^$k=").Line -split '=', 2)[1] }
$raw = 'https://raw.githubusercontent.com/Ahmetyilmaz9/guvenli-it-ot-ag/main'
$ag3 = ($Ip -split '\.')[0..2] -join '.'
$gw = "$ag3.1"
$dns = if ($Ag -eq 'sunucu') { "[10.10.30.10, $gw]" } else { "[$gw]" }

$klasor = Join-Path $VmKok $Ad
$tohum = Join-Path $klasor 'seed'
New-Item -ItemType Directory -Force $tohum | Out-Null

$rolKomut = switch ($Rol) {
    'izleme' { @"
  - [sh, -c, "curl -fsSL $raw/scripts/lab/mon-kur.sh -o /root/mon-kur.sh && DB_PAROLA='$(Get-Sifre 'ZABBIX_DB')' GRAFANA_PAROLA='$(Get-Sifre 'GRAFANA_ADMIN')' sh /root/mon-kur.sh > /var/log/rol-kurulum.log 2>&1"]
"@ }
    'plc' { @"
  - [sh, -c, "curl -fsSL $raw/ot/ot-kurulum.sh -o /root/ot-kurulum.sh && bash /root/ot-kurulum.sh $raw/ot '$(Get-Sifre 'OPENPLC')' > /var/log/rol-kurulum.log 2>&1"]
"@ }
    default { '' }
}

$userData = @"
#cloud-config
hostname: $Ad
fqdn: $Ad.fabrika.local
timezone: Europe/Istanbul
ssh_pwauth: true
users:
  - name: lab
    gecos: Lab
    groups: [sudo]
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    lock_passwd: false
    plain_text_passwd: '$(Get-Sifre 'UBUNTU')'
package_update: true
packages: [curl, git]
runcmd:
$rolKomut
  - [sh, -c, "echo rol-bitti > /var/log/rol-durum"]
"@
$network = @"
version: 2
ethernets:
  birincil:
    match: {name: "enp0s3"}   # yalnız 1. kart; 2. kart (varsa) IDS sensörüdür, IP almaz
    dhcp4: false
    addresses: [$Ip/24]
    routes: [{to: default, via: $gw}]
    nameservers: {addresses: $dns, search: [fabrika.local]}
"@
$utf8 = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText("$tohum\user-data", ($userData -replace "`r", ''), $utf8)
[IO.File]::WriteAllText("$tohum\meta-data", "instance-id: $Ad-1`nlocal-hostname: $Ad`n", $utf8)
[IO.File]::WriteAllText("$tohum\network-config", ($network -replace "`r", ''), $utf8)
# VirtualBox'un sanal ISO biçimi: cloud-init NoCloud 'cidata' etiketli diski okur
$viso = "--iprt-iso-maker-file-marker-bourne-sh $([guid]::NewGuid()) --volume-id=cidata --joliet --rock-ridge " +
        "'/user-data=$tohum\user-data' '/meta-data=$tohum\meta-data' '/network-config=$tohum\network-config'"
[IO.File]::WriteAllText("$klasor\seed.viso", $viso, $utf8)

$disk = "$klasor\$Ad.vdi"
if (-not (Test-Path $disk)) {
    # Bulut imajının disk kimliği sıfırdır; önceki kopyadan kalan kaydı düşürmezsek klonlama reddedilir
    & $vb closemedium disk $Imaj 2>$null
    & $vb clonemedium disk $Imaj $disk --format VDI | Out-Null
    & $vb closemedium disk $Imaj 2>$null
    if (-not (Test-Path $disk)) { throw "Disk kopyalanamadı: $disk" }
    & $vb modifymedium disk $disk --resize ($DiskGB * 1024) | Out-Null
}
& $vb createvm --name $Ad --ostype Ubuntu_64 --basefolder $VmKok --register | Out-Null
& $vb modifyvm $Ad --memory $RamMB --cpus $Cpu --paravirtprovider kvm --nic1 intnet --intnet1 $Ag --nictype1 82540EM `
    --graphicscontroller vmsvga --vram 16 --audio-enabled off --uart1 0x3F8 4 --uartmode1 disconnected --boot1 disk --boot2 none
& $vb storagectl $Ad --name SATA --add sata --controller IntelAhci --portcount 2
& $vb storageattach $Ad --storagectl SATA --port 0 --device 0 --type hdd --medium $disk
& $vb storageattach $Ad --storagectl SATA --port 1 --device 0 --type dvddrive --medium "$klasor\seed.viso"
& $vb startvm $Ad --type headless
Write-Host "$Ad başlatıldı ($Ip, ağ: $Ag, rol: $Rol). İlerleme: /var/log/cloud-init-output.log, /var/log/rol-kurulum.log"
