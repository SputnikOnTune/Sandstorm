extends SceneTree
## Headless test of the town screen, pressing its real buttons:
##   godot --headless --path . -s tools/town_test.gd
## Covers two bugs found in playtesting: the armour bar after buying armour
## plating at full armour, and buying a 5th crate right after the first cargo rack.
## Restores the player's save afterwards.

var _f := 0
var _gs: Node
var _backup := ""
var _failures: Array[String] = []


func _initialize() -> void:
	_gs = root.get_node("GameState")
	if FileAccess.file_exists(_gs.save_path()):
		_backup = FileAccess.get_file_as_string(_gs.save_path())
	_gs.new_game(false)
	_gs.xmr = 2000
	_gs.save_game()
	change_scene_to_file("res://scenes/town.tscn")


func _process(_d: float) -> bool:
	_f += 1
	if _f != 5:
		return false
	var t = current_scene
	# Cargo rack, then crates, through the buttons.
	t._workshop_tab.emit_signal("pressed")
	t._upgrade_rows["racks"]["buy"].emit_signal("pressed")
	t._market_tab.emit_signal("pressed")
	for i in 6:
		t._rows["jerky"]["buy"].emit_signal("pressed")
	_check(_gs.crates_of("jerky") == 5, "after the first cargo rack, 5 crates can be bought (got %d)" % _gs.crates_of("jerky"))
	_check(t._rows["jerky"]["buy"].disabled, "the 6th crate can't be bought")
	# SELL ALL: every crate at this town's price, plus the scrap, in one press.
	_gs.scrap = 30
	_gs.changed.emit()
	var expected: int = _gs.xmr + 5 * TradeData.price(_gs.town, "jerky") + 30 * TradeData.SCRAP_PRICE
	_check(t._sell_all_button.text == "SELL ALL  +%d" % (expected - _gs.xmr), "SELL ALL shows what it brings (%s)" % t._sell_all_button.text)
	t._sell_all_button.emit_signal("pressed")
	_check(_gs.xmr == expected and _gs.cargo_count() == 0 and _gs.scrap == 0, "SELL ALL sells the crates and the scrap (XMR %d, expected %d)" % [_gs.xmr, expected])
	_check(t._sell_all_button.disabled and t._sell_all_button.text == "SELL ALL", "nothing left: SELL ALL is greyed out")
	for i in 5:
		t._rows["jerky"]["buy"].emit_signal("pressed")
	# Armour plating at full armour: the bar must be full.
	_gs.car_health = _gs.max_health()
	t._upgrade_rows["armour"]["buy"].emit_signal("pressed")
	var bar: ProgressBar = t._armour_bar
	_check(is_equal_approx(bar.max_value, 120.0) and is_equal_approx(bar.value, 120.0), "armour plating at full armour: bar 120/120 (got %d/%d)" % [bar.value, bar.max_value])
	# Special weapon buttons.
	t._special_rows["rockets"]["button"].emit_signal("pressed")
	_check(_gs.equipped_special == "rockets", "BUY rocket launcher puts it on the car")
	_check(t._special_rows["rockets"]["button"].text == "EQUIPPED" and t._special_rows["steam"]["button"].text == "EQUIP", "buttons show EQUIPPED / EQUIP")
	t._special_rows["steam"]["button"].emit_signal("pressed")
	_check(_gs.equipped_special == "steam", "EQUIP steam swaps back")
	# Gearjaw (the east road): only in Cinder Cross, locked until the first lap.
	_check(t._east_tab != null, "Cinder Cross has the EAST ROAD tab")
	t._east_tab.emit_signal("pressed")
	_check(t._east_box.visible and not t._market_box.visible, "the EAST ROAD tab shows the Gearjaw page")
	_check(t._east_button.disabled, "Gearjaw is locked before the first lap")
	_check(t._east_checks[0].text.begins_with("✗") and t._east_checks[0].text.contains("level 1 of 3"), "readiness: armour 1 of 3 is crossed (got: %s)" % t._east_checks[0].text)
	_gs.upgrades["armour"] = 3
	_gs.changed.emit()
	_check(t._east_checks[0].text.begins_with("✓"), "readiness: armour 3 is ticked")
	_gs.heat = 1
	_gs.changed.emit()
	_check(not t._east_button.disabled, "Gearjaw opens at Heat 1")
	_check(_gs.current_road()["to"] == "sump_city", "without choosing it, the road on is still Mission 1")
	_gs.selected_road = "gearjaw"
	_check(_gs.current_road()["scene"] == "res://scenes/mission_gearjaw.tscn", "choosing Gearjaw makes it the current road")
	_gs.complete_road({"scrap": 10, "xmr_bonus": 600, "stars": 1, "trophy": "old_mother", "cargo": _gs.cargo})
	_check(_gs.town == "cinder_cross" and _gs.heat == 1 and _gs.has_trophy("old_mother"), "winning Gearjaw: back in Cinder Cross, Heat unchanged, trophy won")
	_check(_gs.selected_road == "" and _gs.last_arrival.get("trophy", "") == "old_mother", "the road choice resets; the arrival shows the trophy")
	_end()
	return false


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures.append(what)


func _end() -> void:
	if _backup != "":
		var fa := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		fa.store_string(_backup)
		fa.close()
	elif FileAccess.file_exists(_gs.save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_gs.save_path()))
	print("TOWN TEST ", "PASSED" if _failures.is_empty() else "FAILED")
	quit(0 if _failures.is_empty() else 1)
