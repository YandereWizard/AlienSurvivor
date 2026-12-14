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
- **XP and gold.** Survivor XP is personal, meta is the account. The match now has a shared Gold pool (towers) and a per-player Scrap wallet. Team XP, per-tower XP, and spending Scrap are still later. Selling refunds gold at `sell_gold_refund` (70%). `sell_xp_refund` is stored and still unread.

### Missing, and the stand-in

| Missing | Stand-in until art is drawn | Why it matches |
|---|---|---|
| Five tower bodies | Zapper (machine gun), grenade (cannon), cryo emitter (frost), probe drone (tesla), held disintegrator (flamethrower). Effects: zapper bolt, shell blast, cryo mist, lightning arc, flame cone. | Same navy outline and the cool player palette. The flamethrower uses the held gun, not the planet-shaped emitter, so it does not look like the core. |
| A core building | UFO saucer on a glow ring, HP bar underneath. | It is already the alien "home" object in this project. |
| Tower shop sidebar | Permanent right-hand shop: icon, name, price, shared Gold, target / upgrade / sell. | Milestone 3. |
| Personal currency name | **Decided: Scrap.** Shared tower money stays **Gold**. | Phillip picked the name. Scrap is already what the companion tree calls the magnet perk. |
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

### (d) All players downed, core still alive — decided, and built

Phillip picked option 1. If every player is at 0 HP and the core is still alive, they stay down through the rest of the wave. When the field clears (the prep phase: nothing left to spawn and no enemies alive), everyone is stood back up at their spawn at `wipe_revive_hp_fraction` of max HP (40%) and the core loses `wipe_core_fraction` of its max (10%). Both knobs are in `td/data/balance.tres`. The host applies it; the snapshot carries HP, the phase, and a wipe counter. If the chip finishes the core, that is a defeat and nobody gets back up.

A teammate revive timer is still not built. Standing in an enemy hurts (`touch_dps` on the enemy def) so a player can actually go down. Full countdown, early-start voting, and the "others pick you up" revive stay later.

### (e) Conflicts and gaps

- The spec's milestone 6 lists pause. Pause is in. The all-downed recovery is in, because Phillip picked it. Milestone 6 still owns the teammate revive timer. Any player can already build, upgrade, or sell any tower.
- Survivor bubbles are not Bloons. Splitting is new code. The data shape is in place so the chains are not a surprise later.
- Survivor evolutions are epic hooks on guns. Tower evolutions (final tier of a path, or a cross-path combo) need their own unlock rules. Do not reuse `max_path_sum`.
- Line of sight vs corn. Survivor corn is walk-through decor. On this map, barn, silo, hay, trees, and the core diamond block movement and shots. Corn, if we add it, should be marked per prop: either cover or scenery. Default: scenery does not block shots.
- The spec asks for mouse aim and a face button ability. Movement and pause already use the gamepad bindings. Aim and abilities are not in this milestone. Add an `aim` action next to `move_*` when auto-shoot lands, rather than overloading the survivor abduct key.
- Personal currency is **Scrap**, per player. Shared tower money is **Gold**. Phillip decided both names.
- Tower names are not drawn on the field. The shop row and the selected-tower panel are the only places the name appears. Phillip decided that after the in-world tags clipped.
- No difficulty, mutators, campaign map, voting, or boss mechanics yet. They are milestones 4–7, not silent cuts.
- Fixed camera shows the whole field. Split-screen and camera follow stay out until someone asks.
- Controllers can already move and pause because those actions exist in `project.godot`. A second stick for aim is new input and waits for auto-shoot.

## 4. Milestones, mapped to files

**M1 — this branch.** Inspection (this file). Data: `td/data/*`. Transport: `td/net/*`, autoload `td/autoload/td_net.gd`. Lobby: `td/scenes/lobby.tscn`. Match, fixed camera, three paths, build polygons, blocked props, shared core: `td/scenes/match.tscn`, `td/map/td_battlefield.gd`, `td/actors/td_core.gd`. Host-authoritative pawns using Pebble art: `td/actors/td_player.gd`, `td/sim/td_session.gd`. Pause synced from any peer. Menu: `scenes/ui/title.tscn`. Tests: `tools/td_sync_test.tscn`, `tools/td_two_instance.sh`.

**M2 — core gameplay, on this branch.** Path enemies walk on the host and damage the core when they arrive. Pebble auto-shoots with the zapper (art and feel only; `zapper.gd` is not instanced). Juice bubbles split from `child_id` / `child_count`: children appear at the death spot, step sideways, and keep the parent's path progress. Core at 0 opens the defeat screen. Player HP is live. Standing on an enemy drains it (`touch_dps`).

**M3 — towers, on this branch.** Freeform placement inside build polygons, clear of lanes, towers, and blocked props. Permanent shop sidebar. Each tower is a built structure, about one and a half times Pebble's height, with its own plinth and weapon. Names live in the shop and the selected-tower panel, not above the tower. Range preview with a valid/invalid tint. Five towers from `td/data/towers/*.tres`. Line of sight blocked by barn, silo, hay, tree, and the core diamond. Each tower remembers First / Last / Strongest / Closest. Sell refunds `sell_gold_refund` of the gold put in. One damage rank is real (cost `upgrade_cost * (rank + 1)`, damage `* upgrade_damage_mul ^ rank`, cap `max_tower_rank`). Three paths, evolutions, and team XP are still M5.

**M4 — waves and economy, not this branch.** Prep countdown, early-start vote, and wave-completion gold. A quiet prep already begins when the field is clear, because the downed recovery needs it. Shared Gold and per-player Scrap exist. Kills pay Gold to the team. The player whose shot gets the kill also gains `scrap_per_kill` Scrap. Nothing spends Scrap yet. Wave resource already has delay, count, path index.

**M5 — progression.** Per-tower XP (damage plus a slow/weaken term for Frost). Team XP orbs. Three paths per tower, mix rules, evolutions. Level-up choices: one shared pick, three personal picks. Selling uses the refund percents in the balance file.

**M6 — co-op rules.** Teammate revive before a downed timer. The all-downed prep recovery and shared tower ownership are already in. Pause is done.

**M7 — campaign.** Branching map, several handcrafted maps beside `farm_test`, randomized compositions, bosses (Cluck and Betsy art, new path attacks), difficulty and mutators.

**M8 — polish.** UI, the existing SFX, balance pass, performance with many enemies and projectiles, a full 35–50 minute run.

## What this branch does not pretend to do

No XP orbs. No Steam socket. Companion aliens are data, not selectable characters. Nobody can spend Scrap yet. There is no prep countdown and no early-start vote. Tower upgrades are a single damage rank, not three paths. A teammate cannot pick a downed player back up; only the all-downed prep recovery does that. `sell_xp_refund` is still unread.
