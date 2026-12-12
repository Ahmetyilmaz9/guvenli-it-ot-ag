#!/usr/bin/env python3
"""Zabbix 7.0: Telegram uyarı kanalı (mon01 üzerinde çalışır, yalnız standart kütüphane).

- Zabbix ile gelen "Telegram" medya tipini etkinleştirir
- Admin kullanıcısına Telegram medyası ekler (sohbet kimliği verildiyse)
- "Fabrika uyarıları -> Telegram" eylemi: Uyarı ve üstü her sorun ve düzelme mesajı gönderilir
- api.telegram.org'a erişimi denetler

Bot tokenı bu betiğe VERİLMEZ ve depoya yazılmaz: Zabbix arayüzünde
Uyarılar > Medya tipleri > Telegram > api_token alanına elle girilir.

Kullanım: sudo env ZABBIX_ADMIN=<parola> [TG_CHAT=<sohbet-kimliği>] python3 zabbix-telegram.py
Tekrar çalıştırılabilir.
"""
import json
import os
import urllib.error
import urllib.request

URL = os.environ.get("ZABBIX_URL", "http://127.0.0.1:8080/api_jsonrpc.php")
CHAT = os.environ.get("TG_CHAT", "").strip()
EYLEM = "Fabrika uyarilari -> Telegram"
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


_token = api("user.login", {"username": "Admin", "password": os.environ["ZABBIX_ADMIN"]})

# 1) Medya tipi
mt = api("mediatype.get", {"filter": {"name": "Telegram"}, "output": ["mediatypeid", "status", "parameters"],
                           "selectParameters": "extend"})
if not mt:
    raise SystemExit("Telegram medya tipi bulunamadı (Zabbix 7.0 ile gelmesi gerekirdi)")
mtid = mt[0]["mediatypeid"]
api("mediatype.update", {"mediatypeid": mtid, "status": 0})
token_var = any(p["name"] == "api_token" and p["value"] not in ("", "<PLACE YOUR TOKEN>") for p in mt[0]["parameters"])
print(f"Telegram medya tipi etkin (id {mtid}); bot tokenı girilmiş mi: {'evet' if token_var else 'HAYIR'}")

# 2) Admin medyası
admin = api("user.get", {"filter": {"username": "Admin"}, "selectMedias": "extend"})[0]
medyalar = [{k: m[k] for k in ("mediatypeid", "sendto", "active", "severity", "period")} for m in admin["medias"]]
var = [m for m in medyalar if m["mediatypeid"] == mtid]
if CHAT:
    medyalar = [m for m in medyalar if m["mediatypeid"] != mtid]
    medyalar.append({"mediatypeid": mtid, "sendto": CHAT, "active": 0, "severity": 63, "period": "1-7,00:00-24:00"})
    api("user.update", {"userid": admin["userid"], "medias": medyalar})
    print("Admin'e Telegram medyası eklendi")
else:
    print("Admin Telegram medyası:", "var" if var else "YOK (TG_CHAT ile yeniden çalıştır)")

# 3) Eylem
if api("action.get", {"filter": {"name": EYLEM}}):
    print("Eylem zaten var")
else:
    islem = {"operationtype": 0, "opmessage": {"default_msg": 1, "mediatypeid": mtid},
             "opmessage_usr": [{"userid": admin["userid"]}]}
    api("action.create", {
        "name": EYLEM, "eventsource": 0, "status": 0, "esc_period": "1h",
        "filter": {"evaltype": 0, "conditions": [{"conditiontype": 4, "operator": 5, "value": "2"}]},
        "operations": [islem],
        "recovery_operations": [{"operationtype": 0, "opmessage": {"default_msg": 1, "mediatypeid": mtid},
                                 "opmessage_usr": [{"userid": admin["userid"]}]}],
    })
    print("Eylem oluşturuldu: Uyarı ve üstü önemdeki sorunlar Telegram'a gider")

# 4) İnternet erişimi
try:
    urllib.request.urlopen("https://api.telegram.org", timeout=10)
    print("api.telegram.org erişilebilir")
except urllib.error.HTTPError as e:
    print(f"api.telegram.org erişilebilir (HTTP {e.code})")
except Exception as e:
    print(f"api.telegram.org ERİŞİLEMEDİ: {e}")
