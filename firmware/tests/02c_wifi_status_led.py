"""
Stage 1, Step 2c — Wi-Fi status on the onboard LED, nothing else wired

Before Wi-Fi connects: short blink, 1 s pause, repeat. Once connected: 1 s on, 1 s off. Falls back to
short blinks and reconnects if the connection drops. Needs wifi_secrets.py on the board.

Run live:
  make -C firmware run FILE=tests/02c_wifi_status_led.py
"""

from machine import Pin
import network
import time

try:
    from wifi_secrets import SSID, PASSWORD
except ImportError:
    raise SystemExit("Missing wifi_secrets.py on the board — upload it first (see firmware/README.md)")

SHORT_BLINK_MS = 100
PAUSE_MS = 1000
CONNECTED_ON_MS = 1000
CONNECTED_OFF_MS = 1000
RETRY_AFTER_MS = 15000

led = Pin("LED", Pin.OUT)
wlan = network.WLAN(network.STA_IF)
wlan.active(True)
wlan.connect(SSID, PASSWORD)
print("Connecting to Wi-Fi - short blinks until connected")

was_connected = False
attempt_start = time.ticks_ms()
try:
    while True:
        if wlan.isconnected():
            if not was_connected:
                print("Connected:", wlan.ifconfig()[0], "- slow 1 s blink")
                was_connected = True
            led.on()
            time.sleep_ms(CONNECTED_ON_MS)
            led.off()
            time.sleep_ms(CONNECTED_OFF_MS)
            continue

        if was_connected:
            print("Wi-Fi lost - back to short blinks, reconnecting")
            was_connected = False
            wlan.connect(SSID, PASSWORD)
            attempt_start = time.ticks_ms()
        elif time.ticks_diff(time.ticks_ms(), attempt_start) > RETRY_AFTER_MS:
            print("Still not connected (status {}), retrying".format(wlan.status()))
            wlan.disconnect()
            wlan.connect(SSID, PASSWORD)
            attempt_start = time.ticks_ms()
        led.on()
        time.sleep_ms(SHORT_BLINK_MS)
        led.off()
        time.sleep_ms(PAUSE_MS)
finally:
    led.off()
