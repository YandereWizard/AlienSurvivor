# PEBBLE-9 — Sprite pack 2 (armed farmers, police, cows, Ol' Betsy boss, farm environment)

All art is **authored at 2x**: the farmer/police run height is ~224 px, which is 112 px at 1x. That matches `/workspace/pebble9-sprites/` (pitchfork farmer run_0 is ~226 px). In Godot, use `scale = 0.5`, or keep 1:1 with a 2x camera zoom. Use one approach for everything, tiles included.
Every character PNG is RGBA with a transparent background, cut from flat-magenta generations with a custom keyer: edge un-mixing, magenta despill, speck removal and enclosed-hole removal.
**Facing:** every character faces **RIGHT**. Use `flip_h` for left.
Note that the pitchfork farmer from the other worker is drawn front-facing (running toward the camera). Mixing the two conventions is a design choice to settle in the bug pass. See Caveats.

## Shared canvas + anchor (one per character type)
Every frame of a character type uses the same canvas. The anchor is the feet/ground contact point. Set the `Sprite2D` `offset` so this point sits at the node origin: `offset = (-anchor_x + W/2, -anchor_y + H/2)` with `centered = true`, or just `offset = (-anchor_x, -anchor_y)` with `centered = false`.

| Set | Canvas (W×H) | Anchor (x, y) | Notes |
|---|---|---|---|
| characters/farmer_armed/{a,b,c} | 336×296 | (168, 286) | a = Blunderbuss Buck, b = Rifle Rudy, c = Shotgun Ma |
| characters/police/{a,b,c} | 296×280 | (148, 270) | a = Rookie (lanky, cap), b = Sarge (stout, cap), c = Deputy (campaign hat, shotgun) |
| characters/cow | 320×344 | (160, 334) | `abducted.png` sits on the same anchor. Lift it in code while it floats |
| characters/tractor_boss | 568×520 | (284, 510) | about 3× a farmer's width. Rear wheel to front wheel ≈ 440 px |

### Animations (frames → suggested fps)
**farmer_armed/{a,b,c}** and **police/{a,b,c}**
- `run_0..5`: loop, 12 fps.
- `aim_0..1`: 6 fps hold or loop, used as the telegraph before a shot.
- `fire_0..2`: one-shot, 14 fps.
  - fire_0 has the warm muzzle flash.
  - fire_1 is the big cartoon recoil, with the hat or cap popping up.
  - fire_2 is the recovery.
  - For police, `fire_2` is the same image as `aim_1`, because the generated recovery frames dropped the sunglasses.
- `hit_0..1`: 12 fps, damage stage 1. Pair it with your white flash shader.
- `stage2_run_0..5`: loop, 12 fps, damage stage 2.
  - Farmers lose their hat (Ma loses most of her curlers).
  - Police lose their sunglasses (Rookie) or their hat and sunglasses (Sarge, Deputy).
- `cooked_0..2`: 8 fps, then hold on 2 and poof. This is the Zapper "cooked" state: sooty, frizzed and smoking.
  - cooked_0 is stunned.
  - cooked_1 is wobbling.
  - cooked_2 is fallen on the back with the hat and gun on the ground. It is wider, so the canvas includes the room.
- `gun.png` (farmers only, for dropping or knockback): blunderbuss 110×54, rifle 150×38, shotgun 140×37. Points right.

**cow**
- `walk_0..5`: 8 fps, slightly awkward.
- `idle_0..3`: 4 fps, chewing, with a blink on 2.
- `look_0..2`: 3 fps.
- `moo_0..2`: 8 fps then hold 2.
- `abducted.png`: floating with a surprised face.

**tractor_boss (Ol' Betsy)**
- `drive_0..3`: 10 fps loop.
- `rev_0..2`: 14 fps loop, shaking with smoke puffs. Use it as the charge telegraph.
- `charge_0..3`: 14 fps loop, with speed lines and dust.
- `skid_0..1`: 10 fps, with dust and the driver's hat flying in skid_0.
- `dent1.png`: dents, a cracked headlight and a loose hubcap.
- `dent2.png`: crumpled hood, a missing hubcap and sparks.
- `angry_phase2.png`: angrier red, steaming, glowing eyes, black smoke and a fire breath from the grille.
- `angry_phase3.png`: red-hot with cartoon flames and thick black smoke.
- The damage states are full frames, not overlays. Tween between drive and these, or swap the drive loop to dent or phase frames as HP drops. For a phase-coloured drive loop, `modulate` the drive frames toward red.
- Debris, centre-pivot, for rotating while flying:
  - `hubcap.png` 90×83.
  - `exhaust_pipe.png` 93×130.
  - `driver_ejected.png` 217×250: the flailing farmer with his hat flying.

## FX
| File | Size | Notes |
|---|---|---|
| fx/bullet_farmer.png | 56×26 | WARM hot-orange pellet with a yellow core and a comet trail. Points right. Pellet centre at (40,13), so rotate to velocity |
| fx/bullet_police.png | 74×18 | WARM yellow-white tracer dash with a coral edge, so it's clearly different from the farmer pellet. Points right. Tip at (70,9) |
| fx/impact_enemy.png | 64×37 | small orange puff for enemy shots hitting the ground or Pebble |
| fx/health_pickup.png | 79×96 | milk bottle with a teal cap and a coral health cross (matches sheet 06) |
Rule respected: enemy projectiles are warm, and nothing here uses the cool player colours.

## Environment (2x; tiles are 256×256 = 128 px at 1x)
**Tiles** (seamless; checked by 3×3 repeat):
- `environment/grass.png`.
- `environment/paths/`: the dirt path set. It's built from the same grass tile, so every edge matches the grass and each other. All paths are 112 px wide and centred on the tile edges.
  - `path_straight_v`, `path_straight_h`.
  - Corners: `path_corner_se`, `_sw`, `_ne`, `_nw`, named by the two sides they connect.
  - T-junctions: `path_t_nse`, `_nsw`, `_wes`, `_wen`, named by the sides they connect.
  - `path_cross`.
  - Dead ends: `path_end_n`, `_s`, `_e`, `_w`. The letter is the one side that connects.
  - `paths/dirt_full.png`: a plain dirt fill.

**Corn (priority)**, `environment/corn/`:
- `corn_row_tile.png`: seamless top-down tall corn rows, running vertically, with 2 rows per tile. The crop was picked by a seam-difference search plus an overlap cross-fade.
- `corn_edge_n/s/e/w.png`: field-edge tiles. Corn fills the tile except a ragged, leafy cut edge facing that direction. They have alpha, so place them over grass. There's a dark outline on the cut and a soft drop shadow.
- `corn_edge_ne/nw/se/sw.png`: outer corners (bonus).
- `stalk_0..2.png` (132×305, base at bottom-centre): a single tall stalk leaning left, upright and leaning right. Ping-pong 0-1-2-1 at 4–6 fps for sway, or trigger once for a rustle when something walks through. Line them along the south edge of a field to give it height (as in map_mock).
- `trampled_corn.png`: a seamless flattened-corn path tile, for cut-throughs or the tractor's trail.

**Props** (transparent, bottom-centre anchor = ground contact; Y-sort by anchor):
| Prop | Size | Collision (feet-level rect, centred on anchor, extends UP from anchor) |
|---|---|---|
| farmhouse.png | 720×695 | 648×278 |
| barn.png | 800×782 (≈6× a farmer's width) | 736×328 |
| silo.png | 305×560 | 259×112 (or a circle r≈125 at anchor-56) |
| tractor.png (parked prop) | 340×286 | 289×128 |
| hay_bale_0.png (rectangular) | 190×185 | 180×101 |
| hay_bale_1.png (round) | 175×176 | 166×88 |
| water_trough.png | 230×189 | 218×113 |
| scarecrow.png | 192×260 | 24×16 (post only) |
| tree_0.png (round) | 300×380 | 66×26 (trunk only, canopy is walk-behind) |
| tree_1.png (pine) | 277×420 | 55×25 (trunk) |
| bush_0.png / bush_1.png | 170×145 / 210×165 | none suggested (decor; or 0.8w×0.35h as blockers) |
| fence_horizontal.png | 256×84 (tiles horizontally every 256) | 256×24 |
| fence_vertical.png | 81×256 (tiles vertically every 256) | 36×256 |
| fence_corner.png | 143×122 | two rects: horizontal arm 143×24 at the bottom, and a vertical arm 36×122 on the left post |
| fence_post.png | 27×66 | 30×18 |
| corn tiles | — | no hard collision suggested. Make it a slow zone and/or block line-of-sight for enemy shots |

## Previews
- `preview.png`: every frame on the grass tile at 1x. Characters are at 0.5 of the 2x files, and the props sheet is at 0.3.
- `map_mock.png` (1920×1152, 1x): a farm composed only from these tiles and props.
  - Two big cornfields with edge tiles, a stalk front-row, a trampled cut-through and a scarecrow.
  - The barn, farmhouse, silo, paths with a crossroads, and a fenced cow pasture.
  - Ol' Betsy charging, armed farmers and police with warm bullets in flight.
  - Pebble-9 is not shown, because the other worker's Pebble sprites were still body-only parts when this was made.

## Self-review pass (what was redone)
I reviewed everything at 1x and 2x on grass. These were redone:
1. **Cutout halos and magenta remnants.** The first keyer assumed a navy outline everywhere and left a magenta pocket under Ol' Betsy's skid dust. I rewrote it:
   - It un-mixes each edge pixel against the nearest interior colour, so it also works on flames, smoke and hay with no outline.
   - It removes enclosed bg-coloured holes, and does a global near-bg sweep.
   - It despills magenta from low-saturation pixels (smoke, metal).
   - It turns translucent magenta-tinted smoke to neutral grey, and drops detached tinted wisps.
2. **Frame splitting.** Sweat drops and shadows bridged neighbouring frames, so 2 strips split wrong. I added a mass-minimum cut search, which keeps the main figure and its attached bits.
3. **Inconsistent scale between strips.** Each strip came from a separate generation, so I normalised them:
   - Aim and fire are matched to the run height.
   - Hit is matched to the run height.
   - Stage 2 is matched by width, since it has no hat.
   - Then I made per-variant eyeball corrections by head size (police aim ×0.9–0.93, police stage 2 ×1.12, farmer stage 2 ×1.05, and so on).
4. **Run-cycle jitter.** Loop frames (run, stage2_run) are now registered on the head/hat centroid, plus the mean foot offset, instead of the per-frame foot centroid. Onion-skin overlays show heads and baselines locked.
5. **Cooked frames.** The first version was a procedural grey soot tint with drawn smoke puffs, which looked flat. I replaced it with generated cooked strips per variant (6 strips). Two rounds were rejected:
   - Using the other worker's pitchfork-farmer cooked frames as a style reference turned Buck into the pitchfork farmer.
   - Using Shotgun Ma's strip as a reference put curlers on Rudy and the Rookie.
   - The final strips use each character's own run strip only.
   - Sarge's frames are reordered so his cap goes on → blown off → lying beside him.
6. **Off-model frames.** The first Rookie stage-2 run grew a mustache, so I regenerated it clean-shaven. The cow moo frames were drawn at a different angle and scale from the walk, so I regenerated them from the idle strip. Deputy hit_1 had swapped to a revolver, so it's replaced by a 6° wobble of hit_0.
7. **Corn tile seams.** The first corn tile used a half-offset blend, which ghosted a doubled row. I rebuilt it from a seam-searched crop with an overlap cross-fade, and it's verified seamless in a 3×3 repeat.
8. **Police tracer** was too thin to read at 1x, so I redrew it thicker (74×18) with a hot core.

## Caveats
- **Facing convention:** these sprites are side-on 3/4 facing right (like the 12a/12b/12c concepts). The other worker's pitchfork farmer is front-facing. If you want them unified, the pitchfork farmer (or these) needs a pass.
- Characters have no 4-direction or 8-direction sets: one right-facing set, flipped for left.
- `fire_1` (recoil) pops the hat or cap off for one frame, and it's back on in the next frame. That's intentional cartoon timing, but drop the frame if it reads as a glitch.
- In Deputy `cooked_1` the sunglasses are off, and they're back on in `cooked_2`. In Sarge `cooked_1` the cap is off (it's on in cooked_0). These are minor flickers during a 0.5 s state.
- Rifle Rudy's `fire_1` recoil shows hair where his stage-2 head is bald (he has a hat elsewhere).
- Stage-2 Rudy's soot smudges read a bit like spots at 1x.
- Smoke wisps on a few cooked frames keep a faint warm-grey tint.
- The tractor damage frames are full frames, not overlays, and the phase 2 and 3 colours are baked in, with no separate drive loop per phase.
- `abducted.png` dropped the teal sparkles (they were detached specks). Add a cool-colour beam or particles in-engine.
- The fences are simple pieces. The vertical piece has cross-rails at each post, and there are no gate or T pieces.
- The corn edges are made in code (a ragged cut, an outline and a shadow on the corn tile), not hand-painted. They read well with the stalk front-row on south edges. North edges are flatter.
- The grass, dirt and trampled tiles are cross-faded from larger generations, so a faint low-contrast repeat is visible over big areas. Scatter props or flowers to break it up.
- Raw generations and build scripts are in `work/`, which is not in the zip, so the pack can be rebuilt. Run `python3 build_chars.py && python3 build_env.py && python3 map_mock.py`.
