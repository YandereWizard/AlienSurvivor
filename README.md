# PEBBLE-9: THE ADORABLE INVADER

A commercially aimed **2D top-down survival roguelite** prototype (Vampire Survivors × Destroy All Humans). This repo is the first playable slice: **pitchfork farmers**, a **handheld Zapper** plus emitter weapons (Probe, Grenade / Plasma, Cryo, Disc), in-run XP, and a tiny meta shop — all in service of a progressive damage system that should make each kill feel incredible.

## Open in Godot 4.7.2 (Windows)

1. Install **Godot 4.7.2** (standard, not .NET).
2. Import `project.godot`. `config/features` is `4.7` + GL Compatibility so 4.7.x opens it cleanly.
3. Main scene: `scenes/ui/title.tscn`.
4. Play. **WASD / arrows / left stick** move. Weapons auto-fire. **Esc** pauses. **F1** is the live tuning lab (including grant / reset meta).

Do not open this project in 4.3 or earlier.

## What this prototype is

- Pebble-9: alien head inside a **glass ball helmet** (glass, face, and crack overlay are separate layers). Base **5 helmet HP pips** (meta Max Health can push toward 8).
- Combo meter with Cute → Mischief → Smug → Evil faces.
- **Zapper** (handheld, chain at level 3+), **Probe Drone** (360° orbit + straight spray), **Grenade Launcher** (red blinking ball, default heavy), **Disintegrator / Plasma** (meta unlock, swaps with grenade), **Cryo Blaster**, **Pink Disc**. Three trees each, **6-upgrade cap**. Evolutions are hooks only.
- Pitchfork farmer: wind-up then a forward jab, hat-pop, cooked blue-skeleton / green-skeleton / ice-shatter finales.
- In-run teal XP gems, HUD bar, Vampire Survivors-style 3-card level-up.
- Meta player level 1–20 in `user://meta.json` (versioned). Title Upgrades: Max Health, Pickup Radius, XP Value. Refund / reset.
- Three test levels on a **~12×12-screen farm** (corn, homesteads, Ol' Betsy). Timed buff orbs (speed / damage / rapid / shield / double XP / magnet) with HUD chips and an off-screen hint.
- Farm field with non-blocking decor. Title, settings, pause, death + meta XP fill.
- Pooled VFX, hit-stop, capped shake, damage numbers, combo pops.

Production Pebble/farmer frames live under `art/characters/`. Polished enemy/cow/tractor/corn packs are not in yet — current cow/tractor/armed/police/corn stalks are placeholders. Code-drawn FX (orbs, corn sway, flashes, gem trails, explosions) use linear filtering; character sprites stay nearest.

## Docs

- [`docs/DESIGN.md`](docs/DESIGN.md) — pillars, damage spec, weapons, meta, how to add content.
- [`docs/PLAYTEST.md`](docs/PLAYTEST.md) — feel checklist for killing a farmer.
- [`audio/CREDITS.md`](audio/CREDITS.md) — **Music: Dark Fantasy Studio** (PIXEL Faster Stronger Harder) plus CC0 synthesized SFX.

## Headless smoke

```bash
python3 tools/gen_assets.py

GODOT_BIN=/path/to/Godot_v4.7.2-stable_linux.x86_64 tools/run_smoke.sh
```

`tools/run_smoke.sh` imports, runs `res://tools/smoke_test.tscn` (level-up offers + meta save/load), then boots the main scene for 90 frames.
