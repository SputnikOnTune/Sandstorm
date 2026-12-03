# Mission 2 – "Protect the Water Tanker" (build notes)

_Tag: MVP. First playable build 2026-12-03. Design: see `docs/gdd.md`._

The road from **Sump City** to **Static Mile** in the trade loop. You start with the armour and cargo you set off with; crates break with damage, as in Mission 1.

## What's built
| Part | Details |
|---|---|
| Track (≈ 1.7 km) | White salt flats (low salt walls; the invisible collision wall is still 8 m) → dune pass (sand walls and dunes) → corporate causeway (concrete barriers, neon posts) → the Static Mile gate (neon towers) |
| Water tanker | Brass Covenant tanker, 300 health, 19 m/s. **Waits for you:** more than 45 m between you and it (either way) and it slows to 7–9 m/s, with a HUD warning |
| Siphon raiders | Come from behind, latch onto the tanker's side and drain 7 health/s each (hose and magenta marker). A hit of 8+ (any ram, or the steam blast) knocks one off; it falls back for 2.5 s, then tries again. 70 health, the gun does 60%, rams ×2 |
| Raider bikes | 3 bikes waiting up the road; released at 22% of the way. Same behaviour as in Mission 1 |
| Waves | By how far the tanker has come: 8% one siphon · 22% bikes · 32% / 50% / 66% / 82% two siphons each (a pair splits left and right) |
| HUD | Distance bar (tanker, siphons; magenta = latched), **tanker health bar**, warnings ("SIPHON ON THE TANKER – RAM IT OFF!", "THE TANKER IS WAITING – CATCH UP!") |
| Win / lose | Win: the tanker reaches Static Mile. Lose: the tanker is destroyed, or your car is wrecked. Restart = whole mission |
| Stars | Tanker health on arrival: ★ arrives · ★★ above 50% · ★★★ above 80% |
| Rewards | Scrap: bike 5, siphon 12. Covenant fee: 40 XMR + 60 × the tanker's health share (placeholder) |

Also changed for all missions: the auto-gun now only locks onto targets it can actually hit (not ones behind the tanker or another obstacle).

## Balance (autopilot, 8 seeds)
- **Escorting and ramming siphons off:** 8 wins, mostly ★★ (tanker 72–80% on arrival), one ★★★; the car finishes with 56–79 armour.
- **Gun and steam only, no ramming:** the tanker is lost every time (the gun wrecks 1–4 siphons). Ramming is the intended answer.

## Autopilot test
```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s tools/tanker_test.gd
```
`SEED=3` for another seed; `NO_RAM=1` for a bot that never rams.
