# Pitchfork farmer sprite drop-in

The farmer is composited from **body frames + hat + pitchfork** so the progressive damage system can knock the hat off and fling the pitchfork as a physical prop.

- Body frame size: **64×64** PNG
- Pivot: feet / shadow near `(32, 58)`
- Body sheets should **not** include the hat or pitchfork
- Outline: deep navy `#25354C`

## Body animations

| Name | Files | Frames | When |
|------|-------|--------|------|
| idle | `idle_0` … `idle_3` | 4 | Rare |
| run | `run_0` … `run_5` | 6 | Stage 1 chase, goofy wobble |
| limp | `limp_0` … `limp_5` | 6 | Stage 2 panicked limp |
| windup | `windup_0` … `windup_3` | 4 | Melee tell — fork pulls back |
| jab | `jab_0` … `jab_3` | 4 | Forward thrust / jab |
| swing | `swing_0` … `swing_3` | 4 | Fallback alias |
| stagger | `stagger_0` … `stagger_2` | 3 | On hit |
| twitch | `twitch_0` … `twitch_3` | 4 | Stage 3 skeleton-flash |

## Props / overlays

| File | Role |
|------|------|
| `hat.png` | Default hat (child sprite, pops off at Stage 2) |
| `hat_crooked.png` | Brief pre-pop tilt |
| `hat_frazzled.png` | Cooked finisher: soot-fried brim |
| `pitchfork.png` | Held tool; wind-up then forward jab; clatters on kill |
| `ice_overlay.png` | Freeze shell |
| `panic_eyes.png` | Stage 2 overlay |
| `skeleton_0` … `skeleton_3` | Cream bones (legacy) |
| `skeleton_blue_0` … `skeleton_blue_3` | Zapper cooked x-ray (electric blue) |
| `skeleton_green_0` … `skeleton_green_3` | Disintegrator x-ray skeleton (cool lime-teal) |
| `lightning_0` … `lightning_3` | Electricity crawl overlay |

When swapping in real sheets, keep these node names on `farmer.tscn`: `Body`, `Hat`, `Pitchfork`, `Lightning`, `Skeleton`, `Ice`.
