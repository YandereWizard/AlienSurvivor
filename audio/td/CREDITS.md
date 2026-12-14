# Tower defense sound effects

Every file in this folder was synthesized for PEBBLE-9 by `tools/gen_td_sfx.py`.
There are no sampled recordings and no third-party audio.

**License:** [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)

You can copy, modify, distribute, and use these sounds for any purpose.

Regenerate them from the repo root:

```
python3 tools/gen_td_sfx.py
```

Pops are fruit-pitched bubbles (strawberry highest and lightest, grape lowest and meatiest), with a separate split crack and a heavier elite/boss hit and death. Turrets are machine-gun ticks, cannon thumps, frost crystals, tesla crackle, a flamethrower whoosh loop (start / loop / stop), and the zapper, lance, nova, beam, and probe. Each firing sound has variants plus a richer `_up` layer for a higher tower rank or evolution. Peaks are normalized to about -3 dBFS.
