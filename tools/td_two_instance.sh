#!/usr/bin/env bash
# Two real Godot processes: host and client. Compares the reports they write
# after scripted movement, a core hit, and a host pause.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-godot}"
if [[ ! -x "$(command -v "$GODOT" || true)" && -x /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 ]]; then
  GODOT="/tmp/godot/Godot_v4.7.2-stable_linux.x86_64"
fi
"$GODOT" --headless --path "$ROOT" --import >/tmp/td_import.log 2>&1 || {
  echo "TD_TWO_INSTANCE import failed"
  cat /tmp/td_import.log
  exit 1
}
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

echo "---- draft and tower cap ----"
sleep 0.4
DC_HOST="$(mktemp)"
DC_CLIENT="$(mktemp)"
rm -f /tmp/td_dc_host.txt /tmp/td_dc_client.txt
"$GODOT" --path "$ROOT" --position 40,40 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-host --td-autostart --td-draft-cap \
  --td-report=/tmp/td_dc_host.txt --td-quit \
  >"$DC_HOST" 2>&1 &
DC_HOST_PID=$!
sleep 0.6
"$GODOT" --path "$ROOT" --position 80,80 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-address=127.0.0.1 --td-join --td-draft-cap \
  --td-report=/tmp/td_dc_client.txt --td-quit \
  >"$DC_CLIENT" 2>&1 &
DC_CLIENT_PID=$!
set +e
wait "$DC_HOST_PID"
DC_HOST_RC=$?
wait "$DC_CLIENT_PID"
DC_CLIENT_RC=$?
set -e
echo "---- draft host log ----"
cat "$DC_HOST"
echo "---- draft client log ----"
cat "$DC_CLIENT"
if [[ $DC_HOST_RC -ne 0 || $DC_CLIENT_RC -ne 0 ]]; then
  echo "TD_DRAFT_CAP FAIL exit host=$DC_HOST_RC client=$DC_CLIENT_RC"
  exit 1
fi
python3 - << 'PY'
from pathlib import Path
def load(path):
    owners = {}
    drafts = {}
    owned = {}
    towers = None
    for line in Path(path).read_text().splitlines():
        if line.startswith("towers="):
            towers = int(line.split("=", 1)[1])
        elif line.startswith("owner="):
            tid_s, peer_s = line.split()
            owners[int(tid_s.split("=", 1)[1])] = int(peer_s)
        elif line.startswith("draft="):
            bits = {}
            for part in line.split():
                k, v = part.split("=", 1)
                bits[k] = int(v)
            drafts[bits["draft"]] = bits
        elif line.startswith("owned="):
            peer_s, count_s, cap_s = line.split()
            owned[int(peer_s.split("=", 1)[1])] = (int(count_s), int(cap_s.split("=", 1)[1]))
    return towers, owners, drafts, owned
host = load("/tmp/td_dc_host.txt")
client = load("/tmp/td_dc_client.txt")
errs = []
if host[0] != client[0] or host[0] != 6:
    errs.append(f"tower count {host[0]} vs {client[0]} (want 6)")
if host[1] != client[1]:
    errs.append(f"owners {host[1]} vs {client[1]}")
if host[2] != client[2]:
    errs.append(f"drafts {host[2]} vs {client[2]}")
if host[3] != client[3]:
    errs.append(f"owned {host[3]} vs {client[3]}")
counts = {}
for peer in host[1].values():
    counts[peer] = counts.get(peer, 0) + 1
if sorted(counts.values()) != [3, 3]:
    errs.append(f"per-player towers {counts}")
for peer, row in host[2].items():
    if row["gap"] < 2 or row["gap"] > 6:
        errs.append(f"gap {row['gap']} for {peer}")
    if row["queue"] > 1:
        errs.append(f"queue {row['queue']} for {peer}")
if not any(row["queue"] == 0 and row["lv"] > 1 for row in host[2].values()):
    errs.append(f"no resolved draft {host[2]}")
if errs:
    print("TD_DRAFT_CAP FAIL")
    for e in errs:
        print(" -", e)
    raise SystemExit(1)
print("TD_DRAFT_CAP PASS")
print("towers", host[0], "drafts", host[2], "owned", host[3])
PY

echo "---- pop chain ----"
sleep 0.4
PC_HOST="$(mktemp)"
PC_CLIENT="$(mktemp)"
rm -f /tmp/td_pc_host.txt /tmp/td_pc_client.txt
"$GODOT" --path "$ROOT" --position 40,40 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-host --td-autostart --td-pop-chain \
  --td-report=/tmp/td_pc_host.txt --td-quit \
  >"$PC_HOST" 2>&1 &
PC_HOST_PID=$!
sleep 0.6
"$GODOT" --path "$ROOT" --position 80,80 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-address=127.0.0.1 --td-join --td-pop-chain \
  --td-report=/tmp/td_pc_client.txt --td-quit \
  >"$PC_CLIENT" 2>&1 &
PC_CLIENT_PID=$!
set +e
wait "$PC_HOST_PID"
PC_HOST_RC=$?
wait "$PC_CLIENT_PID"
PC_CLIENT_RC=$?
set -e
echo "---- pop host log ----"
cat "$PC_HOST"
echo "---- pop client log ----"
cat "$PC_CLIENT"
if [[ $PC_HOST_RC -ne 0 || $PC_CLIENT_RC -ne 0 ]]; then
  echo "TD_POP_CHAIN FAIL exit host=$PC_HOST_RC client=$PC_CLIENT_RC"
  exit 1
fi
python3 - << 'PY'
from pathlib import Path
EXPECT = {
    "juice_grape": ("c", 1),
    "juice_lemon": ("c", 2),
    "juice_lime": ("a", 4),
    "juice_blueberry": ("a", 8),
    "juice_strawberry": ("a", 16),
}
def load(path):
    rows = {}
    total = None
    for line in Path(path).read_text().splitlines():
        if line.startswith("pop="):
            bubble_s, def_id, count_s, style = line.split()
            bubble = int(bubble_s.split("=", 1)[1])
            rows[bubble] = (def_id, int(count_s), style)
        elif line.startswith("pops="):
            total = int(line.split("=", 1)[1])
    return rows, total
host, host_n = load("/tmp/td_pc_host.txt")
client, client_n = load("/tmp/td_pc_client.txt")
errs = []
if host_n != 31 or client_n != 31:
    errs.append(f"pop count host={host_n} client={client_n}")
if set(host) != set(client):
    missing = sorted(set(host) - set(client))
    extra = sorted(set(client) - set(host))
    errs.append(f"id set host-only={missing} client-only={extra}")
for bubble, row in host.items():
    if row[1] != 1:
        errs.append(f"host bubble {bubble} played {row[1]}")
    other = client.get(bubble)
    if other and other[1] != 1:
        errs.append(f"client bubble {bubble} played {other[1]}")
    if other and other != row:
        errs.append(f"bubble {bubble} host {row} client {other}")
got = {}
for def_id, count, style in host.values():
    got.setdefault(def_id, {"n": 0, "style": style})
    got[def_id]["n"] += 1
    if got[def_id]["style"] != style:
        errs.append(f"{def_id} mixed styles")
for def_id, (style, n) in EXPECT.items():
    row = got.get(def_id)
    if row is None or row["n"] != n or row["style"] != style:
        errs.append(f"{def_id} got {row} want {n} {style}")
if errs:
    print("TD_POP_CHAIN FAIL")
    for e in errs:
        print(" -", e)
    raise SystemExit(1)
print("TD_POP_CHAIN PASS")
print("pops", host_n, "defs", {k: v["n"] for k, v in got.items()})
PY
