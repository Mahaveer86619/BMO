#!/usr/bin/env bash
# Reports every USB device plugged in or removed on a Windows machine, by diffing the
# list of present devices (not the PnP event log, which skips devices Windows has met
# before). Flags a Raspberry Pi Pico (VID 2E8A). Run from Git Bash: `bash usb_watch.sh`.

set -u

WATCH_SECONDS=${WATCH_SECONDS:-180}

snapshot() {
  powershell.exe -NoProfile -NonInteractive -Command \
    "Get-PnpDevice -PresentOnly | Where-Object { \$_.InstanceId -like 'USB\\VID_*' -and \$_.InstanceId -notlike '*&MI_*' } |
     ForEach-Object { \$_.InstanceId + '|' + \$_.FriendlyName }" 2>/dev/null | tr -d '\r' | sort -u
}

describe() {
  local id=${1%%|*} name=${1#*|}
  local vidpid
  vidpid=$(echo "$id" | sed -n 's/^USB\\VID_\([0-9A-Fa-f]*\)&PID_\([0-9A-Fa-f]*\).*/\1:\2/p')
  case "$vidpid" in
    2E8A:0003|2e8a:0003) echo "$name [$vidpid]  <-- RASPBERRY PI PICO in BOOTSEL mode" ;;
    2E8A:*|2e8a:*)       echo "$name [$vidpid]  <-- RASPBERRY PI PICO running firmware" ;;
    *)                   echo "$name [$vidpid]" ;;
  esac
}

before=$(snapshot)
echo "== USB watch for ${WATCH_SECONDS}s (Ctrl-C to stop) =="
echo "Already connected:"
if [ -n "$before" ]; then
  while IFS= read -r dev; do echo "  $(describe "$dev")"; done <<< "$before"
else
  echo "  (none)"
fi
echo
echo "Plug and unplug devices now..."

end=$((SECONDS + WATCH_SECONDS))
while [ "$SECONDS" -lt "$end" ]; do
  sleep 1
  now=$(snapshot)
  [ "$now" = "$before" ] && continue
  stamp=$(date +%H:%M:%S)
  comm -13 <(echo "$before") <(echo "$now") | while IFS= read -r dev; do
    [ -n "$dev" ] && echo "$stamp  PLUGGED IN  $(describe "$dev")"
  done
  comm -23 <(echo "$before") <(echo "$now") | while IFS= read -r dev; do
    [ -n "$dev" ] && echo "$stamp  REMOVED     $(describe "$dev")"
  done
  before=$now
done
echo "Done."
