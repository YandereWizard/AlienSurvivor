# Companion divisions

Concept by Joanna (Phillip's wife). Extra-weapon companions are in.

Companions are small cute three-eyed teardrop-headed aliens, about Pebble's shoulder height (~half his height). Pebble holds the **main** weapon (chosen on the title screen). Each of the **3 extra** weapons is shown by its own companion. Guns fire from the companion. Summon weapons (for example Saucer Shadow) show the companion on a radio instead of a gun.

**Join rule:** companions are **not** present at run start. Each time the player picks an extra weapon (Weapon Crate), that weapon's companion alien beam-pops in, follows Pebble in a formation slot (up to 3), and auto-uses that weapon. The MAIN weapon stays on Pebble. Free main + up to 3 extras, 6-pick cap, and Epic bonus 7th pick are unchanged.

Look (Joanna): original cute species — soft teardrop/gumdrop head with a slight rounded point and a tiny glowing bead (no antennae, not round-headed, not Stitch-like, no big ears). Three large glossy dark almond eyes in a triangle (middle eye a little higher). Small smile, pale mint/seafoam pearly skin, faint cheek freckles, small torso, noodle arms with three-fingered mitten hands, stubby legs. Height about Pebble's shoulder (~half his height). Same navy-outline style as Pebble.

Division outfits: Support = teal utility vest + headset mic; Firepower = orange padded vest; Psychic = violet suit + thin plain purple headband (no gem), eyes glow violet when using powers.

Presentation: Support with Saucer Shadow or Probe Drone holds a chunky retro radio. Support with Goo/Cryo holds that gun's held sprite. Firepower holds its held sprite (Zapper, Grenade, Plasma). Psychic holds nothing — hand-to-forehead + violet aura when firing (Telekinesis, Probe Rain, Pink Disc).

Companions are non-colliding, can't be hurt, and use multi-frame sprites (idle breathing/blink, 6-frame walk, use/attack, beam-in pop). Use anims (radio talk / recoil / forehead glow) layer on top of walk. Extra weapons originate from the companion. Formation is a ring around Pebble (1 on the ring, 2 opposite, 3 an equilateral triangle). It stays put while idle and slowly rotates clockwise while Pebble moves.

## Companion classes and permanent upgrades: foundation only

Each division is a `CompanionClass` (`data/companions/{support,firepower,psychic}.tres`) with `CompanionPerk` rows (`id`, `name`, `description`, `max_rank`, `per_rank`, `permanent`, `source`). All six starter perks are `permanent = false`, `source = run` placeholders. They appear as normal random level-up cards **only after** a companion of that division has joined. They do **not** spend weapon picks or the 6-cap.

| Division | Perk | Ranks | Effect |
|---|---|---|---|
| Support | Quick Dispatch | 3 | Companion weapons in this division −10% cooldown per rank |
| Support | Field Medic | 1 | Support companion heals Pebble 1 HP every 20s |
| Firepower | Hot Barrels | 3 | +8% damage for firepower companion weapons per rank |
| Firepower | Covering Fire | 1 | Firepower companion fires a bonus shot when Pebble is hit (8s cooldown) |
| Psychic | Focus | 3 | +12% area/radius for psychic companion weapons per rank |
| Psychic | Mind Shield | 1 | Psychic companion blocks one hit every 25s |

Meta stub: `Meta.class_perk_ranks`, `class_perk_meta_rank`, `can_buy_class_perk` (always false), `buy_class_perk` (no-op). The existing 20-level account shop can later sell these perks permanently per class. No permanent perks exist yet.

Divisions (psychic replaced "magic"):

| Division | Weapons |
|---|---|
| Support | Probe Drone, Saucer Shadow, Goo Blaster, Cryo Blaster |
| Firepower | Zapper, Grenade Launcher, Disintegrator / Plasma (on hold, `enabled = false`) |
| Psychic | Probe Rain, Pink Disc, Telekinesis |

Held-weapon props live at `art/weapons/held/<weapon_id>.png` and are referenced from `WeaponData.held_sprite`. Extra-weapon companions hold them (or a radio / forehead pose) in play.

**Telekinesis has no physical held weapon.** `held_sprite` is empty. `WeaponData.presentation = "hand_to_forehead"`: the psychic companion presses a hand to its forehead to activate it, with a violet aura. Keep the upgrade icon (`art/ui/upgrade_icons/telekinesis.png`) and aura/throw VFX (`art/weapons/telekinesis/aura.png`). Do not add `art/weapons/held/telekinesis.png`.

Plasma (Disintegrator) held sprite: `art/weapons/held/disintegrator.png` (`res://art/weapons/held/disintegrator.png`). On hold: `enabled = false`, still firepower, not in the offer pool.
