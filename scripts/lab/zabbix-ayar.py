#!/usr/bin/env python3
"""Zabbix 7.0 laboratuvar ayarı (mon01 üzerinde çalışır, yalnız standart kütüphane).

- Admin parolasını değiştirir (ilk çalıştırmada varsayılan 'zabbix' ile girer)
- Konteynerdeki ajanın arayüzünü düzeltir
- dc01, pfsense, plc01 için ICMP erişilebilirlik izleme
- plc01 için Modbus TCP ile tank seviyesi, güvenlik sınırı ve bobin durumları
- Tetikleyiciler: cihaz erişilemiyor, PLC güvenlik sınırı değişti (olası saldırı), tank taşma seviyesinde

Kullanım: sudo env ZABBIX_ADMIN=<yeni-parola> python3 zabbix-ayar.py
Tekrar çalıştırılabilir: var olan kayıtları atlar.
"""
import json
import os
import urllib.request

URL = os.environ.get("ZABBIX_URL", "http://127.0.0.1:8080/api_jsonrpc.php")
YENI = os.environ["ZABBIX_ADMIN"]
PLC = "10.10.70.10"
AJAN = "zabbix-agent2"  # docker ağı içinde ajanın adı
_id = 0
_token = None


def api(method, params):
    global _id
    _id += 1
    req = urllib.request.Request(
        URL,
        json.dumps({"jsonrpc": "2.0", "method": method, "params": params, "id": _id}).encode(),
        {"Content-Type": "application/json-rpc"},
    )
    if _token and method != "user.login":
        req.add_header("Authorization", f"Bearer {_token}")
    yanit = json.load(urllib.request.urlopen(req, timeout=30))
    if "error" in yanit:
        raise RuntimeError(f"{method}: {yanit['error']}")
    return yanit["result"]


def giris():
    global _token
    for parola in (YENI, "zabbix"):
        try:
            _token = api("user.login", {"username": "Admin", "password": parola})
            break
        except RuntimeError:
            continue
    else:
        raise SystemExit("Zabbix'e giriş yapılamadı")
    if parola == "zabbix":
        admin = api("user.get", {"filter": {"username": "Admin"}})[0]["userid"]
        api("user.update", {"userid": admin, "current_passwd": "zabbix", "passwd": YENI})
        print("Admin parolası değiştirildi")
        _token = api("user.login", {"username": "Admin", "password": YENI})


def grup(ad):
    g = api("hostgroup.get", {"filter": {"name": [ad]}})
    return g[0]["groupid"] if g else api("hostgroup.create", {"name": ad})["groupids"][0]


def konak(ad, ip, grupid, ajan_dns=False):
    h = api("host.get", {"filter": {"host": [ad]}, "selectInterfaces": ["interfaceid"]})
    if h:
        return h[0]["hostid"], h[0]["interfaces"][0]["interfaceid"]
    arayuz = {"type": 1, "main": 1, "port": "10050",
              "useip": 0 if ajan_dns else 1, "ip": "" if ajan_dns else ip, "dns": AJAN if ajan_dns else ""}
    hid = api("host.create", {"host": ad, "groups": [{"groupid": grupid}], "interfaces": [arayuz]})["hostids"][0]
    iid = api("hostinterface.get", {"hostids": hid})[0]["interfaceid"]
    print(f"konak eklendi: {ad}")
    return hid, iid


def oge(hid, iid, ad, anahtar, **ek):
    if api("item.get", {"hostids": hid, "filter": {"key_": anahtar}}):
        return api("item.get", {"hostids": hid, "filter": {"key_": anahtar}})[0]["itemid"]
    p = {"hostid": hid, "name": ad, "key_": anahtar, "delay": "10s", "type": 3, "value_type": 3}
    if ek.get("type") not in (7, 18):  # aktif ve bağımlı öğeler arayüzsüz
        p["interfaceid"] = iid
    p.update(ek)
    return api("item.create", p)["itemids"][0]


def tetik(ad, ifade, onem, aciklama=""):
    if api("trigger.get", {"filter": {"description": [ad]}}):
        return
    api("trigger.create", {"description": ad, "expression": ifade, "priority": onem, "comments": aciklama})
    print(f"tetikleyici: {ad}")


giris()

# Zabbix sunucusunun kendi ajanı ayrı konteynerde: arayüzü DNS adına çevir
zs = api("host.get", {"filter": {"host": ["Zabbix server"]}, "selectInterfaces": ["interfaceid"]})
if zs:
    api("hostinterface.update", {"interfaceid": zs[0]["interfaces"][0]["interfaceid"], "useip": 0, "dns": AJAN, "ip": ""})

g_sunucu = grup("Fabrika/Sunucu")
g_ag = grup("Fabrika/Ag")
g_ot = grup("Fabrika/OT")

for ad, ip, g in (("dc01", "10.10.30.10", g_sunucu), ("pfsense", "10.10.30.1", g_ag)):
    hid, iid = konak(ad, ip, g)
    oge(hid, iid, "Erişilebilirlik (ICMP)", "icmpping", delay="30s")
    oge(hid, iid, "Gecikme (ICMP)", "icmppingsec", delay="30s", value_type=0, units="s")
    tetik(f"{ad} erişilemiyor", f"max(/{ad}/icmpping,2m)=0", 4)

# PLC: Modbus okumaları ajan üzerinden (agent2 modbus eklentisi)
hid, iid = konak("plc01", PLC, g_ot, ajan_dns=True)
oge(hid, iid, "Erişilebilirlik (ICMP)", f"icmpping[{PLC}]", delay="30s")
tetik("plc01 erişilemiyor", f"max(/plc01/icmpping[{PLC}],2m)=0", 4)

kayit = oge(hid, iid, "Modbus: holding register 0-1", f"modbus.get[tcp://{PLC}:502,1,3,0,2,uint16,be,0]",
            type=0, value_type=4, delay="5s", history="1d")
bobin = oge(hid, iid, "Modbus: bobinler 0-3", f"modbus.get[tcp://{PLC}:502,1,1,0,4,bit,be,0]",
            type=0, value_type=4, delay="5s", history="1d")


def bagimli(ad, anahtar, ana, yol, birim=""):
    return oge(hid, iid, ad, anahtar, type=18, master_itemid=ana, units=birim, delay="0",
               preprocessing=[{"type": 12, "params": yol, "error_handler": 0, "error_handler_params": ""}])


bagimli("Tank seviyesi", "tank.seviye", kayit, "$[0]")
bagimli("Tank üst sınırı (güvenlik kilidi)", "tank.ust_sinir", kayit, "$[1]")
bagimli("Pompa", "tank.pompa", bobin, "$[0]")
bagimli("Vana", "tank.vana", bobin, "$[1]")
bagimli("Taşma", "tank.tasma", bobin, "$[3]")

tetik("PLC güvenlik sınırı değiştirildi (olası yetkisiz Modbus yazma)",
      "last(/plc01/tank.ust_sinir)<>850", 5,
      "Üst sınır yalnız mühendislik istasyonundan değiştirilebilir; beklenmeyen değişiklik saldırı belirtisidir.")
tetik("Tank taşma seviyesinde", "last(/plc01/tank.seviye)>=950 or last(/plc01/tank.tasma)=1", 5)
tetik("Tank yüksek seviye", "last(/plc01/tank.seviye)>=850", 3)
# OT IDS: Suricata alarmlarını (eve.json) sunucunun ajanı aktif log öğesiyle okur
if zs:
    zhid = zs[0]["hostid"]
    zid = zs[0]["interfaces"][0]["interfaceid"]
    ids = "log[/var/log/suricata/eve.json,FABRIKA-OT,,,skip]"
    oge(zhid, zid, "OT IDS (Suricata) alarmları", ids, type=7, value_type=2, delay="5s", history="7d")
    tetik("OT IDS: Modbus saldırısı tespit edildi (Suricata)",
          f'count(/Zabbix server/{ids},2m,"like","FABRIKA-OT Modbus yazma")>0', 5,
          "OT ağına ağ üzerinden Modbus yazma isteği geldi. Kaynak IP alarm kaydında.")
    tetik("OT IDS: yetkisiz kaynaktan Modbus / tarama",
          f'count(/Zabbix server/{ids},2m,"regexp","Yetkisiz kaynaktan|port taramasi")>0', 4)
print("Zabbix ayarı tamam")
