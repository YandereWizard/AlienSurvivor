# Companion divisions

Concept by Joanna (Phillip's wife). Extra-weapon companions are in.

Companions are small cute three-eyed teardrop-headed aliens, about Pebble's shoulder height (~half his height). Pebble holds the **main** weapon (chosen on the title screen). Each of the **3 extra** weapons is shown by its own companion. Guns fire from the companion. Summon weapons (for example Saucer Shadow) show the companion on a radio instead of a gun.

**Join rule:** companions are **not** present at run start. Each time the player picks an extra weapon (Weapon Crate), that weapon's companion alien beam-pops in, follows Pebble in a formation slot (up to 3), and auto-uses that weapon. The MAIN weapon stays on Pebble. Free main + up to 3 extras, 6-pick cap, and Epic bonus 7th pick are unchanged.

Look (Joanna): original cute species — soft teardrop/gumdrop head with a slight rounded point and a tiny glowing bead (no antennae, not round-headed, not Stitch-like, no big ears). Three large glossy dark almond eyes in a triangle (middle eye a little higher). Small smile, pale mint/seafoam pearly skin, faint cheek freckles, small torso, noodle arms with three-fingered mitten hands, stubby legs. Height about Pebble's shoulder (~half his height). Same navy-outline style as Pebble.

Division outfits: Support = teal utility vest + headset mic; Firepower = orange padded vest; Psychic = violet suit + thin plain purple headband (no gem), eyes glow violet when using powers.

Presentation: Support with Saucer Shadow or Probe Drone holds a chunky retro radio. Support with Goo/Cryo holds that gun's held sprite. Firepower holds its held sprite (Zapper, Grenade, Plasma). Psychic holds nothing — hand-to-forehead + violet aura when firing (Telekinesis, Probe Rain, Pink Disc).

Companions are non-colliding, can't be hurt, and use multi-frame sprites (idle breathing/blink, 6-frame walk, use/attack, beam-in pop). Use anims (radio talk / recoil / forehead glow) layer on top of walk. Extra weapons originate from the companion. Formation is a ring around Pebble (1 on the ring, 2 opposite, 3 an equilateral triangle). It stays put while idle and slowly rotates clockwise while Pebble moves.

## Companion classes and permanent upgrades

Each division is a `CompanionClass` (`data/companions/{support,firepower,psychic}.tres`) with five `CompanionPerk` rows. Purchased ranks are `permanent = true`, `source = meta`, stored in `user://meta.json` (`class_perk_ranks`, save version 4). They apply at run start **only while a companion of that division is present**.

**Class Points** are a separate pool from shop upgrade points (helmet / pickup / XP / plasma). Account level L grants L Class Points (lv1 = 1, lv20 = 20), including retroactive grants on old saves. The title **Companions** screen (also on death/victory) spends them. Free respec refunds Class Points only.

Costs: 3-rank 1/2/3, 2-rank 1/2, 1-rank 3. One class to max = 18. All 15 perks = 54. Players can roughly max one class or spread.

Gating: each 1-rank perk needs rank 1 of that class's first 3-rank perk (Quick Dispatch / Hot Barrels / Focus).

In-run level-up cards still offer **only the original six** (Quick Dispatch, Field Medic, Hot Barrels, Covering Fire, Focus, Mind Shield) after that division's companion has joined. They add leftover ranks on top of meta, capped at `max_rank`, and do not spend weapon picks or the 6-cap.

| Division | Perk | Ranks | Cost | Effect |
|---|---|---|---|---|
| Support | Quick Dispatch | 3 | 1/2/3 | Support companion weapons −10% cooldown / rank |
| Support | Field Medic | 1 | 3 | Heal Pebble 1 HP / 20s. Needs Quick Dispatch 1 |
| Support | Scrap Magnet | 2 | 1/2 | +25% XP pickup radius / rank |
| Support | Reinforced Plating | 2 | 1/2 | +1 Pebble max HP / rank |
| Support | Overclock | 1 | 3 | Every 15s, support weapons 2× fire rate for 3s. Needs Quick Dispatch 1 |
| Firepower | Hot Barrels | 3 | 1/2/3 | +8% firepower companion damage / rank |
| Firepower | Covering Fire | 1 | 3 | Bonus shot when Pebble is hit, 8s CD. Needs Hot Barrels 1 |
| Firepower | Piercing Rounds | 2 | 1/2 | +1 pierce / rank; grenades +15% blast radius / rank instead |
| Firepower | Big Bang | 2 | 1/2 | +20% explosion / splash radius / rank |
| Firepower | Executioner | 1 | 3 | +50% firepower dmg vs enemies below 25% HP (bosses +20%). Needs Hot Barrels 1 |
| Psychic | Focus | 3 | 1/2/3 | +12% psychic area / radius / rank |
| Psychic | Mind Shield | 1 | 3 | Block one hit every 25s. Needs Focus 1 |
| Psychic | Lingering Thoughts | 2 | 1/2 | +20% psychic duration / rank (lift, disc life, probe rain) |
| Psychic | Mind Spike | 1 | 3 | Psychic hits slow 20% for 1s. Needs Focus 1 |
| Psychic | Third Eye | 2 | 1/2 | +8% crit chance / rank on psychic weapons; crits ×2 |

Divisions (psychic replaced "magic"):

| Division | Weapons |
|---|---|
| Support | Probe Drone, Saucer Shadow, Goo Blaster, Cryo Blaster |
| Firepower | Zapper, Grenade Launcher, Disintegrator / Plasma (on hold, `enabled = false`) |
| Psychic | Probe Rain, Pink Disc, Telekinesis |

Held-weapon props live at `art/weapons/held/<weapon_id>.png` and are referenced from `WeaponData.held_sprite`. Extra-weapon companions hold them (or a radio / forehead pose) in play.

**Telekinesis has no physical held weapon.** `held_sprite` is empty. `WeaponData.presentation = "hand_to_forehead"`: the psychic companion presses a hand to its forehead to activate it, with a violet aura. Keep the upgrade icon (`art/ui/upgrade_icons/telekinesis.png`) and aura/throw VFX (`art/weapons/telekinesis/aura.png`). Do not add `art/weapons/held/telekinesis.png`.

Plasma (Disintegrator) held sprite: `art/weapons/held/disintegrator.png` (`res://art/weapons/held/disintegrator.png`). On hold: `enabled = false`, still firepower, not in the offer pool.
