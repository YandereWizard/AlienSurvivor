# PEBBLE-9: THE ADORABLE INVADER — Design

Tiny alien. Big head in a glass ball. One handheld gun plus a few orbiting gadgets. A farm full of people who would like him to leave.

This document is the north star for the prototype and for the content that slots in after it.

## Pillars

1. **Killing one enemy is the game.** If the pitchfork farmer's death does not make you grin, nothing else matters. Juice is not garnish; it is the product.
2. **Readable chaos.** Fifty farmers on screen still leaves Pebble-9 as the most important silhouette. Effects are short, pooled, and never a fog over the player.
3. **Cartoon, not gore.** Electricity, skeleton flash, hats flying off, scorched grass, ice cubes, soot. No blood, no dismemberment.
4. **Data-driven leftovers.** Enemies, weapons (5 levels each), damage stages, and meta upgrades are Resources. The prototype ships one enemy and four weapons so the next ones are copy-and-tune, not architecture.
5. **Feel first, systems second.** Waves, HUD, menus exist so a playtester can *get to the zap*. They stay minimal on purpose.

Vampire Survivors' automatic gun fantasy × Destroy All Humans' "adorable menace on a farm" fantasy. Top-down, fixed camera, 3/4 sprites so faces read.

## Locked palette

| Name | Hex | Job |
|------|-----|-----|
| Silver blue | `#AFCEDB` | Alien skin, overalls, rails |
| Teal | `#51BFB4` | Grass tint, Zapper, HP, lightning, XP gems |
| Mustard | `#F3C75E` | Hat, hay, combo, title |
| Coral | `#EF765E` | Anger, low HP, hat band |
| Purple | `#8879C4` | Pebble's suit, Probe Drones, smoke |
| Deep navy | `#25354C` | Outline, UI, soot, night soil |
| Cream | `#F4E8D1` | Faces, type, dirt-path highlight |

Outlines are navy. Silhouettes must read at the in-game camera zoom (~1.35×).

### Warm vs cool (read this before adding VFX)

| Side | Colors | Examples |
|------|--------|----------|
| **Player / Pebble-9** | Cool: teal, silver-blue, cream, electric blue, lime-teal, icy cyan | Zapper bolts, lightning, Disintegrator x-ray, Cryo, helmet glass, XP gems |
| **Enemies** | Warm: mustard, coral, cream faces | Pitchfork jabs, farmer pellets later, hat bands |

If a pickup or beam is the player's, it stays cool even when it lands on a farmer. Enemy projectiles never use teal.

## Progressive damage system

The whole prototype is this pipeline. Every enemy that ships later reuses `DamageProfile`.

Thresholds live on `GameTuning` / `DamageProfile` (`stage2_hp_ratio` default **0.66**) and on the F1 panel.

### Stage 1 — HP > ~66% (the nick)

A hit that says "I felt that" without changing locomotion.

- Brief **white flash** (shader, ~80ms)
- Small **recoil knockback** + **squash and stretch**
- Short **stagger** (~110ms) then back to the goofy run
- A few **teal/silver sparks**
- **Hit** tick SFX

### Stage 2 — HP ≤ ~66% (coming apart)

The farmer knows this is no longer a good day.

- Exaggerated **wobble**, frantic head flicks
- **Hat knocks crooked**, then **pops off** as a tumbling prop
- **Smoke puffs**, extra spark crackle
- **Damaged tint** (coral-dusted)
- Run becomes a **panicked limp** (slower, hitch in the stride)
- Entering Stage 2 is a **big hit**: short hit-stop + modest shake
- Yelp SFX

### Stage 3 — the killing blow (punchline)

Keyed by the **killing weapon's** `WeaponData.kill_effect_id`. F1 can override (`kill_finisher`: `weapon` / `cooked` / `disintegrate` / `ice` / `electric`). Cartoon, never gore. Pitchfork and hat still clatter. Hit-stop, knockback, capped shake, combo pop.

**Zapper — blue skeleton shock + cooked** (`cooked`, default handheld)

1. Electricity crawls the silhouette (shader + lightning overlay).
2. Flicker between the body and an **electric-blue cartoon x-ray skeleton**.
3. Left **comically charred**: soot-dark tint, smoke wisps, frazzled hat, dazed wobble.
4. Topples / poofs into **blue sparks and ash**.

**Probe Drone — electric** (`electric`)

Same family as the zap, shorter: lightning crawl + blue burst. No cook pose.

**Disintegrator — green skeleton shock** (`disintegrate`)

1. **X-ray flicker**: body ↔ goofy **bright lime-teal cartoon skeleton**.
2. Body **crumbles into cool green particles** and squishes out. No scorch, no gore.

**Cryo Blaster — freeze then shatter** (`ice`)

Shots slow. At weapon level **3+** they **freeze**. The **next hit** (any weapon) **ice-shatters**: cyan shards, comic cube-break, hat can stay frozen mid-crook.

### Juice rules

| Lever | Rule |
|-------|------|
| Hit-stop | Kills and Stage-2 transitions only. Coalesced. ~40–70ms. |
| Knockback | Impulse + exponential decay. Stronger on kill. |
| Camera shake | Additive, **hard capped** (`shake_max`). |
| Damage numbers | Cream / mustard, short float. Toggle in Settings and F1. |
| Combo | Kills inside `combo_window` (~2s) increment. Idle **decays**. Face mood: Cute → Mischief (~10) → Smug (~25) → Evil (~50+, aura). |
| Performance | Burst VFX, numbers, scorches, bolts, XP gems are **pooled**. |
| Readability | Nothing draws over Pebble-9 on purpose. |

Live knobs: `res://data/tuning/game_tuning.tres` and **F1**.

## Prototype content (what shipped)

| Slot | Who | Notes |
|------|-----|-------|
| Player | Pebble-9 | WASD / arrows / left stick. Helmet HP pips (5 base, meta can push toward **8**). **Alien head** + **glass ball helmet** as separate layers; **gentle hairline cracks sit on the glass**, not the face. **Face is combo-mood only** — damage never swaps expression. Holds **only the Zapper**. |
| Weapons | Zapper, Probe Drone, Disintegrator, Cryo | Each has **three ranked paths (0–5)** in `data/weapons/*.tres`. Displayed weapon level = **sum of path ranks** (cap 15). Zapper is the handheld and **hits 2 by default** (primary + 1 chain hop). The other three fire from **small floating tech emitters** (placeholders). `evolution_id` is a hook only — evolutions are out of scope. |
| Enemy | Pitchfork farmer | Wind-up, then a **forward jab/thrust** with slightly longer reach. Off-screen waves, separation, run wobble. |
| XP | In-run gems | Teal small / medium / large. Magnet inside pickup radius. HUD bar. On level-up: **pause + 3 random cards** (new weapon or upgrade), flash + sting. Curve: `xp_base * level^xp_exponent` on `GameTuning`. |
| Meta | Player 1–20 | Survives in `user://meta.json` (`version` field). Runs award meta XP (kills + time) with an animated fill on the death summary. Each meta level grants **1 upgrade point**. Title **Upgrades** opens a **dedicated scene** (Back to title): Max Health (+1 pip/rank, cap 8), Pickup Radius (+%), XP Value (+%). Costs/ranks in `data/meta/catalog.tres`. Refund + reset. F1 grants meta XP or resets. |

## Weapons (three paths each)

Combat reads `WeaponCatalog.resolve(id)` → `WeaponRuntime`, applying the run's path ranks from `Game.run_loadout`. Displayed **weapon level = sum of the three path ranks** (each 0–5, cap 15).

Level-up cards show the **weapon icon**, **path name**, **current → next rank**, and a **one-line effect**. New-weapon cards still appear while loadout slots remain (`Game.MAX_WEAPON_SLOTS`).

| Id | Fantasy | How it fires | Finisher | Paths (0–5) |
|----|---------|--------------|----------|-------------|
| `zapper` | Tiny teal pistol | Handheld, nearest + **1 chain hop** by default | Blue skeleton + cooked | More Targets (+1 hop/rank), More Damage, Stun Chance (% brief stun + stars) |
| `probe` | Purple orbiting pals | Auto-fire from each drone | Electric burst | More Drones, More Damage, **Mark Chance** (marked take +25% damage — chosen over Burn) |
| `disintegrator` | Slow heavy lime blasts | Floating emitter; **strongest else nearest** | Green skeleton + crumble | Bigger Blast (splash), More Damage, Disintegrate Chance (% instant green shock on **non-elites**) |
| `cryo` | Icy cyan | Floating emitter, nearest | Ice shatter on frozen | **Pierce** (+1/rank — chosen over extra projectiles), More Damage, Freeze Chance (% full freeze on hit; shatter stays) |

Stun duration is `GameTuning.stun_time`. Probe **Mark** is a purple tick, not a burn DoT.

To add a weapon: duplicate a `.tres`, add the id to `WeaponCatalog.ORDER` / `PATHS`, give it three `WeaponPath`s, an emitter or hold sprite, a `kill_effect_id`, and an `evolution_id` hook (may be empty). Wire the arsenal or a controller. Handle the finale in `farmer.gd`.

## How to add an enemy

1. Duplicate `data/enemies/farmer.tres`.
2. Drop frames in `art/characters/<id>/` using the farmer README (`idle_#`, `run_#`, plus extras). Keep hat / weapon as separate props if they should fly off.
3. Duplicate `data/damage/farmer_damage.tres`.
4. Duplicate `scenes/entities/farmer.tscn` + script, or subclass and swap `EnemyData`.
5. Point `EnemyData.scene_path` at the new scene and teach `WaveSpawner`.

Do not hardcode stats in the script. Read `EnemyData` and let `GameTuning` override anything the F1 panel should touch.

## Meta (`user://meta.json`)

```
{ "version": 1, "level": 1, "xp": 0, "points": 0,
  "ranks": { "max_health": 0, "pickup_radius": 0, "xp_value": 0 } }
```

Curve and shop numbers: `data/meta/catalog.tres` (`MetaCatalog`). Autoload `Meta` load/saves. Title shows level + points. Death screen animates the XP bar.

## Roadmap

### Level 2 — armed farmers

Same body language, **ranged tell**. Stage 2 should make them **miss more**. Final kill can knock the gun away as a second tumble prop.

### Level 3 — police

Tougher, badge flies off at Stage 2 instead of a hat.

### Cows

Mostly scenery. Rare health drop. Soft Stage 3. Never crowd Pebble-9.

### Evolutions (hooks only)

`WeaponData.evolution_id` is reserved (Zapper → `storm_lord`). Do not implement union recipes this pass.

## Technical map

| Concern | Where |
|---------|--------|
| Live tuning | `scripts/data/game_tuning.gd`, autoload `Tuning` |
| Enemy / weapon / stages | `data/enemies`, `data/weapons`, `data/damage` |
| Weapon paths | `WeaponData.paths` (3× `WeaponPath`), `WeaponCatalog.resolve` → `WeaponRuntime` |
| Damage feel | `scripts/enemies/farmer.gd` |
| Arsenal | `scripts/player/arsenal.gd` + `zapper.gd` |
| In-run XP | `Game.add_run_xp`, `XpGem`, HUD bar, `LevelUp` |
| Meta | autoload `Meta`, `data/meta/catalog.tres`, `user://meta.json` |
| VFX pool | autoload `Vfx` |
| Hit-stop | autoload `HitStop` |
| Sprite drop-in | `art/characters/<name>/README.md` + `FrameSheets.from_folder` |
| Helmet layers | `head.png`, `helmet_glass.png`, `helmet_crack_{7..1}.png` |
| Debug | F1 — sliders, spawn, god mode, finisher override, **grant / reset meta** |

Engine: **Godot 4.7.x**, GDScript, `config/features` = `4.7` + GL Compatibility. No APIs removed in 4.4+.
