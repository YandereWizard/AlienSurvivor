# Pebble-9 co-op tower defense — inspection and plan

Source of truth: Phillip's master spec (13 Dec 2026). This note is the inspection he asked for before the mode was built, plus the decisions and the milestone map. The survivor game is still in the project. Tower defense is a separate mode under `res://td/`.

Phillip's menu call, already in this branch: **Tower Defense is the front door.** Classic survivor levels, the test rows, Upgrades, and Companions sit behind **Classic Modes**. They still run. Settings and Quit stay on the front menu because they belong to the whole game.

## 1. What exists today

Godot 4.7, GL Compatibility, 1280×720, top-down survivor. Main scene `scenes/ui/title.tscn`. Autoloads in `project.godot`: `Game`, `Tuning`, `Meta`, `AudioMgr`, `Vfx`, `HitStop`, and now `TdNet` (idle until a tower-defense lobby opens).

### Characters

| Who | What they are now | Art | Code |
|---|---|---|---|
| Pebble-9 | The only player. Glass helmet, layered face, zapper in hand, WASD / stick, auto-fire. | `art/characters/pebble9/` (body, head, faces, glass, cracks, portrait) | `scenes/entities/pebble9.tscn`, `scripts/player/pebble9.gd` |
| Support, Firepower, Psychic | Companion puppets. They show up when Pebble picks an extra weapon. They cannot be hurt and they are not a second player. | `art/characters/companion/{support,firepower,psychic}/` | `scripts/player/companion.gd`, `companion_host.gd`, `docs/companion_divisions.md` |

Divisions and weapons: Support = Probe, Saucer, Goo, Cryo. Firepower = Zapper, Grenade, Disintegrator (on hold). Psychic = Probe Rain, Pink Disc, Telekinesis (no held gun, hand-to-forehead).

### Enemies

| Enemy | Behavior now | Art | Data / code |
|---|---|---|---|
| Pitchfork farmer | Chases, winds up, jabs. Three damage stages, hat pop, cooked / ice / skeleton finales. | `art/characters/farmer/` | `data/enemies/farmer.tres`, `scripts/enemies/farmer.gd` |
| Armed farmers | Blunderbuss, rifle, shotgun. | `art/characters/farmer_armed/{a,b,c}/` | `data/enemies/blunderbuss.tres`, `rifle.tres`, `shotgun.tres` |
| Police | Pistol and shotgun variants. | `art/characters/police/` | `data/enemies/police.tres`, `police_sg.tres`, `police_tall.tres` |
| Juice bubbles | One body, five nested fruits (strawberry inside blueberry, lime, lemon, grapes). Popping a layer shrinks the same sprite. It does **not** split into two enemies. | `art/characters/juice_bubble/` | `data/enemies/juice_*.tres`, `scripts/enemies/juice_bubble.gd` |
| Chicks | Small, fast. | `art/characters/chick/` | `data/enemies/chick.tres`, `scripts/enemies/chick.gd` |
| Big Cluck | Boss. Hops, telegraph, lays eggs. | `art/characters/chicken/` | `scripts/enemies/chicken_boss.gd` |
| Ol' Betsy | Tractor boss. Charge, skid, stacked HP bars. | `art/characters/tractor_boss/` | `scripts/enemies/tractor_boss.gd` |
| Cows | Props that can be zapped and sometimes drop health. Not lane enemies. | `scenes/entities/cow.tscn` | `scripts/world/cow.gd` |

Spawn director and waves are free-roam, not paths: `scripts/world/wave_spawner.gd`, `spawn_director.gd`, `scripts/world/run_controller.gd`.

### Weapons, projectiles, effects

Ten weapon definitions in `data/weapons/*.tres`, catalog `scripts/data/weapon_catalog.gd`. Each has three paths, a 6-pick cap, and an epic hook. Runtime is `scripts/data/weapon_runtime.gd` plus `scripts/player/arsenal.gd` and `scripts/player/zapper.gd`.

Art worth borrowing for towers:

- Zapper bolts, muzzle, chain arcs: `art/weapons/zapper/`
- Grenade / explosion: `art/weapons/held/grenade.png`, `art/vfx/explosion/`
- Cryo emitter, mist, bolts: `art/weapons/cryo/`
- Disintegrator emitter: `art/weapons/disintegrator/`
- Goo blob and puddle: `art/weapons/goo/`
- Held-weapon icons: `art/weapons/held/`, upgrade icons `art/ui/upgrade_icons/`

Feel systems that stay in the survivor game and can be called later, not copied into the net sim: `Vfx` pool, `HitStop`, damage numbers, XP gems (`scripts/combat/xp_gem.gd`, `art/fx/xp_gem_*.png`).

### Farm, UI, audio

The survivor farm is a huge scrolling field (~12000px), camera follows Pebble (`scripts/world/farm_map.gd`, `game_camera.gd`). Tiles and props we can stamp onto a single screen:

- Ground: `art/world/grass.png`, `dirt.png`, `farm_ground.png`
- Paths: `art/world/paths/`
- Buildings and clutter: `barn.png`, `farmhouse.png`, `silo.png`, `hay_bale_*.png`, `tree_*.png`, `fence.png`, `scarecrow.png`, `tractor_prop.png`
- Scatter: `art/world/scatter/`

UI: title, HUD, level-up cards, pause, death, victory, settings, upgrades, companion shop. Style helpers in `scripts/ui/ui_style.gd`. Palette is navy `#25354C`, cream `#F4E8D1`, teal `#51BFB4`, mustard `#F3C75E`, coral `#EF765E`, purple `#8879C4`.

Audio: `audio/music/` (Dark Fantasy Studio plus farm beds), `audio/sfx/` (weapons, farmer, cow, chicken, juice, UI). Credits in `audio/CREDITS.md`.

### Systems that do not transfer as-is

- In-run XP, 3-card level-up, weapon trees, 6-cap: `scripts/autoload/game.gd`, `scripts/ui/level_up.gd`, `data/tuning/game_tuning.tres`.
- Account meta (max health, pickup radius, XP value, class points): `scripts/autoload/meta.gd`, `user://meta.json`, `scenes/ui/upgrades.tscn`, `scenes/ui/companion_upgrades.tscn`.
- One local player. `Game.player` is a single node. Nothing is replicated.

There is no Steamworks, no lobby, and no path-following combat.

## 2. Reuse, modify, missing

### Reuse as-is

- Pebble's layered sprites for every co-op pawn. Same character is allowed for every player; a colored ring (teal, mustard, coral, purple) tells them apart.
- Farmer run cycle for the first lane enemy.
- Juice bubble paintings for the split chain, once splitting exists. The chain is already data: grape → 2 lemon → 2 lime → 2 blueberry → 2 strawberry (`td/data/enemies/`).
- Farm tiles, barn, silo, hay, tree, dirt, flowers.
- Zapper, grenade, cryo, lightning arc, and disintegrator art as the first tower read (see below). Not wired to firing yet.
- UFO saucer, ring, and glow (`art/vfx/ufo_saucer.png`, `ufo_ring.png`, `ufo_glow.png`) as the core until a real core is drawn.
- UI palette, button polish, title music, pause key, move keys (already on keyboard and gamepad).
- Companion sprites as the next three characters. They are in the catalog with `playable = false`.

### Needs modification

- **Juice bubbles.** Survivor pops shrink one body. Tower defense needs children spawned at the death point, nudged apart, then put back on the same path progress. New spawner, old art. Do not reuse `JuiceBubble` as the sim.
- **Weapons → towers.** Survivor weapons are Pebble's guns with a 6-pick cap. Towers need their own definition (`td/data/td_tower_def.gd`): cost, range, role, and later three upgrade paths plus evolutions. Borrow the pictures. Do not drive towers through `WeaponCatalog` or the 6-cap.
- **Pebble and companions → characters.** `pebble9.gd` writes `Game.player`, builds an arsenal, and talks to the survivor autoloads. The co-op pawn is `td/actors/td_player.gd`. It only moves and draws. Companions need HP, a weapon, and an active ability before they become selectable. Multiple players may still pick Pebble.
- **Farm.** The 12-screen arena is the wrong shape. The test map is one 1280×720 screen, fixed camera, three `Path2D` lanes into a core (`td/data/maps/farm_test.tres`). Same art, new layout.
- **Camera.** Survivor follows the player. Tower defense does not.
- **XP and gold.** Survivor XP is personal, meta is the account. Tower defense needs a shared gold pool, a shared team XP pool, per-tower XP, and a personal scrap wallet. None of those pools exist yet. Selling refunds are numbers in `td/data/balance.tres` (`sell_gold_refund` 70%, `sell_xp_refund` 50%) and are not applied.

### Missing, and the stand-in

| Missing | Stand-in until art is drawn | Why it matches |
|---|---|---|
| Five tower bodies | Zapper (machine gun and tesla), grenade (cannon), cryo emitter (frost), disintegrator emitter (flamethrower). Effects: zapper bolts, zapper arcs, grenade explosion frames, cryo mist. | Same navy outline and the cool player palette. Flame has no real nozzle; the emitter plus explosion frames read as heat without inventing a new species. |
| A core building | UFO saucer on a glow ring, HP bar underneath. | It is already the alien "home" object in this project. |
| Tower shop sidebar | Not faked. No shop button that does nothing. | Placement is milestone 3. |
| Personal currency name | Call it **Scrap**. Shared tower money stays **Gold**. The spec never names the personal wallet. | Scrap is what the companion tree already calls the magnet perk. |
| Steam lobby UI | IP lobby on ENet. | Same RPCs, different peer. See decisions. |
| Active abilities | Field left blank on the character resource. | No button that claims an ability exists. |

Strictly 2D. No new perspective, no 3D meshes.

## 3. Decisions

### (a) Networking — recommended

Use Godot high-level multiplayer (RPCs on nodes) and keep the transport swappable.

- **Now:** `TdENetTransport` (`td/net/td_enet_transport.gd`) — host, join by IP, port `24590` from `td/data/balance.tres`. This is what the lobby and the tests run.
- **Later:** a `TdSteamTransport` that returns `SteamMultiplayerPeer` from GodotSteam. `TdNet.make_transport()` is the only line that has to change. Lobby, movement, pause, and snapshots stay put.
- Phillip needs a Steamworks partner account and an App ID before real lobbies. **Use App ID 480 (Spacewar)** for development. GodotSteam is a GDExtension; it is not in the repo yet. Do not vendor it until the App ID workflow is chosen.
- Host leave ends the match for everyone. No host migration in the spec. Recommend we keep it that way for the first Steam build.
- Four players max (`max_players` in the balance file). The server refuses a fifth.

### (b) Host authority — recommended, and what this branch does

The host simulates. Clients render.

- Each pawn sends its move vector to the host (unreliable). The host moves every pawn, including its own, and slides them off blocked polygons.
- Path enemies, core HP, and the pause flag are host state. A 20 Hz snapshot (`snapshot_hz`) carries core HP, pause, pawn positions, and enemy path progress. Peer ids are 64-bit so a Steam peer can reuse the same packet.
- Clients do not step enemies and cannot write core HP.
- Pause is also a reliable RPC so it does not wait on the next snapshot. Any peer can request it. The host applies it and tells everyone. Gameplay stops. The pause layer and the network keep running, so someone can resume. This is a match flag, not `SceneTree.paused`, so the survivor autoloads and a second in-process peer are not frozen by accident.
- Not in this milestone: client prediction, lag compensation, late join, anti-cheat beyond "the client doesn't own the sim."

### (c) Mode — decided

Tower defense **replaces the front of the menu** and **lives beside** the survivor game. Classic Modes opens the old level list, test rows, Upgrades, Companions, and the main-weapon picker. Nothing in `scenes/game/` was removed.

Do not delete the survivor mode until a full tower-defense run is actually fun. The spec's "do not start replacing the existing game" still holds for the sim and the art.

### (d) All players downed, core still alive — proposal only, not built

The downed timer can soft-lock a wave if every player is down and the core is not. Two options:

1. **Recommended. Next prep phase.** If the core is alive and nobody is standing when the wave ends (or the prep countdown starts), stand everyone up at their spawns at `wipe_revive_hp_fraction` of max HP (default 40%) and chip the core by `wipe_core_fraction` of its max (default 10%). Both knobs are already in `td/data/balance.tres` and nothing reads them yet. Prep is a natural breath. The core chip stops the wipe from being free. A mid-wave auto-revive would erase the tension of the downed timer.
2. **Five-second wipe.** If everyone has been down for 5 seconds during a wave, stand them up where they fell at 25% HP and deal a flat core hit (`wipe_core_fraction` again). Faster, and enemies have less time to walk in during the wait. It feels more like a continue, so the chip has to be obvious.

Ship option 1 unless playtests show waves leaking the core during the wait. Do not implement either until Phillip picks.

### (e) Conflicts and gaps

- The spec's milestone 6 lists pause. The multiplayer section and this task require pause now. Pause is in. Milestone 6 still owns downed / revive, the wipe rule above, and "any player can upgrade any tower" once towers exist.
- Survivor bubbles are not Bloons. Splitting is new code. The data shape is in place so the chains are not a surprise later.
- Survivor evolutions are epic hooks on guns. Tower evolutions (final tier of a path, or a cross-path combo) need their own unlock rules. Do not reuse `max_path_sum`.
- Line of sight vs corn. Survivor corn is walk-through decor. On a tower-defense map, barn / silo / hay / trees block movement now and should block shots in milestone 3. Corn, if we add it, should be marked per prop: either cover or scenery. Default: scenery does not block shots.
- The spec asks for mouse aim and a face button ability. Movement and pause already use the gamepad bindings. Aim and abilities are not in this milestone. Add an `aim` action next to `move_*` when auto-shoot lands, rather than overloading the survivor abduct key.
- Personal currency is unnamed. Recommendation: Scrap. See the table above.
- No difficulty, mutators, campaign map, voting, or boss mechanics yet. They are milestones 4–7, not silent cuts.
- Fixed camera shows the whole field. Split-screen and camera follow stay out until someone asks.
- Controllers can already move and pause because those actions exist in `project.godot`. A second stick for aim is new input and waits for auto-shoot.

## 4. Milestones, mapped to files

**M1 — this branch.** Inspection (this file). Data: `td/data/*`. Transport: `td/net/*`, autoload `td/autoload/td_net.gd`. Lobby: `td/scenes/lobby.tscn`. Match, fixed camera, three paths, build polygons, blocked props, shared core: `td/scenes/match.tscn`, `td/map/td_battlefield.gd`, `td/actors/td_core.gd`. Host-authoritative pawns using Pebble art: `td/actors/td_player.gd`, `td/sim/td_session.gd`. Pause synced from any peer. Menu: `scenes/ui/title.tscn`. Tests: `tools/td_sync_test.tscn`, `tools/td_two_instance.sh`.

**M2 — core gameplay, started here.** Farmers already walk `Path2D` curves on the host and damage the core when they arrive (`TdEnemyView`, wave `td/data/waves/farm_march.tres`). Still to do: player auto-shoot (borrow zapper bolts, do not instance `zapper.gd`), juice splitting that consumes `child_id` / `child_count`, downed is later. Player HP is on the character def and not spent yet.

**M3 — towers.** `td/towers/` placement against build polygons, path clearance, and `blocked` polygons. Shop sidebar. Range preview and line of sight. Five towers from `td/data/towers/*.tres`. Targeting: first, last, strongest, closest, remembered per tower.

**M4 — waves and economy.** Prep countdown, early-start vote, shared gold, kill and wave rewards, Scrap wallet. Wave resource already has delay, count, path index.

**M5 — progression.** Per-tower XP (damage plus a slow/weaken term for Frost). Team XP orbs. Three paths per tower, mix rules, evolutions. Level-up choices: one shared pick, three personal picks. Selling uses the refund percents in the balance file.

**M6 — co-op rules.** Downed, revive, the wipe rule Phillip picks, shared tower ownership (the sim should already treat towers as team objects, not "Bob's tower"). Pause is done.

**M7 — campaign.** Branching map, several handcrafted maps beside `farm_test`, randomized compositions, bosses (Cluck and Betsy art, new path attacks), difficulty and mutators.

**M8 — polish.** UI, the existing SFX, balance pass, performance with many enemies and projectiles, a full 35–50 minute run.

## What this branch does not pretend to do

No tower can be bought. No gun fires. No XP orb spawns. No Steam socket opens. Juice bubbles do not split on the field. Companion aliens are data, not selectable characters. The wipe-recovery numbers are stored and unused.
