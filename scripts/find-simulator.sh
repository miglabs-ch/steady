#!/usr/bin/env bash
# Prints the UDID of an available simulator, so that CI and the screenshot script do not depend on
# one hard-coded device name being installed on the runner.
#
# Usage (macOS, Xcode installed):
#   scripts/find-simulator.sh <family> [preferred-name...]
#     <family>          name prefix of the fallback, e.g. "iPhone", "iPad", "Apple Watch"
#     [preferred-name]  exact device names, tried in order, on the newest runtime first
#
# If no preferred name is available, the first available device of the family (newest runtime) is used.
# CoreSimulator can be slow to start on a fresh runner: when no device of the family is listed yet,
# the script waits and lists again, up to SIMULATOR_WAIT_SECONDS (default 90).
# The UDID goes to stdout; what was chosen, and the device list on failure, go to stderr.
set -euo pipefail

family="${1:-}"
[[ -n "$family" ]] || {
  echo "usage: $0 <family> [preferred-name...]" >&2
  exit 2
}
shift
wait_seconds="${SIMULATOR_WAIT_SECONDS:-90}"

# Prints "<udid> <name> (<runtime>)" for the chosen device, or exits with 1.
pick() {
  xcrun simctl list devices available -j 2>/dev/null | python3 -c '
import json, re, sys

family, wanted = sys.argv[1], sys.argv[2:]
try:
    data = json.load(sys.stdin)["devices"]
except (ValueError, KeyError):
    sys.exit(1)

def version(runtime):
    # com.apple.CoreSimulator.SimRuntime.iOS-18-5 -> (18, 5): numeric, so that 18-10 sorts above 18-5.
    return tuple(int(n) for n in re.findall(r"\d+", runtime.rsplit(".", 1)[-1]))

runtimes = sorted(data, key=version, reverse=True)
candidates = [(d, r) for r in runtimes for d in data[r] if d.get("isAvailable", True)]
for name in wanted:
    for device, runtime in candidates:
        if device["name"] == name:
            print(device["udid"], device["name"], "(" + runtime.rsplit(".", 1)[-1] + ")")
            sys.exit(0)
for device, runtime in candidates:
    if device["name"].startswith(family + " "):
        print(device["udid"], device["name"], "(" + runtime.rsplit(".", 1)[-1] + ")")
        sys.exit(0)
sys.exit(1)
' "$family" "$@"
}

waited=0
until chosen=$(pick "$family" "$@"); do
  if ((waited >= wait_seconds)); then
    {
      echo "✗ no available $family simulator after ${waited}s"
      echo "---- xcrun simctl list runtimes ----"
      xcrun simctl list runtimes 2>&1 || true
      echo "---- xcrun simctl list devices available ----"
      xcrun simctl list devices available 2>&1 || true
    } >&2
    exit 1
  fi
  if ((waited == 0)); then
    echo "  no $family simulator listed yet, waiting for CoreSimulator (up to ${wait_seconds}s)" >&2
  fi
  sleep 5
  waited=$((waited + 5))
done

echo "  $family simulator: ${chosen#* }" >&2
echo "${chosen%% *}"
