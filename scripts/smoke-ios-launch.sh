#!/usr/bin/env bash
set -euo pipefail

app="${1:?Pass the built simulator .app path}"
test -d "$app"
bundle=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
device=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    if "iOS-" not in runtime:
        continue
    for device in devices[runtime]:
        if device.get("isAvailable") and device["name"].startswith("iPhone"):
            print(device["udid"])
            sys.exit(0)
sys.exit("No available iPhone simulator")
')
trap 'xcrun simctl shutdown "$device" >/dev/null 2>&1 || true' EXIT
xcrun simctl boot "$device" || true
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app"
output=$(xcrun simctl launch --terminate-running-process "$device" "$bundle" --moneylens-ci-storage-smoke)
echo "$output"
pid=$(printf '%s\n' "$output" | awk 'END { print $NF }')
[[ "$pid" =~ ^[0-9]+$ ]]
# Launch success alone is insufficient: the process must survive startup.
sleep 10
if ! kill -0 "$pid" 2>/dev/null; then
  echo "MoneyLens exited during startup"
  xcrun simctl spawn "$device" log show --last 1m --predicate 'process == "MoneyLens"' --style compact || true
  exit 1
fi
echo "MoneyLens survived the 10-second startup smoke check (PID $pid)"

container=$(xcrun simctl get_app_container "$device" "$bundle" data)
marker="$container/Documents/ci-storage-smoke.txt"
if [[ ! -f "$marker" ]]; then
  echo "Storage smoke test did not complete"
  exit 1
fi
cat "$marker"
echo
[[ "$(cat "$marker")" == "PASS" ]]
echo "Encrypted expense save, reload, delete and deletion reload passed"
