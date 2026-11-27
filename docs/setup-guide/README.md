# Setup guide

Everything needed to take a fresh machine to "I can run BMO's server and test the Pico W from my editor".
This folder is the permanent home for it. Whenever setup or day-to-day development turns up something new,
like a missing step, a version that has to be pinned, or a confusing error, write it down here in the same
change that fixes it.

| Guide | Covers |
|---|---|
| [server.md](server.md) | Prerequisites (Docker Desktop, mise, make), running the server, letting the Pico reach it |
| [pico-vscode.md](pico-vscode.md) | Pico W + MicroPython + VS Code: flashing, editor stubs, tasks, the test order |
| [troubleshooting.md](troubleshooting.md) | Problems hit so far, with their symptoms and fixes |

## Quick start (Windows 11)

```powershell
winget install jdx.mise
$shims = "$env:LOCALAPPDATA\mise\shims"
[Environment]::SetEnvironmentVariable('Path', "$shims;" + [Environment]::GetEnvironmentVariable('Path','User'), 'User')
# reopen the terminal, and fully quit + reopen VS Code
cd <repo>
mise install                       # go, uv, mpremote
cd firmware
uv venv
uv pip install "micropython-rp2-rpi_pico_w-stubs~=1.29.0"
code .                             # open firmware/ in VS Code, accept the recommended extensions
```

The shims go on PATH rather than using `mise activate` because VS Code tasks start `mpremote` as a separate
process, which never reads the PowerShell profile. A system-wide Go still wins over the shims in new
processes; that's fine, see [troubleshooting.md](troubleshooting.md#setup).

Plug in the Pico W with a **data** micro-USB cable, open `tests/00_led_blink_test.py`, and press
**Ctrl+Shift+B**. If the LED blinks, the toolchain works end to end.

## Keeping this current

- New tool or version pin: update the tables here and in `mise.toml` together.
- New error you had to debug: add an entry to [troubleshooting.md](troubleshooting.md) with the symptom
  first, because that's what someone will be searching for.
- Board firmware upgrade (MicroPython version): bump the stub pin in [pico-vscode.md](pico-vscode.md) and the
  **Pico: Install editor stubs** task in `firmware/.vscode/tasks.json`.
