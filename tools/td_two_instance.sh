#!/usr/bin/env bash
# Two real Godot processes: host and client. Compares the reports they write
# after scripted movement, a core hit, and a host pause.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-godot}"
if [[ ! -x "$(command -v "$GODOT" || true)" && -x /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 ]]; then
  GODOT="/tmp/godot/Godot_v4.7.2-stable_linux.x86_64"
fi
HOST_LOG="$(mktemp)"
CLIENT_LOG="$(mktemp)"
rm -f /tmp/td_host.txt /tmp/td_client.txt /tmp/td_host.png /tmp/td_client.png
"$GODOT" --path "$ROOT" --position 40,40 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-host --td-autostart --td-scripted --td-skin=pebble \
  --td-shot=/tmp/td_host.png --td-report=/tmp/td_host.txt --td-quit \
  >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 0.6
"$GODOT" --path "$ROOT" --position 80,80 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-address=127.0.0.1 --td-join --td-scripted --td-skin=quill \
  --td-shot=/tmp/td_client.png --td-report=/tmp/td_client.txt --td-quit \
  >"$CLIENT_LOG" 2>&1 &
CLIENT_PID=$!
set +e
wait "$HOST_PID"
HOST_RC=$?
wait "$CLIENT_PID"
CLIENT_RC=$?
set -e
echo "---- host log ----"
cat "$HOST_LOG"
echo "---- client log ----"
cat "$CLIENT_LOG"
if [[ $HOST_RC -ne 0 || $CLIENT_RC -ne 0 ]]; then
  echo "TD_TWO_INSTANCE FAIL exit host=$HOST_RC client=$CLIENT_RC"
  exit 1
fi
python3 - << 'PY'
from pathlib import Path
def load(path):
    data = {}
    players = {}
    skins = {}
    for line in Path(path).read_text().splitlines():
        if line.startswith("id="):
            parts = line.split()
            pid = int(parts[0].split("=")[1])
            x = float(parts[1].split("=")[1])
            y = float(parts[2].split("=")[1])
            players[pid] = (x, y)
            skin = ""
            for part in parts:
                if part.startswith("skin="):
                    skin = part.split("=", 1)[1]
            skins[pid] = skin
        elif "=" in line:
            k, v = line.split("=", 1)
            data[k] = v
    data["players"] = players
    data["skins"] = skins
    return data
host = load("/tmp/td_host.txt")
client = load("/tmp/td_client.txt")
errs = []
if host["core"] != client["core"]:
    errs.append(f"core {host['core']} vs {client['core']}")
core_max = float(host.get("core_max", host["core"]))
if float(host["core"]) >= core_max:
    errs.append("core was not damaged")
if host["paused"] != "1" or client["paused"] != "1":
    errs.append(f"pause host={host['paused']} client={client['paused']}")
if host["paused_by"] != client["paused_by"]:
    errs.append("paused_by differs")
if set(host["players"]) != set(client["players"]):
    errs.append(f"player ids {host['players'].keys()} vs {client['players'].keys()}")
for pid, pos in host["players"].items():
    other = client["players"].get(pid)
    if other is None:
        continue
    if abs(pos[0] - other[0]) > 3 or abs(pos[1] - other[1]) > 3:
        errs.append(f"player {pid} {pos} vs {other}")
    if host["skins"].get(pid) != client["skins"].get(pid):
        errs.append(f"skin {pid} {host['skins'].get(pid)} vs {client['skins'].get(pid)}")
worn = {s for s in host["skins"].values() if s}
if worn != {"pebble", "quill"}:
    errs.append(f"expected pebble and quill, got {host['skins']}")
if errs:
    print("TD_TWO_INSTANCE FAIL")
    for e in errs:
        print(" -", e)
    raise SystemExit(1)
print("TD_TWO_INSTANCE PASS")
print("core", host["core"], "players", host["players"])
PY
