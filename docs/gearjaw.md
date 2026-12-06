# Mission 4 – "Breaking Gearjaw"

_Designed and first build 2026-12-05. Tag: **MVP+** (the goal for a maxed car). Built on the proposal in `docs/endgame.md` (B). Names: see `docs/lore.md`._

**Decided 2026-12-05:** no checkpoint (restart the whole road, like the other missions) · after the win you arrive back in **Cinder Cross** (zone 2 later) · unlocked **after the first lap** (Heat 1+).

**Changed 2026-12-06, after a playtest** (6 tries with a maxed car, Old Mother reached the gate every time):
- Gearjaw can be driven from **every zone 1 town** (the EAST ROAD tab is in all three). You arrive back in the town you set off from.
- The **Iron Mile is twice as wide** (48 m instead of 24; the walls flare out over 50 m behind the back gate).
- The **Iron Mile is about 20% longer** (≈ 3.0 km instead of 2.5), so you have about 18 s more to wreck the train. The 3-star time goes from 2:30 to **2:45**.

## In one sentence
One very hard road through the Rustborn fortress **Gearjaw** and out the far side: three parts that each test one upgrade, then a boss chase against the warlord's land-train **Old Mother**.

## Where and when
| | |
|---|---|
| Starts in | **Cinder Cross**, as a second road next to Mission 1 (*"THE EAST ROAD: Gearjaw"*) |
| Unlocks | after the first full lap (Heat 1 or more). Before that the button is greyed out: _"Ma Tallow won't tell you the way yet."_ |
| Heat | **does not** scale Gearjaw. Its difficulty is fixed, so "almost maxed" always means the same thing |
| Length | ≈ 5 km, **about 2:30** for a good run (the normal roads take 1–1.5 min) |
| Leads to | back to Cinder Cross, with a trophy and a big reward (decided). Later: the first town of zone 2 |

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
| **On loss** | Scrap is kept (as on every road). Restart the whole road (no checkpoint, decided) |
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

## Build notes (first build 2026-12-05)
| Part | What's built |
|---|---|
| Town | Cinder Cross gets an **EAST ROAD** tab: the story, the readiness check (✓/✗ per upgrade, plus a note when you don't own rockets), the unlock note, and *DRIVE TO GEARJAW* |
| Track (≈ 5 km) | Canyon (12 m cliffs) → the fortress (14 m rust walls; machinery along both sides makes the road 16 m wide; gantries overhead; furnace halls with glowing windows) → the Iron Mile (low embankment, rail sleepers, telegraph poles) → the Sunrise Gate (stone arch with a brass sun) |
| Part 1 | 6 wall mortars on platforms over the canyon edge (80 health; fire every 2.6–3.6 s within 130 m; shell ring 5 m, 15 damage, 1.5 s fuse) · 3 bike waves of 3 · 2 wreck fields · the outer gate lowers during its last 15 s and shuts **60 s** after GO. Bikes still alive are locked out when the gate slams shut behind you |
| Part 2 | Smoke wall 60 m behind you, **31.5 → 37.5 m/s** over 15 s (catches up faster if you're far ahead), 10 damage/s inside. While you're inside, its front slows to 80%, so you can drive back out; it stays in the fortress · 5 flame gates (2 s off, 1.5 s on, 0.8 s glow warning, 20 damage + shove) |
| Part 3 | Flak car (500, 5-shot turret bursts, drops obstacles) + hook car (500, harpoon) + Old Mother (1,000). Gun does 25% to all three. 28 m/s with cars, 32 m/s alone. Brake check (1 s flashing lights, 25 damage if you're right behind and faster), steam vent every 12 s (6 white rings, 14 damage), then 3 s weak spot (double damage). HUD: OLD MOTHER bar |
| Not built yet | Falling scrap in the fortress; Hinge's loudspeaker lines; boss horn and flame sounds (reuses steam and explosion sounds) |

Autopilot: `godot --headless --path . --fixed-fps 60 -s tools/gearjaw_test.gd` with `UPGRADES=max|<n>`, `SPECIAL=rockets`, `SEED=<n>`.

**Balance after the 2026-12-06 change (wider, 20% longer Iron Mile; autopilot, 2 seeds each):**

| Car | Result |
|---|---|
| Maxed + rockets | **2/2 won** (49–55 armour left, 2:35–2:36) |
| Maxed + steam blast | **2/2 won** (26–34 armour left, 2:43–2:44) |
| Everything level 2 + rockets | 0/2 (wrecked by the train at 79–81%) |

**Balance before that (first build, 2 seeds each, after tuning the smoke):**

| Car | Result | Where it ends |
|---|---|---|
| Maxed + rockets | **3/3 won** (15–47 armour left, ~2:20) | — |
| Maxed + steam blast | 1/2 won | once Old Mother escaped with 3% left |
| Everything level 2 + rockets | 0/2 | wrecked by the train (it was at 54–87%) |
| Everything level 2 + steam | 0/2 | the smoke costs ~60 armour, then the train |
| Everything level 1 | 0/2 | reaches the train with ~13 armour |
| Base car | 0/2 | wrecked in the smoke (part 2) |

Each part does its job: the canyon costs 0–45 armour, the smoke catches cars without engine upgrades, and the train needs gun + rockets. Smoke at 30 → 36 m/s caught nobody; at 33 → 39 it killed level-2 cars outright, because a caught car could never get out. Hence the slow-down inside.

