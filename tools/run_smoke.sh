#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-godot}"
if [[ ! -x "$(command -v "$GODOT" || true)" && -x /tmp/godot/Godot_v4.7.2-stable_linux.x86_64 ]]; then
  GODOT="/tmp/godot/Godot_v4.7.2-stable_linux.x86_64"
fi
echo "Using Godot: $GODOT"
"$GODOT" --headless --path "$ROOT" --import
"$GODOT" --headless --path "$ROOT" res://tools/smoke_test.tscn
echo "Booting main scene for 90 frames..."
"$GODOT" --headless --path "$ROOT" --quit-after 90
echo "All smoke steps finished."
