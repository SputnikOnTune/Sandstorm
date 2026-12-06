# Zone 2 – past the Sunrise Gate (design draft)

_Started 2026-12-06. Tag: **Later** (large). Decided points are marked; everything else is a proposal. Names: see `docs/lore.md`._

## Decided (2026-12-06)
| Topic | Decision |
|---|---|
| Ending | **No ending yet.** The story keeps going; no final choice, no last boss |
| Story direction | The player makes **every faction a bit better off, equally**. Nobody wins, nobody is wiped out |
| Tribute | Each town pays the player **tribute as their saviour: one free crate of its own product on every visit**. **Built for zone 1** (see below) |
| Zone 2 map | **Open**: a map screen, travel to any town along its roads |
| Zone 2 roads | Still **hard**, every one of them (no easy "home" road) |
| New car | Bought in zone 2. It **starts at the stats of the maxed zone 1 car** and can be **upgraded again**. **Cargo starts at 4 crates** again |

## Tribute (built 2026-12-06, zone 1)
- Breaking Gearjaw (Old Mother's skull on the bonnet) makes you **the Gearbreaker**. With Hinge's train gone, each zone 1 town is a little better off, and pays for it:

| Town | What got better | Tribute (1 crate per visit) | Trader says |
|---|---|---|---|
| Cinder Cross | No more Rustborn road fees | Cactus jerky | _"No road fees since Hinge fell, love. One crate's on the house for the Gearbreaker."_ |
| Sump City | The pumps run without raids | Water | _"The pumps run without raids now. The guild logs one barrel as "debt of honour"."_ |
| Static Mile | Covenant water arrives on time | Glowchips | _"Our water arrives on time now. Please accept this complimentary loyalty allocation."_ |

- **How it works:** every arrival in a town leaves one free crate waiting at the market (_"Tribute for the Gearbreaker: 1 free crate of …"_, button **TAKE IT**). It waits until you have room, so you can sell first and then take it. An untaken tribute is gone when you drive on (one per visit, no stacking). The arrival popup says it too.
- **Value:** 10–25 XMR where it's made, 40–100 XMR where it's wanted. A thank-you, not a new income: a lap of tribute is worth about 1–2 crates of profit.
- Code: `GameState.tribute_ready / take_tribute()`, `TradeData.SAVIOUR_TROPHY`, a `"tribute"` line per town. Checks in `trade_test`.

## Zone 2 proposal

### Getting there
Win Gearjaw → the Sunrise Gate opens. Proposal: from then on the EAST ROAD tab in Cinder Cross takes you **through** Gearjaw to zone 2 (until zone 2 is built, back to Cinder Cross as now).

### The map (open)
A 2D map screen instead of the fixed loop: towns are pins, roads are lines, tap a road to drive it. Each road is a mission track, drivable in **both directions** (the same track driven backwards, with its own enemies per direction).

```
   Sunrise Gate ── Spillway ── Holdfast Dam
                                /        \
                       Slag Run          Glass Road
                              /            \
                     Rustcradle ── Chrome Scar ── Lumen Vault
```

### Towns: one per faction (equal)
| Town | Faction | Pitch | Makes | Wants |
|---|---|---|---|---|
| **Holdfast Dam** | Brass Covenant | The guild's mother house: a cracked dam holding back the last river | Steam valves | Scrap plate |
| **Lumen Vault** | Neon Remnant | A sealed data bunker; the old board still meets by holo-screen | Coolant | Steam valves |
| **Rustcradle** | Rustborn | A scrapyard camp of clans that never bowed to Hinge | Scrap plate | Coolant |

Each town gets a **favour** the first time you arrive (the road you came by *is* the favour, e.g. you bring the dam its stolen sluice gear). After that it pays tribute like the zone 1 towns. Zone 1 goods sell here at "elsewhere" price, so a full truck from zone 1 is worth bringing.

### Roads (all hard, one main test each)
| Road | Between | Idea | Tests |
|---|---|---|---|
| **The Spillway** | Sunrise Gate ↔ Holdfast | Race down a dry riverbed ahead of the dam's flood wave | Engine |
| **The Glass Road** | Holdfast ↔ Lumen | A fused-sand plain marked "company property": Ghost Drone swarms | Special weapon |
| **Chrome Scar** | Lumen ↔ Rustcradle | A Remnant armoured convoy you have to rob (or escort, depending on the direction) | Gun |
| **The Slag Run** | Rustcradle ↔ Holdfast | Rustborn clan duel: a race through a slag field against a rival war rig | Armour |

### The new car
| | Zone 1 car (maxed) | **New car** at start |
|---|---|---|
| Armour | 160 | 160 |
| Top speed | 36 m/s | 36 m/s |
| Gun | +60% | +60% |
| Special weapon | level 3 | level 3 |
| Cargo | 10 crates | **4 crates** (racks again) |

- Proposal: the **Boilerback**, built in Rustcradle around Old Mother's salvaged boiler. Price ≈ 3,000 XMR.
- Its own upgrades: 3 more levels each (same per-level steps, prices ≈ 400 / 800 / 1,500), racks up to 10 crates again.
- Zone 2 roads are tuned so the new car **at start** wins about half the time, and maxed wins nearly always.

### Effort
| Piece | Effort |
|---|---|
| Map screen + open travel (replaces the fixed loop in zone 2) | Medium |
| 4 roads, both directions | **Large** (one road ≈ one zone 1 mission) |
| 3 towns, 3 goods, favours | Small–medium (town screen is reused) |
| New car (model, second upgrade set, garage swap) | Medium |

Suggested order: map screen with 1 town and 1 road (the Spillway) → the new car → the other towns and roads.

## Decisions needed
1. **The old car:** traded in when you buy the new one, or kept in a garage to swap back?
2. **Back to zone 1:** can you drive back through Gearjaw (and does zone 1 keep its Heat), or is zone 2 one-way for now?
3. **Heat in zone 2:** do the zone 2 roads get harder over time too, or is "hard" fixed?
