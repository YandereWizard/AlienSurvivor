# PEBBLE-9: THE ADORABLE INVADER

A commercially aimed **2D top-down survival roguelite** prototype (Vampire Survivors × Destroy All Humans). This repo is the first playable slice: **pitchfork farmers**, a **handheld Zapper** plus three emitter weapons, in-run XP, and a tiny meta shop — all in service of a progressive damage system that should make each kill feel incredible.

## Open in Godot 4.7.2 (Windows)

1. Install **Godot 4.7.2** (standard, not .NET).
2. Import `project.godot`. `config/features` is `4.7` + GL Compatibility so 4.7.x opens it cleanly.
3. Main scene: `scenes/ui/title.tscn`.
4. Play. **WASD / arrows / left stick** move. Weapons auto-fire. **Esc** pauses. **F1** is the live tuning lab (including grant / reset meta).

Do not open this project in 4.3 or earlier.

## What this prototype is

- Pebble-9: alien head inside a **glass ball helmet** (glass, face, and crack overlay are separate layers). Base **5 helmet HP pips** (meta Max Health can push toward 8).
- Combo meter with Cute → Mischief → Smug → Evil faces.
- **Zapper** (handheld, chain at level 3+), **Probe Drone** (orbiting purple), **Disintegrator** (slow green, strongest-target), **Cryo Blaster** (slow / freeze / shatter). Five levels each in data. Evolutions are hooks only.
- Pitchfork farmer: wind-up then a forward jab, hat-pop, cooked blue-skeleton / green-skeleton / ice-shatter finales.
- In-run teal XP gems, HUD bar, Vampire Survivors-style 3-card level-up.
- Meta player level 1–20 in `user://meta.json` (versioned). Title Upgrades: Max Health, Pickup Radius, XP Value. Refund / reset.
- Farm field with non-blocking decor. Title, settings, pause, death + meta XP fill.
- Pooled VFX, hit-stop, capped shake, damage numbers, combo pops.

Art is placeholder, palette-locked, and structured so real sheets drop into `art/characters/<name>/`. See those READMEs.

## Docs

- [`docs/DESIGN.md`](docs/DESIGN.md) — pillars, damage spec, weapons, meta, how to add content.
- [`docs/PLAYTEST.md`](docs/PLAYTEST.md) — feel checklist for killing a farmer.
- [`audio/CREDITS.md`](audio/CREDITS.md) — CC0 synthesized SFX.

## Headless smoke

```bash
python3 tools/gen_assets.py

GODOT_BIN=/path/to/Godot_v4.7.2-stable_linux.x86_64 tools/run_smoke.sh
```

`tools/run_smoke.sh` imports, runs `res://tools/smoke_test.tscn` (level-up offers + meta save/load), then boots the main scene for 90 frames.
