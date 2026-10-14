#!/usr/bin/env bash
# Checks whether a Raspberry Pi Pico / Pico W registers on a Windows machine, and blinks
# its onboard LED if MicroPython is running. Self-contained: copy just this file and run
# it from Git Bash (`bash pico_check.sh`). Device detection uses powershell.exe, which
# every Windows install has; the blink step additionally needs mpremote (or uv / python).

set -u

WAIT_SECONDS=${WAIT_SECONDS:-60}

ps() {
  powershell.exe -NoProfile -NonInteractive -Command "$1" 2>/dev/null | tr -d '\r'
}

# Pico VID is 2E8A. PID 0003 = BOOTSEL bootloader, anything else (usually 0005) = MicroPython serial.
pico_devices() {
  ps "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -like 'USB\\VID_2E8A*' } |
      ForEach-Object { \$_.InstanceId + '|' + \$_.Status + '|' + \$_.FriendlyName }"
}

pico_com_port() {
  ps "Get-CimInstance Win32_PnPEntity | Where-Object { \$_.PNPDeviceID -like 'USB\\VID_2E8A*' -and \$_.Name -match '\\((COM\\d+)\\)' } |
      ForEach-Object { if (\$_.Name -match '\\((COM\\d+)\\)') { \$Matches[1] } } | Select-Object -First 1"
}

bootsel_drive() {
  ps "Get-Volume | Where-Object { \$_.FileSystemLabel -match 'RPI-RP2|RP2350' } |
      ForEach-Object { [string]\$_.DriveLetter + ': (' + \$_.FileSystemLabel + ')' }"
}

# Any USB arrival at all since the script started — tells "no data link" apart from "unknown device".
usb_events_since() {
  ps "Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Kernel-PnP/Configuration'; StartTime=[datetime]'$1'} -ErrorAction SilentlyContinue |
      ForEach-Object { \$_.TimeCreated.ToString('HH:mm:ss') + '  ' + ((\$_.Message -split \"\`n\")[0]) } |
      Where-Object { \$_ -match 'VID_' } | Select-Object -First 5"
}

find_mpremote() {
  if command -v mpremote >/dev/null 2>&1; then echo "mpremote"
  elif command -v uvx >/dev/null 2>&1; then echo "uvx mpremote"
  elif command -v py >/dev/null 2>&1 && py -m mpremote version >/dev/null 2>&1; then echo "py -m mpremote"
  elif command -v python >/dev/null 2>&1 && python -m mpremote version >/dev/null 2>&1; then echo "python -m mpremote"
  fi
}

echo "== Pico USB check =="
start_time=$(ps "(Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')")

existing=$(pico_devices)
if [ -z "$existing" ]; then
  echo "No Pico connected yet. Plug it in now (normal plug-in, no BOOTSEL first)."
  echo "Waiting up to ${WAIT_SECONDS}s..."
  for ((i = 0; i < WAIT_SECONDS; i += 2)); do
    sleep 2
    existing=$(pico_devices)
    [ -n "$existing" ] && break
    printf '.'
  done
  echo
fi

if [ -z "$existing" ]; then
  echo
  echo "RESULT: no Pico detected."
  events=$(usb_events_since "$start_time")
  if [ -n "$events" ]; then
    echo "Windows did see some USB activity, but not a Pico (VID 2E8A):"
    echo "$events"
  else
    echo "Windows logged no USB plug-in event at all during the wait."
  fi
  echo
  echo "Try once more holding BOOTSEL while plugging in: WAIT_SECONDS=60 bash $0"
  echo "If this machine has worked with the Pico before, using the same cable and port,"
  echo "and it still shows nothing even in BOOTSEL mode, the Pico is likely dead."
  exit 1
fi

echo
echo "Pico detected:"
echo "$existing" | sed 's/^/  /'

if echo "$existing" | grep -q 'PID_0003'; then
  echo
  echo "RESULT: Pico is in BOOTSEL mode -> USB, cable and board are all fine."
  drive=$(bootsel_drive)
  [ -n "$drive" ] && echo "Bootloader drive: $drive"
  echo "Unplug and re-plug WITHOUT BOOTSEL to boot MicroPython, then rerun this script for the LED test."
  echo "(If it only ever appears in BOOTSEL mode, MicroPython isn't flashed: drag the RPI_PICO_W .uf2 onto that drive.)"
  exit 0
fi

port=$(pico_com_port)
echo
echo "RESULT: Pico is running firmware and registered as a serial port: ${port:-<port not found>}"

runner=$(find_mpremote)
if [ -z "$runner" ]; then
  echo "mpremote isn't installed here, so skipping the LED test."
  echo "Install it with 'pip install mpremote' (or 'uv tool install mpremote') and rerun."
  exit 0
fi

echo "Blinking the onboard LED 10 times via '$runner'..."
blink='from machine import Pin
import time
led = Pin("LED", Pin.OUT)
for _ in range(20):
    led.toggle()
    time.sleep(0.25)
led.off()
print("blink done")'

if $runner connect "${port:-auto}" exec "$blink"; then
  echo "RESULT: LED blink ran -> Pico + MicroPython are healthy."
else
  echo "RESULT: Pico is on USB but mpremote couldn't run code (port busy? close Thonny/other serial apps)."
  exit 1
fi
