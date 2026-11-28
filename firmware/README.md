# BMO Firmware — Dev Workflow

This is the MicroPython side of BMO, edited in **VS Code** (or Zed) with **mpremote** for upload/run/monitor —
no Thonny needed. **VS Code setup, tasks and troubleshooting: [docs/setup-guide/pico-vscode.md](../docs/setup-guide/pico-vscode.md)**
(open this `firmware/` folder in VS Code; Ctrl+Shift+B runs the current file on the board). Thonny and mpremote both talk to the board the same way (MicroPython's
raw-REPL protocol over USB serial); mpremote is the official CLI-first tool for exactly this workflow and is what
these scripts wrap.

## One-time setup

From the repo root:

```bash
mise install        # installs mpremote (plus uv/go) from the repo's mise.toml
mpremote version    # sanity check
```

Flash MicroPython onto the Pico W once (hold BOOTSEL, plug in USB, drag the `.uf2` from
https://micropython.org/download/RPI_PICO_W/ onto the mounted drive). After that, all uploads happen over the
normal USB-serial connection — no BOOTSEL needed again unless you brick the filesystem.

The Makefile connects with `mpremote connect auto` (first USB serial device). If that picks the wrong one —
usually because VC-02's CH340 is plugged in too — run `make port` to list devices and pass it explicitly:
`make run PORT=COM5 FILE=...` on Windows, `PORT=/dev/ttyACM0` on Linux. On Linux, a udev rule
(`/etc/udev/rules.d/99-pico.rules`) avoids needing `sudo`; Windows needs nothing extra.

## Layout

```
firmware/
  tests/       — standalone bring-up scripts, one per Stage 1 hardware checklist item (see docs/design/BMO – Full Build Roadmap.md)
  tools/       — standalone Git Bash helpers for Windows: pico_check.sh (does the Pico register? blinks the LED if so), usb_watch.sh (logs every USB device plugged in/out)
  lib/         — shared drivers (e.g. sh1106.py) that need to live on the board's flash to be import-able
  main.py      — the real firmware entry point (not written yet — Stage 3 work, see project root notes)
  wifi_secrets.py  — gitignored; holds SSID/password, imported by scripts that need WiFi
```

## Everyday commands

```bash
make -C firmware help                          # list everything (root Makefile has pico-* aliases)
make -C firmware run FILE=tests/01_oled_test.py  # run a test script live — nothing is saved to flash
make -C firmware monitor                       # serial REPL / live print() output — Ctrl-] to exit
make -C firmware ls                            # what's actually on the board right now
make -C firmware put SRC=lib/sh1106.py         # copy one driver file onto the board's flash
make -C firmware upload                        # push lib/ + main.py, then reset the board into it
```

Same commands are wired into Zed as tasks — open the command palette (`ctrl-shift-p`) → **task: spawn** → pick one
of the "Pico: ..." tasks, or use the keybindings in `~/.config/zed/keymap.json` (added: `ctrl-alt-u` upload,
`ctrl-alt-r` run current file, `ctrl-alt-m` monitor, `ctrl-alt-l` list files). Output shows in Zed's integrated
terminal panel, so you never have to leave the editor.

## `wifi_secrets.py`

Copy `wifi_secrets.example.py` to `wifi_secrets.py` and fill it in. It's gitignored — don't hardcode credentials
into a script that gets committed. `SERVER_HOST` is the server PC's LAN IP (`ipconfig` on Windows,
`hostname -I` on Linux); it changes if your router re-DHCPs it.

**Then upload it to the board — this is easy to miss.** `make pico-run FILE=...` only sends the *one*
script file to the board; it doesn't also send local files that script `import`s. Any test that does
`from wifi_secrets import ...` needs the file actually present on the board's flash first, same as
`lib/sh1106.py`:

```bash
make -C firmware put SRC=wifi_secrets.py
```

Otherwise you'll get `ImportError: no module named 'wifi_secrets'` even though the file clearly exists
locally — it exists on your machine, just not yet on the board.

## Editor autocomplete for `machine` / `network` / `rp2` etc.

These modules only exist on the board — Zed's Python language server can't resolve them by default. Fix once:

```bash
cd firmware
uv venv
uv pip install "micropython-rp2-rpi_pico_w-stubs~=1.29.0"
```

(`uv` comes from the repo's `mise.toml`; keep the stub version matching the board's MicroPython.)

`pyrightconfig.json` points both Pylance (VS Code) and Zed at `firmware/.venv`, and swaps CPython's stdlib for
MicroPython's via `typeshedPath`.

## Test order (matches [[BMO – Full Build Roadmap]] Stage 1)

0. `00_led_blink_test.py` — onboard LED blink, before any wiring: proves MicroPython is running
1. `01_oled_test.py` — I2C scan + "BMO online" on the display (`01f_oled_test_loop.py` is the continuously-redrawing variant)
2. `02b_radio_check.py` — scan for Wi-Fi networks and BLE advertisers, no credentials needed: proves both radios work
2. `02_wifi_test.py` — connect to WiFi, print the assigned IP
2. `02c_wifi_status_led.py` — onboard LED shows Wi-Fi state: short blink + 1 s pause while connecting, 1 s on/off once connected
3. `03_i2s_tone_test.py` — three rising beeps (400/800/1600 Hz) out of the MAX98357 + speaker
3. `03b_amp_loop_wifi_bt.py` — beeps on a loop (handy while probing with a meter) + Wi-Fi + BLE search for a named device
4. `04_sound_sensor_test.py` — fallback-trigger AO threshold read (deprioritized; the DO pin is dead on this unit)
5. `05_mic_test.py` — MAX9814 ADC baseline + calibration helper
6. `06_uart_vc02_test.py` — confirm UART bytes arrive from VC-02 on wake phrase
7. `07_battery_test.py` — voltage divider read + percentage mapping

Run them in this order as you wire each component — it mirrors the hardware checklist exactly.

## Stage 2, Checkpoint A — server reachability

8. `08_server_reachability_test.py` — WiFi + a raw-socket `GET /api/v1/health` against the server. Needs only
   WiFi wired (not OLED/mic/amp/VC-02) and the server running (`make up` from repo root). This is the first
   real "Pico talks to the laptop" proof — do it before anything more complex, per
   [[BMO – Full Build Roadmap]]'s Stage 2.
9. `09_health_display.py` — continuous version of 8: polls health every 5s and shows server + Pico uptime on
   the OLED. Needs the OLED wired too.
