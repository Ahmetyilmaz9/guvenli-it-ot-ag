<?php
/*
 * pfSense 2.7 güvenlik duvarı kuralları (bölge tabanlı segmentasyon).
 * Çalıştırma (pfSense konsolu, 8 = Shell):  php /tmp/kurallar.php
 * Tekrar çalıştırılabilir: "[LAB]" etiketli eski kuralları silip yeniden yazar.
 *
 * Bölgeler: LAN = Ofis (10.10.20.0/24), OPT1 = Sunucu (10.10.30.0/24),
 *           OPT2 = Misafir (10.10.40.0/24), OPT3 = OT (10.10.70.0/24)
 * Kuralı olmayan her trafik pfSense'in varsayılan "engelle" kuralına düşer ve loglanır.
 */
require_once("config.inc");
require_once("filter.inc");
require_once("util.inc");

const TAG = "[LAB] ";

// 1) Bölge adları
$adlar = ['lan' => 'OFIS', 'opt1' => 'SUNUCU', 'opt2' => 'MISAFIR', 'opt3' => 'OT'];
foreach ($adlar as $if => $ad) {
    config_set_path("interfaces/{$if}/descr", $ad);
}

// 2) Takma ad: tüm iç bölgeler
$aliases = array_values(array_filter(config_get_path('aliases/alias', []),
    fn($a) => $a['name'] !== 'IC_AGLAR'));
$aliases[] = ['name' => 'IC_AGLAR', 'type' => 'network', 'address' => '10.10.0.0/16',
    'descr' => 'Tum ic bolgeler', 'detail' => 'Ofis, Sunucu, Misafir, OT'];
config_set_path('aliases/alias', $aliases);

// 3) Kurallar: önce eski [LAB] kurallarını ve pfSense'in "LAN her yere" varsayılanlarını sil
$rules = array_values(array_filter(config_get_path('filter/rule', []), function ($r) {
    $d = $r['descr'] ?? '';
    return strpos($d, TAG) !== 0
        && $d !== 'Default allow LAN to any rule'
        && $d !== 'Default allow LAN IPv6 to any rule';
}));

$t = (int)(microtime(true) * 100);
function kural($tip, $if, $kaynak, $hedef, $acik, $proto = null, $port = null, $log = false, $kapali = false) {
    global $t;
    $r = ['type' => $tip, 'interface' => $if, 'ipprotocol' => 'inet',
          'source' => $kaynak, 'destination' => $hedef,
          'descr' => TAG . $acik, 'tracker' => (string)($t++),
          'created' => ['time' => (string)time(), 'username' => 'kurallar.php']];
    if ($proto) $r['protocol'] = $proto;
    if ($port) $r['destination']['port'] = $port;
    if ($log) $r['log'] = '';
    if ($kapali) $r['disabled'] = '';
    return $r;
}
$net  = fn($if) => ['network' => $if];
$self = ['network' => '(self)'];
$internet = ['address' => 'IC_AGLAR', 'not' => ''];   // iç ağlar hariç her yer

$yeni = [
    // OFIS
    kural('pass',  'lan', $net('lan'), $self, 'Ofis DNS (pfSense)', 'tcp/udp', '53'),
    kural('pass',  'lan', $net('lan'), $net('opt1'), 'Ofis -> Sunucular (AD, DNS, dosya)'),
    kural('block', 'lan', $net('lan'), $net('opt3'), 'Ofisten OT\'ye erisim YASAK', null, null, true),
    kural('block', 'lan', $net('lan'), $net('opt2'), 'Ofisten misafire erisim yok', null, null, true),
    kural('pass',  'lan', $net('lan'), $internet, 'Ofis -> internet'),
    // SUNUCU
    kural('pass',  'opt1', $net('opt1'), ['any' => ''], 'Sunucular -> her yer (izleme, guncelleme)'),
    // MISAFIR
    kural('pass',  'opt2', $net('opt2'), $self, 'Misafir DNS (pfSense)', 'tcp/udp', '53'),
    kural('pass',  'opt2', $net('opt2'), $internet, 'Misafir yalniz internete'),
    // OT
    kural('pass',  'opt3', $net('opt3'), $self, 'OT DNS (pfSense)', 'tcp/udp', '53'),
    kural('pass',  'opt3', $net('opt3'), $self, 'OT saat esitleme (pfSense NTP)', 'udp', '123'),
    // Yalnız ilk kurulumda (paket indirme) elle etkinleştirilir; normalde KAPALI yazılır.
    kural('pass',  'opt3', $net('opt3'), $internet, 'GECICI: OT kurulum icin internet (kurulumdan sonra kapat)', null, null, false, true),
];

// Yeni kuralları en üste koy (anti-lockout kuralı pfSense'in kendi iç kuralıdır, etkilenmez)
config_set_path('filter/rule', array_merge($yeni, $rules));
write_config("kurallar.php: bolge kurallari");
filter_configure();
// Sonra kabukta:  /etc/rc.filter_configure_sync ; pfSsh.php playback svc restart unbound
echo "Tamam: " . count($yeni) . " kural yazildi.\n";
