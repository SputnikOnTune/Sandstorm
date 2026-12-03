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
- Player buggy: rust body, brass ram bar and exhausts, a thin cyan neon strip
- Rustborn raider bike: red paint, rust, front spikes
- Brass Covenant water tower; a dead Neon Remnant sign (the only magenta neon)
