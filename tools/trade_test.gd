extends SceneTree
## Headless test of trading and saved progress (GameState + TradeData):
##   godot --headless --path . -s tools/trade_test.gd
## Uses the real save file location, then restores what was there.

var _failures: Array[String] = []
var _gs: Node


func _initialize() -> void:
	_gs = root.get_node("GameState")
	var backup := ""
	if FileAccess.file_exists(_gs.save_path()):
		backup = FileAccess.get_file_as_string(_gs.save_path())

	_gs.new_game()
	_check(_gs.town == "cinder_cross" and _gs.xmr == 100 and _gs.cargo_count() == 0, "new game starts in Cinder Cross with 100 XMR and no cargo")
	_check(TradeData.price("cinder_cross", "jerky") == 10, "jerky is cheap where it's made (10)")
	_check(TradeData.price("sump_city", "jerky") == 40, "jerky is wanted in Sump City (40)")
	_check(TradeData.price("static_mile", "jerky") == 20, "jerky is normal price elsewhere (20)")
	for i in 4:
		_gs.buy("jerky")
	_check(_gs.crates_of("jerky") == 4 and _gs.xmr == 60, "buy 4 jerky for 40 XMR (xmr=%d)" % _gs.xmr)
	_check(not _gs.buy("jerky"), "can't buy more than 4 crates")
	_check(_gs.current_road()["scene"] == "res://scenes/mission1.tscn", "the road from Cinder Cross is Mission 1")

	# Crate breaking works on a copy of the cargo.
	var load_copy: Dictionary = _gs.cargo.duplicate()
	var broken: Array[String] = _gs.break_crates(load_copy, 1)
	_check(broken.size() == 1 and int(load_copy["jerky"]) == 3 and _gs.crates_of("jerky") == 4, "breaking a crate changes only the mission's copy")

	_gs.keep_scrap(15)
	_check(_gs.scrap == 15 and _gs.town == "cinder_cross" and _gs.crates_of("jerky") == 4, "a lost road keeps its scrap (town and cargo unchanged)")
	_gs.scrap = 0
	_gs.complete_road({"scrap": 80, "xmr_bonus": 50, "stars": 2, "time": 75.0, "car_health": 40.0, "cargo": load_copy, "crates_lost": broken})
	_check(_gs.town == "sump_city", "winning Mission 1 arrives in Sump City")
	_check(_gs.crates_of("jerky") == 3 and _gs.scrap == 80 and _gs.xmr == 110, "arrival keeps 3 crates, adds scrap and the XMR bonus")
	_check(not _gs.last_arrival.is_empty(), "arrival summary is stored for the town screen")

	for i in 3:
		_gs.sell("jerky")
	_check(_gs.xmr == 230, "sell 3 jerky in Sump City for 120 (xmr=%d)" % _gs.xmr)
	_gs.sell_scrap()
	_check(_gs.xmr == 310 and _gs.scrap == 0, "sell 80 scrap for 80 XMR")
	_check(_gs.repair_cost() == 30, "repairing 60 armour costs 30 XMR")
	_gs.repair()
	_check(is_equal_approx(_gs.car_health, 100.0) and _gs.xmr == 280, "repair to full")

	_gs.buy("water")
	_check(_gs.current_road()["scene"] == "res://scenes/mission_tanker.tscn", "the road from Sump City is Mission 2 (the tanker)")
	_gs.skip_road()   # stands in for winning Mission 2
	_check(_gs.town == "static_mile", "the road from Sump City arrives in Static Mile")
	_check(_gs.current_road()["scene"] == "res://scenes/mission_storm.tscn", "the road from Static Mile is Mission 3 (the sandstorm)")
	_check(_gs.current_road()["to"] == "cinder_cross", "the loop closes: Static Mile leads back to Cinder Cross")
	_check(TradeData.price("static_mile", "water") == 60, "water is wanted in Static Mile (60)")

	# Heat: +1 for each finished lap (arriving back in Cinder Cross), up to 3.
	_check(_gs.heat == 0 and not _gs.last_arrival.get("heat_up", false), "no Heat during the first lap")
	_gs.skip_road()
	_check(_gs.heat == 1 and _gs.last_arrival.get("heat_up", false), "closing the loop raises Heat to 1")
	_check(is_equal_approx(_gs.heat_info()["health"], 1.2) and is_equal_approx(_gs.heat_info()["reward"], 1.25), "Heat 1: enemies +20% health, rewards +25%")
	for i in 4:
		_gs.town = "static_mile"
		_gs.skip_road()
	_check(_gs.heat == 3 and not _gs.last_arrival.get("heat_up", false), "Heat stops at 3")
	_gs.town = "static_mile"

	# Tribute: after breaking Gearjaw, each arrival leaves one free crate of the town's product.
	_check(not _gs.tribute_ready and not _gs.last_arrival.get("tribute", false), "no tribute before Gearjaw")
	var saved_cargo: Dictionary = _gs.cargo.duplicate()
	_gs.trophies.append(TradeData.SAVIOUR_TROPHY)
	_gs.skip_road()
	_check(_gs.tribute_ready and _gs.last_arrival.get("tribute", false) and _gs.tribute_good() == "jerky", "saviour arrives in Cinder Cross: a jerky crate waits")
	var jerky_before: int = _gs.crates_of("jerky")
	var xmr_tribute: int = _gs.xmr
	_check(_gs.take_tribute() and _gs.crates_of("jerky") == jerky_before + 1 and _gs.xmr == xmr_tribute, "take the tribute: one free crate")
	_check(not _gs.take_tribute(), "only one tribute crate per visit")
	_gs.town = "static_mile"
	_gs.skip_road()
	_gs.cargo = {"water": _gs.cargo_slots}
	_check(_gs.tribute_ready and not _gs.can_take_tribute(), "a full car can't take the tribute yet")
	_gs.cargo = {}
	_check(_gs.take_tribute(), "after making room, the tribute is still there")
	_gs.save_game()
	_gs.tribute_ready = true
	_gs.save_game()
	_gs.tribute_ready = false
	_gs.load_game()
	_check(_gs.tribute_ready, "an untaken tribute survives save / load")
	# Gearjaw can be driven from every zone 1 town and leads back there (decided 2026-12-06).
	var town_before: String = _gs.town
	for tid in ["cinder_cross", "sump_city", "static_mile"]:
		_gs.town = tid
		_check(_gs.side_roads_here() == ["gearjaw"], "Gearjaw starts in %s too" % tid)
		_gs.selected_road = "gearjaw"
		_check(_gs.current_road()["to"] == tid, "Gearjaw from %s leads back to %s" % [tid, tid])
		_gs.selected_road = ""
	_gs.town = town_before

	# Zone 2: through the Sunrise Gate, the Spillway to Holdfast Dam (docs/zone2.md).
	_check(TradeData.zone_of("holdfast_dam") == 2 and TradeData.zone_of("cinder_cross") == 1, "Holdfast Dam is in zone 2")
	_check(TradeData.price("holdfast_dam", "valves") == 25 and TradeData.price("holdfast_dam", "plate") == 120, "valves cheap in Holdfast (25), plate wanted (120)")
	_check(TradeData.map_roads_from("sunrise_gate") == ["spillway"], "from the Sunrise Gate: only the Spillway")
	_check(not TradeData.map_roads_from("holdfast_dam").has("spillway"), "the Spillway is one-way (no road back to zone 1 yet)")
	_check(TradeData.map_road_built("spillway", "sunrise_gate"), "the Spillway is built")
	_gs.town = "cinder_cross"
	_gs.cargo = {"glowchips": 2}
	_gs.select_map_road("spillway", TradeData.ENTRY_NODE)
	var spill: Dictionary = _gs.current_road()
	_check(spill["to"] == "holdfast_dam" and spill["scene"] == "res://scenes/mission_spillway.tscn" and spill["from_name"] == "Sunrise Gate", "the Spillway leads from the Sunrise Gate to Holdfast Dam")
	_gs.complete_road({"scrap": 10, "xmr_bonus": 0, "stars": 2, "time": 60.0, "car_health": 100.0, "cargo": {"glowchips": 2}})
	_check(_gs.town == "holdfast_dam" and _gs.zone() == 2 and _gs.favours.has("holdfast_dam"), "arrive in Holdfast Dam: zone 2, favour done")
	_check(_gs.last_arrival.get("favour", false) and _gs.last_arrival.get("tribute", false) and _gs.tribute_good() == "valves", "first arrival: favour line, and a valve crate waits as tribute")
	_check(int(_gs.best_stars.get("spillway", 0)) == 2 and _gs.map_origin == "" and _gs.selected_road == "", "best stars kept per map road; the road choice is cleared")
	_gs.save_game()
	_gs.favours.clear()
	_gs.load_game()
	_check(_gs.favours.has("holdfast_dam") and _gs.town == "holdfast_dam", "favours and the zone 2 town survive save / load")
	# The Slag Run, Holdfast Dam -> Rustcradle; back: the Smelter's Grudge.
	_check(TradeData.map_road_built("slag_run", "holdfast_dam") and TradeData.map_road_built("slag_run", "rustcradle"), "the Slag Run is built both ways")
	_check(TradeData.map_roads_from("rustcradle").has("slag_run"), "the way back starts in Rustcradle")
	_check(TradeData.map_road_info("slag_run", "rustcradle")["scene"] == "res://scenes/mission_slag_run_back.tscn" and TradeData.map_road_info("slag_run", "holdfast_dam")["scene"] == "res://scenes/mission_slag_run.tscn", "each direction has its own mission")
	_check(TradeData.map_road_key("slag_run", "rustcradle") == "slag_run_back" and TradeData.map_road_key("slag_run", "holdfast_dam") == "slag_run", "best stars are kept per direction")
	_check(TradeData.price("rustcradle", "plate") == 30 and TradeData.price("rustcradle", "coolant") == 140, "plate cheap in Rustcradle (30), coolant wanted (140)")
	_gs.select_map_road("slag_run", "holdfast_dam")
	var slag: Dictionary = _gs.current_road()
	_check(slag["to"] == "rustcradle" and slag["scene"] == "res://scenes/mission_slag_run.tscn", "the Slag Run leads to Rustcradle")
	_gs.complete_road({"scrap": 10, "xmr_bonus": 0, "stars": 1, "time": 70.0, "car_health": 100.0, "cargo": {}})
	_check(_gs.town == "rustcradle" and _gs.favours.has("rustcradle") and _gs.tribute_good() == "plate", "arrive in Rustcradle: favour done, a plate crate as tribute")
	# Back to Holdfast by the Smelter's Grudge, then on.
	_gs.select_map_road("slag_run", "rustcradle")
	var grudge: Dictionary = _gs.current_road()
	_check(grudge["to"] == "holdfast_dam" and grudge["name"] == "The Smelter's Grudge" and grudge["scene"] == "res://scenes/mission_slag_run_back.tscn", "from Rustcradle the Slag Run is the Smelter's Grudge, to Holdfast")
	_gs.complete_road({"scrap": 0, "xmr_bonus": 0, "stars": 3, "time": 60.0, "car_health": 100.0, "cargo": {}})
	_check(_gs.town == "holdfast_dam" and int(_gs.best_stars.get("slag_run_back", 0)) == 3 and int(_gs.best_stars.get("slag_run", 0)) == 1, "arrive in Holdfast; the return road keeps its own stars")
	_gs.town = "rustcradle"
	# The Glass Road, Holdfast Dam -> Lumen Vault, and back as the Lockdown.
	_check(TradeData.map_road_built("glass_road", "holdfast_dam") and TradeData.map_road_built("glass_road", "lumen_vault"), "the Glass Road is built both ways")
	_check(TradeData.price("lumen_vault", "coolant") == 35 and TradeData.price("lumen_vault", "valves") == 100, "coolant cheap in Lumen Vault (35), valves wanted (100)")
	_gs.town = "holdfast_dam"
	_gs.select_map_road("glass_road", "holdfast_dam")
	_check(_gs.current_road()["to"] == "lumen_vault" and _gs.current_road()["scene"] == "res://scenes/mission_glass_road.tscn", "the Glass Road leads to Lumen Vault")
	_gs.complete_road({"scrap": 10, "xmr_bonus": 0, "stars": 1, "time": 70.0, "car_health": 100.0, "cargo": {}})
	_check(_gs.town == "lumen_vault" and _gs.favours.has("lumen_vault") and _gs.tribute_good() == "coolant", "arrive in Lumen Vault: favour done, a coolant crate as tribute")
	_gs.select_map_road("glass_road", "lumen_vault")
	var lockdown: Dictionary = _gs.current_road()
	_check(lockdown["to"] == "holdfast_dam" and lockdown["name"] == "The Lockdown" and lockdown["scene"] == "res://scenes/mission_glass_road_back.tscn", "from Lumen Vault the Glass Road is the Lockdown, to Holdfast")
	_gs.complete_road({"scrap": 0, "xmr_bonus": 0, "stars": 2, "time": 60.0, "car_health": 100.0, "cargo": {}})
	_check(_gs.town == "holdfast_dam" and int(_gs.best_stars.get("glass_road_back", 0)) == 2 and int(_gs.best_stars.get("glass_road", 0)) == 1, "arrive in Holdfast; the Lockdown keeps its own stars")
	_gs.town = "lumen_vault"
	# Chrome Scar, Lumen Vault -> Rustcradle; arriving by it first, Rustcradle's
	# favour is the strongbox. Back the other way it's the Custody Run.
	_check(TradeData.map_road_built("chrome_scar", "lumen_vault") and TradeData.map_road_built("chrome_scar", "rustcradle"), "Chrome Scar is built both ways")
	_gs.favours.erase("rustcradle")
	_gs.select_map_road("chrome_scar", "lumen_vault")
	_check(_gs.current_road()["to"] == "rustcradle" and _gs.current_road()["scene"] == "res://scenes/mission_chrome_scar.tscn", "Chrome Scar leads to Rustcradle")
	_gs.complete_road({"scrap": 10, "xmr_bonus": 0, "stars": 2, "time": 66.0, "car_health": 100.0, "cargo": {"coolant": 2}})
	_check(_gs.town == "rustcradle" and _gs.last_arrival.get("favour", false) and _gs.last_arrival.get("road_id", "") == "chrome_scar" and int(_gs.best_stars.get("chrome_scar", 0)) == 2, "arrive in Rustcradle by Chrome Scar: its favour, road and stars")
	_check(TradeData.TOWNS["rustcradle"]["favour_by_road"].has("chrome_scar"), "Rustcradle has a favour line for the strongbox")
	_gs.select_map_road("chrome_scar", "rustcradle")
	var custody: Dictionary = _gs.current_road()
	_check(custody["to"] == "lumen_vault" and custody["name"] == "The Custody Run" and custody["scene"] == "res://scenes/mission_chrome_scar_back.tscn", "from Rustcradle Chrome Scar is the Custody Run, to Lumen Vault")
	_gs.complete_road({"scrap": 0, "xmr_bonus": 0, "stars": 3, "time": 90.0, "car_health": 100.0, "cargo": {}})
	_check(_gs.town == "lumen_vault" and int(_gs.best_stars.get("chrome_scar_back", 0)) == 3 and int(_gs.best_stars.get("chrome_scar", 0)) == 2, "arrive in Lumen Vault; the Custody Run keeps its own stars")
	_gs.town = "rustcradle"
	# The Boilerback: Gristle's recycling deal in Rustcradle once all three towns are visited.
	_check(_gs.boilerback_offered() and _gs.boilerback_unlocked(), "Rustcradle offers the Boilerback after all three towns")
	_check(not _gs.upgrade_available("spikes") and _gs.upgrade_max_level("armour") == 3 and _gs.upgrade_price("spikes") == -1, "old car: no spikes, armour tops out at 3")
	for id in ["armour", "engine", "gun", "steam", "racks"]:
		_gs.upgrades[id] = _gs.upgrade_max_level(id)
	_gs.cargo_slots = _gs.CARGO_SLOTS + 6
	_gs.xmr = 1000
	_gs.cargo = {"plate": 4, "coolant": 1, "valves": 3}
	_check(not _gs.can_take_boilerback() and _gs.boilerback_missing().size() == 2, "deal: short of XMR and a coolant crate (%s)" % [_gs.boilerback_missing()])
	_gs.xmr = 1500
	_gs.cargo["coolant"] = 2
	_check(_gs.take_boilerback(), "deal made")
	_check(_gs.is_boilerback() and _gs.xmr == 300 and _gs.cargo == {"valves": 3}, "deal: 1,200 XMR and the 6 crates are gone, the rest stays")
	_check(_gs.cargo_slots == 4 and _gs.upgrade_level("racks") == 0 and _gs.upgrade_level("spikes") == 1 and _gs.upgrade_level("armour") == 3, "Boilerback: 4 crates, spikes 1, old lines at 3")
	_check(_gs.max_health() == 160.0 and _gs.car_health == 160.0, "Boilerback: fresh armour 160")
	_check(_gs.upgrade_max_level("armour") == 6 and _gs.upgrade_price("armour") == 400 and _gs.upgrade_price("spikes") == 600 and _gs.upgrade_price("boiler") == 250 and _gs.upgrade_price("racks") == 100, "Boilerback prices: 400 / spikes 600 / boiler 250 / racks 100")
	_check(not _gs.boilerback_offered() and not _gs.take_boilerback(), "the deal is one-way and only once")
	_gs.xmr = 5000
	for i in 3:
		_gs.buy_upgrade("steam")
	_check(_gs.upgrade_level("steam") == 6 and is_equal_approx(_gs.special_power(), 4.5), "special levels 4-6 count half (power %.1f)" % _gs.special_power())
	_gs.save_game()
	_gs.car_model = "old"
	_gs.upgrades = {}
	_gs.load_game()
	_check(_gs.is_boilerback() and _gs.upgrade_level("steam") == 6 and _gs.upgrade_level("spikes") == 1, "the Boilerback and its levels survive save / load")
	_test_zone2_heat()
	var fresh := Node.new()
	fresh.set_script(_gs.get_script())
	fresh.new_game(false)
	_check(fresh.car_model == "old", "a new game starts in the old car")
	fresh.free()
	_gs.car_model = "old"
	_gs.upgrades = {}
	_gs.cargo_slots = _gs.CARGO_SLOTS
	_gs.car_health = _gs.max_health()
	_check(_gs.upgrade_max_level("armour") == 3 and not _gs.upgrade_available("boiler"), "back in the old car: zone 1 levels only")
	_gs.town = "rustcradle"
	_gs.prototype_back_to_zone1()
	_check(_gs.town == "cinder_cross" and not _gs.tribute_ready, "prototype: back to Cinder Cross from zone 2")
	_gs.favours.clear()
	_gs.best_stars.erase("chrome_scar")
	_gs.best_stars.erase("spillway")
	_gs.best_stars.erase("slag_run")
	_gs.best_stars.erase("glass_road")
	_gs.trophies.clear()
	_gs.tribute_ready = false
	_gs.cargo = saved_cargo
	_gs.town = "static_mile"

	# Upgrades.
	_gs.xmr = 2000
	_check(_gs.upgrade_price("armour") == 150, "armour level 1 costs 150")
	_check(_gs.buy_upgrade("armour") and _gs.xmr == 1850, "buy armour level 1")
	_check(is_equal_approx(_gs.max_health(), 120.0) and is_equal_approx(_gs.car_health, 120.0), "armour 1: max armour 120, new plates undamaged")
	_gs.buy_upgrade("armour")
	_gs.buy_upgrade("armour")
	_check(_gs.upgrade_price("armour") == -1 and not _gs.buy_upgrade("armour"), "armour stops at level 3")
	_check(_gs.repair_cost() == 0, "no repair needed after new plates")
	_check(_gs.upgrade_price("racks") == 100, "an extra crate slot costs 100")
	_check(_gs.buy_upgrade("racks") and _gs.cargo_slots == 5, "cargo racks 1: 5 crate slots")
	var racks_xmr: int = _gs.xmr
	for i in 5:
		_gs.buy_upgrade("racks")
	_check(_gs.cargo_slots == 10 and _gs.xmr == racks_xmr - 500, "six racks: 10 crate slots, 100 XMR each (got %d slots)" % _gs.cargo_slots)
	_check(_gs.upgrade_price("racks") == -1 and not _gs.buy_upgrade("racks"), "racks stop at 10 crates")
	_gs.xmr = 10
	_check(not _gs.buy_upgrade("engine"), "can't buy an upgrade without the XMR")
	# Special weapons: steam comes with the car, rockets are bought and swapped in.
	_check(_gs.equipped_special == "steam" and _gs.owns_special("steam") and not _gs.owns_special("rockets"), "new game: steam blast on the car, no rockets")
	_gs.xmr = 600
	_check(_gs.buy_special("rockets") and _gs.xmr == 100 and _gs.equipped_special == "rockets", "buy the rocket launcher (500): it goes on the car")
	_check(not _gs.buy_special("rockets"), "can't buy the rocket launcher twice")
	_check(_gs.equip_special("steam") and _gs.equipped_special == "steam", "swap back to the steam blast")
	_check(_gs.equip_special("rockets") and _gs.equipped_special == "rockets", "and to rockets again (no extra cost)")
	_gs.xmr = 1000
	_gs.save_game()

	# Save / load round trip.
	var xmr_before: int = _gs.xmr
	_gs.xmr = 0
	_gs.town = "cinder_cross"
	_check(_gs.load_game(), "save file loads")
	_check(_gs.xmr == xmr_before and _gs.town == "static_mile" and _gs.crates_of("water") == 1, "loading restores XMR, town and cargo")
	_check(_gs.upgrade_level("armour") == 3 and _gs.cargo_slots == 10 and is_equal_approx(_gs.max_health(), 160.0), "loading restores upgrades (armour 3, racks 6)")
	_check(_gs.owns_special("rockets") and _gs.equipped_special == "rockets", "loading restores the rocket launcher (owned and equipped)")
	_check(_gs.heat == 3, "loading restores Heat")

	# Restore the player's real save.
	if backup != "":
		var f := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_gs.save_path()))

	for f in _failures:
		printerr("FAIL: ", f)
	print("TRADE TEST ", "PASSED" if _failures.is_empty() else "FAILED")
	quit(0 if _failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures.append(what)


## Zone 2 Heat (docs/zone2.md): +1 per round of the three zone 2 towns in the
## Boilerback, up to 3; the deal town counts towards the first round.
func _test_zone2_heat() -> void:
	_check(_gs.zone2_heat == 0 and _gs.round_towns.size() == 1 and _gs.round_towns.has("rustcradle"), "zone 2 Heat 0; the deal in Rustcradle starts the first round")
	_gs.town = "holdfast_dam"
	_check(not _gs._round_progress() and _gs.round_towns.size() == 2, "two of three towns: no Heat yet")
	_gs.select_map_road("glass_road", "holdfast_dam")
	_gs.complete_road({"scrap": 0, "xmr_bonus": 0, "stars": 1, "time": 70.0, "car_health": 100.0, "cargo": {}})
	_check(_gs.zone2_heat == 1 and _gs.last_arrival.get("zone2_heat_up", false) and _gs.round_towns.is_empty(), "the third town closes the round: zone 2 Heat 1")
	_check(_gs.heat == 3, "zone 1 Heat untouched by zone 2 rounds")
	for round in 3:
		for t in TradeData.ZONE2_TOWNS:
			_gs.town = t
			_gs._round_progress()
	_check(_gs.zone2_heat == 3, "zone 2 Heat stops at 3")
	_gs.town = "holdfast_dam"
	_gs._round_progress()
	_gs.save_game()
	_gs.zone2_heat = 0
	_gs.round_towns.clear()
	_gs.load_game()
	_check(_gs.zone2_heat == 3 and _gs.round_towns.size() == 1 and _gs.round_towns.has("holdfast_dam"), "zone 2 Heat and the round survive save / load")
	_check(int(_gs.slot_info(_gs.slot).get("heat", -1)) == 3, "the slot shows zone 2 Heat in zone 2")
	_gs.car_model = "old"
	_gs.zone2_heat = 0
	_gs.round_towns.clear()
	for t in TradeData.ZONE2_TOWNS:
		_gs.town = t
		_gs._round_progress()
	_check(_gs.zone2_heat == 0 and _gs.round_towns.is_empty(), "the old car never raises zone 2 Heat")
	_gs.car_model = "boilerback"
	_gs.town = "rustcradle"
