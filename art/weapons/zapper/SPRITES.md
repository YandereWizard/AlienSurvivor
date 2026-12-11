# Zapper (Pebble's default electric weapon), v1 redesign

Cute painted retro-sci-fi ray gun: chunky teal-blue body, a glowing **tesla bulb** on top, silver ring muzzle, and **coral** grip band, side dots and tail fin that match Pebble's chest light. Player fire stays cool: cyan/electric blue with white-hot cores. Everything is a transparent RGBA PNG at **2x** (1x = half size). Frames in each set share one canvas and pivot, so there is no jitter.

Concept options (`concept/`): **A, tesla bulb (picked)** and **B, wrapped coil + funnel (alternate)**. A won because the bulb is a big, bright, readable shape at small sizes and gives a self-contained hotspot for the idle/charge animation. B is kept in case you prefer a longer, sleeker weapon.

## Pivot, muzzle and scale
- **Held sprites** (`zapper`, `idle_*`, `fire_*`): 128x128 canvas, gun points **right**, **pivot = grip at (64, 64)**. Rotate the node around the pivot to aim.
- **Muzzle point** (nozzle tip, in `zapper.png`): **(117.6, 47.5)** px, i.e. **(+53.6, -16.5) from the pivot**. Spawn the muzzle flash, arc start and projectiles there. Per-frame muzzle points are in the table below (recoil moves the gun).
- **Aiming left:** use `flip_v` (not flip_h) on the held sprite so the gun stays upright; the muzzle then sits at (+53.6, +16.5) from the pivot.
- **Size:** the gun is ~70 px wide at 2x (35 px at 1x), and it fits the 128 canvas because the pivot is at the grip. To get the "about 48 px on screen" size, scale the node about 1.37x at 1x, or ~0.69x of the delivered 2x art. It was reviewed at 48 px wide on grass, gray and dark backgrounds (see `preview.png`) and stays readable: the bulb, coral band and muzzle ring hold up.
- Pebble's hand: the sprite pivot sits at **(114, 150) on Pebble's 192x192 canvas** (the same hold point as the previous Zapper).

## Files
| File | Canvas | Pivot | Blend | Notes |
|---|---|---|---|---|
| `zapper.png` | 128x128 | (64, 64) grip | normal | static held sprite, bulb at medium glow |
| `idle_0..3.png` | 128x128 | (64, 64) | normal | bulb pulse (dim -> bright -> dim) with small internal crackle arcs; idle_2 has a tiny nozzle glint |
| `fire_0..4.png` | 128x128 | (64, 64) | normal | 0 charge (leans forward, bulb flares, nozzle gathers), 1 flash (kick back, nozzle white-hot), 2 max recoil, 3 settle, 4 almost idle |
| `muzzle_flash_0..3.png` | 128x128 | **center (64, 64) = muzzle point** | **additive** | points right; 0 pop, 1 full starburst with forks, 2 shrinking + ring, 3 embers/ring; rotate with the aim |
| `arc_strip.png` | 512x48 | center line y=24 | **additive** | tileable horizontally (Line2D `texture_mode = TILE`, width ~24-48 px) |
| `arc_0..3.png` | 256x48 | center line y=24 | **additive** | tileable variants; cycle for flicker |
| `impact_spark_0..4.png` | 96x96 | **center (48, 48)** | **additive** | 0 hit pop, 1 radial bolts, 2 ring + bolts, 3 ring + sparks, 4 faint embers |
| `chain_fork_0..2.png` | 144x96 | root at (14, 48) | **additive** | small branching bolts travelling right; rotate/scale to the next target; root has a bright node |
| `concept/*` | 1280x720 | | | concept A (picked) and B (alternate) |

Per-frame muzzle points (px on the 128 canvas):

| Frame | Muzzle (x, y) |
|---|---|

| zapper | (117.6, 47.5) |
| idle_0 | (117.6, 47.5) |
| idle_1 | (117.6, 47.5) |
| idle_2 | (117.6, 47.5) |
| idle_3 | (117.6, 47.5) |
| fire_0 | (119.1, 48.8) |
| fire_1 | (113.1, 45.2) |
| fire_2 | (110.3, 43.7) |
| fire_3 | (114.2, 45.6) |
| fire_4 | (116.7, 47.0) |

## Suggested animation speeds and blend modes
| Animation | FPS | Loop | Blend | Notes |
|---|---|---|---|---|
| idle_0..3 | 8 | yes | normal | play while carrying; ping-pong is not needed |
| fire_0..4 | 20 | no | normal | hold fire_0 for the charge time if the weapon has one, then play 1-4 on the shot (about 0.2 s) |
| muzzle_flash_0..3 | 24 | no | additive | spawn at the muzzle on the shot frame (fire_1); free after 4 frames |
| arc_strip | scroll the texture offset ~200 px/s | yes | additive | for a beam/chain Line2D; or cycle arc_0..3 at 12-15 fps for a flicker |
| arc_0..3 | 12-15 | yes | additive | random order looks livelier than a fixed cycle |
| impact_spark_0..4 | 20 | no | additive | spawn at the hit point; randomize rotation |
| chain_fork_0..2 | 15 (show each one 1-2 frames) | no | additive | spawn between enemies on a chain hit; 0.1 s lifetime |
Gun frames bake their glow in with normal alpha, so keep them on normal blend. Flashes, arcs, impacts and chains use additive (CanvasItemMaterial.blend_mode = Add), which makes their cores read white-hot on any background. On normal blend they still look fine on dark ground.

## How it was made
- The gun body is the painted concept A, cut out with the same chroma-key pipeline as the Pebble set (colour-bleed edge cleanup, no key-colour halos).
- Bulb pulse, internal crackle, nozzle glow and recoil (small rotation + shift about the grip) are rendered on top of that single base at 4x supersampling and downsampled, so the body never jitters between frames.
- Flashes, arcs, impacts and chains are procedural: jagged bolts drawn in three layers (blue glow, cyan body, white-hot core) at 4x.

## Self-review pass (what was fixed)
- Impact_spark_1's centre and muzzle_flash cores looked lilac where glows stacked, so a white-hot core is now drawn on top of every burst.
- Arc branches clipped at the strip's top/bottom edge, so branch length and reach are now clamped inside the strip. The top and bottom rows are below 1.2% alpha.
- Chain_fork roots and tips were clipped by their canvases, so they were repainted on a larger canvas with the edge alpha at 0.
- Bulb "bright" states washed out the whole bulb, so they now keep a small white core inside a cyan bloom. The dim state no longer greys out.
- Fire_1 sparks and nozzle flash reached the canvas edge, so they were shortened. Edge alpha is under 7% on fire_0/1 and 0 elsewhere.

## Known issues / caveats
- The gun is ~70 px wide at 2x (the pivot-at-grip constraint on a 128 canvas); scale the node up ~1.37x for a 48 px read.
- The idle animation is intentionally gentle (bulb pulse and a tiny crackle), so it reads best at 8 fps and a bit of in-engine glow (a PointLight2D or a bloom on the bulb) will help.
- Arc strips tile on the horizontal axis only; texture height is 48 px with the bolt on the center line.
- The `arc_*` edges are alpha 1.0 at the left/right edges where the bolt crosses the tile seam; that is by design.
- The "held by Pebble" preview shows Pebble facing down with the gun on his right side; art for the left/up facings is not produced.
