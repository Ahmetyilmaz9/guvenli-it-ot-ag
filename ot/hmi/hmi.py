"""Tank dolum hattı operatör ekranı (HMI).
PLC'ye Modbus TCP ile bağlanır; seviyeyi gösterir, pompa ve vanayı kumanda eder.
Çalıştırma: python3 hmi.py  (PLC_IP ortam değişkeni, varsayılan 127.0.0.1) -> http://<ip>:8000
"""
import os
from flask import Flask, jsonify, request, send_file
from pymodbus.client import ModbusTcpClient

PLC = os.environ.get("PLC_IP", "127.0.0.1")
app = Flask(__name__)


def plc():
    c = ModbusTcpClient(PLC, port=502, timeout=2)
    c.connect()
    return c


@app.get("/")
def index():
    return send_file(os.path.join(os.path.dirname(__file__), "index.html"))


@app.get("/api/durum")
def durum():
    c = plc()
    try:
        hr = c.read_holding_registers(0, count=2)
        co = c.read_coils(0, count=4)
        if hr.isError() or co.isError():
            return jsonify(baglanti=False), 503
        return jsonify(baglanti=True, seviye=hr.registers[0], ust_sinir=hr.registers[1],
                       pompa=co.bits[0], vana=co.bits[1], alarm=co.bits[2], tasma=co.bits[3])
    except Exception:
        return jsonify(baglanti=False), 503
    finally:
        c.close()


@app.post("/api/<cihaz>")
def kumanda(cihaz):
    adres = {"pompa": 0, "vana": 1}.get(cihaz)
    if adres is None:
        return jsonify(hata="bilinmeyen cihaz"), 404
    deger = bool(request.get_json(force=True).get("acik"))
    c = plc()
    try:
        r = c.write_coil(adres, deger)
        return jsonify(tamam=not r.isError())
    finally:
        c.close()


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
