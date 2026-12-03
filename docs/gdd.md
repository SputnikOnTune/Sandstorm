# Wasteland – Game Design Document

_Last updated: 2026-12-03 (planning chat handoff)_

## Vision
A 3D post-apocalyptic **arcade vehicle-combat** game. The setting is Mad Max mixed with steampunk (brass, steam, hand-built machines) and cyberpunk (neon, implants, drones, corporate ruins). Players pay with **XMR**, a fictional in-game currency styled after Monero (no real cryptocurrency).

Engine: **not decided yet**. Keep the design engine-agnostic. Mobile (touch) is a likely target.

## Decisions so far

| Topic | Decision |
|---|---|
| Dimension | 3D |
| Main activity | Vehicle combat; the car is the player's character |
| Camera | Third-person, behind the vehicle |
| Feel | Arcade: fast, forgiving, racing-game handling |
| Players | Single-player to start (multiplayer: Later) |
| Aiming | Main gun auto-aims at the nearest enemy ahead |
| Special weapon | One button with a cooldown (e.g. steam blast, neon EMP, harpoon spikes) |
| Skill moves | Ramming and boost |
| Structure | Missions on fixed tracks (no open world in the MVP) |
| Tracks | Real racing tracks with free steering (not lane-based runners) |
| On-foot / leaving the car | Later |
| Currency | XMR, fictional and in-game only |

## Core Loop (MVP)
Drive out → fight raiders and collect scrap → return to town → sell for XMR → upgrade the vehicle → unlock more dangerous areas.

## Player & Controls (touch)
- Left thumb: steering.
- Right thumb: gas/brake, boost, special-weapon button.
- Shooting is automatic, with no aiming needed.
- Touch targets at least 48 px.

## World Structure
- MVP: **one desert zone** with a hub town plus several mission tracks.
- Starting factions: Rustborn (scrap-gang nomads), Brass Covenant (steam-engineering guild, controls water), Neon Remnant (ex-corporate survivors), Ghost Drones (autonomous machines).

## Missions
MVP mission types:
1. **Chase a raider convoy** ← build first
2. **Escape the sandstorm**
3. **Protect a water tanker**

Rejected: "fuel running out" missions. Do not propose them again.

### Mission 1 – "Chase the Rustborn Convoy" (draft)
- **Story:** the Rustborn stole a water pump from the Brass Covenant. Catch the convoy before it reaches the fortress.
- **Length:** about 3–4 minutes.
- **Flow:**
  1. The convoy starts with a head start; a distance bar shows the gap to the fortress.
  2. 3–4 raider bikes drop back as escorts. The auto-gun handles them, or the player rams them.
  3. The trucks drop obstacles: wrecks, spike traps, oil slicks.
  4. The convoy is 2 escort trucks plus the cargo truck at the front. Wreck them one after another.
  5. Stop the cargo truck before the fortress gate = win. If it reaches the gate = lose, retry.
- **Track:** canyon → dry riverbed → ruined highway, with shortcuts for skilled drivers.
- **Rewards:** scrap per destroyed vehicle, an XMR bonus for a fast finish, 1–3 stars.

## Economy (to be detailed)
- Sources: scrap from destroyed vehicles, mission rewards, time bonuses.
- Sinks: vehicle upgrades, repairs, special weapons.

## Progression (to be detailed)
Vehicle upgrades (armour, engine, gun, special weapon) unlock harder missions.

## Out of Scope (MVP)
- Multiplayer (Later)
- Leaving the vehicle / on-foot looting (Later)
- Manual-aim mode (Later)
- Open world
- Convoy trading routes (Dream)
- Real cryptocurrency payments

## Open Questions
1. Mission 1: on a loss, restart the whole mission or continue from a checkpoint?
2. Mission 1: do the trucks fight back (turrets, harpoons), or only drop obstacles?
3. Mission 1: what earns the stars – time, damage taken, or escorts destroyed?
4. Art style: low-poly (suggested), stylised, or realistic?
5. Engine choice.
