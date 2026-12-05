# Mission 4 – "Breaking Gearjaw" (design draft)

_Draft 2026-12-05. Tag: **MVP+** (the goal for a maxed car). Built on the proposal in `docs/endgame.md` (B). Open points are listed at the end; names marked (new) still need adding to `docs/lore.md`._

## In one sentence
One very hard road through the Rustborn fortress **Gearjaw** and out the far side: three parts that each test one upgrade, then a boss chase against the warlord's land-train **Old Mother**.

## Where and when
| | |
|---|---|
| Starts in | **Cinder Cross**, as a second road next to Mission 1 (*"THE EAST ROAD: Gearjaw"*) |
| Unlocks | after the first full lap (Heat 1 or more). Before that the button is greyed out: _"Ma Tallow won't tell you the way yet."_ |
| Heat | **does not** scale Gearjaw. Its difficulty is fixed, so "almost maxed" always means the same thing |
| Length | ≈ 5 km, **about 2:30** for a good run (the normal roads take 1–1.5 min) |
| Leads to | for now: back to Cinder Cross, with a trophy and a big reward. Later: the first town of zone 2 (see decisions) |

## Story
The Rustborn warlord **Hinge** (new) has put a price on your car. The only road east, the one nobody has driven in twenty years, runs straight through Gearjaw. Ma Tallow sells you the gate times.

- Ma Tallow: _"There's a world past that rust wall, love. Nobody's seen it, 'cause nobody's come back."_
- Hinge (over the fortress loudspeakers): _"Nice wheels. They'll look better on my wall."_

## Readiness check (town screen)
The Gearjaw button shows what the road will test, so the player knows what's missing **before** spending ten tries:

| Test | Recommended | Shown as |
|---|---|---|
| Armour (Part 1) | Armour plating 3 | ✓ / ✗ |
| Engine (Part 2) | Engine 2–3 | ✓ / ✗ |
| Firepower (Part 3) | Auto-gun 3 + special weapon 2–3, rockets recommended | ✓ / ✗ |

All ✓: _"Hinge is waiting."_ Any ✗: _"You'll need a better car. Or a lot of luck."_ Never blocked: a good driver can try anyway, and scrap from failed tries is kept.

---

## Part 1 · The Killing Floor (≈ 1.4 km, ~40 s): tests **armour**
A wide canyon up to Gearjaw's outer wall. The cliffs on both sides hold the fortress guns.

| Thing | What it does | Telegraph | Built from |
|---|---|---|---|
| **Wall mortars** (new, 6 along the cliffs) | Lob a shell onto the road where you'll be in ~1.5 s: 15 damage in 5 m | Red ring on the ground (like drone charges) and a whistle | Drone charge ring + a fixed turret |
| **Bike swarm** | 3 waves of 3 bikes, from side tunnels | "Raider bikes!" banner | Raider bike |
| **Wreck field** | Half the road blocked by car wrecks in two places | Seen from far away | Obstacles |
| **The outer gate** | Stands open and is closing: you see it lowering from 300 m away, and you have to get through before it shuts (else the road is lost) | Gate visibly lowering, HUD countdown | New scenery; Mission 1's fortress gate art |

**Why it needs armour:** a clean run still takes about **50–70 damage** here (mortars you can't all dodge, bike swipes). With the base 100 armour you'd go into Part 2 half dead; with 160 you're fine.

## Part 2 · The Furnace Gate (≈ 1.2 km, ~30 s): tests **engine**
Inside the fortress: a narrower road (16 m instead of 24) between furnace halls, conveyor gantries overhead.

| Thing | What it does | Telegraph | Built from |
|---|---|---|---|
| **Smoke wall** | The furnaces vent behind you: a black wall that chases you from 30 → 36 m/s. Inside: 10 damage/s and you can't see | "STORM GAP" bar, renamed "SMOKE" | The sandstorm wall (Mission 3) |
| **Flame gates** (new, 5) | Jets across the road on a rhythm: 2 s off, 1.5 s on. 20 damage and a shove if you're inside | Grates glow orange for 0.8 s before they fire | New hazard (like an obstacle with a timer) |
| **Falling scrap** | Gantries drop junk in front of you | Shadow on the road for 1 s | Obstacles |

**Why it needs engine:** with the base engine (30 m/s, nitro now and then) you average about 34 m/s, and you also have to time the flame gates, so the smoke catches you. With Engine 3 (36 m/s, nitro refills 75% faster) you average about 42 m/s and have room to wait for a gate.

## Part 3 · Old Mother (≈ 2.5 km, ~80 s): tests **firepower**
Out of Gearjaw's back gate onto the **Iron Mile** (new): a straight, wide old rail embankment. Hinge's land-train **Old Mother** (new) is heading for the **Sunrise Gate** (new) at the end. If it gets there first, the gate closes and you've lost.

**The train:** three cars, wreck them from the back. The front car can only be damaged once it's alone.

| Car | Health | Attacks | Built from |
|---|---|---|---|
| 1 · Flak car (rear) | 500 | Two turrets taking turns: wind-up glow, then a burst. Drops spike strips | Escort truck (turret ×2) |
| 2 · Hook car (middle) | 500 | Harpoon (break free with nitro), oil slicks | Cargo truck harpoon |
| 3 · **Old Mother** (locomotive, the boss) | 1,000 | **Brake check:** red brake lights for 1 s, then it slams on the brakes. Hit its back and you take 25 damage. **Steam vent:** rings on both sides (like drone charges), every ~12 s | New boss model, convoy truck parts |

- **Weak spot:** after each steam vent, Old Mother's boiler glows for 3 s. During that window **every hit does double damage**. Skill beats grinding.
- Gun damage against the train: 25% (armoured). Rockets and rams: full damage.
- Speed: 28 m/s while it has cars; **32 m/s** once the locomotive is alone ("FULL STEAM!").
- HUD: a big boss bar at the top (_"OLD MOTHER"_, one segment per car) and the distance to the Sunrise Gate.

**Why it needs firepower (about 2,000 health in ~85 s ⇒ ~25 damage/s):**

| Car setup | Damage/s against the train | Result |
|---|---|---|
| Maxed: gun 3 + rockets 3 | gun 10 + rockets ~19, plus rams ≈ 30+ | ~65 s: makes it |
| Gun 2 + rockets 2 | ≈ 25 | right at the limit; the weak spot decides it |
| Steam blast instead of rockets | ≈ 20 (you have to stay close) | only with lots of rams and every weak-spot window |
| Base car | ≈ 15 | the train gets away |

---

## Win, lose, rewards
| | |
|---|---|
| **Win** | Old Mother wrecked, then through the Sunrise Gate |
| **Lose** | Car wrecked · the outer gate closed on you (Part 1) · Old Mother reaches the Sunrise Gate |
| **On loss** | Scrap is kept (as on every road). Restart: see decision 1 (checkpoint) |
| **Stars** | ★ through · ★★ also every wall mortar destroyed (optional targets, 80 health each) · ★★★ also under 2:30 |
| **Rewards** | First win: **600 XMR** + **Old Mother's skull** on your bonnet (shows on the car everywhere). Later wins: 150 XMR. Scrap: bikes 5, mortars 10, train cars 30 each, Old Mother 80 |
| **Cargo** | Allowed, and crates break with damage as usual. A big gamble on this road |

## Mobile and fairness rules
- Every attack is telegraphed (glow, ring, shadow, brake lights). Nothing hits without a warning.
- Only one new "read" per part, so the player learns one thing at a time: mortars → flame gates → brake check.
- The boss bar and the gate distance are always on screen. You always know whether you're winning the race.

## What has to be built (effort)
| # | Piece | New / reused | Effort |
|---|---|---|---|
| 1 | Track (≈ 5 km): canyon, fortress inside (narrow), Iron Mile | New track points, reused walls, scenery from the Mission 1 gate | Medium |
| 2 | Wall mortar | New enemy, reuses the drone-charge ring | Small |
| 3 | Closing outer gate + flame gates | New hazards | Small–medium |
| 4 | Smoke wall | Move the storm wall out of Mission 3 into a shared piece | Small |
| 5 | **Old Mother** (3 cars, couplings, brake check, steam vent, weak spot, boss bar) | New boss using convoy truck parts | **Large** |
| 6 | Town: second road button, readiness check, unlock at Heat 1 | Town screen | Small |
| 7 | Autopilot `gearjaw_test.gd` (with `UPGRADES=…` to check the "almost maxed" line) | Like the other tests | Medium |
| 8 | Lore (Hinge, Old Mother, Iron Mile, Sunrise Gate), sounds (boss horn, flame whoosh, from CC0 sources) | Docs + audio | Small |

All in, about as much work as Mission 1 and Mission 3 together. Suggested order: 1 → 4 → 5 (the boss chase is the heart; playable alone first) → 2–3 → 6–8.

**Balance target (autopilot):** maxed car wins about 2 in 3; everything at level 2 wins sometimes; base car never gets past Part 2.

## Decisions needed
1. **Checkpoint:** 2.5 min is long for a phone. Put one checkpoint at the Iron Mile (restart the boss with the armour you arrived with)? Or keep "restart the whole road" like the other missions?
2. **After the win:** back to Cinder Cross with the trophy and 600 XMR for now (zone 2 later), or plan zone 2 right away?
3. **Unlock:** after the first lap (Heat 1+), as proposed, or always open from the start?
