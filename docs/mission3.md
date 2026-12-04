# Mission 3 – "Escape the Sandstorm" (build notes)

_Tag: MVP. First playable build 2026-12-04. Design: see `docs/gdd.md`._

The road from **Static Mile** back to **Cinder Cross**: the last road of the fixed trade loop. You start with the armour and cargo you set off with; crates break with damage, and the storm counts as damage.

## What's built
| Part | Details |
|---|---|
| Track (≈ 1.9 km) | Corporate ruins (9 m chrome walls, broken towers, a few neon strips) → open desert (low walls; 10 wrecks on the road; crosswinds) → burnt-out highway (broken overpass slabs) → the Cinder Cross gate (shade nets, the dead signal tower) |
| The storm | A dust wall that starts 60 m behind you, speeds up from 26 to 33 m/s over 50 s, and closes in faster (up to +10 m/s) when you're more than 110 m ahead. Near it the haze thickens a little. **Inside:** thick fog, gusts, and **8 armour per second**. HUD: a "STORM GAP" bar, "THE STORM IS RIGHT BEHIND YOU!", and "IN THE STORM! GET OUT!" with a red edge |
| Ghost Drones | 8 drones in 3 waves (at 10% / 38% / 66% of the way), flying out of the storm. They overtake you and drop a charge every 1.8–3 s where the car is heading: a pulsing red ring (4.5 m), then 12 damage and a shove if you're inside it. 60 health, the gun does 40%, and the steam blast reaches them |
| Crosswinds | Only in the open desert, every 5–8 s: "CROSSWIND FROM THE LEFT/RIGHT!" for 1 s, then a sideways push for 1.6 s. Steer against it |
| Win / lose | Win: reach Cinder Cross. Lose: your car is wrecked (restart = whole mission) |
| Stars | Time: ★ escape · ★★ under 1:10 · ★★★ under 1:00 |
| Rewards | Scrap 8 per drone; XMR bonus 25 for ★★, 50 for ★★★ (placeholder) |

## Balance (autopilot)
| Driver | Result |
|---|---|
| Boosts on straights, dodges rings and wrecks | Wins with ★★★ in 56–59 s, 64–80 armour; the storm never gets closer than the start (~60 m) |
| Cautious (`NO_BOOST=1`: only boosts when the storm is about to catch up) | Wins with ★★ in ~64 s. The storm gets to within 21–25 m; on one seed it caught the car for 5.6 s (45 armour) |
| Doesn't dodge (`NO_DODGE=1`) | Wrecked by drone charges after 25–30 s |

## Autopilot test
```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s tools/storm_test.gd
```
`SEED=3` for another seed; `NO_BOOST=1` or `NO_DODGE=1` for the variants above.
