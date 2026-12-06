# Zone 2 – past the Sunrise Gate (design draft)

_Started 2026-12-06, refined 2026-12-06 (plan only, nothing built). Tag: **Later** (large). Decided points are marked; everything else is a proposal. Names: see `docs/lore.md`._

## Decided (2026-12-06)
| Topic | Decision |
|---|---|
| Ending | **No ending yet.** The story keeps going; no final choice, no last boss |
| Story direction | The player makes **every faction a bit better off, equally**. Nobody wins, nobody is wiped out |
| Tribute | Each town pays the player **tribute as their saviour: one free crate of its own product on every visit**. **Built for zone 1** (see below) |
| Zone 2 map | **Open**: a map screen, travel to any town along its roads |
| Zone 2 roads | Still **hard**, every one of them (no easy "home" road) |
| New car | Bought in zone 2. It **starts at the stats of the maxed zone 1 car** and can be **upgraded again**. **Cargo starts at 4 crates** again |
| Old car | **Kept**: you can switch back to it (refined 2026-12-06) |
| Back to zone 1 | Not open for now. **Later**, with a reason: missions that fetch materials from zone 1 |
| Zone 2 difficulty | The roads are **not hard with the new car**, and they **get harder over time** (a zone 2 Heat) |
| Known problem | You can only afford the new car and its upgrades **after a few loops**, so zone 2 must be survivable and pay well **before** the new car. See "The money gap" |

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
Win Gearjaw → the Sunrise Gate opens. Proposal: from then on the EAST ROAD tab in Cinder Cross takes you **through** Gearjaw to zone 2 (until zone 2 is built, back to Cinder Cross as now). It's one-way for now (decided): no road back yet.

**Later: back to zone 1 for a reason (decided as the direction).** Fetch missions: a zone 2 town needs something only zone 1 has, e.g. Holdfast Dam needs Covenant brass fittings from Sump City for a tier-2 upgrade, or Lumen Vault wants glowchips reflashed in Static Mile. The road back opens for that job, and zone 1 keeps its own Heat.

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

### Roads (one main test each)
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
- **Keeping the old car (decided):** both cars stay yours, each with its own upgrades. Swap in the garage (proposal: in any zone 2 town). Cargo stays in town when you swap (it doesn't fit on the other car if it has fewer slots: you're asked to sell or leave crates first).
- The two cars have different jobs, which gives the old car a reason to exist:

| | Old car (maxed) | New car (start) | New car (maxed) |
|---|---|---|---|
| Fighting | Enough for zone 2 at Heat 0, just | Comfortable | Strong |
| Cargo | **10 crates** | 4 crates | 10 crates |
| Best for | **Hauling cargo** while saving up | Fighting when the Heat goes up | Everything |

## The money gap (the problem, and the proposed fix)
You arrive in zone 2 with a maxed car and little XMR (everything maxed costs ≈ 5,600). The new car costs ≈ 3,000, its upgrades ≈ 11,000 more. If the zone 2 roads were tuned for the new car, nobody could survive them long enough to afford it.

**Proposal: three pieces that work together.**

1. **Zone 2 starts at "Heat 0", tuned for the maxed old car.** Hard but fair, like Gearjaw (the maxed car wins about 2 in 3). With the new car the same roads are easy. That fits the decision "not hard with the new car".
2. **Zone 2 Heat only starts counting once you own the new car.** Before that, the roads don't get harder, however long you save. After that, Heat +1 each time you've visited **all three towns** (the open map has no fixed loop, so a "circuit" replaces the lap), up to 3. You can't get stuck: the difficulty never outruns your car.
3. **Zone 2 pays more**, so a circuit is worth about **twice a zone 1 lap**:

| | Zone 1 lap (now) | Zone 2 circuit (target) |
|---|---|---|
| Road rewards + scrap | ≈ 300 | ≈ 600 |
| Trade profit, full cargo | ≈ 300–500 (10 crates) | ≈ 700–900 (10 crates, goods worth 2–3× zone 1) |
| Tribute (after each town's favour) | ≈ 50 | ≈ 150 |
| **Total** | **≈ 650–850** | **≈ 1,450–1,650** |

| Goal | Cost | Circuits (≈ 1,500 each) |
|---|---|---|
| The new car | ≈ 3,000 | **2** |
| A first level of every new-car upgrade | ≈ 1,600 + racks | 1–2 more |
| New car fully upgraded | ≈ 11,000 | 7–8 more (while the Heat climbs, as in zone 1) |

The hauling job of the old car (10 crates against the new car's 4) is what makes the first two circuits pay: you buy the new car with the old car's trade runs.

**Alternative if 2 circuits still feel too long:** build the Boilerback from parts. Rustcradle asks for XMR **plus** crates of zone 2 goods (e.g. 1,500 XMR + 6 scrap plate + 4 coolant), so the cargo you haul counts towards the car. Cheaper in XMR, more trading.

### Effort
| Piece | Effort |
|---|---|
| Map screen + open travel (replaces the fixed loop in zone 2) | Medium |
| 4 roads, both directions | **Large** (one road ≈ one zone 1 mission) |
| 3 towns, 3 goods, favours | Small–medium (town screen is reused) |
| New car (model, second upgrade set, garage swap) | Medium |

Suggested order: map screen with 1 town and 1 road (the Spillway) → the new car → the other towns and roads.

## Decisions needed
1. **The money gap:** is the plan above right (Heat 0 tuned for the old car, zone 2 Heat only after buying the new car, zone 2 pays about twice as much), or would you rather build the new car from parts?
2. **Zone 2 Heat trigger:** +1 each time you've visited all three towns. OK?
3. **Car swap:** in any zone 2 town's garage, or only in Rustcradle (where the new car is built)?
