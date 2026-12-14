#!/usr/bin/env bash
# Headless Farm and One-Lane marches for 1, 2, and 4 players.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-godot}"
if [[ ! -x "$(command -v "$GODOT" || true)" && -x /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 ]]; then
  GODOT="/tmp/godot/Godot_v4.7.2-stable_linux.x86_64"
fi
echo "Using Godot: $GODOT"
"$GODOT" --headless --path "$ROOT" --import
"$GODOT" --headless --path "$ROOT" res://tools/td_balance_harness.tscn
