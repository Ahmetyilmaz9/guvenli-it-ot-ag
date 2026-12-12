<?php
/*
 * pfSense: yönetim arayüzlerine YALNIZ ana makineden (VirtualBox NAT ağ geçidi 10.0.2.2) erişim.
 *   Ana makine 127.0.0.1:3000 -> Grafana, 127.0.0.1:8080 -> Zabbix, 127.0.0.1:8443 -> pfSense web arayüzü
 * VirtualBox tarafı: VBoxManage controlvm pfsense natpf1 "grafana,tcp,127.0.0.1,3000,,3000" (8080 ve 8443->443 için de)
 * WAN VirtualBox NAT arkasında olduğundan "özel ağları engelle" (blockpriv) kapatılır; kurallar kaynak olarak
 * yalnız 10.0.2.2 kabul eder. OT HMI bilerek dışarı açılmaz.
 * Kullanım (pfSense kabuğu): php -f yonetim-erisimi.php && /etc/rc.filter_configure_sync
 */
require_once("config.inc"); require_once("filter.inc");
echo "blockpriv once: " . (config_path_enabled('interfaces/wan', 'blockpriv') ? "acik" : "kapali") . "\n";
config_del_path('interfaces/wan/blockpriv');   // WAN, VirtualBox NAT (10.0.2.0/24): ozel adresler buradan gelir
$nat = array_values(array_filter(config_get_path('nat/rule', []), fn($k) => strpos($k['descr'] ?? '', '[YONETIM]') === false));
$fw  = array_values(array_filter(config_get_path('filter/rule', []), fn($k) => strpos($k['descr'] ?? '', '[YONETIM]') === false));
foreach ([['Grafana', '3000', '10.10.30.20', '3000'], ['Zabbix', '8080', '10.10.30.20', '8080']] as [$ad, $dis, $hedef, $ic]) {
  $nat[] = ['interface' => 'wan', 'ipprotocol' => 'inet', 'protocol' => 'tcp',
    'source' => ['address' => '10.0.2.2'], 'destination' => ['network' => 'wanip', 'port' => $dis],
    'target' => $hedef, 'local-port' => $ic, 'associated-rule-id' => 'pass',
    'descr' => "[YONETIM] $ad - yalniz ana makineden"];
}
// pfSense web arayuzu: yalniz ana makineden, WAN uzerinden (sunum icin)
array_unshift($fw, ['type' => 'pass', 'interface' => 'wan', 'ipprotocol' => 'inet', 'protocol' => 'tcp',
  'source' => ['address' => '10.0.2.2'], 'destination' => ['network' => 'wanip', 'port' => '443'],
  'descr' => '[YONETIM] pfSense arayuzu - yalniz ana makineden', 'tracker' => '999101']);
config_set_path('nat/rule', $nat); config_set_path('filter/rule', $fw);
write_config("Yonetim erisimi: Grafana, Zabbix, pfSense arayuzu yalniz ana makineden");
echo "tamam\n";
