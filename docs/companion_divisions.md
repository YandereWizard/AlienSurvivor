# Companion divisions

Not implemented yet. Concept by Joanna (Phillip's wife).

Companions are small cute three-eyed teardrop-headed aliens, about half Pebble's height. Pebble holds the **main** weapon (chosen on the title screen). Each of the **3 extra** weapons is shown by its own companion. Guns fire from the companion. Summon weapons (for example Saucer Shadow) show the companion on a radio instead of a gun.

Divisions (psychic = telekinesis; it replaced "magic"):

| Division | Weapons |
|---|---|
| Support | Probe Drone, Saucer Shadow, Goo Blaster, Cryo Blaster |
| Firepower | Zapper, Grenade Launcher, Disintegrator / Plasma (on hold, `enabled = false`) |
| Psychic | Probe Rain (tentative — Phillip unsure), Pink Disc |

Held-weapon props live at `art/weapons/held/<weapon_id>.png` and are referenced from `WeaponData.held_sprite`. They are data-only until companions exist.

Plasma (Disintegrator) held sprite: `art/weapons/held/disintegrator.png` (`res://art/weapons/held/disintegrator.png`). On hold: `enabled = false`, still firepower, not in the offer pool.
