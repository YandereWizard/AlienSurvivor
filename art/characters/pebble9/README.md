# Pebble-9 sprite drop-in

Replace these placeholder PNGs with final art. Keep filenames, sizes, and origins.

- Frame size: **64×64** PNG, transparent background, deep-navy outline (`#25354C`)
- Pivot: visual feet / shadow near `(32, 58)`; big head centered near `(32, 28)`
- Recommended filter: Nearest

## Animations (used by `AnimatedSprite2D`)

| Name | Files | Frames | Notes |
|------|-------|--------|-------|
| idle | `idle_0.png` … `idle_3.png` | 4 | Gentle hover bob |
| walk | `walk_0.png` … `walk_5.png` | 6 | Top-down 3/4, readable silhouette |
| hurt | `hurt_0.png` `hurt_1.png` | 2 | i-frame flash pose |

`portrait.png` is a 128×128 title-screen still (optional).

Body frames are the **suit only** (no head, no glass). Overlay sprites, bottom to top:

| File | Role |
|------|------|
| `head.png` | Alien head inside the helmet (face sits on this) |
| `face_cute.png` | Default mood |
| `face_mischief.png` | Combo ~10 |
| `face_smug.png` | Combo ~25 |
| `face_evil.png` | Combo ~50+ |
| `helmet_glass.png` | Clear glass ball. Crack overlay sits **on the glass**, never on the face |
| `helmet_crack_7.png` … `helmet_crack_1.png` | Crack-only overlays keyed by remaining pips (hide when undamaged) |
| `aura.png` | Faint evil-combo aura |

Scene nodes: `Body`, `HeadRoot/Head`, `HeadRoot/Face`, `HeadRoot/HelmetGlass`, `HeadRoot/HelmetCrack`.

The Zapper is a **separate** sprite parented to the hand (`art/weapons/zapper/zapper.png`) and rotates toward the current target. Probe / Disintegrator / Cryo fire from floating emitters, not this gun.

Optional future rows (not required for this prototype): `win`, `death`.
