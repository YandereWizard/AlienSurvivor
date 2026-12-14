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
echo "Crash-fix: Betsy plow + egg hatch..."
CRASH_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/crash_fix_test.tscn >"$CRASH_LOG" 2>&1
CRASH_RC=$?
set -e
cat "$CRASH_LOG"
if [[ $CRASH_RC -ne 0 ]] || grep -E "SCRIPT ERROR|flushing queries|Lambda capture" "$CRASH_LOG"; then
  echo "CRASH_FIX FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "CRASH_FIX PASS" "$CRASH_LOG"; then
  echo "CRASH_FIX FAIL (missing PASS line)"
  exit 1
fi
echo "Probe orbit + offscreen spawns..."
PROBE_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/probe_spawn_test.tscn >"$PROBE_LOG" 2>&1
PROBE_RC=$?
set -e
cat "$PROBE_LOG"
if [[ $PROBE_RC -ne 0 ]] || ! grep -q "PROBE_SPAWN PASS" "$PROBE_LOG"; then
  echo "PROBE_SPAWN FAIL"
  exit 1
fi
echo "Pink disc orbit..."
DISC_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/disc_orbit_test.tscn >"$DISC_LOG" 2>&1
DISC_RC=$?
set -e
cat "$DISC_LOG"
if [[ $DISC_RC -ne 0 ]] || ! grep -q "DISC_ORBIT PASS" "$DISC_LOG"; then
  echo "DISC_ORBIT FAIL"
  exit 1
fi
echo "TEST levels mix + boss..."
TL_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/test_levels_test.tscn >"$TL_LOG" 2>&1
TL_RC=$?
set -e
cat "$TL_LOG"
if [[ $TL_RC -ne 0 ]] || ! grep -q "TEST_LEVELS PASS" "$TL_LOG"; then
  echo "TEST_LEVELS FAIL"
  exit 1
fi
echo "Weapon progression recipes..."
PG_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/progression_test.tscn >"$PG_LOG" 2>&1
PG_RC=$?
set -e
cat "$PG_LOG"
if [[ $PG_RC -ne 0 ]] || ! grep -q "PROGRESSION PASS" "$PG_LOG"; then
  echo "PROGRESSION FAIL"
  exit 1
fi
echo "New weapons + extra cap..."
NW_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/new_weapons_test.tscn >"$NW_LOG" 2>&1
NW_RC=$?
set -e
cat "$NW_LOG"
if [[ $NW_RC -ne 0 ]] || ! grep -q "NEW_WEAPONS PASS" "$NW_LOG"; then
  echo "NEW_WEAPONS FAIL"
  exit 1
fi
echo "Scene reload / freed-object (every level twice)..."
SR_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/scene_reload_test.tscn >"$SR_LOG" 2>&1
SR_RC=$?
set -e
cat "$SR_LOG"
if [[ $SR_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$SR_LOG"; then
  echo "SCENE_RELOAD FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "SCENE_RELOAD PASS" "$SR_LOG"; then
  echo "SCENE_RELOAD FAIL (missing PASS line)"
  exit 1
fi
echo "Telekinesis freed-object stress..."
TK_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/tk_freed_test.tscn >"$TK_LOG" 2>&1
TK_RC=$?
set -e
cat "$TK_LOG"
if [[ $TK_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$TK_LOG"; then
  echo "TK_FREED FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "TK_FREED PASS" "$TK_LOG"; then
  echo "TK_FREED FAIL (missing PASS line)"
  exit 1
fi
echo "Pebble walk blend + gun aim..."
PF_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/pebble_feel_test.tscn >"$PF_LOG" 2>&1
PF_RC=$?
set -e
cat "$PF_LOG"
if [[ $PF_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$PF_LOG"; then
  echo "PEBBLE_FEEL FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "PEBBLE_FEEL PASS" "$PF_LOG"; then
  echo "PEBBLE_FEEL FAIL (missing PASS line)"
  exit 1
fi
echo "UI layout (companions + level-up picks)..."
UI_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/ui_layout_test.tscn >"$UI_LOG" 2>&1
UI_RC=$?
set -e
cat "$UI_LOG"
if [[ $UI_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$UI_LOG"; then
  echo "UI_LAYOUT FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "UI_LAYOUT PASS" "$UI_LOG"; then
  echo "UI_LAYOUT FAIL (missing PASS line)"
  exit 1
fi
echo "Class perk shop..."
CL_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/class_perk_test.tscn >"$CL_LOG" 2>&1
CL_RC=$?
set -e
cat "$CL_LOG"
if [[ $CL_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$CL_LOG"; then
  echo "CLASS_PERK FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "CLASS_PERK PASS" "$CL_LOG"; then
  echo "CLASS_PERK FAIL (missing PASS line)"
  exit 1
fi
echo "Placeholder weapon nodes (every enabled node changes a stat)..."
NE_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/node_effect_test.tscn >"$NE_LOG" 2>&1
NE_RC=$?
set -e
cat "$NE_LOG"
if [[ $NE_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$NE_LOG"; then
  echo "NODE_EFFECT FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "NODE_EFFECT PASS" "$NE_LOG"; then
  echo "NODE_EFFECT FAIL (missing PASS line)"
  exit 1
fi
echo "Boss bar layering + Cluck shockwave/eggs..."
BF_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/boss_fx_test.tscn >"$BF_LOG" 2>&1
BF_RC=$?
set -e
cat "$BF_LOG"
if [[ $BF_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$BF_LOG"; then
  echo "BOSS_FX FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "BOSS_FX PASS" "$BF_LOG"; then
  echo "BOSS_FX FAIL (missing PASS line)"
  exit 1
fi
echo "Companion spawn + perk offers..."
CP_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/companion_test.tscn >"$CP_LOG" 2>&1
CP_RC=$?
set -e
cat "$CP_LOG"
if [[ $CP_RC -ne 0 ]] || ! grep -q "COMPANION PASS" "$CP_LOG"; then
  echo "COMPANION FAIL"
  exit 1
fi
echo "Juice Bubble layers + pops..."
JB_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/juice_bubble_test.tscn >"$JB_LOG" 2>&1
JB_RC=$?
set -e
cat "$JB_LOG"
if [[ $JB_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$JB_LOG"; then
  echo "JUICE_BUBBLE FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "JUICE_BUBBLE PASS" "$JB_LOG"; then
  echo "JUICE_BUBBLE FAIL (missing PASS line)"
  exit 1
fi
echo "Tower drafts, cap, and evolution prices..."
DRAFT_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/td_draft_test.tscn >"$DRAFT_LOG" 2>&1
DRAFT_RC=$?
set -e
cat "$DRAFT_LOG"
if [[ $DRAFT_RC -ne 0 ]] || grep -E "SCRIPT ERROR|Parse Error|freed object" "$DRAFT_LOG"; then
  echo "TD_DRAFT FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "TD_DRAFT PASS" "$DRAFT_LOG"; then
  echo "TD_DRAFT FAIL (missing PASS line)"
  exit 1
fi
echo "Tower defense sync (host + client in one process)..."
TD_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/td_sync_test.tscn >"$TD_LOG" 2>&1
TD_RC=$?
set -e
cat "$TD_LOG"
if [[ $TD_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$TD_LOG"; then
  echo "TD_SYNC FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "TD_SYNC PASS" "$TD_LOG"; then
  echo "TD_SYNC FAIL (missing PASS line)"
  exit 1
fi
echo "Tower defense map selection (one lane, host and client)..."
MAP_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/td_map_test.tscn >"$MAP_LOG" 2>&1
MAP_RC=$?
set -e
cat "$MAP_LOG"
if [[ $MAP_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$MAP_LOG"; then
  echo "TD_MAP FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "TD_MAP PASS" "$MAP_LOG"; then
  echo "TD_MAP FAIL (missing PASS line)"
  exit 1
fi
echo "Tower defense map rewards (vote, pick, effects)..."
RW_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/td_reward_test.tscn >"$RW_LOG" 2>&1
RW_RC=$?
set -e
cat "$RW_LOG"
if [[ $RW_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$RW_LOG"; then
  echo "TD_REWARD FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "TD_REWARD PASS" "$RW_LOG"; then
  echo "TD_REWARD FAIL (missing PASS line)"
  exit 1
fi
echo "Tower defense pop SFX + juice..."
python3 "$ROOT/tools/check_td_sfx.py"
JUICE_LOG="$(mktemp)"
set +e
"$GODOT" --headless --path "$ROOT" res://tools/td_juice_test.tscn >"$JUICE_LOG" 2>&1
JUICE_RC=$?
set -e
cat "$JUICE_LOG"
if [[ $JUICE_RC -ne 0 ]] || grep -E "SCRIPT ERROR|freed object|Trying to cast" "$JUICE_LOG"; then
  echo "TD_JUICE FAIL (godot errors or non-zero exit)"
  exit 1
fi
if ! grep -q "TD_JUICE PASS" "$JUICE_LOG"; then
  echo "TD_JUICE FAIL (missing PASS line)"
  exit 1
fi
echo "Booting main scene for 90 frames..."
"$GODOT" --headless --path "$ROOT" --quit-after 90
echo "All smoke steps finished."
