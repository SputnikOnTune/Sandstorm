# Art Style Guide

_Created 2026-12-03. Record every visual decision here._

## Decisions
| Topic | Decision |
|---|---|
| Style | **Stylised low-poly** (decided 2026-12-03) |
| Engine | Godot 4 |

## Visual pillars
1. **Rust and dust:** worn, patched, hand-made. Nothing looks factory-new.
2. **Brass and steam:** pipes, gauges, rivets, puffs of steam on old-world machines.
3. **Neon in the ruins:** rare, bright cyberpunk accents.

## Palette
| Role | Colour |
|---|---|
| Sand | `#C9A66B` |
| Rust | `#8B4513` |
| Dark oil | `#2B2420` |
| Dusty sky | `#D8B48A` |
| Brass | `#B5A642` |
| Copper | `#B87333` |
| Neon magenta (accent, < 10% of screen) | `#FF2E88` |
| Neon cyan (accent, < 10% of screen) | `#00E5FF` |

Day is hot and washed out. Night is dark, lit by neon and fire.
In code, the palette lives in `scripts/art.gd`.

## 3D guidelines
- Chunky, readable shapes. Vehicles must be recognisable by silhouette alone.
- Budgets: hero vehicle ≤ ~10k triangles, props ≤ ~2k. Reuse modular kits.
- Faction cues:
  - **Rustborn:** spikes, rust, red paint
  - **Brass Covenant:** brass, boilers, clean engineering
  - **Neon Remnant:** dark chrome, neon trim
  - **Ghost Drones:** sun-yellowed white plastic, one glowing eye

## UI
- Riveted metal panels with neon readouts.
- XMR symbol: a stylised coin, never a copy of the official Monero logo.
- Touch targets at least 48 px. High-contrast text that's readable in sunlight.

## Prototype placeholders (2026-12-03)
The prototype uses code-built primitive meshes in palette colours:
- Rustborn raider bike: red paint, rust, front spikes
- Brass Covenant water tower; a dead Neon Remnant sign (the only magenta neon)

## Player buggy (code-built, 2026-12-04)
`scripts/car_visuals.gd`. Low-poly, made of primitives in the palette colours.

- **Silhouette:** rusty tub with a wedge bonnet, open roll cage with the driver (helmet, brass goggles), riveted brass ram with rust spikes, warm headlights, two brass exhaust stacks, a spare wheel on the back, the auto-gun turret on the cage, a thin cyan underglow (the only neon).
- **Movement:** the body sits on a spring. It pitches when accelerating or braking, rolls out of turns and bounces on landings. The wheels spin (with visible spokes) and the front wheels steer.
- **Effects:** sand dust behind the rear wheels; steam puffs from the stacks (more on boost); a cyan neon flame from the stacks while boosting; dark smoke below 40% armour, sparks below 20%.
- **Upgrades show on the car:**

| Upgrade | Level 1 | Level 2 | Level 3 |
|---|---|---|---|
| Armour | riveted side plates | bonnet plate | brass spikes on the sides |
| Engine | extra copper stacks | more stacks | supercharger on the bonnet |
| Auto-gun | muzzle brake | twin barrel | ammo drum and cyan sight |
| Special weapon (steam) | copper boiler behind the seat (grows per level) | bigger | glowing magenta gauge |
| Special weapon (rockets) | rocket pod with four tubes on the roll cage | extra brass band | magenta neon strip |
| Cargo racks | brass frame over the bed (5th crate) | 6th crate | — |

Budget check: well under 10k triangles (mostly boxes and 6–10-sided cylinders). A real model (`.glb`) can replace the parts later and keep the animation (see the generation prompt in the chat notes / GDD).
