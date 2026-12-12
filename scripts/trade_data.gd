class_name TradeData
extends RefCounted
## Towns, trade goods and roads (see docs/lore.md and docs/gdd.md).
## Prices: 50% of the base price where a good is made, 200% where it's
## wanted, 100% elsewhere. Values are first numbers to tune in playtests.

const GOODS := {
	"jerky": {
		"name": "Cactus jerky", "base": 20,
		"desc": "Food crate.", "flavour": "Chewy, salty, and probably cactus.",
	},
	"water": {
		"name": "Water", "base": 30,
		"desc": "Guild-sealed water barrel.", "flavour": "Stamped with a brass valve: tamper and the Covenant will know.",
	},
	"glowchips": {
		"name": "Glowchips", "base": 50,
		"desc": "Reflashed circuit boards.", "flavour": "Still faintly warm, still faintly humming a corporate jingle.",
	},
	# Zone 2 (docs/zone2.md): worth about twice as much as the zone 1 goods.
	"valves": {
		"name": "Steam valves", "base": 50, "zone": 2,
		"desc": "Guild-cast brass valves.", "flavour": "Each one stamped with Holdfast's dam sigil.",
	},
	"plate": {
		"name": "Scrap plate", "base": 60, "zone": 2,
		"desc": "Hammered armour plate.", "flavour": "Beaten flat from wrecks; you can still see the old paint.",
	},
	"coolant": {
		"name": "Coolant", "base": 70, "zone": 2,
		"desc": "Sealed coolant canisters.", "flavour": "Glows blue. Don't drink it, whatever anyone tells you.",
	},
}

## XMR per point of scrap from wrecked vehicles (same in every town).
const SCRAP_PRICE := 1
## XMR per point of armour repaired.
const REPAIR_PRICE := 0.5

## Holding this trophy (Old Mother's skull) makes you the towns' saviour: each
## arrival in a town leaves one free crate of its product for you (the tribute).
const SAVIOUR_TROPHY := "old_mother"

const TOWNS := {
	"cinder_cross": {
		"name": "Cinder Cross", "faction": "Neutral crossroads market",
		"makes": "jerky", "wants": "glowchips",
		"trader": "Ma Tallow", "trader_title": "Jerky trader",
		"lines": [
			"Chips, love. Bring me chips and I'll light this whole crossing up.",
			"Jerky's fresh. Well. Fresh-ish.",
		],
		"tribute": "No road fees since Hinge fell, love. One crate's on the house for the Gearbreaker.",
		"color": Color("6b4a2f"), "accent": Color("b5a642"),
	},
	"sump_city": {
		"name": "Sump City", "faction": "Brass Covenant pump town",
		"makes": "water", "wants": "jerky",
		"trader": "Clerk Ordway", "trader_title": "Guild quartermaster",
		"lines": [
			"Water at guild rate. Food at a premium. The pump crews must eat.",
			"By valve and gauge, state your business.",
		],
		"tribute": "The pumps run without raids now. The guild logs one barrel as \"debt of honour\".",
		"color": Color("4a4426"), "accent": Color("b87333"),
	},
	"static_mile": {
		"name": "Static Mile", "faction": "Neon Remnant enclave",
		"makes": "glowchips", "wants": "water",
		"trader": "Vex-9", "trader_title": "Chip broker",
		"lines": [
			"Liquid assets, finally. I can offer a very competitive chip rate.",
			"Welcome to Static Mile. Please enjoy our complimentary neon.",
		],
		"tribute": "Our water arrives on time now. Please accept this complimentary loyalty allocation.",
		"color": Color("2a2233"), "accent": Color("ff2e88"),
	},
	# --- Zone 2 (docs/zone2.md): reached through the Sunrise Gate, travelled by the map.
	"holdfast_dam": {
		"name": "Holdfast Dam", "faction": "Brass Covenant mother house", "zone": 2,
		"makes": "valves", "wants": "plate",
		"trader": "Warden Pell", "trader_title": "Sluice warden",
		"lines": [
			"Holdfast stands because the water stays behind it. Mostly.",
			"Valves at guild rate. Plate we pay for gladly: the dam is cracking.",
		],
		"favour": "You blew the old weir and the reservoir is filling again. The Covenant will not forget it.",
		"tribute": "The reservoir is full because of you. By valve and gauge, the guild pays its debts.",
		"color": Color("3b4246"), "accent": Color("c9a24a"),
	},
	"rustcradle": {
		"name": "Rustcradle", "faction": "Free Rustborn clans", "zone": 2,
		"makes": "plate", "wants": "coolant",
		"trader": "Gristle", "trader_title": "Clan mechanic",
		"lines": [
			"Never throw a bolt away. Everything's a car, if you wait long enough.",
			"Plate's cheap here: we've got a whole field of wrecks to beat flat.",
			"Your old girl's got good bones. See all three towns out here, then come back. I'll show you something meaner.",
		],
		## Once you drive the Boilerback (replaces "lines").
		"lines_boilerback": [
			"Never throw a bolt away. Everything's a car, if you wait long enough.",
			"How's she biting? Bring her back when the blades go dull.",
			"That boiler kept Old Mother rolling for forty years. Don't let it go cold.",
		],
		"favour": "You beat the Smelter on the Slag Run. The clans don't bow to anyone, but they'll make room for you.",
		## The favour line when you first arrive by another road than the Slag Run.
		"favour_by_road": {
			"chrome_scar": "You cracked the Remnant's strongbox and brought the coolant here. The clans don't bow to anyone, but they'll make room for you.",
		},
		"tribute": "Clan rule: whoever beats the champion eats with the clans. And takes a plate home.",
		"color": Color("4a3226"), "accent": Color("d8862a"),
	},
	"lumen_vault": {
		"name": "Lumen Vault", "faction": "Neon Remnant data bunker", "zone": 2,
		"makes": "coolant", "wants": "valves",
		"trader": "Liaison Oriel", "trader_title": "Board liaison (holo)",
		"lines": [
			"The board is in session. The board is always in session.",
			"Coolant at our standard rate. Valves are, regrettably, a strategic priority.",
			"Please do not touch the door. The door is load-bearing, legally speaking.",
		],
		"favour": "You crossed the Glass Road and the relay net went quiet for a while. The board has voted: you are a preferred partner.",
		"tribute": "Your partner allocation is ready: one canister, compliments of the board. Please sign nothing.",
		"color": Color("232a33"), "accent": Color("33f0ff"),
	},
}

## The fixed loop: each town's road leads to the next town. A road with no
## scene isn't built yet (the town screen offers a prototype skip).
const ROADS := {
	"cinder_cross": {"to": "sump_city", "name": "Mission 1: Chase the Rustborn Convoy", "scene": "res://scenes/mission1.tscn"},
	"sump_city": {"to": "static_mile", "name": "Mission 2: Protect the Water Tanker", "scene": "res://scenes/mission_tanker.tscn"},
	"static_mile": {"to": "cinder_cross", "name": "Mission 3: Escape the Sandstorm", "scene": "res://scenes/mission_storm.tscn"},
}

const START_TOWN := "cinder_cross"

## Extra roads off the loop (docs/gearjaw.md). Keyed by road id. "from": the towns
## it starts in; "to": where you arrive ("" = back in the town you set off from);
## "min_heat": unlocked once Heat is at least this (after the first lap).
## Gearjaw can be driven from every zone 1 town (decided 2026-12-06).
const SIDE_ROADS := {
	"gearjaw": {
		"from": ["cinder_cross", "sump_city", "static_mile"], "to": "", "min_heat": 1,
		"name": "Mission 4: Breaking Gearjaw", "scene": "res://scenes/mission_gearjaw.tscn",
	},
}
## Zone 2 map (docs/zone2.md). Pins: "pos" is 0..1 on the map screen. A pin is a
## town you can arrive in if it's in TOWNS; the others are drawn but not built yet.
const ENTRY_NODE := "sunrise_gate"
const MAP_NODES := {
	"sunrise_gate": {"name": "Sunrise Gate", "pos": Vector2(0.12, 0.22)},
	"holdfast_dam": {"name": "Holdfast Dam", "pos": Vector2(0.58, 0.2)},
	"rustcradle": {"name": "Rustcradle", "pos": Vector2(0.3, 0.8)},
	"lumen_vault": {"name": "Lumen Vault", "pos": Vector2(0.86, 0.78)},
}
## Roads between the pins. Drivable both ways unless "one_way" (from -> to only).
## A road with no scene isn't built yet; "built_one_way": only from -> to is built
## so far (the way back is drawn, but not drivable yet). "back": the return
## road's own mission (name, scene, tests, desc), driven to -> from.
const MAP_ROADS := {
	"spillway": {
		"from": "sunrise_gate", "to": "holdfast_dam", "one_way": true,
		"name": "The Spillway", "scene": "res://scenes/mission_spillway.tscn", "tests": "Engine",
		"desc": "Blow the old weir that starves Holdfast's reservoir, then race the flood down the dry riverbed to the dam.",
	},
	"glass_road": {
		"from": "holdfast_dam", "to": "lumen_vault",
		"name": "The Glass Road", "scene": "res://scenes/mission_glass_road.tscn", "tests": "Special weapon",
		"desc": "A fused-sand plain marked \"company property\". Relay pylons launch wasp swarms that circle you where the gun can't reach; glass sheets take the grip away.",
		"back": {
			"name": "The Lockdown", "scene": "res://scenes/mission_glass_road_back.tscn", "tests": "Special weapon",
			"desc": "Lumen Vault back to Holdfast across the glass. As you leave, the relay net locks down: a pulse sweeps up the road behind you and wakes every pylon it passes. Stay ahead of it; if it catches you, the net zaps you.",
		},
	},
	"chrome_scar": {
		"from": "lumen_vault", "to": "rustcradle",
		"name": "Chrome Scar", "scene": "res://scenes/mission_chrome_scar.tscn", "tests": "Auto-gun",
		"desc": "Rob the Remnant's Strongbox on the old corporate road: shoot off its four chrome locks before it reaches the checkpoint. Sentinels shoot back; the hull bites if you hug it.",
		"back": {
			"name": "The Custody Run", "scene": "res://scenes/mission_chrome_scar_back.tscn", "tests": "Auto-gun",
			"desc": "Rustcradle back to Lumen Vault. The board hires the driver who robbed it: pick up the Remnant's hauler at the checkpoint and see it home. Clan cutters torch its hull: shoot them or ram them off.",
		},
	},
	"slag_run": {
		"from": "holdfast_dam", "to": "rustcradle",
		"name": "The Slag Run", "scene": "res://scenes/mission_slag_run.tscn", "tests": "Armour",
		"desc": "A clan duel: beat the Smelter, Rustcradle's champion war rig, through the old foundry's slag field. Pools, geysers and poured slag burn; the rig rams.",
		"back": {
			"name": "The Smelter's Grudge", "scene": "res://scenes/mission_slag_run_back.tscn", "tests": "Armour",
			"desc": "Rustcradle back to Holdfast, through the foundry and the slag field. The Smelter wants its rematch: it starts behind you, hunts you down and lobs slag onto your line. Stay ahead to the dam.",
		},
	},
}

## What the Gearjaw readiness check looks for: [upgrade id, recommended level, what it's for].
const GEARJAW_CHECKS := [
	["armour", 3, "Armour (the Killing Floor)"],
	["engine", 2, "Engine (the Furnace Gate)"],
	["gun", 3, "Auto-gun (Old Mother)"],
	["steam", 2, "Special weapon (Old Mother)"],
]

## Vehicle upgrades, bought in the town workshop (docs/gdd.md, Progression).
## "prices": XMR for level 1, 2, 3…; "levels": what each level adds (shown in the shop).
const UPGRADES := {
	"armour": {
		"name": "Armour plating", "desc": "+20 max armour per level. Fewer crates break.",
		"prices": [150, 350, 700],
		"boilerback_prices": [400, 800, 1500],   # levels 4-6, on the Boilerback only
	},
	"engine": {
		"name": "Engine", "desc": "+2 m/s top speed, nitro refills 25% faster per level.",
		"prices": [150, 350, 700],
		"boilerback_prices": [400, 800, 1500],   # levels 4-6, on the Boilerback only
	},
	"gun": {
		"name": "Auto-gun", "desc": "+20% damage per level.",
		"prices": [150, 350, 700],
		"boilerback_prices": [400, 800, 1500],   # levels 4-6, on the Boilerback only
	},
	"steam": {
		"name": "Special weapon", "desc": "Cooldown -12%, bigger blast per level.",
		"prices": [150, 350, 700],
		"boilerback_prices": [400, 800, 1500],   # levels 4-6, on the Boilerback only
	},
	"racks": {
		"name": "Cargo racks", "desc": "+1 crate slot each, up to 10 crates.",
		"prices": [100, 100, 100, 100, 100, 100],   # fixed price per extra crate (4 + 6 = 10)
	},
	# The Boilerback's own lines (docs/zone2.md, "The Boilerback"). "car": only on that car.
	"spikes": {
		"name": "Spikes", "car": "boilerback",
		"desc": "Ram plough · hub blades cut what's beside you · spiked plough.",
		"prices": [0, 600, 1000],   # level 1 comes with the car
	},
	"boiler": {
		"name": "Boiler", "car": "boilerback",
		"desc": "Nitro lasts 20% longer per level.",
		"prices": [250, 500, 900],
	},
}

## The Boilerback (docs/zone2.md): Gristle builds it at Rustcradle from your old
## car, once you've been to all three zone 2 towns (their favours done).
const BOILERBACK := {
	"name": "The Boilerback", "town": "rustcradle", "xmr": 1200,
	"crates": {"plate": 4, "coolant": 2},
	## The four old lines start at this level (the old car's maxed parts go in).
	"start_level": 3,
	"desc": "Your old car's parts and Old Mother's boiler in a meaner frame: it starts with the maxed car's stats and takes 3 more levels of every upgrade, plus Spikes (level 1 fitted) and the Boiler. The cargo racks don't fit the new frame: back to 4 crates.",
	"line": "Your old girl's got good bones. I'll put 'em in something meaner.",
	"done_line": "There she is. Mind the plough: she bites.",
}
## Zone 2 towns: all of them visited (favour done) before the Boilerback deal.
const ZONE2_TOWNS := ["holdfast_dam", "lumen_vault", "rustcradle"]

## Heat (docs/gdd.md, Heat): every finished lap of the loop (arriving back in
## Cinder Cross) raises it by one, up to 3. Index = heat level. "health" and
## "damage" multiply enemy health and the damage enemies do to the car;
## "reward" multiplies scrap and the XMR bonus. Extra enemies are per mission.
const MAX_HEAT := 3
const HEAT := [
	{"health": 1.0, "damage": 1.0, "reward": 1.0, "name": "Calm", "desc": "The roads are as usual."},
	{"health": 1.2, "damage": 1.1, "reward": 1.25, "name": "Noticed", "desc": "The Rustborn know your car."},
	{"health": 1.4, "damage": 1.2, "reward": 1.5, "name": "Wanted", "desc": "There's a price on your wheels."},
	{"health": 1.6, "damage": 1.3, "reward": 1.75, "name": "Marked", "desc": "Every raider wants your hood ornament."},
]

## Zone 2 Heat (docs/zone2.md, "Zone 2 Heat"): +1 each time the Boilerback has
## been to all three zone 2 towns (a round), up to 3. Separate from zone 1's Heat.
## "health" / "damage" / "reward" as in HEAT; "pace" is a step per road: the
## flood, the Smelter and the Strongbox get faster, the wasp swarms bigger.
const ZONE2_HEAT := [
	{"health": 1.0, "damage": 1.0, "reward": 1.0, "pace": 0, "name": "New in town", "desc": "The roads are as they were."},
	{"health": 1.15, "damage": 1.15, "reward": 1.25, "pace": 1, "name": "Talked about", "desc": "Three factions have heard of the Boilerback."},
	{"health": 1.3, "damage": 1.3, "reward": 1.5, "pace": 2, "name": "Rival", "desc": "The Covenant, the Remnant and the clans all want to beat you."},
	{"health": 1.45, "damage": 1.45, "reward": 1.75, "pace": 3, "name": "Legend", "desc": "Every road out here is out to prove something."},
]
## Per pace step: flood wave m/s, the Smelter's m/s, the Strongbox's m/s, wasps per swarm.
const PACE_FLOOD := 2.5
const PACE_RIG := 1.5
const PACE_BOX := 1.0
const PACE_SWARM := 2
## Extra bikes per Spillway wave, per pace step.
const PACE_BIKES := 1

## Special weapons: one is equipped at a time (the special button fires it).
## The steam blast comes with the car; the rocket launcher is bought once.
const SPECIALS := {
	"steam": {
		"name": "Steam blast", "price": 0,
		"desc": "Blasts everything around you.",
		"flavour": "Boiler pressure, released all at once.",
	},
	"rockets": {
		"name": "Rocket launcher", "price": 500,
		"desc": "Homing rocket, full damage vs armour.",
		"flavour": "Rustborn-made, Covenant-fused. Mostly reliable.",
	},
}
const ROCKET_SPLASH_PER_LEVEL := 1.0

## Per-level effects (used by GameState.apply_upgrades).
const ARMOUR_PER_LEVEL := 20.0
const ENGINE_SPEED_PER_LEVEL := 0.067     ## +6.7% acceleration ≈ +2 m/s top speed.
const ENGINE_REGEN_PER_LEVEL := 0.25
const GUN_DAMAGE_PER_LEVEL := 0.2
const STEAM_COOLDOWN_PER_LEVEL := 0.12
const STEAM_RADIUS_PER_LEVEL := 2.0
## Special weapon levels 4-6 (Boilerback) count half: cooldown, blast radius and
## rocket splash would get out of hand at full steps.
const SPECIAL_LATE_LEVEL_FACTOR := 0.5
## Spikes: ram damage multiplier and self-damage multiplier per level (index = level).
const SPIKE_RAM_DAMAGE := [1.0, 1.5, 1.5, 2.0]
const SPIKE_RAM_SELF := [1.0, 0.5, 0.5, 0.5]
const SPIKE_RAM_MIN_SPEED := 5.0
## Hub blades (spikes level 2+): damage to an enemy right beside you, once per enemy per HUB_INTERVAL.
const HUB_DAMAGE := 20.0
const HUB_INTERVAL := 0.5
## Boiler: nitro lasts this much longer per level.
const BOILER_PER_LEVEL := 0.2


static func price(town_id: String, good_id: String) -> int:
	var base: int = GOODS[good_id]["base"]
	var town: Dictionary = TOWNS[town_id]
	if town["makes"] == good_id:
		return int(round(base * 0.5))
	if town["wants"] == good_id:
		return base * 2
	return base


## "CHEAP" where it's made, "WANTED" where it's wanted, "" elsewhere.
static func price_tag(town_id: String, good_id: String) -> String:
	var town: Dictionary = TOWNS[town_id]
	if town["makes"] == good_id:
		return "CHEAP"
	if town["wants"] == good_id:
		return "WANTED"
	return ""


static func town_name(town_id: String) -> String:
	if TOWNS.has(town_id):
		return TOWNS[town_id]["name"]
	return MAP_NODES[town_id]["name"]


## 1 for the starting zone, 2 past the Sunrise Gate.
static func zone_of(town_id: String) -> int:
	return int(TOWNS[town_id].get("zone", 1)) if TOWNS.has(town_id) else 2


static func good_zone(good_id: String) -> int:
	return int(GOODS[good_id].get("zone", 1))


## Map roads that can be driven from a pin (ids), built or not.
static func map_roads_from(node: String) -> Array[String]:
	var ids: Array[String] = []
	for id in MAP_ROADS:
		var r: Dictionary = MAP_ROADS[id]
		if r["from"] == node or (r["to"] == node and not r.get("one_way", false)):
			ids.append(id)
	return ids


## The far end of a map road, driven from `node`.
static func map_road_end(id: String, node: String) -> String:
	var r: Dictionary = MAP_ROADS[id]
	return r["to"] if r["from"] == node else r["from"]


## Built: it has a mission in this direction, and it leads to a town that exists.
## Driven to -> from, a road needs its own "back" mission (or none of
## "one_way" / "built_one_way": then the same mission runs both ways).
static func map_road_built(id: String, node: String) -> bool:
	var r: Dictionary = MAP_ROADS[id]
	if r["from"] != node:
		if r.get("one_way", false):
			return false
		if r.has("back"):
			return String(r["back"].get("scene", "")) != "" and TOWNS.has(r["from"])
		if r.get("built_one_way", false):
			return false
	return r["scene"] != "" and TOWNS.has(map_road_end(id, node))


## The road as driven from `node`: name, scene, tests, desc. Driven to -> from,
## its "back" entry replaces them, if it has one (the return road's own mission).
static func map_road_info(id: String, node: String) -> Dictionary:
	var r: Dictionary = MAP_ROADS[id]
	if r["from"] == node or not r.has("back"):
		return r
	var info := r.duplicate()
	info.merge(r["back"], true)
	info.erase("back")
	return info


## Best stars are kept per direction: "slag_run" one way, "slag_run_back" the other.
static func map_road_key(id: String, node: String) -> String:
	return id if MAP_ROADS[id]["from"] == node else id + "_back"
