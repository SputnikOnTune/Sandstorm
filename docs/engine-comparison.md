# Engine Comparison

_Written 2026-12-03. Licence terms change. Check each engine's current terms before committing._

## What this game needs
From `docs/gdd.md`:
- **3D, low-poly**, so we don't need top-end rendering.
- **Mobile (touch) first**: good Android/iOS export and steady frame rates on mid-range phones.
- **Arcade vehicle handling**: forgiving and tunable. Most arcade games use a custom raycast car rather than a realistic physics vehicle, so engine physics matters less than easy tuning.
- **Small team, built largely with Claude Code**: text-based project files (scenes, scripts, configs) that can be read, diffed and edited in git.
- **Small-weeks MVP**: fast iteration, and a short path from code change to playing it on a phone.

## Candidates

| | **Godot 4** | **Unity 6** | **Unreal 5** | **Web (Three.js / Babylon.js)** |
|---|---|---|---|---|
| Cost / licence | Free, MIT, no royalties | Free tier up to a revenue cap, paid plans above it | Free, royalty above a revenue threshold | Free, open source |
| Mobile export | Good. Small builds | Best-in-class. Mature tooling | Possible but heavy. Large builds | Runs in the phone browser. App stores via a wrapper (e.g. Capacitor) |
| Low-poly 3D look | Easily enough | Easily enough | Overkill | Enough |
| Arcade car | Build a raycast car (a few hundred lines) | Many ready-made controllers and assets | Chaos Vehicles is sim-leaning and needs heavy tuning | Build it yourself with a physics lib (e.g. Rapier) |
| Files in git / Claude Code | **Excellent**: scenes (`.tscn`) and scripts are plain text | OK: YAML scenes are verbose and merge badly | **Poor**: Blueprints and maps are binary | **Excellent**: everything is code |
| Language | GDScript (or C#) | C# | C++ / Blueprints | TypeScript / JavaScript |
| Editor | Lightweight, fast start | Heavier, slower iteration | Heavy and needs a strong PC | No editor; levels are made in code or Blender |
| Asset store / ecosystem | Smaller, growing | Largest | Large, mostly high-end | npm plus general 3D assets |
| Risk | Fewer mobile-specific plugins (ads, IAP need add-ons) | Past pricing controversies | Wrong fit for small mobile low-poly | Mobile browser performance limits. Most DIY |

## Recommendation
**Godot 4**, MVP.
- Its text-based scenes and scripts fit a Claude Code workflow best. Most of the game can be written and reviewed as diffs.
- MIT licence: no revenue caps or royalties.
- Low-poly plus mobile is well within its strengths.
- The arcade raycast car is small to build, and we'd want custom handling anyway.

**Runner-up: Unity 6.** Choose it if mobile polish (ads, IAP, store tooling) or ready-made vehicle assets matter more than a text-friendly workflow.

**Not recommended:** Unreal 5 (too heavy for this scope, and binary assets). Plain web is attractive for instant phone playtests, but needs the most custom work.

## Suggested next step
A **1-week prototype (spike)** in the chosen engine, before building Mission 1:
1. Raycast arcade car with touch controls (steer, gas/brake, boost).
2. Third-person chase camera.
3. Auto-aim gun hitting a dummy target ahead.
4. Export to a phone and check the frame rate and feel.

If the spike feels bad, switch to the runner-up while it's still cheap.
