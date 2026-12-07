extends SceneTree
## Headless test of the Boilerback deal in Rustcradle's workshop, pressing the
## real buttons (docs/zone2.md, "The Boilerback"):
##   godot --headless --path . -s tools/boilerback_test.gd
## The deal card shows what's missing, RECYCLE MY CAR needs two presses, the
## town rebuilds with the Boilerback's rows (Spikes, Boiler, levels 4-6).
## SCREENSHOTS=<dir> saves the workshop before and after. Restores the save.

var _f := 0
var _gs: Node
var _backup := ""
var _failures: Array[String] = []
var _shots := ""


func _process(_d: float) -> bool:
	_f += 1
	match _f:
		1:
			_gs = root.get_node("GameState")
			if FileAccess.file_exists(_gs.save_path()):
				_backup = FileAccess.get_file_as_string(_gs.save_path())
			_shots = OS.get_environment("SCREENSHOTS")
			_gs.new_game(false)
			_gs.trophies.append("old_mother")
			for id in ["armour", "engine", "gun", "steam", "racks"]:
				_gs.upgrades[id] = _gs.upgrade_max_level(id)
			_gs.cargo_slots = _gs.CARGO_SLOTS + 6
			_gs.car_health = _gs.max_health()
			_gs.favours.append_array(["holdfast_dam", "rustcradle"])
			_gs.town = "rustcradle"
			_gs.xmr = 1400
			_gs.cargo = {"plate": 4, "coolant": 2}
			_gs.save_game()
			change_scene_to_file("res://scenes/town.tscn")
		6:
			var t = current_scene
			t._show_tab(1)
			_check(t._deal_button != null, "Rustcradle's workshop has the deal")
			_check(t._deal_button.disabled and "all three towns" in t._deal_missing.text, "locked until all three towns: %s" % t._deal_missing.text)
			_check(not t._upgrade_rows["spikes"]["buy"].visible, "old car: no Spikes row")
			_gs.favours.append("lumen_vault")
			_gs.changed.emit()
			_check(not t._deal_button.disabled and t._deal_missing.text == "", "all three towns: the deal is open")
		8:
			_shot("workshop_old")
		9:
			var t = current_scene
			t._deal_button.emit_signal("pressed")
			_check(not _gs.is_boilerback() and "SURE" in t._deal_button.text, "first press asks")
			t._deal_button.emit_signal("pressed")
			_check(_gs.is_boilerback() and _gs.xmr == 200 and _gs.cargo_count() == 0, "second press: the Boilerback, 1,200 XMR and 6 crates paid")
			_check(t._popup != null and is_instance_valid(t._popup), "Gristle's message shows")
		11:
			_shot("message")
			var t = current_scene
			for b in _buttons(t._popup, []):
				b.emit_signal("pressed")   # TO THE WORKSHOP: the town rebuilds
		16:
			var t = current_scene
			t._show_tab(1)
			_check(t._deal_button == null, "no deal any more")
			_check(t._upgrade_rows["spikes"]["buy"].visible and t._upgrade_rows["boiler"]["buy"].visible, "Spikes and Boiler rows")
			_check(t._upgrade_rows["armour"]["level"].text == "●●●○○○" and "400" in t._upgrade_rows["armour"]["buy"].text, "armour: level 3 of 6, next 400 XMR")
			_check(t._upgrade_rows["spikes"]["level"].text == "●○○" and "600" in t._upgrade_rows["spikes"]["buy"].text, "spikes: level 1 of 3, next 600 XMR")
			_check(_gs.cargo_slots == 4 and "/ 4" in t._cargo_label.text, "4 crates")
		18:
			_shot("workshop_boilerback")
			_finish()
			return true
	return false


func _buttons(node: Node, out: Array) -> Array:
	for c in node.get_children():
		if c is Button:
			out.append(c)
		_buttons(c, out)
	return out


func _shot(name: String) -> void:
	if _shots == "":
		return
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [_shots, name])


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures.append(what)


func _finish() -> void:
	if _backup != "":
		var f := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		f.store_string(_backup)
		f.close()
	elif FileAccess.file_exists(_gs.save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_gs.save_path()))
	print("\nboilerback: %s" % ("ALL PASSED" if _failures.is_empty() else "%d FAILED: %s" % [_failures.size(), ", ".join(_failures)]))
