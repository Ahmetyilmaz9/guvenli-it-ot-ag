"""Zabbix durum özeti: izlenen öğeler, açık sorunlar ve son olaylar (mon01 üzerinde, Z=<Admin parolası>)."""
import json, os, urllib.request
U = "http://127.0.0.1:8080/api_jsonrpc.php"
def api(m, p, t=None):
    r = urllib.request.Request(U, json.dumps({"jsonrpc": "2.0", "method": m, "params": p, "id": 1}).encode(), {"Content-Type": "application/json-rpc"})
    if t: r.add_header("Authorization", "Bearer " + t)
    return json.load(urllib.request.urlopen(r))["result"]
t = api("user.login", {"username": "Admin", "password": os.environ["Z"]})
out = []
for i in api("item.get", {"output": ["name", "lastvalue", "state", "error"], "selectHosts": ["host"], "sortfield": "name"}, t):
    if i["hosts"][0]["host"] in ("dc01", "pfsense", "plc01", "Zabbix server") and (i["hosts"][0]["host"] != "Zabbix server" or "Zabbix agent ping" in i["name"]):
        out.append(f'{i["hosts"][0]["host"]:14} {i["name"][:45]:45} = {i["lastvalue"]:>10} {i["error"][:60]}')
for p in api("problem.get", {"output": ["name", "severity"]}, t):
    out.append("PROBLEM: " + p["name"])
import time
for e in api("event.get", {"output": ["clock", "name", "value"], "source": 0, "object": 0, "sortfield": ["clock"], "sortorder": "DESC", "limit": 12}, t):
    out.append("OLAY " + time.strftime("%H:%M:%S", time.localtime(int(e["clock"]))) + (" BASLADI  " if e["value"] == "1" else " COZULDU  ") + e["name"])
data = "\n".join(out).encode()
urllib.request.urlopen(urllib.request.Request("http://10.0.2.2:8099/in/zabbix.txt", data, method="PUT"))
print("gonderildi")
