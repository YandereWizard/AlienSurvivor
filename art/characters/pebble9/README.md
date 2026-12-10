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

Body frames are **faceless** (head + suit only). Overlay sprites:

| File | Role |
|------|------|
| `face_cute.png` | Default mood |
| `face_mischief.png` | Combo ~10 |
| `face_smug.png` | Combo ~25 |
| `face_evil.png` | Combo ~50+ |
| `helmet_crack_5.png` | Pristine glass bubble |
| `helmet_crack_4.png` | Chip |
| `helmet_crack_3.png` | Crack line |
| `helmet_crack_2.png` | Spiderweb |
| `helmet_crack_1.png` | Shattered, missing shard |
| `aura.png` | Faint evil-combo aura |

The Zapper is a **separate** sprite parented to the hand (`art/weapons/zapper/zapper.png`) and rotates toward the current target. Do not bake the gun into walk cycles if you can avoid it.

Optional future rows (not required for this prototype): `win`, `death`.
