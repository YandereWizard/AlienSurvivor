# Playtest — does killing a farmer feel incredible?

Godot **4.7.2**. Open `project.godot`, press Play. Start from the title screen.

This is not a content checklist. If the zap is wrong, nothing else counts.

## Setup (30 seconds)

- [ ] Title shows **PEBBLE-9 / THE ADORABLE INVADER**, Start / Settings / Quit.
- [ ] Settings sliders move Master / SFX / Music (you should hear SFX vs the farm hum independently).
- [ ] Start drops you on a farm with open space, dirt paths, a few hay bales / fences you can walk through.
- [ ] WASD, arrows, and a gamepad left stick all move Pebble-9. The Zapper is visible in his hand.
- [ ] HUD shows **five helmet pips**, not a 100-HP bar. Pebble wears a **clear glass bubble helmet**. Cute face (big soft eyes).

## Helmet & HP (let one farmer bonk you)

Turn **God Mode off**. Eat a pickaxe (wind-up is readable). Then F1 god mode to inspect.

- [ ] Each hit knocks **exactly one pip**. i-frames **blink**.
- [ ] **Glass-crack** SFX + a **brief red vignette** on the edges, not a full-screen red flash.
- [ ] Helmet art tracks HP: 5 pristine, 4 a chip, 3 a crack line, 2 spiderweb, 1 shattered with a missing shard and a little **air-leak puff**.
- [ ] You can still read Pebble-9's silhouette under the glass.

## Combo faces

Stay in a pack (or F1 spawn wave) and keep zapping.

- [ ] Combo counter **punches** (scale pop) each time it ticks up. Window ~2s, then it **decays** when idle (does not vanish in one snap unless it counts down).
- [ ] **Cute** default → **Mischievous** around 10 → **Smug** around 25 → **Evil** at 50+ (narrow glowing eyes, wicked grin, faint purple/coral aura).
- [ ] Thresholds are F1 sliders if the beats feel early/late.

## The one-farmer lab (F1)

Press **F1**. Hit **Spawn 1 Farmer**. Turn **God Mode** on so you can stare.

Stand still and let the Zapper work. Watch **one** farmer die. Then spawn another. Do this until you can narrate the three beats without looking at this sheet.

### Stage 1 (first third of the HP bar)

- [ ] Each bolt is a bright teal / electric-blue tick, not a muddy spark. **Player shots stay cool-colored.**
- [ ] White flash is **one frame-ish**, not a strobe.
- [ ] Body **squashes / recoils** then recovers into the goofy run wobble.
- [ ] Hit sound is a crisp tick, not a meat slap.
- [ ] Sparks are a handful, not a blizzard.

### Stage 2 (hat pop)

- [ ] You can **see the moment** he crosses the threshold (default ~66%).
- [ ] Hat goes **crooked**, then **pops off**, tumbles, lands. It is a physical joke, not a disappear.
- [ ] He **limps**, wobbles harder, looks panicked. Smoke, tint, yelp.
- [ ] A short freeze + tiny shake sell the "oh no" without a camera tantrum.

### Stage 3A — Zapper electric (default finisher)

F1 **Kill finisher** = Zapper electric burst.

- [ ] Lightning crawls the body (cool teal / blue).
- [ ] Comic **skeleton flash** for about a third of a second — twitchy, not horror.
- [ ] Burst of blue particles + a **scorch** on the grass that fades.
- [ ] Pickaxe (and hat if it was still on) **clatter away**.
- [ ] You feel a **hit-stop** (blink-long, ~50ms) then the world continues.
- [ ] Combo pip. No gore, no red mist, no body parts.

### Stage 3B — Disintegrator skeleton shock

F1 **Kill finisher** = Disintegrator skeleton shock. Spawn 1. Kill him.

- [ ] Body **x-rays** several times against a goofy **bright green** cartoon skeleton.
- [ ] Then he **crumbles into green particles** (cool lime-teal, not warm yellow).
- [ ] Still cartoon. Still no gore. You can A/B this against 3A in under a minute.
- [ ] Full Disintegrator *gun* is not in this build — only the finale.

If any beat is mushy, open F1 and move: fire rate, damage, Stage 2 HP %, hit-stop ms, knockback, shake max, particle counts, skeleton time, flicker count. The sliders are the lab.

## Chain (optional, still this prototype)

- [ ] F1 → **Chain Lightning**. Spawn a clump. Bolts hop 2 extra farmers with a visible teal arc.
- [ ] Chain is readable; it does not turn the screen into spaghetti.
- [ ] Storm Lord (full-screen thunder evolution) is **not** here and should not be missed yet.

## Density (only after the solo kill sings)

- [ ] Play ~2–3 minutes without F1. Waves come from **off-screen** and ramp toward dozens.
- [ ] Farmers **do not stack** into a single mega-sprite.
- [ ] With 50+ on screen, you can still **find Pebble-9** (helmet helps). Effects do not bury his silhouette.
- [ ] Melee has a **wind-up** you can dodge. Farmer hits take **one pip**.
- [ ] Death screen: time, zap count, best combo, Retry / Title.

## Fail conditions (write these down)

1. Stage 2 is invisible (hat never pops, limp reads as the same run).
2. Stage 3 is either too busy (can't see Pebble-9) or too dry (no skeleton / no burst / no stop).
3. Hit-stop or shake is nauseating, or so long the gun feels stuck.
4. Farmers blob; the pickaxe swing has no tell.
5. It feels mean instead of cartoon (gore, horror skeleton, meat sounds).
6. Helmet cracks are unreadable, or HP feels like a big number instead of five hits.
7. Combo face never changes, or evil aura hides Pebble-9.
8. Disintegrator finale reads as the same as the Zapper, or uses warm/enemy colors.

## Notes

Time: ________   Kills: ________   Best combo: ________   Finisher preferred: electric / shock

The one sentence I would tell the next build: ________________________________
