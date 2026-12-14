#!/usr/bin/env bash
# Two Godot processes open the reward screen, vote, pick, and restart.
# Host and client reports must describe the same grants.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-godot}"
if [[ ! -x "$(command -v "$GODOT" || true)" && -x /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 ]]; then
  GODOT="/tmp/godot/Godot_v4.7.2-stable_linux.x86_64"
fi
HOST_DIR="$(mktemp -d)"
CLIENT_DIR="$(mktemp -d)"
HOST_LOG="$(mktemp)"
CLIENT_LOG="$(mktemp)"
rm -f /tmp/td_reward_host.txt /tmp/td_reward_client.txt
"$GODOT" --path "$ROOT" --position 40,40 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-host --td-autostart --td-map=one_lane \
  --td-reward-demo --td-reward-seed=42 --td-reward-dir="$HOST_DIR" \
  --td-report=/tmp/td_reward_host.txt --td-quit \
  >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 0.8
"$GODOT" --path "$ROOT" --position 80,80 --resolution 1280x720 \
  res://td/scenes/lobby.tscn -- --td-address=127.0.0.1 --td-join --td-reward-demo \
  --td-reward-dir="$CLIENT_DIR" --td-report=/tmp/td_reward_client.txt --td-quit \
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
  echo "TD_REWARD_TWO FAIL exit host=$HOST_RC client=$CLIENT_RC"
  exit 1
fi
python3 - << PY
from pathlib import Path
def load(path):
    data = {}
    selves = {}
    speeds = {}
    for line in Path(path).read_text().splitlines():
        if line.startswith("self="):
            peer, rewards = line.split(" ", 1)[0].split("=", 1)[1], line.split(" ", 1)[1]
            # self=<id> <rewards>
            parts = line.split(" ", 1)
            peer = parts[0].split("=", 1)[1]
            selves[peer] = parts[1] if len(parts) > 1 else ""
        elif line.startswith("speed="):
            continue
        elif "=" in line:
            k, v = line.split("=", 1)
            data[k] = v
    # reparse self and speed in order
    last = None
    for line in Path(path).read_text().splitlines():
        if line.startswith("self="):
            peer, rewards = line[len("self="):].split(" ", 1)
            selves[peer] = rewards
            last = peer
        elif line.startswith("speed=") and last is not None:
            speeds[last] = line.split("=", 1)[1]
    data["selves"] = selves
    data["speeds"] = speeds
    return data
host = load("/tmp/td_reward_host.txt")
client = load("/tmp/td_reward_client.txt")
errs = []
if host.get("team") != client.get("team") or not host.get("team"):
    errs.append(f"team {host.get('team')} vs {client.get('team')}")
if host.get("selves") != client.get("selves"):
    errs.append(f"personal {host.get('selves')} vs {client.get('selves')}")
if host.get("gold") != client.get("gold"):
    errs.append(f"gold {host.get('gold')} vs {client.get('gold')}")
if host.get("core_max") != client.get("core_max"):
    errs.append(f"core {host.get('core_max')} vs {client.get('core_max')}")
if host.get("speeds") != client.get("speeds"):
    errs.append(f"speed {host.get('speeds')} vs {client.get('speeds')}")
for who, folder in (("host", "$HOST_DIR"), ("client", "$CLIENT_DIR")):
    for name in ("team.png", "self.png"):
        p = Path(folder) / name
        if not p.exists() or p.stat().st_size < 1000:
            errs.append(f"missing {who} {name}")
if errs:
    print("TD_REWARD_TWO FAIL")
    for e in errs:
        print(" -", e)
    raise SystemExit(1)
print("TD_REWARD_TWO PASS")
print("team", host["team"], "personal", host["selves"], "gold", host["gold"])
PY
mkdir -p /opt/cursor/artifacts
cp "$HOST_DIR/team.png" /opt/cursor/artifacts/reward_team_host.png
cp "$HOST_DIR/self.png" /opt/cursor/artifacts/reward_self_host.png
cp "$CLIENT_DIR/team.png" /opt/cursor/artifacts/reward_team_client.png
cp "$CLIENT_DIR/self.png" /opt/cursor/artifacts/reward_self_client.png
echo "shots copied to /opt/cursor/artifacts"
