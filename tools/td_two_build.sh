#!/usr/bin/env bash
# Host places one tower. Client must see the same tower and the same gold.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-godot}"
if [[ ! -x "$(command -v "$GODOT" || true)" && -x /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 ]]; then
  GODOT="/tmp/godot/Godot_v4.7.2-stable_linux.x86_64"
fi
HOST_LOG="$(mktemp)"
CLIENT_LOG="$(mktemp)"
rm -f /tmp/td_build_host.txt /tmp/td_build_client.txt /tmp/td_build_host.png /tmp/td_build_client.png
"$GODOT" --path "$ROOT" --position 40,40 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-host --td-autostart --td-build \
  --td-shot=/tmp/td_build_host.png --td-report=/tmp/td_build_host.txt --td-quit \
  >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 0.6
"$GODOT" --path "$ROOT" --position 80,80 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-address=127.0.0.1 --td-join --td-build \
  --td-shot=/tmp/td_build_client.png --td-report=/tmp/td_build_client.txt --td-quit \
  >"$CLIENT_LOG" 2>&1 &
CLIENT_PID=$!
set +e
wait "$HOST_PID"
HOST_RC=$?
wait "$CLIENT_PID"
CLIENT_RC=$?
set -e
if [[ $HOST_RC -ne 0 || $CLIENT_RC -ne 0 ]]; then
  echo "---- host ----"
  cat "$HOST_LOG"
  echo "---- client ----"
  cat "$CLIENT_LOG"
  echo "TD_TWO_BUILD FAIL exit host=$HOST_RC client=$CLIENT_RC"
  exit 1
fi
python3 - << 'PY'
from pathlib import Path
def load(path):
    data = {}
    towers = []
    for line in Path(path).read_text().splitlines():
        if line.startswith("tower="):
            towers.append(line)
        elif "=" in line:
            k, v = line.split("=", 1)
            data[k] = v
    data["towers_lines"] = towers
    return data
host = load("/tmp/td_build_host.txt")
client = load("/tmp/td_build_client.txt")
errs = []
if host.get("gold") != client.get("gold"):
    errs.append(f"gold {host.get('gold')} vs {client.get('gold')}")
if host.get("towers") != "1" or client.get("towers") != "1":
    errs.append(f"tower count {host.get('towers')} vs {client.get('towers')}")
if host.get("towers_lines") != client.get("towers_lines"):
    errs.append(f"tower lines {host.get('towers_lines')} vs {client.get('towers_lines')}")
if errs:
    print("TD_TWO_BUILD FAIL")
    for e in errs:
        print(" -", e)
    raise SystemExit(1)
print("TD_TWO_BUILD PASS")
print(host["gold"], host["towers_lines"])
PY
if [[ -f /tmp/td_build_host.png && -f /tmp/td_build_client.png ]]; then
  "$GODOT" --headless --path "$ROOT" -s res://tools/td_composite.gd -- --host=/tmp/td_build_host.png --client=/tmp/td_build_client.png --out=/opt/cursor/artifacts/td_two_build.png || true
fi
