# Pico W development in VS Code

The firmware is MicroPython on a Raspberry Pi Pico W. VS Code is the editor. `mpremote`, the official
MicroPython CLI, does the run/upload/REPL work. VS Code tasks wrap it, so you never leave the editor. Thonny
and the MicroPico extension aren't needed.

## 1. Tools

| Tool | Version | Where it comes from |
|---|---|---|
| mise | any | `winget install jdx.mise` |
| mpremote | latest (1.29 tested) | `mise install` (repo `mise.toml`) |
| uv | latest | `mise install` |
| VS Code | any | code.visualstudio.com |
| VS Code extensions | Python, Pylance | prompted from `firmware/.vscode/extensions.json` |
| MicroPython on the board | **1.29.0** | micropython.org/download/RPI_PICO_W |

Check with `mpremote version` and `uv --version`. Both run through mise's shims folder
(`%LOCALAPPDATA%\mise\shims`), which must be at the front of your user PATH. winget doesn't add it; see the
[quick start](README.md#quick-start-windows-11).

## 2. Flash MicroPython (once per board)

1. Hold **BOOTSEL**, plug the Pico into USB, and let go. A drive called `RPI-RP2` mounts.
2. Drag the Pico W `.uf2` (v1.29.0) onto it. The board reboots into MicroPython.
3. `mpremote connect list` should now show a `2e8a:0005` device on some `COMx`.

You only need BOOTSEL again to change the MicroPython version or recover a corrupted filesystem.

## 3. Editor autocomplete (stubs)

`machine`, `network`, `rp2` and the rest only exist on the board, so Pylance needs type stubs:

```powershell
cd firmware
uv venv
uv pip install "micropython-rp2-rpi_pico_w-stubs~=1.29.0"
```

You can also run the **Pico: Install editor stubs** task. Keep the stub version in line with the board's
MicroPython version.

`firmware/pyrightconfig.json` points Pylance at `.venv`. Its `typeshedPath` swaps CPython's stdlib for
MicroPython's, which is what makes `time.ticks_ms()` resolve. `lib/` and the firmware folder are on
`extraPaths`, so `import sh1106` and `import wifi_secrets` resolve too (the second only once you've created
the file).

## 4. Open the right folder

Open **`firmware/`**, not the repo root: `code firmware`. The tasks and settings live in
`firmware/.vscode/`, and Pylance only reads `pyrightconfig.json` from the folder you opened. If you open the
repo root, the Pico tasks won't appear and the `machine` imports go red.

## 5. Everyday use

| Action | How |
|---|---|
| Run the open file on the Pico (not saved to flash) | **Ctrl+Shift+B** (task *Pico: Run current file*) |
| Serial REPL / live `print()` output | Task *Pico: REPL / monitor*. Ctrl+] to exit |
| Copy the open file to the board's flash | Task *Pico: Copy current file to board* |
| Push the drivers in `lib/` | Task *Pico: Sync lib/ to board* |
| Push Wi-Fi credentials | Task *Pico: Upload wifi_secrets.py* |
| See what's on the board | Task *Pico: List files on board* |
| Reboot | Task *Pico: Soft reset* (re-runs `main.py`) or *Pico: Hard reset* |
| Find the COM port | Task *Pico: List serial ports* |

Open the other tasks with Ctrl+Shift+P → **Tasks: Run Task**. The same commands exist as `make pico-*`
targets at the repo root for terminal use.

**Port selection:** tasks use `bmo.picoPort` from `firmware/.vscode/settings.json`, which defaults to `auto`
(first USB serial device). Once the VC-02's CH340 adapter is plugged in too, `auto` may pick the wrong one.
Set it to the Pico's port, for example `"COM4"`.

**One program per port:** while the REPL task terminal is open, every other task fails with "could not
open port". Close (trash-can) the REPL terminal first.

## 6. Wi-Fi secrets

```powershell
cd firmware
copy wifi_secrets.example.py wifi_secrets.py   # fill in SSID, password, SERVER_HOST (PC's LAN IP from ipconfig)
```

Then run the **Pico: Upload wifi_secrets.py** task. `mpremote run` sends only the one script, not the files
it imports, so `wifi_secrets.py` and `lib/sh1106.py` must already be on the board's flash. The file is
gitignored.

## 7. Bring-up test order

Run each with Ctrl+Shift+B as you wire the part. Wiring details are in each script's docstring and in
[Hardware.md](../design/Hardware.md).

| Script | Proves | Needs on board |
|---|---|---|
| `00_led_blink_test.py` | MicroPython + toolchain | nothing |
| `01_oled_test.py` | SH1106 OLED on I2C GP4/GP5 | `lib/sh1106.py` |
| `02b_radio_check.py` | Wi-Fi + BLE radios scan, no credentials | nothing |
| `02_wifi_test.py` | Wi-Fi join, prints IP | `wifi_secrets.py` |
| `02c_wifi_status_led.py` | Onboard LED shows Wi-Fi state: short blink + 1 s pause while connecting, 1 s on/1 s off once connected | `wifi_secrets.py` |
| `03_i2s_tone_test.py` | MAX98357 amp + speaker: 3 beeps 400/800/1600 Hz | nothing |
| `03b_amp_loop_wifi_bt.py` | Beeps loop forever + Wi-Fi + BLE search for a named device (Ctrl-C to stop) | `wifi_secrets.py` |
| `05_mic_test.py` | MAX9814 on GP26 | nothing |
| `06_uart_vc02_test.py` | VC-02 wake bytes on UART GP0/GP1 | nothing |
| `07_battery_test.py` | Battery divider | nothing |
| `08_server_reachability_test.py` | Checkpoint A: Pico → server health | `wifi_secrets.py`, server up |
| `09_health_display.py` | Health on the OLED | both of the above |

When something fails, check [troubleshooting.md](troubleshooting.md) before rewiring.
