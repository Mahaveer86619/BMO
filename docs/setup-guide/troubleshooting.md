# Troubleshooting log

Problems actually hit while setting up and developing BMO. Each entry starts with the symptom. Add new
entries at the top of the relevant section.

## Setup

**`uv` / `mpremote` not recognized right after `mise install` succeeded, or `go version` doesn't match
`mise.toml`**
mise's shims folder isn't on PATH, so nothing it installed can be found. Put it at the front of the user PATH
(see the [quick start](README.md#quick-start-windows-11)), reopen the terminal, and fully quit and reopen
VS Code. Check with `Get-Command uv, mpremote`; both should point into `mise\shims`.
If `go` still resolves to something like `C:\Program Files\Go\bin`, a system-wide Go is on the system PATH,
which Windows puts ahead of the user PATH. That's fine if other projects use it: the server's Go builds
inside Docker, so the host Go doesn't affect it. For host Go in BMO (`go test`, gopls), use
`mise x -- go <args>`, or add `mise activate pwsh | Out-String | Invoke-Expression` to `$PROFILE` (PowerShell
only, not cmd.exe). uv and mpremote aren't affected.

**`.venv\Scripts\python.exe` fails with "uv trampoline failed to spawn Python child process" after copying
the repo from another machine**
The venv's `pyvenv.cfg` points at a uv-managed Python on the old machine. Rebuild it in `firmware/`:
`uv venv --allow-existing .venv`, then reinstall the stubs. Copying the repo between machines is otherwise
fine, but always rebuild venvs.

## Pico / USB

**Pico doesn't show up at all, not even as `RPI-RP2` in BOOTSEL**
Most likely a charge-only micro-USB cable. It cost a full session in Oct 2026: two cables wouldn't enumerate
a phone either. Try a cable you know carries data before suspecting the board. Run
`firmware/tools/usb_watch.sh` (Git Bash) while plugging in to see whether Windows registers anything.
`firmware/tools/pico_check.sh` checks registration and blinks the LED if the board is found.

**`mpremote connect auto` / the tasks pick the wrong device**
On the Windows desktop, COM3 is a built-in Intel port, not the Pico. The VC-02's CH340 adapter is another
candidate. Run *Pico: List serial ports* and set `bmo.picoPort` to the `2e8a:0005` entry.

**"could not open port" / "Access is denied" on COMx**
Something else holds the port: the REPL task terminal, Thonny, a serial monitor, or the MicroPico extension.
Close it. Only one program can hold the port at a time.

**"could not open port" / "failed to access COMx" after stopping a script from a script or Task Manager**
Killing only the mise shim leaves its `mpremote` child process holding the port. List them with
`Get-Process mpremote, python -ErrorAction SilentlyContinue`, and stop the whole process tree, or unplug and
replug the Pico. Stopping with Ctrl+C in the terminal doesn't have this problem. The script also keeps
running on the board after mpremote dies; *Pico: Soft reset* stops it.

**Pico shows up as an `RPI-RP2` drive instead of a COM port**
BOOTSEL was held while plugging in. That's only for flashing MicroPython. Replug without touching the button.

**`ImportError: no module named 'wifi_secrets'` (or `sh1106`)**
`mpremote run` sends only the script itself. Upload the imported file to flash first, using the
*Upload wifi_secrets.py* or *Sync lib/ to board* task.

## Editor

**`machine`, `network` or `time.ticks_ms` underlined red in VS Code**
Either the stubs aren't installed (run *Pico: Install editor stubs*), or VS Code was opened on the repo root
instead of `firmware/`. Stubs for the wrong MicroPython version can also flag real APIs, so keep the pin in
line with the board.

## Audio (MAX98357 + speaker)

**VIN wire gets hot, Windows shows "Power surge on the USB port", or the Pico drops off USB and doesn't come
back once the amp is powered**
The amp is shorted. In Nov 2026 the MAX98357's VIN was wired to VBUS by mistake, the wire got hot, and the
board shorted internally. After that it stayed silent, and the surge warning appeared just from plugging in.
Unplug USB at once. With the amp out of the circuit, measure Ω from VIN to GND on the amp: near 0 Ω (it read
0.6, about the same as touching the probes together) means it's dead and must be replaced. A healthy amp
reads hundreds of Ω or OL. Always wire VIN to VSYS (pin 39), never VBUS (pin 40), solder the header pins,
and measure VIN–GND on any new amp before powering it.

**No sound, or you suspect a dead speaker**
Check in this order before buying parts:

1. **Speaker coil:** disconnect it from the amp and measure across its two terminals with a multimeter on
   Ω. It should read about 4 Ω or 8 Ω (near the rated value). Open circuit (OL) means the coil is burnt.
   Briefly tapping a 1.5 V AA across the terminals should give a click.
2. **Amp power:** VIN to GND on the MAX98357 should be about 4.5 to 5 V (VSYS on USB). 3.3 V works but is
   quiet.
3. **Signal pins:** BCLK→GP10, LRC→GP11, DIN→GP12. A swapped BCLK and LRC gives silence. SD/GAIN can stay
   floating.
4. **USB brownout:** at high volume the Pico resets mid-tone and the USB drops. `03_i2s_tone_test.py` keeps
   `AMPLITUDE` around 25% for this reason. Don't raise it until there's a separate 5 V supply.

## Server

**Docker build dies partway with no clear error**
The WSL2 VM ran out of memory (Oct 2026, single-image build). Kokoro is pinned to 0.9.4 to stop pip
backtracking, which made the build huge. Close other heavy apps, or raise memory in `%UserProfile%\.wslconfig`.

**`make up` can't reach Docker**
Docker Desktop doesn't auto-start on this setup. Start it manually first.
