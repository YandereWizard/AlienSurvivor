# PEBBLE-9 production sprites, v2 (art polish pass)

Built from the approved v3 designs (`/workspace/pebble9-art/pebble9_CANONICAL_v3.jpg`, sheets 03, 13, 14 and 16). Every file is a transparent RGBA PNG at **2x** (1x = half size; import with filter on, or scale the node to 0.5). One PNG per frame. **File names, canvas sizes and anchors are unchanged from v1**, so existing code keeps working.

## What the v2 pass redid
| Area | Change |
|---|---|
| `farmer/run_0..5` | **Regenerated.** v1 was a near-static shuffle. v2 is a true 6-frame run cycle (contact, down, passing, mirrored): big stride, knee lift, arms pumping, fork bobbing, hat bouncing. The farmer now runs in 3/4 view toward the **RIGHT** (flip_h for left). |
| `pebble9/body_walk_0..5` | **Rebuilt with a rig** from the exact idle body art (so it is perfectly on-model): alternating foot lifts (about 7 px at 2x), opposing arm swing (about 4.7 px), torso bob and sway, and the planted foot stays on the anchor line. v1 was subtle and slightly off-model. |
| `farmer/skeleton_blue`, `skeleton_green` | **Regenerated from the final hit_1 pose and flow-registered onto its silhouette** (dense optical flow, 2 passes, done at 2x). Fork outline within **1 px at p90**; see "Skeleton alignment" for per-region numbers. |
| `farmer/cooked_0..2` | **New cooked sheet with three distinct poses**: stunned and standing (limp fork), swaying and coughing with a smoke puff (fork dropped), toppling backwards. `cooked_1` is no longer a rotation of `cooked_0`. Skin tone stays natural (singed, not blackened). |
| Farmer scale | Run, windup, jab, hit, skeleton, stage 2 and cooked were re-normalised against one measured hat-brim width (about 118 px at 2x) with a height sanity check, see "Scale normalisation". Stage 2 was enlarged about 11% (it read too small). |
| `helmet_glass`, `helmet_crack_4..1` | **Repainted** (still procedural, so they stay aligned): rim-weighted tint with a nearly clear centre, navy inner shade low-right, cyan bounce light, fresnel rim glow, a tapered white gloss crescent, a secondary gloss, a rim light, a sparkle, and a painted outline with a lighter inner line. Cracks are tapered strokes with a frosted halo, a soft drop shade, a bright core and a small chip facet. Same position (upper right, away from the face), same cumulative progression, still gentle. |
| Cutout cleanup (all files) | New edge colour-bleed (edge pixels take the colour of nearby solid pixels instead of the key colour), removal of detached specks and faint stray pixels, and removal of leftover magenta/pink pixels in farmer frames (this removed a pink patch between the fork and the boot in `jab_1`). Jab streaks were rebuilt as crisp white (alpha-boosted) streaks. Smoke wisps in the cooked frames are neutral grey. Verified on white, black and grass backgrounds: 4 key-coloured edge pixels remain out of about 100k edge pixels. |
| Unchanged | idle (procedural squash of one frame), faces, zapper (re-keyed with the new cleanup), windup, jab (re-keyed), hit, stage2_run (rescaled), hat, hat_crooked, pitchfork, all FX (re-keyed). |

## Coordinate conventions
- **Anchor** = the pixel that sits at the node origin (feet, bottom-center, for characters). In Godot set `Sprite2D.centered = false` and `offset = -anchor`, or keep `centered = true` and `offset = (canvas/2 - anchor)`.
- Pebble-9: **every layer shares one 192x192 canvas with the anchor at (96, 190)**. Draw order: `body_*` -> `face_*`/`head` -> `helmet_glass` -> `helmet_crack_N`, with the zapper as a separate rotating child.
  - Helmet glass circle: center (96, 58), radius 57. The head chin sits at y≈111, inside the teal collar.
  - Pebble is ~190 px tall at 2x (~95 px at 1x).
  - **Walk bob:** the torso rises and sways during `body_walk`. Offset the `face_*`, `helmet_glass` and `helmet_crack_*` layers by these (dx, dy) pixels per frame so the head rides with the body: walk_0: (+1, -1), walk_1: (+1, -2), walk_2: (+1, -1), walk_3: (-1, -1), walk_4: (-1, -2), walk_5: (-1, -1). Idle frames only squash a pixel or two, so no head offset is needed there.
- Farmer: **every farmer frame shares one 234x316 canvas with the anchor at (117, 273)** (feet bottom-center; for the lying `cooked_2` it is the lowest body point). The 43 px below the feet leave room for jab prongs and fallen forks. The body is ~225–265 px tall at 2x (~112–130 at 1x) depending on pose.
- Props/FX: tight canvases with a 3 px pad; pivot = center unless noted.
- Zapper: 128x128 canvas, points RIGHT, **pivot (grip) at (64, 64)**, muzzle tip at (100, 49). Rotate the node around its pivot and flip_v when aiming left. Suggested hold point on Pebble's canvas: about (114, 150).
- Facing: Pebble, windup, jab, hit, skeletons, stage2 and cooked face DOWN/toward the camera. **`run_0..5` face RIGHT (3/4 view, leaning forward)**; use flip_h for left. There is no up-facing set yet.

## Files
| File | Canvas | Anchor / pivot | Notes |
|---|---|---|---|

| `art/characters/farmer/cooked_0.png` | 234x316 | (117, 273) | stunned, singed, smoking; fork held limp at his side |
| `art/characters/farmer/cooked_1.png` | 234x316 | (117, 273) | swaying and coughing, smoke puff, fork dropped on the ground (distinct pose) |
| `art/characters/farmer/cooked_2.png` | 234x316 | (117, 273) | toppling over backwards, fork on the ground |
| `art/characters/farmer/hat.png` | 126x76 | (63, 38) | for knock-off FX (frames already include the hat) |
| `art/characters/farmer/hat_crooked.png` | 112x75 | (56, 37) | dented/tilted variant |
| `art/characters/farmer/hit_0.png` | 234x316 | (117, 273) | hit flinch; hit_1 is the pose the skeletons match |
| `art/characters/farmer/hit_1.png` | 234x316 | (117, 273) | hit flinch; hit_1 is the pose the skeletons match |
| `art/characters/farmer/jab_0.png` | 234x316 | (117, 273) | thrust toward camera, crisp white motion streaks baked in |
| `art/characters/farmer/jab_1.png` | 234x316 | (117, 273) | thrust toward camera, crisp white motion streaks baked in |
| `art/characters/farmer/jab_2.png` | 234x316 | (117, 273) | thrust toward camera, crisp white motion streaks baked in |
| `art/characters/farmer/pitchfork.png` | 246x83 | (123, 41) | prongs point right; for dropped-fork FX |
| `art/characters/farmer/run_0.png` | 234x316 | (117, 273) | run cycle, faces RIGHT; fork held in both hands |
| `art/characters/farmer/run_1.png` | 234x316 | (117, 273) | run cycle, faces RIGHT; fork held in both hands |
| `art/characters/farmer/run_2.png` | 234x316 | (117, 273) | run cycle, faces RIGHT; fork held in both hands |
| `art/characters/farmer/run_3.png` | 234x316 | (117, 273) | run cycle, faces RIGHT; fork held in both hands |
| `art/characters/farmer/run_4.png` | 234x316 | (117, 273) | run cycle, faces RIGHT; fork held in both hands |
| `art/characters/farmer/run_5.png` | 234x316 | (117, 273) | run cycle, faces RIGHT; fork held in both hands |
| `art/characters/farmer/skeleton_blue.png` | 234x316 | (117, 273) | Zapper x-ray, registered to hit_1 (same canvas, silhouette within ~1 px) |
| `art/characters/farmer/skeleton_green.png` | 234x316 | (117, 273) | Disintegrator x-ray (glowing green fork), registered to hit_1 |
| `art/characters/farmer/stage2_run_0.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage), faces down |
| `art/characters/farmer/stage2_run_1.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage), faces down |
| `art/characters/farmer/stage2_run_2.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage), faces down |
| `art/characters/farmer/stage2_run_3.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage), faces down |
| `art/characters/farmer/stage2_run_4.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage), faces down |
| `art/characters/farmer/stage2_run_5.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage), faces down |
| `art/characters/farmer/windup_0.png` | 234x316 | (117, 273) | wind-up (hold the last frame briefly) |
| `art/characters/farmer/windup_1.png` | 234x316 | (117, 273) | wind-up (hold the last frame briefly) |
| `art/characters/farmer/windup_2.png` | 234x316 | (117, 273) | wind-up (hold the last frame briefly) |
| `art/characters/pebble9/body_idle_0.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_idle_1.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_idle_2.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_idle_3.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_walk_0.png` | 192x192 | (96, 190) | 6-frame rigged waddle, alternating foot lifts + arm swing; add the head offsets above |
| `art/characters/pebble9/body_walk_1.png` | 192x192 | (96, 190) | 6-frame rigged waddle, alternating foot lifts + arm swing; add the head offsets above |
| `art/characters/pebble9/body_walk_2.png` | 192x192 | (96, 190) | 6-frame rigged waddle, alternating foot lifts + arm swing; add the head offsets above |
| `art/characters/pebble9/body_walk_3.png` | 192x192 | (96, 190) | 6-frame rigged waddle, alternating foot lifts + arm swing; add the head offsets above |
| `art/characters/pebble9/body_walk_4.png` | 192x192 | (96, 190) | 6-frame rigged waddle, alternating foot lifts + arm swing; add the head offsets above |
| `art/characters/pebble9/body_walk_5.png` | 192x192 | (96, 190) | 6-frame rigged waddle, alternating foot lifts + arm swing; add the head offsets above |
| `art/characters/pebble9/face_cute.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/face_evil.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/face_mischief.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/face_smug.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/head.png` | 192x192 | (96, 190) | = face_cute (default) |
| `art/characters/pebble9/helmet_crack_1.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass, off the face |
| `art/characters/pebble9/helmet_crack_2.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass, off the face |
| `art/characters/pebble9/helmet_crack_3.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass, off the face |
| `art/characters/pebble9/helmet_crack_4.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass, off the face |
| `art/characters/pebble9/helmet_crack_5.png` | 192x192 | (96, 190) | empty (full HP) |
| `art/characters/pebble9/helmet_glass.png` | 192x192 | (96, 190) | semi-transparent painted glass, centre almost clear (alpha ~8 of 255) so the face colours stay true |
| `art/characters/pebble9/zapper.png` | 128x128 | (64, 64) | the only handheld weapon |
| `art/fx/cryo_emitter.png` | 54x60 | (27, 30) | cyan floating crystal |
| `art/fx/disintegrator_emitter.png` | 54x43 | (27, 21) | green floating orb |
| `art/fx/drone.png` | 62x66 | (31, 33) | purple Probe Drone |
| `art/fx/health_pickup.png` | 29x54 | (14, 27) | milk bottle |
| `art/fx/xp_gem_l.png` | 42x50 | (21, 25) | teal (l was hue-shifted to teal) |
| `art/fx/xp_gem_m.png` | 31x36 | (15, 18) | teal (l was hue-shifted to teal) |
| `art/fx/xp_gem_s.png` | 22x30 | (11, 15) | teal (l was hue-shifted to teal) |

## Suggested animation speeds
| Animation | Frames | FPS | Loop |
|---|---|---|---|
| Pebble idle | body_idle_0..3 | 6 | yes |
| Pebble walk | body_walk_0..5 | 10 | yes (head layers use the per-frame offsets above) |
| Farmer run | run_0..5 | 12 | yes (faces right) |
| Farmer wind-up | windup_0..2 | 10 | no (hold windup_2 ~0.15 s as the telegraph) |
| Farmer jab | jab_0..2 | 14 | no |
| Farmer hit | hit_0..1 | 12 | no (+ white flash via shader, + hit-stop) |
| Stage 2 limp | stage2_run_0..5 | 9 | yes |
| Zapper kill | hit_1 <-> skeleton_blue, swapping every 2 frames @ 12 fps x3, then cooked_0, cooked_1, cooked_2 @ 6 fps, then blue sparks/ash particles | | no |
| Disintegrator kill | hit_1 <-> skeleton_green x3 @ 12 fps, then green pixel particles (game-side) | | no |
Mood: swap face_cute -> face_mischief -> face_smug -> face_evil on combo thresholds; add the purple aura/glow for evil in-engine (not baked in).
Helmet: show helmet_crack_{HP} (5 = none). Faces never change with HP.

## Scale normalisation (farmer, measured on the final PNGs at 2x)
Reference: hat-brim width of about 118 px and a body height of about 225–240 px (opened silhouette, hat to boots).
| Set | Hat-brim width | Body height | Notes |
|---|---|---|---|
| run_0..5 | 106–111 | 248–266 | longer stride/lean makes the body taller; scale is a compromise between hat width (would be +6%) and height (would be -7%) |
| windup_0..2 | 117–129 | 222–231 | tilted hat inflates the width |
| jab_0..2 | 120–121 | 220–226 | |
| hit_0..1 / skeletons | 116–121 | 236–240 | upright pose = a few % taller |
| stage2_run_0..5 | (hatless) | 221–225 | head size matched by eye against hit_1 |
| cooked_0..1 | (charred hat) | 247 / 218 | cooked_2 is lying down (156 tall) |
Everything is within about ±6% of the reference visually. All frames share the same canvas and anchor, so nothing jumps.

## Skeleton alignment (sprite px at 2x, boundary distance between each skeleton silhouette and hit_1)
| | all edges mean / p90 / p99 / max | fork only (max) | arms (p95 / max) |
|---|---|---|---|
| skeleton_blue | 0.39 / 1.00 / 3.61 / 6.32 | 2.2 | 2.2 / 6.3 |
| skeleton_green | 0.34 / 1.00 / 2.00 / 4.12 | 1.4 | 1.4 / 4.1 |
The fork and arms sit within 1–2 px except a few outline pixels around the splayed right hand (skeleton fingers differ in shape from the flinching hand), up to 6 px on the blue one. The comparison overlay is in `preview.png` (hit_1 outline in red).

## Known issues / caveats
- **Run faces right, the rest faces down.** Flip `run_*` for left. When the farmer switches to windup/jab it turns to face the camera, which reads as "he squares up to attack". There are still no up-facing sprites.
- **Run height is ~6% above the other sets** (see the scale table); the stride makes him taller. Scale the run node to 0.94 if the game wants an exact height match (the hat will then read ~6% small).
- **Pebble's head layers must follow the walk bob** (offsets above); otherwise the head floats about 1–2 px against the torso.
- **Skeleton hands:** the right hand outline differs by up to 4–6 px from hit_1 (see above). The fast flicker hides it.
- **cooked_1 and cooked_2 have a fork on the ground below the feet** (that's why the canvas has extra room underneath); hide it in-game if you spawn a separate dropped-pitchfork prop.
- **Small sparkles and sweat drops** (hit_0 stars, cooked_2 drops) are intentionally tiny detached pixels, not specks.
- **Helmet glass and cracks are procedural** (drawn in code so they align exactly); they are now shaded in the painted style but are still cleaner than the hand-painted body.
- **Cooked design:** an earlier all-soot-black version was rejected because it read like a blackface caricature. The current one is singed with his natural skin tone.
- The large XP gem was hue-shifted blue to teal.
- Only farmer variant A is done. B, C, D and the armed farmers/police are not produced yet.
