# PEBBLE-9: THE ADORABLE INVADER — Design

Tiny alien. Big head. One gun. A farm full of people who would like him to leave.

This document is the north star for the prototype and for the content that slots in after it.

## Pillars

1. **Killing one enemy is the game.** If the pickaxe farmer's death does not make you grin, nothing else matters. Juice is not garnish; it is the product.
2. **Readable chaos.** Fifty farmers on screen still leaves Pebble-9 as the most important silhouette. Effects are short, pooled, and never a fog over the player.
3. **Cartoon, not gore.** Electricity, skeleton flash, hats flying off, scorched grass. No blood, no dismemberment.
4. **Data-driven leftovers.** Enemies, weapons, and damage stages are Resources. The prototype ships one of each so the next ones are copy-and-tune, not architecture.
5. **Feel first, systems second.** Waves, HUD, menus exist so a playtester can *get to the zap*. They stay minimal on purpose.

Vampire Survivors' automatic gun fantasy × Destroy All Humans' "adorable menace on a farm" fantasy. Top-down, fixed camera, 3/4 sprites so faces read.

## Locked palette

| Name | Hex | Job |
|------|-----|-----|
| Silver blue | `#AFCEDB` | Alien skin, overalls, rails |
| Teal | `#51BFB4` | Grass tint, Zapper, HP, lightning |
| Mustard | `#F3C75E` | Hat, hay, combo, title |
| Coral | `#EF765E` | Anger, low HP, hat band |
| Purple | `#8879C4` | Pebble's suit, smoke |
| Deep navy | `#25354C` | Outline, UI, night soil |
| Cream | `#F4E8D1` | Faces, type, dirt-path highlight |

Outlines are navy. Silhouettes must read at the in-game camera zoom (~1.35×).

### Warm vs cool (read this before adding VFX)

| Side | Colors | Examples |
|------|--------|----------|
| **Player / Pebble-9** | Cool: teal, silver-blue, cream, electric blue, lime-teal | Zapper bolts, lightning, Disintegrator x-ray, helmet glass, combo aura (purple is the exception for "evil" mood) |
| **Enemies** | Warm: mustard, coral, cream faces | Pickaxe swings, farmer pellets later, hat bands |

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

Keyed by `GameTuning.kill_finisher` (F1 toggle) / `WeaponData.kill_effect_id`. Cartoon, never gore. Pickaxe and hat still clatter. Hit-stop, knockback, capped shake, combo pop.

**Zapper — electric burst** (`electric`, default)

1. Lightning overlay crawls the silhouette (shader + 4-frame overlay, cool teal / electric-blue).
2. Comic skeleton-flash twitch ~0.35s (cream bones).
3. Final electric burst: teal/blue particles + a grass scorch that fades.

**Disintegrator — animated skeleton shock** (`disintegrate`)

Full gun is out of scope; the *finale* is in so it can be compared in F1.

1. **X-ray flicker**: body ↔ goofy **bright lime-teal cartoon skeleton** several times (tunable flicker count / duration).
2. Body **crumbles into cool green particles** and squishes out. No scorch, no gore, no bits of farmer.

F1 → **Kill finisher** switches the active weapon's Stage 3 so you can A/B the two kills on the same farmer.

### Juice rules

| Lever | Rule |
|-------|------|
| Hit-stop | Kills and Stage-2 transitions only. Coalesced (overlapping freezes take the max, they do not stack). ~40–70ms. |
| Knockback | Impulse + exponential decay. Stronger on kill. |
| Camera shake | Additive, **hard capped** (`shake_max`). Never a seizure. |
| Damage numbers | Cream / mustard, short float. Toggle in Settings and F1. |
| Combo | Kills inside `combo_window` (~2s) increment. Idle **decays** one stack per `combo_decay_interval`. HUD counter punches on tick-up. Face mood: Cute → Mischief (~10) → Smug (~25) → Evil (~50+, aura). |
| Performance | All burst VFX, numbers, scorches, and bolts are **pooled**. No per-enemy GPU particle node. |
| Readability | Nothing draws over Pebble-9 on purpose. Scorch `z_index` is behind. Lightning dies with the farmer. |

Live knobs: `res://data/tuning/game_tuning.tres` and **F1**.

## Prototype content (what shipped)

| Slot | Who | Notes |
|------|-----|-------|
| Player | Pebble-9 | WASD / arrows / left stick. **5 discrete HP pips** (helmet HUD). Glass bubble helmet cracks per pip (5 pristine → 1 shattered + air leak). Hit: glass-crack SFX, red vignette, i-frame blink. Face overlays follow combo mood. Holds only the Zapper. |
| Weapon | Zapper | Auto-fires at nearest in-range enemy. One target. F1: chain lightning 2 extra hops. F1: swap Stage-3 finisher to Disintegrator skeleton shock. **Storm Lord evolution is out of scope.** Full Disintegrator gun is out of scope. |
| Enemy | Pickaxe farmer | Overalls, big hat, wind-up melee, off-screen waves, separation, run wobble. |
| Arena | Farm | Grass, dirt paths, fences & hay as **non-blocking** decor. Lots of open space. |

## How to add an enemy

1. Duplicate `data/enemies/farmer.tres` → `data/enemies/<id>.tres`.
2. Drop frames in `art/characters/<id>/` using the farmer README as the contract (`idle_#`, `run_#`, plus whatever extras you need). Keep hat / weapon as separate props if they should fly off.
3. Duplicate `data/damage/farmer_damage.tres` and tune stage thresholds / particle counts / kill effect.
4. Duplicate `scenes/entities/farmer.tscn` + script, or subclass and swap `EnemyData`.
5. Point `EnemyData.scene_path` at the new scene and teach `WaveSpawner` (or a future director) when to spawn it.

Do not hardcode stats in the script. Read `EnemyData` and let `GameTuning` override anything the F1 panel should touch.

## How to add a weapon

1. Duplicate `data/weapons/zapper.tres`.
2. Put hold-item + projectile art in `art/weapons/<id>/` (see the Zapper README).
3. Implement a small controller (the Zapper is the template: find target, fire pooled projectile, optional chain).
4. Set `kill_effect_id` and handle it in the farmer Stage 3 presenter (`electric` and `disintegrate` are implemented; add a match arm for the next finale).
5. Give it to Pebble-9 later via a pickup / level-up. This prototype never leaves the Zapper in his hand.

## Roadmap

### Level 2 — armed farmers

Same body language, **ranged tell** (raise a rusty gun, pause, fire a slow pellet). Stage 2 should make them **miss more** (limp wrecks aim). Final kill can knock the gun away as a second tumble prop. Still one damage profile, new `EnemyData`.

### Level 3 — police

Tougher, slightly faster, badge that flies off at Stage 2 instead of a hat. Maybe a two-beat baton combo. Introduce the first "this one should be focused" silhouette (navy + mustard vs farmer cream + mustard).

### Cows

Mostly scenery. Rare **health drop** when zapped (cream bottle / heart in palette). Soft, silly Stage 3 (static puff, no skeleton). They must never crowd Pebble-9's readability.

### Weapons after the Zapper

| Weapon | Fantasy | Unique final-defeat |
|--------|---------|---------------------|
| **Probe Drone** | Orbiting buddy, independent target | Abduction: farmer **shrinks into a beam** and pops into a tiny UFO cork, hat left on the grass. |
| **Disintegrator** | Fat lime-teal ray (gun later) | **Animated skeleton shock** is in the prototype now (F1). Full weapon still to come; a later pass may add the silhouette-dissolve variant if shock isn't the one that ships. |
| **Cryo** | Slow flakes, then a snap | Freeze-solid (ice overlay, movement stop), **comic shatter** into ice cubes that melt. Hat frozen mid-crook. |

Storm Lord (Zapper evolution) stays future work: screen-space chain, thunder hit-stop, still cartoon.

## Technical map

| Concern | Where |
|---------|--------|
| Live tuning | `scripts/data/game_tuning.gd`, autoload `Tuning` |
| Enemy / weapon / stages | `data/enemies`, `data/weapons`, `data/damage` |
| Damage feel | `scripts/enemies/farmer.gd` (presenter lives with the actor in this prototype) |
| VFX pool | autoload `Vfx` |
| Hit-stop | autoload `HitStop` |
| Audio buses | Master / SFX / Music, sliders in Settings |
| Sprite drop-in | `art/characters/<name>/README.md` + `FrameSheets.from_folder` |
| Helmet / faces | `art/characters/pebble9/helmet_crack_{5..1}.png`, `face_{cute,mischief,smug,evil}.png` |
| Debug | F1 — sliders, spawn 1, spawn wave, god mode, chain toggle, **kill finisher** |

Engine: **Godot 4.7.x**, GDScript, `config/features` = `4.7` + GL Compatibility. No APIs removed in 4.4+ (`TileMap` avoided; `change_scene_to_file`; `TileMapLayer` unused because the farm is a painted sprite).
