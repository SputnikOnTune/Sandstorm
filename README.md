# Sandstorm

Post-apocalyptic 3D arcade vehicle-combat game (Mad Max meets steampunk and cyberpunk), built with **Godot 4**.

- Game design: [`docs/gdd.md`](docs/gdd.md)
- Art style: [`docs/art-style.md`](docs/art-style.md)
- Lore, factions and towns: [`docs/lore.md`](docs/lore.md)
- Engine comparison: [`docs/engine-comparison.md`](docs/engine-comparison.md)
- Current prototype and how to run it: [`docs/prototype.md`](docs/prototype.md)
- Mission 1 build notes and balance values: [`docs/mission1.md`](docs/mission1.md)
- Mission 2 (water tanker) build notes: [`docs/mission2.md`](docs/mission2.md)
- Mission 3 (sandstorm) build notes: [`docs/mission3.md`](docs/mission3.md)
- Heat (harder laps, built) and the next-road proposal "Breaking Gearjaw": [`docs/endgame.md`](docs/endgame.md)
- Mission 4 "Breaking Gearjaw" (side road from Cinder Cross, boss Old Mother): [`docs/gearjaw.md`](docs/gearjaw.md)
- Zone 2 (open map, the Spillway, Holdfast Dam, the Slag Run, Rustcradle, the Glass Road, Lumen Vault, Chrome Scar, the Boilerback, zone 2 Heat): [`docs/zone2.md`](docs/zone2.md)
- Sound and music (CC0, where each file comes from): [`audio/SOURCES.md`](audio/SOURCES.md), mix in `scripts/sfx.gd`
- Android APK builds (GitHub Actions, prereleases, signing): [`docs/android-build.md`](docs/android-build.md)
- **To do:** set up the Android signing key so updates install: [`docs/signing-key-setup.md`](docs/signing-key-setup.md)

## Quick start
Open `project.godot` in Godot 4.4 and press F5. The start menu has 3 save slots: *New game* in an empty slot starts in Cinder Cross, *Play* loads a slot, *Continue* picks up the slot you played last. Upgrades are in each town's *Workshop* tab.

The mission autopilots take `UPGRADES=max` to test with a fully upgraded car.

Tests (headless):
```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s tools/smoke_test.gd     # driving, touch joystick, weapons
godot --headless --path . -s tools/trade_test.gd                    # trading and saved progress
godot --headless --path . -s tools/boilerback_test.gd               # the Boilerback deal in Rustcradle's workshop
godot --headless --path . -s tools/save_slots_test.gd               # save slots and the start menu
godot --headless --path . -s tools/town_test.gd                     # town screen buttons (armour bar, cargo racks, special weapons)
godot --headless --path . --fixed-fps 60 -s tools/mission_test.gd   # Mission 1 autopilot
godot --headless --path . --fixed-fps 60 -s tools/tanker_test.gd    # Mission 2 autopilot
godot --headless --path . --fixed-fps 60 -s tools/storm_test.gd     # Mission 3 autopilot
godot --headless --path . --fixed-fps 60 -s tools/gearjaw_test.gd   # Mission 4 autopilot (UPGRADES=max SPECIAL=rockets)
godot --headless --path . --fixed-fps 60 -s tools/spillway_test.gd  # Zone 2: the Spillway autopilot (UPGRADES=max by default)
godot --headless --path . --fixed-fps 60 -s tools/slag_run_test.gd  # Zone 2: the Slag Run autopilot (UPGRADES=max by default)
godot --headless --path . --fixed-fps 60 -s tools/glass_road_test.gd  # Zone 2: the Glass Road autopilot (UPGRADES=max by default)
godot --headless --path . --fixed-fps 60 -s tools/chrome_scar_test.gd  # Zone 2: Chrome Scar autopilot (UPGRADES=max by default, GUN=<n>)
# The zone 2 autopilots take CAR=boilerback (with UPGRADES=start: the Boilerback as Gristle hands it over)
# and HEAT=<n> for zone 2 Heat 0-3
```
