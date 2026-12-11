<#
  04 - Grup ilkeleri
  - Parola ve hesap kilitleme politikası (Default Domain Policy)
  - USB depolama engeli (bilgisayar ilkesi, Ofis bilgisayarları)
  - 10 dakikada parolalı ekran kilidi (kullanıcı ilkesi, tüm kullanıcılar)
#>
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory, GroupPolicy
$kok = (Get-ADDomain).DistinguishedName

Set-ADDefaultDomainPasswordPolicy -Identity fabrika.local -MinPasswordLength 12 -ComplexityEnabled $true `
    -MaxPasswordAge 90.00:00:00 -PasswordHistoryCount 10 `
    -LockoutThreshold 5 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00

function GPO([string]$ad, [string]$hedef) {
    $g = Get-GPO -Name $ad -ErrorAction SilentlyContinue
    if (-not $g) { $g = New-GPO -Name $ad }
    if (-not ((Get-GPInheritance -Target $hedef).GpoLinks.DisplayName -contains $ad)) {
        New-GPLink -Name $ad -Target $hedef | Out-Null
    }
    $g
}

$usb = GPO 'BT - USB Depolama Engeli' "OU=Ofis,OU=Bilgisayarlar,OU=Fabrika,$kok"
Set-GPRegistryValue -Name $usb.DisplayName -Key 'HKLM\Software\Policies\Microsoft\Windows\RemovableStorageDevices' `
    -ValueName 'Deny_All' -Type DWord -Value 1 | Out-Null

$kilit = GPO 'BT - Ekran Kilidi 10 dk' "OU=Kullanicilar,OU=Fabrika,$kok"
$k = 'HKCU\Software\Policies\Microsoft\Windows\Control Panel\Desktop'
Set-GPRegistryValue -Name $kilit.DisplayName -Key $k -ValueName 'ScreenSaveActive'    -Type String -Value '1'   | Out-Null
Set-GPRegistryValue -Name $kilit.DisplayName -Key $k -ValueName 'ScreenSaverIsSecure' -Type String -Value '1'   | Out-Null
Set-GPRegistryValue -Name $kilit.DisplayName -Key $k -ValueName 'ScreenSaveTimeOut'   -Type String -Value '600' | Out-Null
Set-GPRegistryValue -Name $kilit.DisplayName -Key $k -ValueName 'SCRNSAVE.EXE'        -Type String -Value 'scrnsave.scr' | Out-Null

Get-GPO -All | Sort-Object DisplayName | Format-Table DisplayName, GpoStatus, ModificationTime -AutoSize
