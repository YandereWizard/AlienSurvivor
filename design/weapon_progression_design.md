# PEBBLE-9: THE ADORABLE INVADER — Weapon Progression Design (v1)

Phillip-approved. All numbers are **initial balance estimates** to be tuned in playtests. Inspired by the philosophy of branching tier upgrades (Bloons Blitz); no names, weapons or mechanics are copied.

Scope: 9 weapons (Zapper, Probe Drone, Grenade Launcher, Cryo Blaster, Pink Disc, Goo Blaster, Probe Rain, Saucer Shadow, Telekinesis). **Disintegrator is ON HOLD**: not in the pool, no tree. Keep it in data as `enabled = false` in the `heavy` exclusive group so it can return later.

Live data lives in `data/weapons/*.tres` (path names, tier names, descriptions, stats, flags, Epic prerequisites and params). This document is the source of those tables.

## 1. The new progression system

- Every weapon has **3 paths × 5 tiers**. Path A shapes the core attack or pattern, B is power and destruction, C is utility, control or special interactions (adapted per weapon; names in the tables).
- Tiers inside a path are taken in order (T1 before T2…). A weapon can take at most **6 upgrade picks per run**, so a run only ever sees 6 of the 15 tiers.
- Valid shapes: 5+1, 4+2, 3+3, 4+1+1, 3+2+1, 2+2+2 and so on. Two T4+ paths would cost 8 picks, so a build can only go deep in one path. Focus is built into the numbers, not the dice.
- Power is convex: tier budgets are T1 3 / T2 4 / T3 6 / T4 9 / T5 13 points. Going deep pays off more than spreading, and hybrids still get real value from T1–T3.
- Tier roles: T1–T2 tune the weapon, T3 is a twist (a new behaviour), T4 is a keystone (changes the weapon's pattern), T5 is a capstone (changes how the weapon operates).
- **Epic upgrades**: a named transformation that unlocks when a specific tier combination is owned. Each weapon has one. Six epics need two paths (e.g. A4 + C2), two need all three paths (A2 + B2 + C2). All are reachable in exactly 6 picks.
- **Roles**: the MAIN weapon (picked on the title screen, default Zapper) starts strong and scales flatly. The 3 extra weapons start weak and scale steeply, so they become the main damage dealers later in the run.

## 2. Selection rules

1. A level-up shows **3 cards**. Design assumption: about 20 level-ups in a 12-minute run (tune the XP curve to match).
2. **Offer pool** (all eligible entries, equal chance): the NEXT tier card of each path (A, B, C) for every owned weapon that has fewer than 6 picks; plus one **Weapon Crate** entry while you own fewer than 3 extras. A crate resolves to a uniformly random unowned, enabled weapon and shows its name on the card.
3. **Completely random.** Cards are drawn uniformly without repeats. No weighting toward invested paths, no pity, no luck bonuses.
4. **The one exception — Epic pin.** If an owned weapon meets its Epic prerequisites and has not taken the Epic, its Epic card takes one of the 3 slots of every offer until picked (the other 2 stay random). It is never random and cannot be missed.
5. **Cap.** Max 6 picks per weapon. The Epic is a bonus 7th pick: it does NOT count toward the 6 and takes no slot, but it uses one level-up. A new weapon's Crate pick does not count toward its 6.
6. **Loadout.** MAIN weapon is free and chosen before the run. You may own up to 3 extra weapons. The Weapon Crate disappears from the pool at 3 extras. If main is not Zapper, Zapper can appear from a crate and then counts as an extra.
7. **Fallback.** If fewer than 3 entries are eligible, fill with Snack Break (heal 25% HP). If a weapon is capped, its cards are removed.
8. **Heavy slot.** Only Grenade Launcher is enabled in the heavy group. Disintegrator is on hold and never offered.
9. **Re-rolls (future work).** Re-rolls will later be an earnable reward. They are not part of this system and no UI or data should depend on them yet.

## 3–4. Upgrade trees (3 paths × 5 tiers)

Path colours: A cyan, B hot pink, C lime. T4/T5 keystones get a gold frame.

### Zapper — Starter / default main

Base kit (extra role): 9 dmg per zap, 1.0s cycle, 2 chain hops, 320px range, 0.18s charge.

| Tier | A · Arc | B · Voltage | C · Overload |
|---|---|---|---|
| T1 | Hop Skip: +2 hops (2→4), each hop deals 85% of the previous | Hotter Spark: +30% dmg (9→11.7) | Tingle: 15% chance to stun 0.6s |
| T2 | Fork Tips: each hop has a 35% chance to fork to a 2nd target (60% dmg, max 3 forks per zap) | Thick Bolt: bolt width ×2; first strike hits every enemy in a 40px lane; +10% dmg | Quick Charge: charge 0.18→0.08s, cycle −15% (1.0→0.85s) |
| T3 | Loop Wire: a chain may re-hit one already-struck enemy at 50% dmg | Static Charge: every 4th zap is a Big Zap: ×2.5 dmg and a 70px shock | Pop Rocks: stunned enemies take +25% dmg; a stunned enemy that dies pops (40px, 50% dmg) |
| T4 | Daisy Cable: +3 hops, hop range +40%, no hop falloff | Thunderclap: Big Zap every 3rd zap; shock 100px, knockback 120, 0.3s stagger | Static Cling: stunned enemies zap the nearest unstunned enemy within 120px every 0.5s (30% dmg) and pass on the stun 40% of the time |
| T5 | Live Wires: chains leave sparking wires between victims for 1.5s (max 6) | Skyfall: Big Zap calls a sky bolt: +150% dmg in an 80px circle (shake capped) | Hair Trigger: no charge time, cycle a further −25% (0.64s), stun 30%; bosses resist stun 70% |

### Probe Drone — Orbiting gunners

Base kit: 2 drones, 3-needle bursts at 4 dmg, burst every 1.6s, orbit 120px at 1.4 rad/s, range 260px.

| Tier | A · Swarm | B · Needle | C · Tag |
|---|---|---|---|
| T1 | Wingmate: +1 drone (2→3) | Sharp Tips: +40% needle dmg (4→5.6) | Tag: 12% chance to tag; tagged take +20% dmg for 5s |
| T2 | Burst Mode: 4 needles per burst, cooldown −15% | Pin Needles: +1 pierce | Scanner: tag chance 25%; drones prefer tagged targets |
| T3 | Dive Bomb: every 6s one drone dives into the densest cluster (30 dmg, 60px) | Splinter: a needle that kills splits into 2 mini needles (50% dmg) | Contagion: a tagged enemy that dies tags the 3 nearest within 120px |
| T4 | Wide Patrol: leash 120→240px; drones chase and fire while moving; +1 drone | Rail Needle: last needle of each burst is a rail shot ×3.5 | Gravity Tag: tagged enemies slowed 25% and drift toward each other |
| T5 | Hive Link: neighbouring drones draw tether beams (8 dmg / 0.3s) | Sentry Protocol: standing still ≥0.5s fires 2.2× faster with +30% dmg | Mass Mark: every 10s a scan pulse tags every enemy on screen for 5s |

### Grenade Launcher — Heavy slot

Base kit: 1 grenade, 22 dmg, splash 70px, 1.2s blink, 150 knockback, 2.2s cycle.

| Tier | A · Barrage | B · Blast | C · Trigger |
|---|---|---|---|
| T1 | Twin Toss: 2 grenades, 15° apart | Bigger Boom: splash 70→95px, +20% dmg | Hot Wire: blink 1.2→0.8s; ember pool 1.4s |
| T2 | Cluster Pop: 3 bomblets (35% dmg, 40px) | Shrapnel: 8 shards fly 140px (30% dmg) | Proximity Fuse: detonates within 50px (no blink) |
| T3 | Rapid Lob: cycle 2.2→1.4s; random enemies within 400px | Concussive: knockback 150→300; collide 10 dmg | Sticky Bomb: sticks to the first enemy; carrier takes 2× blast |
| T4 | Carpet Run: line of 4 grenades in 0.4s ahead of movement | Mega Boom: splash 130px, +50% dmg; scorch crater 2s | Napalm Jelly: pool 3s at 8/tick, radius 130% of splash |
| T5 | Airstrike Beacon: every 10s marks a 150px zone; 8 grenades drop over 2.5s | The Big One: every 5th grenade ×4 dmg, 220px splash | Chain Reaction: blast kills detonate 40% dmg in 60px (max 3) |

### Cryo Blaster — Slow and freeze

Base kit: 1 icicle, 8 dmg, 1.0s cycle, slow 30% for 2s, freeze chance 10% for 1.0s.

| Tier | A · Hail | B · Frost | C · Permafrost |
|---|---|---|---|
| T1 | Twin Icicles: 2 icicles, 10° apart | Cold Snap: +25% dmg; slowed take +10% | Chill Trail: frost patch r40, 1.5s, slow 25% |
| T2 | Piercing Ice: +2 pierce | Frostbite: chilled take 3 dmg/s for 3s | Freezer Burn: freeze chance 10→25% |
| T3 | Hailstorm: every 4s, 8 hailstones within 140px | Brittle: frozen take +50% from ALL weapons | Snow Globe: frozen enemy creates a 70px frost zone for 3s |
| T4 | Ricochet Ice: bounce up to 3 times (160px) | Icicle Burst: frozen that dies/thaws bursts 6 shards | Ice Skates: +10% move speed and a 2s frost trail |
| T5 | Blizzard Fan: 5-icicle fan over 60°; hailstorm every 3s | Deep Freeze Shot: every 6th shot freezes target + 80px for 1.5s (bosses 0.4s) | Cold Aura: r110 slows 30%; every 8s pulse freezes 1s |

### Pink Disc — Straight-out then widening loops

Base kit: 1 disc, 9 dmg, flies a short throw from its companion toward a target then widening loops around Pebble (max rx 180, ratio 0.94), 2.8s life, overlap hits with a 0.14s per-enemy cooldown.

| Tier | A · Volley (count / extra discs) | B · Orbit (loops / lifetime) | C · Edge (size / damage) |
|---|---|---|---|
| T1 | Twin Discs: 2 discs fly out then loop | Wide Loop: max rx 180→215, longer life, +0.5 turns | Sharp Rim: +30% dmg and +12% size |
| T2 | Trio: 3 discs, +10% speed | Breathing Loop: longer life; loop radius pulses 140↔270 every 3s | Spin-Up: consecutive hits +8% (max +40%) |
| T3 | Boomerang Throw: every 5s an extra disc with more loops and longer life | Drift Orbit: loop centre drifts 60px in the move direction | Bounce Back: knock 60px outward |
| T4 | Disc Ring: 5 discs, +15% speed | Outer Ring: +2 looping discs at 60% dmg; +1 extra turn (rx 310) | Vacuum Rim: discs pull XP orbs; +10% pickup range |
| T5 | Starburst: every 6s extra discs fly out then loop | Roaming Orbit: loop centre slides toward densest cluster | Razor Halo: 20% crit for ×2.5 |

### Goo Blaster — Sticky zones

Base kit: 1 blob, 7 impact dmg, puddle r55 for 2.5s, slow 30%, 1.4s cycle.

| Tier | A · Splatter | B · Gloop | C · Sticky |
|---|---|---|---|
| T1 | Twin Blobs: 2 blobs | Big Puddle: radius 55→75, +1s | Sticky: slow 30→45% |
| T2 | Splash Fan: 3 blobs in a 25° fan | Puddle Merge: overlapping puddles merge (max r150) | Glue Foot: in puddle >1s, 25% root 1s |
| T3 | Bouncy Goo: blob bounces once (40px), 2 puddles | Acid Goo: 6 dmg/s and cut armor 20% | Gloop Pulse: slowed take +20% from all weapons |
| T4 | Hose Mode: 0.2s cycle, blobs 25% dmg, puddles r30 | Bubbling Burps: every 1s puddles burp 12 dmg in 40px | Goo Trail: slowed enemies leave mini puddles |
| T5 | Glob Mortar: every 3rd shot is a Glob r140 ×3 | Toxic Lagoon: merged r≥100 become a Lagoon 3× DoT, 10s | Mob Magnet: pull 40px/s; slow 70% (capped 50% on live) |

### Probe Rain — Satellite artillery

Base kit: 1 satellite, 1 dart per 1.6s, 14 dmg, 40px AoE, reticle 0.35s.

| Tier | A · Volley | B · Impact | C · Homing |
|---|---|---|---|
| T1 | Twin Drop: 2 darts per drop | Heavy Darts: +30% dmg, AoE 40→55px | Seek Strongest |
| T2 | Rapid Orbit: cycle 1.6→1.1s | Crater Ring: 90px ring shockwave (40% dmg) | Lead Targeting: reticle 0.35→0.25s |
| T3 | Salvo Line: 3 darts in a line 50px apart | Mega Probe: every 4th dart ×3 in 100px | Crit Scan: 20% crit ×2 |
| T4 | Second Satellite | Aftershock: 1.5s cyan shock zone | Uplink: 25% extra XP orb |
| T5 | Constellation: 3 satellites; every 10s a 12-dart ring | Meteor Mode: Mega craters; every 3rd dart is Mega | Lock-On: elites/bosses +50% and never miss |

### Saucer Shadow — Death-ray escorts

Base kit: 1 saucer 60px behind Pebble, ray 36px wide, 6 dmg per 0.25s, on 1.2s / off 1.2s.

| Tier | A · Squadron | B · Beam | C · Abduct |
|---|---|---|---|
| T1 | Wingman: 2 saucers | Wide Ray: 36→56px | Tractor Tickle: slow 25% and pull to centre |
| T2 | Strafe Ahead: lead 90px | Scorch Marks: 2s burn zone | Abduction Tag: 15% mint XP orb on kill |
| T3 | Triangle Fleet: 3 saucers; triangle interior 25% tick | Heat Focus: +10% per tick (max ×2) | Cow Cargo: every 8 abductions drop a cow |
| T4 | Autopilot: hunt densest cluster within 300px | Flash Pulse: every 5s ray swells to 120px ×3 for 0.5s | Buff Beam: random 6s buff, stacks to 3 |
| T5 | Fleet Command: 5 saucers; every 12s sweep a 400px strip | Sunbeam: ray never switches off | Harvest: non-bosses under 20% HP are abducted |

### Telekinesis — Psychic grab, lift, hurl

No physical gun. Presentation: companion **hand-to-forehead** pose with a violet aura (`held_sprite` empty, `presentation = hand_to_forehead`). Upgrade icon + aura/throw VFX only.

Base kit (extra role): every ~2.5s (`fire_rate` 0.4) grab the nearest **non-boss** within 260px, lift ~0.5s (stunned / helpless), then hurl at the densest nearby cluster. Impact damage = current Telekinesis damage (after upgrades/buffs), applied to the thrown enemy **and** as splash in 36px. Thrown enemies do **not** auto-die — tougher foes survive. Bosses cannot be lifted; while the aura targets a boss it deals a small DoT tick (~3 dmg / 0.4s, scales with TK damage).

| Tier | A · Lift | B · Hurl | C · Mind |
|---|---|---|---|
| T1 | Twin Grip: grab 2 per pulse | Hard Toss: +35% impact | Brain Fog: stunned 0.5s after landing |
| T2 | Long Arm: range 260→330px; lift 0.5→0.7s | Shockwave: splash 36→55px | Panic: 25% a nearby unlifted foe is stunned 0.7s |
| T3 | Crowd Pull: +1 nearby yank at 70% throw dmg | Pinball: ricochet once within 140px (45% dmg) | Betrayal: splash +40% vs other enemies |
| T4 | Titan Hands: grab 3; +25% dmg | Meteor Toss: impact ×2; splash 90px | Puppet: thrown enemy homes on the densest cluster |
| T5 | Mind Orbit: lifted foes circle 0.4s extra, then slam together | Chain Fling: a throw-kill immediately grabs and hurls a new target | Hive Mind: after a slam, 3 nearest foes yanked 50px in |

## 5. Epic prerequisites

| Weapon | Epic | Exact prerequisite | Picks |
|---|---|---|---|
| Zapper | Thundercloud Pebble | A2 + B2 + C2 | 6 |
| Probe Drone | Mother Hive Protocol | A4 + C2 | 6 |
| Grenade Launcher | Fireworks Festival | A3 + B2 + C1 | 6 |
| Cryo Blaster | Glacier Garden | B3 + C3 | 6 |
| Pink Disc | Pink Planetarium | A4 + B2 | 6 |
| Goo Blaster | Big Blob Buddy | B2 + C4 | 6 |
| Probe Rain | Starfall Station | A3 + B3 | 6 |
| Saucer Shadow | Harvest Moon Mothership | A3 + C3 | 6 |
| Telekinesis | Gravity Well | A4 + C2 | 6 |

A prerequisite reads "path tier ≥ n". Order of picks doesn't matter. The Epic is then pinned in offers.

## 6. Epic upgrades

- **Thundercloud Pebble:** every 14s a smiling storm cloud parks 200px above the densest cluster for 6s and strikes every 0.5s (4-hop chain at 60% zap dmg). Normal zaps keep firing. At most 3 strikes visible at once.
- **Mother Hive Protocol:** every 12s a hive pod releases 6 Wasp Drones for 6s. They hunt tagged enemies first, dash for 14 dmg, then dock. Wasp hits refresh tags.
- **Fireworks Festival:** every 12s a 300×300 zone is marked; 24 firework grenades land over 4s at 60% dmg, each with shrapnel. Ember pools capped at 12.
- **Glacier Garden:** every 14s a 260px frost field on the densest cluster for 7s: slow 60%, a 0.8s freeze every 1.2s (bosses slowed only).
- **Pink Planetarium:** three rings (140, 220, 300px) with 12 discs at 60% dmg. Every 8s a Mother Disc sweeps at ×3.
- **Big Blob Buddy:** every 15s Gloopy spawns on the biggest puddle for 9s, absorbs puddles (max r130), 20 dmg/s, slow 60%. Pops into 6 puddles.
- **Starfall Station:** every 10s the station sweeps 18 Mega-grade probes in a line across 3s (×1.5 dmg, 70px AoE). A single cyan guide line, not 18 reticles.
- **Harvest Moon Mothership:** every 14s the fleet merges over the densest cluster for 5s. 220px tractor field lifts non-bosses at 25 dmg/s; bosses slowed 50%. On release 6 cows drop.
- **Gravity Well:** every 12s a 160px psychic vortex parks on the densest cluster for 4s, lifts a crowd (non-bosses only) and slams them every 0.8s (~11 dmg). Bosses in the well take a small DoT and are not lifted. ~+14 DPS-equivalent; ×0.75 on main.

Epic damage params ×0.75 on the main weapon.

## 7. Numbers and balance

Main damage multiplier by picks 0–6: `2.40 / 2.00 / 1.65 / 1.35 / 1.10 / 0.95 / 0.90`. Extras use 1.0.

Tier DPS-equivalent budget (extra role): T1 +3 / T2 +4 / T3 +6 / T4 +9 / T5 +13 / Epic +14.

Boss rules: stun and freeze durations ×0.4 on bosses; instant-removal (Harvest, Deep Freeze) does not work on bosses; slow caps at 50%.

Readability: at most 24 concurrent hit effects per weapon, at most 3 lightning strikes shown at once, Epic effects are periodic (10–15s), ground effects use 60–70% alpha.

## 8. Example builds

See the tables in the original spec (Storm Chaser, Hive Queen, Festival Planner, Frost Farmer, Planetarium, Blob Buddy, Starfall, Harvest Moon). Telekinesis example: **Gravity Tactician** A4 + C2 (Titan Hands + Panic) into Gravity Well.

## 9. Upgrade UI

Three large cards. Path letter + tier + x/6. A cyan, B hot pink, C lime. T4/T5 gold frame. Epic rainbow-gold. Weapon Crate shows extras x/3. HUD: main weapon with a star, 3×5 pip grid. Pause during selection. No re-roll button yet. XP bar stays top-left. Zapper base look is unchanged (its Epic may transform it).

## 10. Implementation notes

- Tiers are `WeaponTier` resources (name, description, budget, stats, flag). Weapons read flags (`has_flag(&"zapper.fork")`), never tier ids.
- Epics are `WeaponEpic` with `requires`, `flag`, `params`, `counts_as_pick = false`.
- Offer RNG is seeded with `hash([run_seed, offers_seen])`.
- Disintegrator: `enabled = false`, `exclusive_group = heavy`. Placeholder Overdrive Epic is removed.
- Headless coverage: `tools/progression_test.tscn` walks each weapon's recipe into its Epic, asserts the pin, apply, 6-cap, crate, and Disintegrator hold.
- Companion divisions: see `docs/companion_divisions.md`. Support / Firepower / Psychic tags live on `WeaponData.division`. Extra-weapon companions spawn on crate pick. Fifteen class perks (5 per division) are permanent Class Point unlocks; in-run cards still offer only the original six leftover ranks.
