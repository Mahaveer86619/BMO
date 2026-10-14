"""
Stage 1, Step 5 — MAX98357 I2S Amplifier (see docs/design/Hardware.md#Step 5)

Wiring (needs 5V — VSYS, not 3V3):
  MAX98357 VIN  -> Pico VSYS (pin 39)
  MAX98357 GND  -> Pico GND
  MAX98357 BCLK -> Pico GP10 (pin 14)
  MAX98357 LRC  -> Pico GP11 (pin 15)
  MAX98357 DIN  -> Pico GP12 (pin 16)
  Speaker +/-   -> MAX98357 OUT+/OUT-

Run live:
  make pico-run FILE=tests/03_i2s_tone_test.py
"""

from machine import I2S, Pin
import struct
import math
import time

RATE = 16000
# ~25% of full scale: loud enough to hear clearly without browning out USB power.
AMPLITUDE = 8000
SECONDS_PER_TONE = 2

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


def tone_chunk(freq):
    # Frequencies that divide RATE evenly give a seamless loop from a short buffer.
    period = RATE // freq
    samples = [int(AMPLITUDE * math.sin(2 * math.pi * i / period)) for i in range(period)]
    return struct.pack("<" + "h" * period, *samples) * (1024 // period)


print("MAX98357 test: BCLK=GP10 LRC=GP11 DIN=GP12, amplitude", AMPLITUDE)
try:
    for freq in (400, 800, 1600):
        chunk = tone_chunk(freq)
        print("Playing", freq, "Hz for", SECONDS_PER_TONE, "s...")
        end = time.ticks_add(time.ticks_ms(), SECONDS_PER_TONE * 1000)
        while time.ticks_diff(end, time.ticks_ms()) > 0:
            audio_out.write(chunk)
        time.sleep_ms(300)
    print("Done. Heard three rising beeps -> amp OK.")
    print("Silent -> check VIN on VSYS + GND. Buzz/noise -> check BCLK/LRC/DIN. Pico resets -> USB power too weak.")
finally:
    audio_out.deinit()
