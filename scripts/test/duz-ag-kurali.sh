#!/bin/sh
# pfSense üzerinde: sh duz-ag-kurali.sh ac|kapat
# "Segmentasyon olmasaydı" senaryosu için OFIS -> OT'ye izin veren geçici [DEMO] kuralını ekler / kaldırır.
cat > /tmp/d.php <<'PHP'
<?php
require_once("config.inc");
$r = config_get_path('filter/rule', []);
$r = array_values(array_filter($r, fn($k) => strpos($k['descr'] ?? '', '[DEMO]') === false));
if (($argv[1] ?? '') === 'ac') {
  array_unshift($r, ['type' => 'pass', 'interface' => 'lan', 'ipprotocol' => 'inet',
    'source' => ['network' => 'lan'], 'destination' => ['network' => 'opt3'],
    'descr' => '[DEMO] DUZ AG SIMULASYONU - segmentasyon yok', 'tracker' => '999001', 'log' => '']);
}
config_set_path('filter/rule', $r);
write_config("demo kurali: " . ($argv[1] ?? ''));
echo "demo kurali: " . ($argv[1] ?? '') . "\n";
PHP
php -f /tmp/d.php "$1"
/etc/rc.filter_configure_sync
echo "aktif DEMO kurali: $(pfctl -sr | grep -c DEMO)"
