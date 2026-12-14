# Tower defense bubble pops

The bubble pops (`pop_a_*.wav`, `pop_b_*.wav`, `pop_c_*.wav`) are trimmed, pitch-shifted, and peak-normalized from three CC0 recordings by EZduzziteh.

**Source:** [Pop sounds](https://opengameart.org/content/pop-sounds-0) by EZduzziteh on OpenGameArt.

**License:** [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)

| Style | Game file | Source file in the pack | Character |
|---|---|---|---|
| A | `pop_a_0.wav` … `pop_a_3.wav` | `pop2.wav` | bright rising plip, used for strawberry, blueberry, and lime |
| B | `pop_b_0.wav` … `pop_b_3.wav` | `pop4.wav` | rounder, lower bloop (kept on disk, not used in game) |
| C | `pop_c_0.wav` … `pop_c_3.wav` | `pop1.wav` | snappier pop with a sharper click, used for lemon, grape, specials, elites, and the boss |

The originals are vendored under `tools/cc0_pops/` (`ezduzziteh_pop2_plip.wav`, `ezduzziteh_pop4_bloop.wav`, `ezduzziteh_pop1_snap.wav`). Rebuild the game files with:

```
python3 tools/gen_td_sfx.py
```

Each style is the same recording at four nearby pitches. `TdAudio.POP_STYLE` maps a bubble to a family: strawberry, blueberry, and lime use A, and everything else uses C. Fruit steps down in pitch along the chain, with a small random jitter. A split plays that bubble's one pop. It does not add a second sound.

The other files in this folder (turret shots, impacts, place, upgrade, and the rest) are the original synthesized one-shots from before this pop pass. They are original to PEBBLE-9 and released as CC0 1.0. This pass does not replace them.
