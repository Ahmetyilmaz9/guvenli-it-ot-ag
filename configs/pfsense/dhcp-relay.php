<?php
/*
 * pfSense: Ofis, Misafir ve OT bölgelerinde DHCP isteklerini DC01'e (10.10.30.10) aktar.
 * Kullanım (pfSense kabuğu):  php -f dhcp-relay.php
 * pfSense'in kendi DHCP sunucusu açıkken relay çalışmaz; bu yüzden önce kapatılır.
 * Kapsamlar DC'de tanımlıdır (scripts/powershell/02-dns-dhcp.ps1): Ofis istemcisi DNS olarak DC'yi,
 * misafir ve OT pfSense'i alır.
 */
require_once("config.inc"); require_once("services.inc"); require_once("interfaces.inc");
foreach (['lan', 'opt1', 'opt2', 'opt3'] as $if) {
    if (config_path_enabled("dhcpd/{$if}")) { config_del_path("dhcpd/{$if}/enable"); echo "dhcpd kapatildi: $if\n"; }
}
config_set_path('dhcrelay', ['enable' => '', 'interface' => 'lan,opt2,opt3', 'server' => '10.10.30.10']);
write_config("DHCP relay: Ofis, Misafir, OT -> DC01 (10.10.30.10)");
services_dhcpd_configure();
services_dhcrelay_configure();
echo "relay ayarlandi\n";
