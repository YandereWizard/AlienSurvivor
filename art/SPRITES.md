# PEBBLE-9 production sprites v1 (for Godot)

Built from the approved v3 designs (`/workspace/pebble9-art/pebble9_CANONICAL_v3.jpg`, sheets 03, 13, 14 and 16). Every file is a transparent RGBA PNG at **2x** (1x = half size; import with filter on, or scale the node to 0.5). There is one PNG per frame. Build SpriteFrames in the game.

## Coordinate conventions
- **Anchor** = the pixel that should sit at the node origin (feet, bottom-center, for characters). In Godot set `Sprite2D.centered = false` and `offset = -anchor`, or keep `centered = true` and `offset = (canvas/2 - anchor)`.
- Pebble-9: **every layer shares one 192x192 canvas with the anchor at (96, 190)**. Stack them at the same position, in this draw order: `body_*` -> `face_*`/`head` -> `helmet_glass` -> `helmet_crack_N` -> (zapper as a separate rotating child).
  - Helmet glass circle: center (96, 58), radius 57. The head chin sits at y≈111, inside the teal collar opening (collar top ≈ y 100).
  - Pebble is ~190 px tall at 2x (~95 px at 1x).
- Farmer: **every farmer frame shares one 234x316 canvas with the anchor at (117, 273)** (feet bottom-center). The 43 px below the feet leave room for the jab prongs and fork tips. The body is ~224 px tall at 2x (~112 at 1x).
- Props/FX: tight canvases with a 3 px pad; pivot = center unless noted.
- Zapper: 128x128 canvas, points RIGHT, **pivot (grip) at (64, 64)**, muzzle tip at (100, 49). Rotate the node around its pivot and flip_v when aiming left. Suggested hold point on Pebble's canvas: about (114, 150), the right hand (left hand when flipped).
- Facing: everything faces DOWN/toward the camera. For left/right use flip_h; there is no up-facing set yet (see issues).

## Files
| File | Canvas | Anchor / pivot | Notes |
|---|---|---|---|

| `art/characters/farmer/cooked_0.png` | 234x316 | (117, 273) | singed, spiky smoking hair, dazed |
| `art/characters/farmer/cooked_1.png` | 234x316 | (117, 273) | = cooked_0 rotated -7 deg about the feet (wobble) |
| `art/characters/farmer/cooked_2.png` | 234x316 | (117, 273) | tipping over backwards |
| `art/characters/farmer/hat.png` | 126x76 | (63, 38) | for knock-off FX (frames already include the hat) |
| `art/characters/farmer/hat_crooked.png` | 112x75 | (56, 37) | dented/tilted variant |
| `art/characters/farmer/hit_0.png` | 234x316 | (117, 273) | hit flinch; hit_1 is the pose the skeletons match |
| `art/characters/farmer/hit_1.png` | 234x316 | (117, 273) | hit flinch; hit_1 is the pose the skeletons match |
| `art/characters/farmer/jab_0.png` | 234x316 | (117, 273) | thrust toward camera, motion streaks baked in |
| `art/characters/farmer/jab_1.png` | 234x316 | (117, 273) | thrust toward camera, motion streaks baked in |
| `art/characters/farmer/jab_2.png` | 234x316 | (117, 273) | thrust toward camera, motion streaks baked in |
| `art/characters/farmer/pitchfork.png` | 246x83 | (123, 41) | prongs point right; for dropped-fork FX |
| `art/characters/farmer/run_0.png` | 234x316 | (117, 273) | run toward camera, fork held across body |
| `art/characters/farmer/run_1.png` | 234x316 | (117, 273) | run toward camera, fork held across body |
| `art/characters/farmer/run_2.png` | 234x316 | (117, 273) | run toward camera, fork held across body |
| `art/characters/farmer/run_3.png` | 234x316 | (117, 273) | run toward camera, fork held across body |
| `art/characters/farmer/run_4.png` | 234x316 | (117, 273) | run toward camera, fork held across body |
| `art/characters/farmer/run_5.png` | 234x316 | (117, 273) | run toward camera, fork held across body |
| `art/characters/farmer/skeleton_blue.png` | 234x316 | (117, 273) | Zapper x-ray, same pose/canvas as hit_1 |
| `art/characters/farmer/skeleton_green.png` | 234x316 | (117, 273) | Disintegrator x-ray, same pose/canvas as hit_1 |
| `art/characters/farmer/stage2_run_0.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage) |
| `art/characters/farmer/stage2_run_1.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage) |
| `art/characters/farmer/stage2_run_2.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage) |
| `art/characters/farmer/stage2_run_3.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage) |
| `art/characters/farmer/stage2_run_4.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage) |
| `art/characters/farmer/stage2_run_5.png` | 234x316 | (117, 273) | hatless, soot, panicked limp (Stage 2 damage) |
| `art/characters/farmer/windup_0.png` | 234x316 | (117, 273) | wind-up (hold the last frame briefly) |
| `art/characters/farmer/windup_1.png` | 234x316 | (117, 273) | wind-up (hold the last frame briefly) |
| `art/characters/farmer/windup_2.png` | 234x316 | (117, 273) | wind-up (hold the last frame briefly) |
| `art/characters/pebble9/body_idle_0.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_idle_1.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_idle_2.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_idle_3.png` | 192x192 | (96, 190) | idle breathing loop (procedural squash/stretch of one frame, perfectly on-model) |
| `art/characters/pebble9/body_walk_0.png` | 192x192 | (96, 190) | 6-frame waddle; short steps |
| `art/characters/pebble9/body_walk_1.png` | 192x192 | (96, 190) | 6-frame waddle; short steps |
| `art/characters/pebble9/body_walk_2.png` | 192x192 | (96, 190) | 6-frame waddle; short steps |
| `art/characters/pebble9/body_walk_3.png` | 192x192 | (96, 190) | 6-frame waddle; short steps |
| `art/characters/pebble9/body_walk_4.png` | 192x192 | (96, 190) | 6-frame waddle; short steps |
| `art/characters/pebble9/body_walk_5.png` | 192x192 | (96, 190) | 6-frame waddle; short steps |
| `art/characters/pebble9/face_cute.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/face_evil.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/face_mischief.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/face_smug.png` | 192x192 | (96, 190) | full alien head with that expression, pre-positioned; follows COMBO only, never damage |
| `art/characters/pebble9/head.png` | 192x192 | (96, 190) | = face_cute (default) |
| `art/characters/pebble9/helmet_crack_1.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass (away from the face) |
| `art/characters/pebble9/helmet_crack_2.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass (away from the face) |
| `art/characters/pebble9/helmet_crack_3.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass (away from the face) |
| `art/characters/pebble9/helmet_crack_4.png` | 192x192 | (96, 190) | overlay only, cumulative, subtle; upper-right of the glass (away from the face) |
| `art/characters/pebble9/helmet_crack_5.png` | 192x192 | (96, 190) | empty (full HP) |
| `art/characters/pebble9/helmet_glass.png` | 192x192 | (96, 190) | procedural, semi-transparent glass (alpha ~34 fill, white reflections, navy rim) |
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
| Pebble walk | body_walk_0..5 | 10 | yes |
| Farmer run | run_0..5 | 10 | yes |
| Farmer wind-up | windup_0..2 | 10 | no (hold windup_2 ~0.15 s as the telegraph) |
| Farmer jab | jab_0..2 | 14 | no |
| Farmer hit | hit_0..1 | 12 | no (+ white flash via shader, + hit-stop) |
| Stage 2 limp | stage2_run_0..5 | 8 | yes |
| Zapper kill | hit_1 <-> skeleton_blue, swapping every 2 frames @ 12 fps x3, then cooked_0, cooked_1, cooked_2 @ 6 fps, then blue sparks/ash particles | | no |
| Disintegrator kill | hit_1 <-> skeleton_green x3 @ 12 fps, then green pixel particles (game-side) | | no |
Mood: swap face_cute -> face_mischief -> face_smug -> face_evil on combo thresholds; add the purple aura/glow for evil in-engine (not baked in).
Helmet: show helmet_crack_{HP} (5 = none). Faces never change with HP.

## Known issues / caveats
- **Single facing direction.** All character art faces down toward the camera; left/right are flip_h of the same art. There are no up-facing (back) sprites yet.
- **Walk/run cycles are subtle.** The generator gives small leg changes between frames, so the run reads as a jog-in-place shuffle. Add a bob (±2 px) and squash in-engine. The idle loop is a procedural squash of one frame (fully on-model).
- **Background removal** is a chroma key from a flat magenta generation, plus unmixing and despill. Edges are clean on gray and grass, but a few tiny gray/magenta-tinted specks may remain on smoke wisps and motion streaks.
- **Scale between farmer sets** was matched by hat width and body height across separately generated sheets. Hit/skeleton frames read ~7% larger than run frames because of the upright pose. Stage 2 (hatless) was set to 88% of the hatted body height.
- **Skeleton alignment** to hit_1 is close (same sheet, same scale, feet-anchored) but not pixel-perfect: arms and fork are ~2–6 px off. The fast flicker hides this.
- **cooked:** frame 2 of the generation had a duplicated pitchfork and was discarded. cooked_1 is a rotated copy of cooked_0. An earlier all-soot-black version was rejected because it read like a blackface caricature, so this one is singed (soot patches, spiky smoking hair) with his normal skin tone.
- **The helmet glass and cracks are procedural** (drawn in code to align exactly), so they're slightly cleaner and more vector-like than the painted parts.
- The jab frames have baked-in white motion streaks.
- Only farmer variant A is done. B, C, D and the armed farmers/police are not produced yet.
