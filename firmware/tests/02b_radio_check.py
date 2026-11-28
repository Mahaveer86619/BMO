"""
Stage 1, Step 2b — radio check: Wi-Fi + Bluetooth, no credentials needed

Scans for nearby Wi-Fi networks and BLE advertisers, which proves the CYW43 radio works for both
before 02_wifi_test.py needs wifi_secrets.py. Nothing needs wiring.

Run live:
  make -C firmware run FILE=tests/02b_radio_check.py
"""

import bluetooth
import network
import time
import ubinascii
from micropython import const

_IRQ_SCAN_RESULT = const(5)
_IRQ_SCAN_DONE = const(6)
BLE_SCAN_MS = 5000

wlan = network.WLAN(network.STA_IF)
wlan.active(True)
print("Wi-Fi MAC:", ubinascii.hexlify(wlan.config("mac"), ":").decode())
networks = sorted(wlan.scan(), key=lambda n: n[3], reverse=True)
print("Wi-Fi networks found:", len(networks))
for ssid, _bssid, channel, rssi, _security, _hidden in networks[:10]:
    print("  {:>4} dBm  ch{:<2}  {}".format(rssi, channel, ssid.decode() or "<hidden>"))

seen = {}
scan_done = False


def on_ble(event, data):
    global scan_done
    if event == _IRQ_SCAN_RESULT:
        _addr_type, addr, _adv_type, rssi, _adv_data = data
        # addr is a memoryview into a buffer the stack reuses, so copy it
        seen[bytes(addr)] = rssi
    elif event == _IRQ_SCAN_DONE:
        scan_done = True


ble = bluetooth.BLE()
ble.active(True)
ble.irq(on_ble)
print("BLE MAC:", ubinascii.hexlify(ble.config("mac")[1], ":").decode())
ble.gap_scan(BLE_SCAN_MS, 30000, 30000)
while not scan_done:
    time.sleep_ms(100)
ble.active(False)
print("BLE advertisers found in {} s: {}".format(BLE_SCAN_MS // 1000, len(seen)))

print("RESULT: Wi-Fi radio", "OK" if networks else "FAIL (no networks seen)", "| BLE radio OK")
