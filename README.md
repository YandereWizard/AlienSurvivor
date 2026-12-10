# PEBBLE-9: THE ADORABLE INVADER

A commercially aimed **2D top-down survival roguelite** prototype (Vampire Survivors × Destroy All Humans). This repo is the first playable slice: **one farmer**, **one Zapper**, and a progressive damage system that should make that single kill feel incredible.

## Open in Godot 4.7.2 (Windows)

1. Install **Godot 4.7.2** (standard, not .NET).
2. Import `project.godot`. `config/features` is `4.7` + GL Compatibility so 4.7.x opens it cleanly.
3. Main scene: `scenes/ui/title.tscn`.
4. Play. **WASD / arrows / left stick** move. The Zapper auto-fires. **Esc** pauses. **F1** is the live tuning lab.

Do not open this project in 4.3 or earlier.

## What this prototype is

- Pebble-9, **5 helmet HP pips**, cracking glass bubble helmet, i-frame blink, red hit vignette.
- Combo meter with Cute → Mischief → Smug → Evil faces.
- Zapper: nearest-target bolts. F1 toggle for chain lightning (2 extra hops) and for **Zapper electric vs Disintegrator skeleton-shock** finishers. Storm Lord and the full Disintegrator gun are out of scope.
- Pickaxe farmer: wind-up melee, off-screen waves, separation, hat-pop / electric-kill stages.
- Farm field with non-blocking decor.
- Title, settings (Master / SFX / Music), pause, death + run summary.
- Pooled VFX, hit-stop, capped shake, damage numbers, combo pops.

Art is placeholder, palette-locked, and structured so real sheets drop into `art/characters/<name>/`. See those READMEs.

## Docs

- [`docs/DESIGN.md`](docs/DESIGN.md) — pillars, damage spec, how to add enemies/weapons, roadmap (armed farmers, police, cows, Probe Drone / Disintegrator / Cryo finales).
- [`docs/PLAYTEST.md`](docs/PLAYTEST.md) — feel checklist for killing a farmer.
- [`audio/CREDITS.md`](audio/CREDITS.md) — CC0 synthesized SFX.

## Headless smoke

```bash
# regenerates placeholder PNG/WAV if you change tools/gen_assets.py
python3 tools/gen_assets.py

GODOT_BIN=/path/to/Godot_v4.7.2-stable_linux.x86_64 tools/run_smoke.sh
```

Godot 4.7.2 `--headless --script res://tools/smoke_test.gd` walks Stage 1 → 2 → 3 on a farmer without a window.
