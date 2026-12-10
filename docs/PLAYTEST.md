# Playtest — does killing a farmer feel incredible?

Godot **4.7.2**. Open `project.godot`, press Play. Start from the title screen.

This is not a content checklist. If the zap is wrong, nothing else counts.

## Setup (30 seconds)

- [ ] Title shows **PEBBLE-9 / THE ADORABLE INVADER**, Start / **Upgrades** / Settings / Quit.
- [ ] **Upgrades** is its own screen (level, points, three upgrades) with a **Back** button — not an overlay on the title.
- [ ] Title shows **player level** and **upgrade points**.
- [ ] Settings sliders move Master / SFX / Music.
- [ ] Start drops you on a farm with open space, dirt paths, hay / fences you can walk through.
- [ ] WASD, arrows, and a gamepad left stick all move Pebble-9. The **Zapper is the only gun in his hand**. Tiny floating emitters appear when you pick Probe / Disintegrator / Cryo.
- [ ] HUD shows **helmet pips** (five unless you bought Max Health) and a **teal XP bar**. Pebble has an **alien head inside a glass ball**. Cute face. Cracks sit on the **glass**, not the face.

## Helmet & HP (let one farmer bonk you)

Turn **God Mode off**. Eat a **pitchfork** (wind-up, then a forward jab — a bit more reach than a swing). Then F1 god mode to inspect.

- [ ] Each hit knocks **exactly one pip**. i-frames **blink**.
- [ ] **Glass-crack** SFX + a **brief red vignette**.
- [ ] Helmet **glass** stays a separate bubble. **Gentle hairline cracks** appear on the glass as pips drop — not a spiderweb over the face. At 1 pip, a little **air-leak puff**.
- [ ] You can still read Pebble-9's face under the glass.
- [ ] Taking damage **does not** change the face / expression. Face is **combo mood only**.

## Combo faces

Stay in a pack (or F1 spawn wave) and keep zapping.

- [ ] Combo counter **punches** each tick-up. Window ~2s, then it **decays**.
- [ ] **Cute** → **Mischievous** ~10 → **Smug** ~25 → **Evil** 50+ (aura).
- [ ] Thresholds are F1 sliders.

## The one-farmer lab (F1)

Press **F1**. Hit **Spawn 1 Farmer**. God Mode on.

Stand still and let the Zapper work. Watch **one** farmer die. Then spawn another.

### Stage 1

- [ ] Bolts are bright teal / electric-blue. **Player shots stay cool-colored.**
- [ ] White flash is **one frame-ish**. Squash / recoil, then the goofy run.
- [ ] Sparks are a handful, not a blizzard.

### Stage 2 (hat pop)

- [ ] You can **see the moment** he crosses ~66%.
- [ ] Hat goes **crooked**, then **pops off**, tumbles, lands.
- [ ] He **limps**, wobbles, smokes, yelps. Short freeze + tiny shake.

### Melee tell

- [ ] Wind-up pulls the **pitchfork back**. Then a **forward jab / thrust** with slightly longer reach than a pickaxe swing. Readable, dodgeable.

### Stage 3A — Zapper cooked (default)

F1 **Kill finisher override** = Weapon default (or Zapper cooked).

- [ ] Electricity crawls him.
- [ ] He **flickers** body ↔ **electric-blue cartoon skeleton**.
- [ ] Then he's **comically charred**: soot-dark, smoke wisps, frazzled hat, dazed wobble.
- [ ] He topples / poofs into **blue sparks and ash**. Pitchfork clatters. No gore.

### Stage 3B — Disintegrator

F1 override = Disintegrator green shock. Spawn 1. Kill him.

- [ ] Body **x-rays** against a **bright green** cartoon skeleton.
- [ ] Then he **crumbles into green particles**. Still cartoon.

### Stage 3C — Cryo shatter

Grab Cryo (level-up card) or F1 override = Cryo ice shatter. **Freeze Chance** path rolls a full freeze; the **next hit** shatters. Cryo's third path is **Pierce**, not extra projectiles.

- [ ] Slowed farmers shuffle. Frozen ones wear an ice shell.
- [ ] Shatter is cyan shards / comic cubes, not gore.

## In-run XP & level-up

- [ ] Farmers drop **teal gems** (small / medium / large). They **magnet** in when you get close.
- [ ] HUD XP bar fills. On level-up the game **pauses**, a **flash + sting**, and **3 cards**. Each card shows a **weapon icon**, **path name**, **current → next rank**, and a **one-line effect**. New-weapon cards still appear while slots remain.
- [ ] Displayed weapon level = **sum of three path ranks** (0–15).
- [ ] Picking Probe shows **purple drones orbiting** Pebble, auto-firing. Third path is **Mark** (purple tick, extra damage taken) — not Burn.
- [ ] Disintegrator: slow fat **green** blasts from a floating emitter, prefers the **toughest** farmer in range. Paths: splash, damage, % instant green shock on non-elites.
- [ ] Cryo: cyan shots from the other emitter. Paths: pierce, damage, freeze chance.
- [ ] Zapper still the only handheld. It **hits 2 from the start** (nearest + 1 hop). More Targets adds hops. Stun Chance briefly stuns with stars. F1 can force extra hops.
- [ ] XP curve is F1-tunable (`XP base`, `XP exponent`).

## Meta (persists in `user://meta.json`)

- [ ] Die: summary shows time / zaps / combo **and meta XP** with an **animated fill**.
- [ ] Title **Upgrades** opens a **dedicated scene**: only **Max Health**, **Pickup Radius**, **XP Value**. **Back** returns to the title. Costs and ranks feel data-driven. **Refund** and **Reset** work.
- [ ] Max Health adds **one helmet pip per rank**, never more than **8**.
- [ ] F1 **Grant meta XP** / **Reset meta** (title F1 strip or in-run panel).

## Density (only after the solo kill sings)

- [ ] Play ~2–3 minutes. Waves from off-screen. Farmers do not stack into a mega-sprite.
- [ ] With 50+ on screen you can still **find Pebble-9**.
- [ ] Melee wind-up is dodgeable. Hits take **one pip**.
- [ ] Death screen: Retry / Title.

## Fail conditions

1. Stage 2 is invisible (hat never pops, limp reads as the same run).
2. Stage 3 is too busy or too dry (no skeleton / no cook / no burst).
3. Zapper cooked and Disintegrator green read as the same trick, or use warm colors.
4. Pitchfork has no wind-up; jab has no extra reach.
5. Helmet cracks paint the **face** instead of the **glass**, or taking a hit swaps Pebble's expression.
6. Level-up is a quiet tooltip instead of a pause + 3 juicy cards.
7. Gems don't magnet, or the XP bar is missing.
8. It feels mean instead of cartoon (gore, horror skeleton, meat sounds).
9. Meta forgets you after a restart (file not in `user://meta.json`).

## Notes

Time: ________   Kills: ________   Best combo: ________   Finisher preferred: cooked / green / ice

The one sentence I would tell the next build: ________________________________
