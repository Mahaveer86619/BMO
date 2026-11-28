"""
Stage 1, Step 5b — amp tone loop + Wi-Fi + BLE, all at once (until Ctrl-C)

Loops the 400/800/1600 Hz beeps from 03_i2s_tone_test.py forever (handy while probing VIN/GND with a
meter), keeps Wi-Fi connected, and scans BLE for TARGET_NAME, connecting over GATT when it shows up.

The Pico W's MicroPython only speaks Bluetooth Low Energy. Classic-only devices (most speakers, headphones
and a phone's normal "discoverable" mode) never appear here, and audio can't be streamed to them.

Needs wifi_secrets.py on the board. Wiring: same as 03_i2s_tone_test.py.

Run live:
  make -C firmware run FILE=tests/03b_amp_loop_wifi_bt.py
"""

from machine import I2S, Pin
from micropython import const
import bluetooth
import math
import network
import struct
import time

try:
    from wifi_secrets import SSID, PASSWORD
except ImportError:
    raise SystemExit("Missing wifi_secrets.py on the board — upload it first (see firmware/README.md)")

TARGET_NAME = "Mahaveer's ZERO"
RATE = 16000
# ~25% of full scale: loud enough to hear clearly without browning out USB power.
AMPLITUDE = 8000
SECONDS_PER_TONE = 2

_IRQ_SCAN_RESULT = const(5)
_IRQ_SCAN_DONE = const(6)
_IRQ_PERIPHERAL_CONNECT = const(7)
_IRQ_PERIPHERAL_DISCONNECT = const(8)
_IRQ_GATTC_SERVICE_RESULT = const(9)
_IRQ_GATTC_SERVICE_DONE = const(10)
_ADV_SHORT_NAME = const(0x08)
_ADV_COMPLETE_NAME = const(0x09)


def adv_name(payload):
    i = 0
    while i + 1 < len(payload):
        length = payload[i]
        if length == 0:
            break
        if payload[i + 1] in (_ADV_SHORT_NAME, _ADV_COMPLETE_NAME):
            return bytes(payload[i + 2 : i + 1 + length]).decode("utf-8", "replace")
        i += 1 + length
    return None


class Ble:
    def __init__(self, target):
        self.target = target
        self.found = None
        self.conn = None
        self.scanning = False
        self.names_seen = set()
        self.ble = bluetooth.BLE()
        self.ble.active(True)
        self.ble.irq(self._irq)

    def _irq(self, event, data):
        if event == _IRQ_SCAN_RESULT:
            addr_type, addr, _adv_type, rssi, adv_data = data
            name = adv_name(adv_data)
            if name:
                self.names_seen.add(name)
            if name == self.target and self.found is None and self.conn is None:
                # addr is a memoryview into a buffer the stack reuses, so copy it
                self.found = (addr_type, bytes(addr), rssi)
                self.ble.gap_scan(None)  # pyright: ignore[reportArgumentType]
        elif event == _IRQ_SCAN_DONE:
            self.scanning = False
        elif event == _IRQ_PERIPHERAL_CONNECT:
            self.conn = data[0]
            print("BLE: connected to", self.target)
            self.ble.gattc_discover_services(self.conn)
        elif event == _IRQ_PERIPHERAL_DISCONNECT:
            print("BLE: disconnected from", self.target)
            self.conn = None
            self.found = None
        elif event == _IRQ_GATTC_SERVICE_RESULT:
            print("BLE:   service", data[3])
        elif event == _IRQ_GATTC_SERVICE_DONE:
            print("BLE: service discovery done")

    def step(self):
        # gap_connect/gap_scan aren't safe to start from inside the IRQ, so the main loop drives them.
        if self.conn is not None:
            return
        if self.found is not None and not self.scanning:
            addr_type, addr, rssi = self.found
            print("BLE: found", self.target, "at", rssi, "dBm, connecting...")
            try:
                self.ble.gap_connect(addr_type, addr)
            except OSError as e:
                print("BLE: connect failed:", e)
                self.found = None
        elif self.found is None and not self.scanning:
            self.scanning = True
            # 0 = scan until stopped; active scan so names in scan responses are seen too
            self.ble.gap_scan(0, 30000, 30000, True)

    def status(self):
        if self.conn is not None:
            return "connected"
        return "searching ({} named devices seen)".format(len(self.names_seen))


def wifi_step(wlan):
    if wlan.isconnected():
        return "connected " + wlan.ifconfig()[0]
    if wlan.status() != network.STAT_CONNECTING:
        wlan.connect(SSID, PASSWORD)
    return "connecting..."


def tone_chunk(freq):
    # Frequencies that divide RATE evenly give a seamless loop from a short buffer.
    period = RATE // freq
    samples = [int(AMPLITUDE * math.sin(2 * math.pi * i / period)) for i in range(period)]
    return struct.pack("<" + "h" * period, *samples) * (1024 // period)


wlan = network.WLAN(network.STA_IF)
wlan.active(True)
ble = Ble(TARGET_NAME)
chunks = [(freq, tone_chunk(freq)) for freq in (400, 800, 1600)]
audio_out = I2S(
    0,
    sck=Pin(10),
    ws=Pin(11),
    sd=Pin(12),
    mode=I2S.TX,
    bits=16,
    format=I2S.MONO,
    rate=RATE,
    ibuf=4096,
)

print("Looping beeps on BCLK=GP10 LRC=GP11 DIN=GP12, amplitude", AMPLITUDE, "- Ctrl-C to stop")
cycle = 0
try:
    while True:
        cycle += 1
        for freq, chunk in chunks:
            end = time.ticks_add(time.ticks_ms(), SECONDS_PER_TONE * 1000)
            while time.ticks_diff(end, time.ticks_ms()) > 0:
                audio_out.write(chunk)
            ble.step()
            time.sleep_ms(300)
        print("cycle {} | Wi-Fi: {} | BLE '{}': {}".format(cycle, wifi_step(wlan), TARGET_NAME, ble.status()))
        if cycle % 5 == 0 and ble.conn is None and ble.names_seen:
            print("  BLE names seen so far:", ", ".join(sorted(ble.names_seen)))
finally:
    audio_out.deinit()
    ble.ble.active(False)
