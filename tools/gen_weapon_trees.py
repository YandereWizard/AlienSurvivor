#!/usr/bin/env python3
"""Generate 3×5 + Epic weapon .tres files from the v1 design doc."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "weapons"

CYAN = "Color(0.318, 0.749, 0.706, 1)"
PINK = "Color(0.957, 0.561, 0.694, 1)"
LIME = "Color(0.557, 0.878, 0.275, 1)"

BUDGET = {1: 3, 2: 4, 3: 6, 4: 9, 5: 13}
DIVISIONS = {
    "zapper": "firepower",
    "probe": "support",
    "grenade": "firepower",
    "cryo": "support",
    "disc": "psychic",
    "goo": "support",
    "probe_rain": "psychic",
    "saucer": "support",
    "telekinesis": "psychic",
}


def gd_dict(d: dict) -> str:
    if not d:
        return "{}"
    parts = []
    for k, v in d.items():
        if isinstance(v, bool):
            parts.append(f'"{k}": {"true" if v else "false"}')
        elif isinstance(v, int) and not isinstance(v, bool):
            parts.append(f'"{k}": {v}')
        elif isinstance(v, float):
            parts.append(f'"{k}": {v}')
        else:
            parts.append(f'"{k}": "{v}"')
    return "{\n" + ",\n".join("" + p for p in parts) + "\n}"


def esc(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"')


# Each path: (id, display, letter, color, [ (name, desc, stats, flag) ] * 5)
# Each weapon: extra visual/base fields + epic + 3 paths.

WEAPONS = {
    "zapper": {
        "file": "zapper.tres",
        "display": "Zapper",
        "blurb": "A timid teal pocket pistol. One slow spark at a time — until you commit to a tree.",
        "enabled": True,
        "group": "",
        "visual": """projectile_scene = "res://scenes/entities/bolt.tscn"
hold_sprite = "res://art/weapons/zapper/zapper.png"
icon = "res://art/weapons/zapper/zapper.png"
idle_frames_folder = "res://art/weapons/zapper"
idle_stem = "idle"
idle_count = 4
idle_fps = 8.0
fire_frames_folder = "res://art/weapons/zapper"
fire_stem = "fire"
fire_count = 5
fire_fps = 20.0
muzzle_flash = "res://art/weapons/zapper/muzzle_flash_1.png"
arc_texture = "res://art/weapons/zapper/arc_strip.png"
muzzle_offset = Vector2(53.6, -16.5)
hold_scale = 0.69
muzzle_flash_stem = "muzzle_flash"
muzzle_flash_count = 4
muzzle_flash_fps = 24.0
impact_stem = "impact_spark"
impact_count = 5
chain_fork_stem = "chain_fork"
chain_fork_count = 3
arc_stem = "arc"
arc_count = 4
kill_effect_id = &"cooked"
evolution_id = &"storm_lord"
""",
        "base": dict(damage=9.0, fire_rate=1.0, range=320.0, speed=560.0, chain=2, drones=0, pierce=0),
        "epic": dict(
            id="thundercloud",
            name="Thundercloud Pebble",
            blurb="A smiling storm cloud follows the densest crowd and rains lightning on it.",
            requires={"a": 2, "b": 2, "c": 2},
            flag="epic.thundercloud",
            params={"cd": 14.0, "dur": 6.0, "tick": 0.5, "hops": 4, "dmg_pct": 0.6},
        ),
        "paths": [
            ("a", "Arc", "A", CYAN, [
                ("Hop Skip", "+2 hops (2→4). Each hop deals 85% of the previous.", {"chain_hops": 2, "hop_falloff_set": 0.85}, "zapper.hop_skip"),
                ("Fork Tips", "Each hop has a 35% chance to fork to a 2nd target (60% dmg, max 3 forks per zap).", {"fork_chance": 0.35, "fork_dmg_pct": 0.6, "fork_cap": 3}, "zapper.fork"),
                ("Loop Wire", "A chain may re-hit one already-struck enemy at 50% dmg, so tight clusters take double.", {"loop_dmg_pct": 0.5}, "zapper.loop"),
                ("Daisy Cable", "+3 hops, hop range +40%, no hop falloff.", {"chain_hops": 3, "hop_range_pct": 0.4, "hop_falloff_set": 1.0}, "zapper.daisy"),
                ("Live Wires", "Chains leave sparking wires between victims for 1.5s (max 6). Enemies crossing take 3 dmg per 0.25s.", {"wire_time": 1.5, "wire_cap": 6, "wire_dmg": 3.0, "wire_tick": 0.25}, "zapper.wires"),
            ]),
            ("b", "Voltage", "B", PINK, [
                ("Hotter Spark", "+30% dmg (9→11.7).", {"damage_pct": 0.30}, ""),
                ("Thick Bolt", "Bolt width ×2. First strike hits every enemy in a 40px lane. +10% dmg.", {"arc_width": 1.0, "damage_pct": 0.10, "lane_px": 40.0}, "zapper.lane"),
                ("Static Charge", "Every 4th zap is a Big Zap: ×2.5 dmg and a 70px shock on the first target.", {"big_every": 4, "big_mult": 2.5, "shock_px": 70.0}, "zapper.big"),
                ("Thunderclap", "Big Zap every 3rd zap. Shock 100px, knockback 120, 0.3s stagger.", {"big_every_set": 3, "shock_px_set": 100.0, "knock_force": 120.0, "stagger": 0.3}, "zapper.thunder"),
                ("Skyfall", "Big Zap calls a sky bolt: +150% dmg in an 80px circle (screen shake capped to 1 per 2s).", {"sky_pct": 1.5, "sky_px": 80.0}, "zapper.skyfall"),
            ]),
            ("c", "Overload", "C", LIME, [
                ("Tingle", "15% chance to stun 0.6s.", {"stun_chance": 0.15, "stun_time": 0.6}, "zapper.tingle"),
                ("Quick Charge", "Charge 0.18→0.08s. Cycle −15% (1.0→0.85s).", {"charge_time": -0.10, "fire_rate_mult": 1.176}, ""),
                ("Pop Rocks", "Stunned enemies take +25% dmg. A stunned enemy that dies pops (40px, 50% dmg).", {"stun_vuln": 0.25, "pop_px": 40.0, "pop_pct": 0.5}, "zapper.pop"),
                ("Static Cling", "Stunned enemies zap the nearest unstunned enemy within 120px every 0.5s (30% dmg) and pass on the stun 40% of the time.", {"cling_px": 120.0, "cling_tick": 0.5, "cling_pct": 0.3, "cling_stun": 0.4}, "zapper.cling"),
                ("Hair Trigger", "No charge time. Cycle a further −25% (0.64s). Stun 30%. Bosses resist stun 70%.", {"charge_time_set": 0.0, "fire_rate_mult": 1.333, "stun_chance": 0.15}, "zapper.hair"),
            ]),
        ],
    },
    "probe": {
        "file": "probe_drone.tres",
        "display": "Probe Drone",
        "blurb": "A silver-blue drone orbits Pebble and sprays straight needles.",
        "enabled": True,
        "group": "",
        "visual": """projectile_scene = "res://scenes/entities/bolt.tscn"
emitter_sprite = "res://art/fx/drone.png"
icon = "res://art/fx/drone.png"
kill_effect_id = &"electric"
evolution_id = &""
""",
        "base": dict(damage=4.0, fire_rate=0.625, range=260.0, speed=380.0, chain=0, drones=2, pierce=0),
        "epic": dict(
            id="hive",
            name="Mother Hive Protocol",
            blurb="Your drones launch autonomous wasp drones that hunt tagged enemies.",
            requires={"a": 4, "c": 2},
            flag="epic.hive",
            params={"cd": 12.0, "dur": 6.0, "wasps": 6, "dmg": 14.0},
        ),
        "paths": [
            ("a", "Swarm", "A", CYAN, [
                ("Wingmate", "+1 drone (2→3).", {"drones": 1}, ""),
                ("Burst Mode", "4 needles per burst. Burst cooldown −15% (1.6→1.36s).", {"burst_count_set": 4, "fire_rate_mult": 1.176}, ""),
                ("Dive Bomb", "Every 6s one drone dives into the densest cluster (30 dmg, 60px) and returns after 2s.", {"dive_cd": 6.0, "dive_dmg": 30.0, "dive_px": 60.0, "dive_out": 2.0}, "probe.dive"),
                ("Wide Patrol", "Leash 120→240px. Drones chase targets within 280px and fire while moving. +1 drone (4 total).", {"drones": 1, "leash_set": 240.0, "chase_px": 280.0}, "probe.chase"),
                ("Hive Link", "Neighbouring drones draw tether beams. Enemies crossing a tether take 8 dmg per 0.3s.", {"tether_dmg": 8.0, "tether_tick": 0.3}, "probe.tether"),
            ]),
            ("b", "Needle", "B", PINK, [
                ("Sharp Tips", "+40% needle dmg (4→5.6).", {"damage_pct": 0.40}, ""),
                ("Pin Needles", "+1 pierce.", {"pierce": 1}, ""),
                ("Splinter", "A needle that kills splits into 2 mini needles (50% dmg) at random angles.", {"splinter_pct": 0.5}, "probe.splinter"),
                ("Rail Needle", "The last needle of each burst is a rail shot: ×3.5 dmg, pierces everything, thin cyan beam.", {"rail_mult": 3.5}, "probe.rail"),
                ("Sentry Protocol", "Standing still ≥0.5s makes drones fire 2.2× faster with +30% dmg (0.3s grace once you move).", {"sentry_still": 0.5, "sentry_rate": 2.2, "sentry_pct": 0.3, "sentry_grace": 0.3}, "probe.sentry"),
            ]),
            ("c", "Tag", "C", LIME, [
                ("Tag", "Needles have a 12% chance to tag. Tagged enemies take +20% dmg for 5s.", {"mark_chance": 0.12, "mark_pct": 0.20, "mark_time": 5.0}, "probe.tag"),
                ("Scanner", "Tag chance 25%. Drones prefer tagged targets. Tagged enemies show a cyan ring.", {"mark_chance": 0.13}, "probe.scanner"),
                ("Contagion", "A tagged enemy that dies tags the 3 nearest within 120px.", {"contagion_n": 3, "contagion_px": 120.0}, "probe.contagion"),
                ("Gravity Tag", "Tagged enemies are slowed 25% and drift 30px/s toward each other (clumping).", {"tag_slow": 0.75, "tag_drift": 30.0}, "probe.gravity"),
                ("Mass Mark", "Every 10s a scan pulse tags every enemy on screen for 5s. Tagged take +35% instead of +20%.", {"mass_cd": 10.0, "mark_pct_set": 0.35}, "probe.mass"),
            ]),
        ],
    },
    "grenade": {
        "file": "grenade_launcher.tres",
        "display": "Grenade Launcher",
        "blurb": "Lobs a red ball at enemy clusters. It lands, blinks, then explodes.",
        "enabled": True,
        "group": "heavy",
        "visual": """projectile_scene = "res://scripts/combat/grenade.gd"
emitter_sprite = "res://art/fx/grenade_pod.png"
icon = "res://art/ui/upgrade_icons/grenade.png"
kill_effect_id = &"cooked"
evolution_id = &""
""",
        "base": dict(damage=22.0, fire_rate=0.455, range=400.0, speed=280.0, chain=0, drones=0, pierce=0),
        "epic": dict(
            id="fireworks",
            name="Fireworks Festival",
            blurb="A mothership calls in a celebratory barrage on a marked zone.",
            requires={"a": 3, "b": 2, "c": 1},
            flag="epic.fireworks",
            params={"cd": 12.0, "dur": 4.0, "n": 24, "dmg_pct": 0.6, "pool_cap": 12},
        ),
        "paths": [
            ("a", "Barrage", "A", CYAN, [
                ("Twin Toss", "2 grenades, 15° apart.", {"grenade_count_set": 2, "spread_deg": 15.0}, ""),
                ("Cluster Pop", "Blast releases 3 bomblets (35% dmg, 40px) scattering up to 80px.", {"bomblets": 3, "bomblet_pct": 0.35, "bomblet_px": 40.0, "bomblet_spread": 80.0}, "grenade.cluster"),
                ("Rapid Lob", "Cycle 2.2→1.4s. Now lobs at random enemies within 400px instead of the nearest.", {"fire_rate_mult": 1.571}, "grenade.random"),
                ("Carpet Run", "Fires a line of 4 grenades in 0.4s ahead of your movement (60px apart).", {"carpet_n": 4, "carpet_gap": 60.0, "carpet_t": 0.4}, "grenade.carpet"),
                ("Airstrike Beacon", "Every 10s marks a 150px zone ahead. 8 grenades drop over 2.5s.", {"air_cd": 10.0, "air_px": 150.0, "air_n": 8, "air_t": 2.5}, "grenade.airstrike"),
            ]),
            ("b", "Blast", "B", PINK, [
                ("Bigger Boom", "Splash 70→95px. +20% dmg.", {"splash_radius": 25.0, "damage_pct": 0.20}, ""),
                ("Shrapnel", "8 shards fly 140px from every blast (30% dmg each).", {"shards": 8, "shard_px": 140.0, "shard_pct": 0.30}, "grenade.shrapnel"),
                ("Concussive", "Knockback 150→300. Knocked enemies collide with others for 10 dmg.", {"knock_force": 150.0, "collide_dmg": 10.0}, "grenade.concussive"),
                ("Mega Boom", "Splash 130px. +50% dmg. Scorch crater for 2s.", {"splash_radius_set": 130.0, "damage_pct": 0.50, "crater_t": 2.0}, "grenade.mega"),
                ("The Big One", "Every 5th grenade is ×4 dmg, 220px splash, 0.5s stagger (shake capped).", {"big_every": 5, "big_mult": 4.0, "big_px": 220.0, "stagger": 0.5}, "grenade.bigone"),
            ]),
            ("c", "Trigger", "C", LIME, [
                ("Hot Wire", "Blink 1.2→0.8s. Leaves an ember pool (1.4s, 4 dmg per 0.35s).", {"blink_time_set": 0.8, "pool_time_set": 1.4, "pool_dps_set": 11.4, "pool_tick_set": 0.35}, ""),
                ("Proximity Fuse", "Detonates as soon as an enemy is within 50px (no blink). Pool 2s at 6 per tick.", {"blink_time_set": 0.0, "prox_px": 50.0, "pool_time_set": 2.0, "pool_dps_set": 17.1}, "grenade.prox"),
                ("Sticky Bomb", "Grenade sticks to the first enemy and rides it. The carrier takes 2× blast dmg.", {"sticky_mult": 2.0}, "grenade.sticky"),
                ("Napalm Jelly", "Pool lasts 3s at 8 per tick, radius 130% of splash. Enemies in it take +20% blast dmg.", {"pool_time_set": 3.0, "pool_dps_set": 22.9, "pool_scale": 1.3, "pool_vuln": 0.20}, "grenade.napalm"),
                ("Chain Reaction", "Enemies killed by a blast detonate for 40% dmg in 60px (max 3 chains per grenade).", {"chain_pct": 0.4, "chain_px": 60.0, "chain_cap": 3}, "grenade.react"),
            ]),
        ],
    },
    "cryo": {
        "file": "cryo.tres",
        "display": "Cryo Blaster",
        "blurb": "Fires a slow icicle that chills, then shatters frozen foes into ice.",
        "enabled": True,
        "group": "",
        "visual": """projectile_scene = "res://scenes/entities/bolt.tscn"
emitter_sprite = "res://art/weapons/cryo/emitter.png"
icon = "res://art/ui/upgrade_icons/cryo.png"
kill_effect_id = &"ice"
evolution_id = &""
""",
        "base": dict(damage=8.0, fire_rate=1.0, range=280.0, speed=420.0, chain=0, drones=0, pierce=0),
        "epic": dict(
            id="glacier",
            name="Glacier Garden",
            blurb="Pebble plants a huge frozen field that locks down a whole crowd.",
            requires={"b": 3, "c": 3},
            flag="epic.glacier",
            params={"cd": 14.0, "dur": 7.0, "px": 260.0, "slow": 0.4, "freeze_every": 1.2, "freeze_for": 0.8},
        ),
        "paths": [
            ("a", "Hail", "A", CYAN, [
                ("Twin Icicles", "2 icicles, 10° apart.", {"burst_count_set": 2, "spread_deg": 10.0}, "cryo.twin"),
                ("Piercing Ice", "+2 pierce.", {"pierce": 2}, ""),
                ("Hailstorm", "Every 4s, 8 hailstones fall within 140px of the target (50% dmg, slow).", {"hail_cd": 4.0, "hail_n": 8, "hail_px": 140.0, "hail_pct": 0.5}, "cryo.hail"),
                ("Ricochet Ice", "Icicles bounce between enemies up to 3 times (160px range).", {"rico_n": 3, "rico_px": 160.0}, "cryo.rico"),
                ("Blizzard Fan", "5-icicle fan over 60°, each 70% dmg. Hailstorm every 3s.", {"burst_count_set": 5, "spread_deg_set": 60.0, "fan_pct": 0.7, "hail_cd_set": 3.0}, "cryo.fan"),
            ]),
            ("b", "Frost", "B", PINK, [
                ("Cold Snap", "+25% dmg. Slowed enemies take +10% dmg.", {"damage_pct": 0.25, "slow_vuln": 0.10}, "cryo.snap"),
                ("Frostbite", "Chilled enemies take 3 dmg/s for 3s.", {"frostbite_dps": 3.0, "frostbite_t": 3.0}, "cryo.bite"),
                ("Brittle", "Frozen enemies take +50% dmg from ALL weapons.", {"brittle_pct": 0.50}, "cryo.brittle"),
                ("Icicle Burst", "A frozen enemy that dies or thaws bursts into 6 shards (60px, 100% dmg).", {"burst_n": 6, "burst_px": 60.0}, "cryo.burst"),
                ("Deep Freeze Shot", "Every 6th shot freezes the target and all within 80px for 1.5s (bosses 0.4s).", {"deep_every": 6, "deep_px": 80.0, "deep_t": 1.5}, "cryo.deep"),
            ]),
            ("c", "Permafrost", "C", LIME, [
                ("Chill Trail", "Shots leave a frost patch (r40, 1.5s, slow 25%).", {"trail_px": 40.0, "trail_t": 1.5, "trail_slow": 0.75}, "cryo.trail"),
                ("Freezer Burn", "Freeze chance 10→25%.", {"freeze_chance": 0.15}, ""),
                ("Snow Globe", "A frozen enemy creates a 70px frost zone for 3s (slow 40%).", {"globe_px": 70.0, "globe_t": 3.0, "globe_slow": 0.6}, "cryo.globe"),
                ("Ice Skates", "Pebble +10% move speed and leaves a 2s frost trail (slow 35%).", {"skate_spd": 0.10, "skate_t": 2.0, "skate_slow": 0.65}, "cryo.skates"),
                ("Cold Aura", "r110 aura slows 30%. Every 8s a pulse freezes everything inside for 1s.", {"aura_px": 110.0, "aura_slow": 0.7, "aura_cd": 8.0, "aura_freeze": 1.0}, "cryo.aura"),
            ]),
        ],
    },
    "disc": {
        "file": "disc_launcher.tres",
        "display": "Pink Disc",
        "blurb": "Throws a pink frisbee that flies at a target then loops wider each turn.",
        "enabled": True,
        "group": "",
        "visual": """projectile_scene = "res://scripts/combat/pink_disc.gd"
emitter_sprite = "res://art/weapons/disc/emitter.png"
icon = "res://art/ui/upgrade_icons/disc.png"
kill_effect_id = &"cooked"
evolution_id = &""
""",
        "base": dict(damage=10.0, fire_rate=0.45, range=220.0, speed=220.0, chain=0, drones=0, pierce=2),
        "epic": dict(
            id="planetarium",
            name="Pink Planetarium",
            blurb="A burst of looping discs on three widening rings with a sweeping Mother Disc.",
            requires={"a": 4, "b": 2},
            flag="epic.planetarium",
            params={"rings": 3, "discs": 12, "dmg_pct": 0.6, "mother_cd": 8.0, "mother_mult": 3.0},
        ),
        "paths": [
            ("a", "Volley", "A", CYAN, [
                ("Twin Discs", "2 discs fly out then loop.", {"burst_count_set": 2}, ""),
                ("Trio", "3 discs. +10% speed.", {"burst_count_set": 3, "orbit_speed": 0.4}, ""),
                ("Boomerang Throw", "Every 5s an extra disc with more loops and longer life.", {"boom_cd": 5.0, "boom_px": 320.0}, "disc.boom"),
                ("Disc Ring", "5 discs. +15% speed.", {"burst_count_set": 5, "orbit_speed": 0.6}, ""),
                ("Starburst", "Every 6s extra discs fly out then loop (life 1.2s+).", {"star_cd": 6.0, "star_px": 300.0, "star_t": 1.2}, "disc.star"),
            ]),
            ("b", "Orbit", "B", PINK, [
                ("Wide Loop", "Loops grow wider (max rx 215) and last longer.", {"orbit_radius": 35.0, "arc_time": 0.35, "loops": 0.5}, ""),
                ("Breathing Loop", "Longer life; loop radius pulses 140↔270 every 3s.", {"breathe_lo": 140.0, "breathe_hi": 270.0, "breathe_t": 3.0, "arc_time": 0.5}, "disc.breathe"),
                ("Drift Orbit", "Loop centre drifts 60px in Pebble's move direction.", {"drift_px": 60.0}, "disc.drift"),
                ("Outer Ring", "+2 looping discs at 60% dmg; +1 extra turn (rx 310).", {"outer_rx": 310.0, "outer_n": 2, "outer_pct": 0.6, "loops": 1.0}, "disc.outer"),
                ("Roaming Orbit", "Loop centre slides toward the densest cluster within 350px.", {"roam_px": 350.0}, "disc.roam"),
            ]),
            ("c", "Edge", "C", LIME, [
                ("Sharp Rim", "+30% dmg and +12% disc size.", {"damage_pct": 0.30, "bolt_scale": 0.12}, ""),
                ("Spin-Up", "Each consecutive hit by the same disc adds +8% dmg (max +40%, resets after 1.5s).", {"spin_pct": 0.08, "spin_cap": 0.40, "spin_reset": 1.5}, "disc.spin"),
                ("Bounce Back", "Hit enemies are knocked 60px outward.", {"rim_knock": 60.0}, "disc.bounce"),
                ("Vacuum Rim", "Discs pull in XP orbs they touch. +10% pickup range.", {"vac_pickup": 0.10}, "disc.vacuum"),
                ("Razor Halo", "20% crit for ×2.5. Crits pop a 40px pink sparkle.", {"crit_chance": 0.20, "crit_mult": 2.5, "crit_px": 40.0}, "disc.razor"),
            ]),
        ],
    },
    "goo": {
        "file": "goo_blaster.tres",
        "display": "Goo Blaster",
        "blurb": "Lobs sticky lime blobs that splat into slowing puddles.",
        "enabled": True,
        "group": "",
        "visual": """projectile_scene = "res://scripts/combat/goo_blob.gd"
emitter_sprite = "res://art/weapons/goo/emitter.png"
icon = "res://art/ui/upgrade_icons/goo.png"
kill_effect_id = &"cooked"
evolution_id = &""
""",
        "base": dict(damage=7.0, fire_rate=0.714, range=240.0, speed=260.0, chain=0, drones=0, pierce=0),
        "epic": dict(
            id="blob",
            name="Big Blob Buddy",
            blurb="A friendly giant jelly rolls through the crowd, soaking up goo.",
            requires={"b": 2, "c": 4},
            flag="epic.blob",
            params={"cd": 15.0, "dur": 9.0, "dps": 20.0, "slow": 0.4, "pop_n": 6, "pop_r": 60.0, "max_r": 130.0},
        ),
        "paths": [
            ("a", "Splatter", "A", CYAN, [
                ("Twin Blobs", "2 blobs.", {"blob_count_set": 2}, ""),
                ("Splash Fan", "3 blobs in a 25° fan.", {"blob_count_set": 3, "spread_deg": 25.0}, "goo.fan"),
                ("Bouncy Goo", "Blob bounces once (40px), making 2 puddles.", {"bounce_px": 40.0}, "goo.bounce"),
                ("Hose Mode", "Switches to a rapid spray (0.2s cycle, blobs 25% dmg, puddles r30), nearest target.", {"fire_rate_set": 5.0, "hose_pct": 0.25, "puddle_radius_set": 30.0}, "goo.hose"),
                ("Glob Mortar", "Every 3rd shot is a Glob: r140 puddle, ×3 impact dmg.", {"glob_every": 3, "glob_r": 140.0, "glob_mult": 3.0}, "goo.mortar"),
            ]),
            ("b", "Gloop", "B", PINK, [
                ("Big Puddle", "Radius 55→75, +1s duration.", {"puddle_radius": 20.0, "pool_time": 1.0}, ""),
                ("Puddle Merge", "Overlapping puddles merge into one (areas add, max r150) and refresh.", {"merge_max": 150.0}, "goo.merge"),
                ("Acid Goo", "Puddles deal 6 dmg/s and cut armor 20%.", {"pool_dps_set": 6.0, "acid_set": True}, "goo.acid"),
                ("Bubbling Burps", "Every 1s puddles burp 12 dmg in 40px around a random spot.", {"burp_t": 1.0, "burp_dmg": 12.0, "burp_px": 40.0}, "goo.burp"),
                ("Toxic Lagoon", "Merged puddles with r≥100 become a Lagoon: 3× DoT, lasts 10s.", {"lagoon_r": 100.0, "lagoon_mult": 3.0, "lagoon_t": 10.0}, "goo.lagoon"),
            ]),
            ("c", "Sticky", "C", LIME, [
                ("Sticky", "Slow 30→45%.", {"slow_remain_set": 0.55}, ""),
                ("Glue Foot", "An enemy in a puddle >1s has a 25% chance to be rooted 1s (4s cooldown per enemy).", {"root_wait": 1.0, "root_chance": 0.25, "root_t": 1.0, "root_cd": 4.0}, "goo.root"),
                ("Gloop Pulse", "Slowed enemies take +20% dmg from all weapons.", {"slow_vuln": 0.20}, "goo.pulse"),
                ("Goo Trail", "Slowed enemies leave mini puddles (r20, 1.5s) behind them.", {"trail_r": 20.0, "trail_t": 1.5}, "goo.trail"),
                ("Mob Magnet", "Puddles pull enemies inside toward the centre at 40px/s. Slow 70%.", {"magnet": 40.0, "slow_remain_set": 0.5}, "goo.magnet"),
            ]),
        ],
    },
    "probe_rain": {
        "file": "probe_rain.tres",
        "display": "Probe Rain",
        "blurb": "A shoulder satellite paints a reticle, then drops a probe dart.",
        "enabled": True,
        "group": "",
        "visual": """projectile_scene = "res://scripts/combat/probe_dart.gd"
emitter_sprite = "res://art/weapons/probe_rain/sat.png"
icon = "res://art/ui/upgrade_icons/probe_rain.png"
kill_effect_id = &"electric"
evolution_id = &""
""",
        "base": dict(damage=14.0, fire_rate=0.625, range=340.0, speed=1.0, chain=0, drones=0, pierce=0),
        "epic": dict(
            id="starfall",
            name="Starfall Station",
            blurb="The satellite docks into a cute space station and rakes the field with probes.",
            requires={"a": 3, "b": 3},
            flag="epic.starfall",
            params={"cd": 10.0, "dur": 3.0, "n": 18, "dmg_pct": 1.5, "aoe": 70.0},
        ),
        "paths": [
            ("a", "Volley", "A", CYAN, [
                ("Twin Drop", "2 darts per drop.", {"dart_count_set": 2}, ""),
                ("Rapid Orbit", "Cycle 1.6→1.1s.", {"fire_rate_mult": 1.455}, ""),
                ("Salvo Line", "3 darts land in a line 50px apart (0.1s stagger), aligned to the target's movement.", {"dart_count_set": 3, "salvo_gap": 50.0, "salvo_t": 0.1}, "rain.salvo"),
                ("Second Satellite", "A 2nd satellite on the other shoulder with its own targeting and timer.", {"sats_set": 2}, "rain.dual"),
                ("Constellation", "3 satellites. Every 10s all fire a synchronized 12-dart ring around the largest cluster.", {"sats_set": 3, "const_cd": 10.0, "const_n": 12}, "rain.constellation"),
            ]),
            ("b", "Impact", "B", PINK, [
                ("Heavy Darts", "+30% dmg. AoE 40→55px.", {"damage_pct": 0.30, "splash_radius": 15.0}, ""),
                ("Crater Ring", "Impacts send a 90px ring shockwave (40% dmg).", {"ring_px": 90.0, "ring_pct": 0.40}, "rain.ring"),
                ("Mega Probe", "Every 4th dart deals ×3 dmg in 100px with 100 knockback.", {"mega_every": 4, "mega_mult": 3.0, "mega_px": 100.0, "mega_knock": 100.0}, "rain.mega"),
                ("Aftershock", "Impacts leave a 1.5s cyan shock zone (6 dmg per 0.5s).", {"after_t": 1.5, "after_dps": 12.0, "after_tick": 0.5}, "rain.after"),
                ("Meteor Mode", "Mega Probes leave a 3s burning crater. Every 3rd dart is Mega.", {"mega_every_set": 3, "meteor_t": 3.0}, "rain.meteor"),
            ]),
            ("c", "Homing", "C", LIME, [
                ("Seek Strongest", "Targets the highest-HP enemy in range (nearest as fallback).", {}, "rain.seek"),
                ("Lead Targeting", "Reticle leads movement. Darts steer 15°/s mid-fall. Reticle time 0.35→0.25s.", {"warn_set": 0.25, "steer": 15.0}, "rain.lead"),
                ("Crit Scan", "20% crit chance for ×2 dmg.", {"crit_chance": 0.20, "crit_mult": 2.0}, ""),
                ("Uplink", "Dart kills have a 25% chance to drop an extra XP orb (+50% value).", {"uplink_set": True, "uplink_chance": 0.25}, "rain.uplink"),
                ("Lock-On", "Elites and bosses get a permanent reticle: darts deal +50% to them and never miss.", {"lock_pct": 0.50}, "rain.lock"),
            ]),
        ],
    },
    "saucer": {
        "file": "saucer_shadow.tres",
        "display": "Saucer Shadow",
        "blurb": "A tiny 1950s saucer trails Pebble and paints a yellow death-ray.",
        "enabled": True,
        "group": "",
        "visual": """projectile_scene = "res://scripts/combat/saucer_craft.gd"
emitter_sprite = "res://art/weapons/saucer/craft.png"
icon = "res://art/ui/upgrade_icons/saucer.png"
kill_effect_id = &"cooked"
evolution_id = &""
""",
        "base": dict(damage=6.0, fire_rate=2.0, range=220.0, speed=140.0, chain=0, drones=0, pierce=0),
        "epic": dict(
            id="mothership",
            name="Harvest Moon Mothership",
            blurb="The saucers merge into a mothership that lifts a crowd and drops cows.",
            requires={"a": 3, "c": 3},
            flag="epic.mothership",
            params={"cd": 14.0, "dur": 5.0, "px": 220.0, "dps": 25.0, "cows": 6, "cow_dmg": 60.0, "cow_px": 80.0},
        ),
        "paths": [
            ("a", "Squadron", "A", CYAN, [
                ("Wingman", "2 saucers flank Pebble.", {"saucer_count_set": 2}, ""),
                ("Strafe Ahead", "Saucers lead 90px ahead of your movement, sweeping the ground you walk into.", {"lead_px": 90.0}, "saucer.lead"),
                ("Triangle Fleet", "3 saucers. Enemies inside the beam triangle take 25% tick dmg.", {"saucer_count_set": 3, "tri_pct": 0.25}, "saucer.triangle"),
                ("Autopilot", "Saucers hunt the densest cluster within 300px, hold 1.5s, then return.", {"auto_px": 300.0, "auto_hold": 1.5}, "saucer.auto"),
                ("Fleet Command", "5 saucers. Every 12s they line up and sweep a 400px strip for 1.5s.", {"saucer_count_set": 5, "sweep_cd": 12.0, "sweep_px": 400.0, "sweep_t": 1.5}, "saucer.fleet"),
            ]),
            ("b", "Beam", "B", PINK, [
                ("Wide Ray", "36→56px.", {"beam_width": 20.0}, ""),
                ("Scorch Marks", "The ray leaves a 2s burn zone (40% tick dmg).", {"scorch_t": 2.0, "scorch_pct": 0.4}, "saucer.scorch"),
                ("Heat Focus", "Dmg ramps +10% per tick on the same enemy (max ×2).", {"heat_pct": 0.10, "heat_cap": 2.0}, "saucer.heat"),
                ("Flash Pulse", "Every 5s the ray swells to 120px at ×3 dmg for 0.5s.", {"flash_cd": 5.0, "flash_px": 120.0, "flash_mult": 3.0, "flash_t": 0.5}, "saucer.flash"),
                ("Sunbeam", "The ray never switches off and leaves a 3s scorch trail along its path.", {"sun_t": 3.0}, "saucer.sun"),
            ]),
            ("c", "Abduct", "C", LIME, [
                ("Tractor Tickle", "Enemies in the beam are slowed 25% and pulled toward its centre.", {"tractor_slow": 0.75, "tractor_pull": 40.0}, "saucer.tractor"),
                ("Abduction Tag", "A kill inside the beam has a 15% chance to be beamed up as a mint XP orb (+50% value).", {"abduct_on_kill_set": True, "abduct_chance_set": 0.15}, ""),
                ("Cow Cargo", "Every 8 abductions the saucer drops a cow (120px, 80 dmg, 0.6s stun).", {"cargo_n": 8, "cargo_px": 120.0, "cargo_dmg": 80.0, "cargo_stun": 0.6}, "saucer.cargo"),
                ("Buff Beam", "Each abduction gives Pebble a random buff for 6s: +10% speed, +8% attack speed or +15% pickup range (stacks to 3).", {"buff_t": 6.0}, "saucer.buff"),
                ("Harvest", "Non-boss enemies under 20% HP inside the beam are instantly abducted.", {"harvest_hp": 0.20}, "saucer.harvest"),
            ]),
        ],
    },
    "telekinesis": {
        "file": "telekinesis.tres",
        "display": "Telekinesis",
        "blurb": "A violet aura grabs a nearby farmer, lifts them helpless, then hurls them into a crowd.",
        "enabled": True,
        "group": "",
        "held": "",
        "presentation": "hand_to_forehead",
        "visual": """projectile_scene = ""
icon = "res://art/ui/upgrade_icons/telekinesis.png"
kill_effect_id = &"cooked"
evolution_id = &""
""",
        "base": dict(damage=16.0, fire_rate=0.4, range=260.0, speed=220.0, chain=0, drones=0, pierce=0),
        "epic": dict(
            id="well",
            name="Gravity Well",
            blurb="A periodic psychic vortex lifts a crowd and slams them down. Bosses are not lifted.",
            requires={"a": 4, "c": 2},
            flag="epic.well",
            params={"cd": 12.0, "dur": 4.0, "px": 160.0, "tick": 0.8, "slam": 11.0, "boss_dot": 4.0},
        ),
        "paths": [
            ("a", "Lift", "A", CYAN, [
                ("Twin Grip", "Grab 2 enemies per pulse.", {"grabs_set": 2}, "tk.dual"),
                ("Long Arm", "Range 260→330px. Lift 0.5→0.7s.", {"attack_range": 70.0, "lift_t": 0.2}, ""),
                ("Crowd Pull", "Also yanks 1 extra nearby foe at 70% throw dmg.", {"crowd_pct": 0.7}, "tk.crowd"),
                ("Titan Hands", "Grab 3. +25% dmg.", {"grabs_set": 3, "damage_pct": 0.25}, "tk.titan"),
                ("Mind Orbit", "Lifted enemies circle 0.4s extra, then all slam together.", {"orbit_t": 0.4}, "tk.orbit"),
            ]),
            ("b", "Hurl", "B", PINK, [
                ("Hard Toss", "+35% impact dmg.", {"damage_pct": 0.35}, ""),
                ("Shockwave", "Splash 36→55px.", {"splash_radius": 19.0}, ""),
                ("Pinball", "Thrown enemy ricochets once within 140px (45% dmg).", {"pin_px": 140.0}, "tk.pinball"),
                ("Meteor Toss", "Impact ×2. Splash 90px. 0.25s stagger.", {"meteor_mult": 2.0, "meteor_px": 90.0}, "tk.meteor"),
                ("Chain Fling", "A kill from a throw immediately grabs and hurls a new target.", {}, "tk.chain"),
            ]),
            ("c", "Mind", "C", LIME, [
                ("Brain Fog", "Lifted enemies are stunned 0.5s after landing.", {"land_stun": 0.5, "stun_chance": 1.0}, "tk.fog"),
                ("Panic", "25% chance a nearby unlifted enemy is stunned 0.7s.", {"panic_ch": 0.25}, "tk.panic"),
                ("Betrayal", "Thrown splash +40% vs other enemies.", {"betray_pct": 0.40}, "tk.betray"),
                ("Puppet", "Thrown enemy homes on the densest cluster.", {}, "tk.puppet"),
                ("Hive Mind", "After a slam, the 3 nearest foes are yanked 50px inward.", {}, "tk.hive"),
            ]),
        ],
    },
}


DISINTEGRATOR_TAIL = """
enabled = false
exclusive_group = &"heavy"
"""


def write_weapon(wid: str, spec: dict) -> None:
    tiers = []
    paths = []
    subs = []
    idx = 0
    for pid, pname, letter, color, steps in spec["paths"]:
        t_ids = []
        for i, (name, desc, stats, flag) in enumerate(steps, start=1):
            tid = f"t_{pid}{i}"
            t_ids.append(tid)
            st = gd_dict(stats)
            flag_line = f'flag = &"{flag}"\n' if flag else 'flag = &""\n'
            subs.append(
                f"""[sub_resource type="Resource" id="{tid}"]
script = ExtResource("3_t")
id = &"{wid}_{pid}{i}_{name.lower().replace(' ', '_').replace('-', '_')[:24]}"
tier = {i}
display_name = "{esc(name)}"
description = "{esc(desc)}"
budget = {BUDGET[i]}
stats = {st}
{flag_line}"""
            )
            idx += 1
        tlist = ", ".join(f'SubResource("{t}")' for t in t_ids)
        subs.append(
            f"""[sub_resource type="Resource" id="p_{pid}"]
script = ExtResource("2_p")
id = &"{pid}"
display_name = "{pname}"
letter = "{letter}"
color = {color}
max_rank = 5
per_rank = 0.0
card_line = "{esc(pname)}"
tiers = Array[WeaponTier]([{tlist}])
"""
        )
        paths.append(f'SubResource("p_{pid}")')
    ep = spec["epic"]
    req = gd_dict(ep["requires"])
    par = gd_dict(ep.get("params", {}))
    subs.append(
        f"""[sub_resource type="Resource" id="epic"]
script = ExtResource("4_e")
id = &"{ep['id']}"
display_name = "{esc(ep['name'])}"
blurb = "{esc(ep['blurb'])}"
requires = {req}
flag = &"{ep['flag']}"
params = {par}
counts_as_pick = false
"""
    )
    b = spec["base"]
    en = "true" if spec["enabled"] else "false"
    grp = spec["group"]
    grp_line = f'exclusive_group = &"{grp}"\n' if grp else 'exclusive_group = &""\n'
    held = spec.get("held", f"res://art/weapons/held/{wid}.png")
    div = spec.get("division", DIVISIONS.get(wid, "firepower"))
    extra = f'held_sprite = "{held}"\ndivision = &"{div}"\n'
    pose = spec.get("presentation", "")
    if pose:
        extra += f'presentation = "{pose}"\n'
    load_steps = 4 + len(subs) + 1
    body = "\n".join(subs)
    text = f"""[gd_resource type="Resource" script_class="WeaponData" load_steps={load_steps} format=3]

[ext_resource type="Script" path="res://scripts/data/weapon_data.gd" id="1_w"]
[ext_resource type="Script" path="res://scripts/data/weapon_path.gd" id="2_p"]
[ext_resource type="Script" path="res://scripts/data/weapon_tier.gd" id="3_t"]
[ext_resource type="Script" path="res://scripts/data/weapon_epic.gd" id="4_e"]

{body}
[resource]
script = ExtResource("1_w")
id = &"{wid}"
display_name = "{spec['display']}"
blurb = "{esc(spec['blurb'])}"
enabled = {en}
{grp_line}{extra}{spec['visual']}max_path_sum = 6
base_damage = {b['damage']}
base_fire_rate = {b['fire_rate']}
base_range = {b['range']}
base_speed = {b['speed']}
base_chain = {b['chain']}
base_drones = {b['drones']}
base_pierce = {b['pierce']}
paths = Array[WeaponPath]([{', '.join(paths)}])
epic = SubResource("epic")
"""
    dest = OUT / spec["file"]
    dest.write_text(text)
    print("wrote", dest.relative_to(ROOT), "tiers", sum(len(p[4]) for p in spec["paths"]))


def patch_disintegrator() -> None:
    p = OUT / "disintegrator.tres"
    t = p.read_text()
    if "enabled =" in t:
        return
    t = t.replace("id = &\"disintegrator\"\n", "id = &\"disintegrator\"\nenabled = false\nexclusive_group = &\"heavy\"\n")
    if "held_sprite" not in t:
        t = t.replace(
            "emitter_sprite =",
            'held_sprite = "res://art/weapons/held/disintegrator.png"\ndivision = &"firepower"\nemitter_sprite =',
            1,
        )
    p.write_text(t)
    print("patched disintegrator enabled=false")


def main() -> None:
    for wid, spec in WEAPONS.items():
        write_weapon(wid, spec)
    patch_disintegrator()


if __name__ == "__main__":
    main()
