# Next missions: lap 2 and the gate road (proposal)

_Proposal 2026-12-05. Nothing here is decided yet; open points are at the end and in `docs/gdd.md` (Open Questions)._

## The problem
With everything maxed (≈ 5,450 XMR), all three roads become easy (autopilot: Mission 1 in 35–49 s, tanker and storm always ★★★). The player needs a **goal for the upgrades** and a **reason to finish the loop**.

## The plan in one table
| # | What | Tag | Effort | Solvable with… |
|---|---|---|---|---|
| A | **Heat**: each finished lap makes the three roads harder (and pay more) | MVP+ | Small (numbers only) | grows with you |
| B | **The gate road: "Breaking Gearjaw"** (one very hard road) | MVP+ | Medium (1 new track, 1 boss, reuses enemies) | almost everything maxed |
| C | **Zone 2** behind Gearjaw: new towns, goods, upgrade tier 2 | Later | Large | — |

---

## A · Heat (lap 2, 3, …) — **decided and built 2026-12-05**
Every time you close the loop (arrive in Cinder Cross), **Heat +1** (max 3). The Rustborn have noticed you. Built gentler than first proposed, so it doesn't get too hard:

| Heat | Name | Enemy health | Enemy damage | Extra enemies | Rewards (scrap + XMR bonus) |
|---|---|---|---|---|---|
| 0 (lap 1) | Calm | 100% | 100% | — | 100% |
| 1 | Noticed | +20% | +10% | M1: +1 bike · tanker: +1 siphon in the last wave · storm: +1 drone in wave 1 | +25% |
| 2 | Wanted | +40% | +20% | +2 bikes · +1 siphon in the last 2 waves · +1 drone in waves 1–2 | +50% |
| 3 | Marked | +60% | +30% | +3 bikes · +1 siphon in the last 3 waves · +1 drone in every wave | +75% |

- "Enemy damage" is everything enemies and their traps do to your car (turrets, harpoon, bikes, drone charges, spikes, wrecks). The storm and your own rams stay the same.
- The water tanker's health and the siphon drain don't change. Star targets don't change either.
- Shown on the town screen under *The road on* (red), in the arrival message when it goes up, and on the mission timer line (_"· Heat 2"_).
- Trade prices stay as they are. Heat only changes the roads.
- Autopilot: `HEAT=0..3`, with `UPGRADES=max` or `UPGRADES=1`/`2`/`3` (every upgrade at that level).

**Balance (autopilot, 3 seeds each, upgrades keeping pace with Heat):**

| | Heat 1 + upgrades lvl 1 | Heat 2 + lvl 2 | Heat 3 + lvl 3 |
|---|---|---|---|
| Mission 1 (convoy) | 3/3 won, ★–★★, 21–27 armour left | 3/3, ★–★★★, 18–52 left | 3/3, ★–★★★, 13–57 left |
| Tanker | 3/3, ★★–★★★ | 3/3, ★★–★★★ | 3/3, ★★–★★★ |
| Storm | 3/3, ★★★ | 3/3, ★★★ | 3/3, ★★★ |

Without any upgrades Heat does bite: Mission 1 and the storm were lost on 1 of 2 runs at Heat 1 and on 2 of 2 at Heat 2. The tanker stays fine. So Heat asks you to spend your XMR on the car, which is the point. Mission 1 is the tightest road.

## B · The gate road: "Breaking Gearjaw"
**Full design draft (2026-12-05): `docs/gearjaw.md`.** The summary below was the first proposal.

**Where:** a fourth road from **Cinder Cross**, next to the normal one. The town screen shows it with a skull and the warning _"Gearjaw. Nobody comes back from Gearjaw."_ It's always open, but you really need the upgrades.

**Story:** the Rustborn warlord has had enough of you. The road to the east, the only way out of this zone, runs **through** the fortress of Gearjaw. Ma Tallow: _"There's a world past that rust wall, love. Nobody's seen it in twenty years."_

**Length:** about 2.5 minutes, longer than the normal roads (it's the finale). Three parts, each one a test of a different upgrade:

| Part | What happens | Tests | Fails without |
|---|---|---|---|
| 1 · **The Killing Floor** (canyon to the wall) | Bike swarms (6 at a time) and **wall turrets** on the cliffs that fire telegraphed bursts. Wrecks block half the road | **Armour** + special weapon | Armour 2–3: unavoidable chip damage ≈ 120 over the run (base car: 100) |
| 2 · **The Furnace Gate** (through the fortress) | The gate opens and closes on a rhythm; a **flame-gate** burns anyone inside. A storm of smoke from the furnaces chases you at **36 m/s**; Ghost Drones circle above | **Engine** + nitro timing | Base car: 30 m/s plus some nitro averages ≈ 34 m/s and gets caught. Engine 3: 36 m/s and faster nitro refill averages ≈ 42 m/s |
| 3 · **"Old Mother"** (the warlord's land-train) | A 3-car war train: two gun cars (turret + harpoon) and the locomotive (boss). Wreck the cars from the back, then the locomotive, before it reaches the far gate (~80 s) | **Auto-gun** + rockets | Train ≈ 2,400 health, gun does 25%. Maxed: gun 10 + rockets 19 ≈ 29 damage/s plus rams → about 70 s. Base car: ≈ 18/s → 130 s, the train gets away |

**Numbers to tune by autopilot (`UPGRADES=max` should win about half the time, never with ★★★ on the first try):**

| Value | Start value |
|---|---|
| Unavoidable damage (turrets, flame gate, charges) | ≈ 120 for a clean run |
| Smoke wall speed | 30 → 36 m/s |
| Old Mother: cars / locomotive | 2 × 600 / 1,200 health, gun does 25% |
| Time to stop the train | 80 s from when it appears |

**Win:** Old Mother wrecked and you're through the far gate → **arrive in the first town of zone 2** (or, until zone 2 is built, back in Cinder Cross with a big reward).
**Lose:** car wrecked or the train escapes → restart the whole road.
**Stars:** ★ through · ★★ above 50% armour · ★★★ under 2:30.
**Rewards:** 600 XMR the first time, scrap per kill, a trophy on the car (Old Mother's skull on the bonnet).
**Cargo:** you can bring crates. With 10 crates of glowchips (wanted in zone 2?) it's a big gamble: the road does a lot of damage.

**Effort:** a new track (canyon + fortress pieces from the Mission 1 gate), wall turrets (reuse the truck turret), the flame gate (new), the smoke wall (reuse the storm), and Old Mother (new boss built from convoy truck parts). Roughly as much as Mission 1.

## C · Zone 2 (later)
**Decided 2026-12-06:** no ending yet; open map; every road hard; a new car starting at the maxed stats with cargo from 4. Draft: `docs/zone2.md`. The first sketch below is kept for reference.

After Gearjaw: a new loop of three towns (e.g. a Neon Remnant data-vault town, a Covenant dam, a Ghost Drone "company property" zone), new goods, and **upgrade tier 2** (levels 4–5, a third special weapon). Kept as **Later**: plan it once B is played.

---

## Decisions needed
1. ~~Heat (A)~~: decided 2026-12-05, built (stops at 3).
2. **Gate road (B):** OK as the first "next level" road?
3. **After Gearjaw:** a real zone 2 (big job), or first just "you broke through" plus a reward and a Heat bump?
