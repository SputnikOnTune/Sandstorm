extends SceneTree
## Headless test of the save slots and the start menu:
##   godot --headless --path . -s tools/save_slots_test.gd
## Moves an old single save into slot 1, keeps slots apart, remembers the last
## slot, deletes slots (DELETE needs two presses), and starts a new game in an
## empty slot from the menu. Restores the player's saves afterwards.

var _f := 0
var _gs: Node
var _backups := {}
var _failures: Array[String] = []
var _menu: Node


func _process(_d: float) -> bool:
	_f += 1
	if _f == 1:
		_gs = root.get_node("GameState")
		_backup_all()
		_test_slots()
		change_scene_to_file("res://scenes/menu.tscn")
	elif _f == 4:
		_test_menu()
	elif _f == 8:
		_test_menu_after_delete()
		_finish()
		return true
	return false


func _paths() -> Array[String]:
	var p: Array[String] = [_gs.LEGACY_SAVE_PATH, _gs.SETTINGS_PATH]
	for n in range(1, _gs.SLOTS + 1):
		p.append(_gs.slot_path(n))
	return p


func _backup_all() -> void:
	for p in _paths():
		if FileAccess.file_exists(p):
			_backups[p] = FileAccess.get_file_as_string(p)
		_remove(p)


func _remove(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failures.append(what)


func _test_slots() -> void:
	# An old single save moves into slot 1.
	var f := FileAccess.open(_gs.LEGACY_SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "xmr": 777, "town": "cinder_cross"}))
	f = null
	_gs._migrate_legacy_save()
	_check(not FileAccess.file_exists(_gs.LEGACY_SAVE_PATH), "old save file moved away")
	_check(_gs.slot_exists(1), "old save is now slot 1")
	_check(int(_gs.slot_info(1).get("xmr", 0)) == 777, "slot 1 keeps the old progress")

	# Slots are kept apart.
	_gs.select_slot(2)
	_gs.new_game()
	_gs.xmr = 555
	_gs.heat = 2
	_gs.save_game()
	_gs.play_slot(3)
	_check(_gs.slot_exists(3) and _gs.xmr == _gs.START_XMR, "an empty slot starts a new game")
	_gs.play_slot(2)
	_check(_gs.xmr == 555 and _gs.heat == 2, "slot 2 loads its own progress")
	_gs.play_slot(1)
	_check(_gs.xmr == 777, "slot 1 loads its own progress")
	var info: Dictionary = _gs.slot_info(2)
	_check(info.get("xmr") == 555 and info.get("heat") == 2 and info.get("saved_at", 0) > 0, "slot info: XMR, Heat, time saved")
	_check(_gs.slot_info(3).get("xmr") == _gs.START_XMR, "slot 3 untouched by slot 2")

	# The last slot played is remembered for CONTINUE.
	_gs.select_slot(2)
	_check(_gs._read_last_slot() == 2, "last slot remembered")
	_gs.load_game()

	# Deleting.
	_gs.delete_slot(3)
	_check(not _gs.slot_exists(3) and _gs.slot_info(3).is_empty(), "slot 3 deleted")
	_check(_gs.slot == 2 and _gs.xmr == 555, "deleting another slot leaves the one played")
	_gs.delete_slot(1)
	_check(not _gs.slot_exists(1), "slot 1 deleted")

	# A damaged file shows as damaged, not as empty.
	f = FileAccess.open(_gs.slot_path(1), FileAccess.WRITE)
	f.store_string("{not json")
	f = null
	_check(_gs.slot_info(1).get("damaged", false), "damaged slot is reported")


func _buttons(node: Node, out: Array) -> Array:
	for c in node.get_children():
		if c is Button:
			out.append(c)
		_buttons(c, out)
	return out


func _find(text: String) -> Array:
	var found := []
	for b in _buttons(current_scene, []):
		if (b as Button).text.begins_with(text):
			found.append(b)
	return found


func _test_menu() -> void:
	var cont := _find("CONTINUE")
	_check(cont.size() == 1 and "SLOT 2" in (cont[0] as Button).text, "menu CONTINUE names slot 2")
	_check(_find("PLAY").size() == 2, "two PLAY buttons (slot 1 damaged, slot 2)")
	_check(_find("NEW GAME").size() == 1, "one NEW GAME (slot 3 empty)")
	var plays := _find("PLAY")
	_check((plays[0] as Button).disabled and not (plays[1] as Button).disabled, "damaged slot can't be played")
	# DELETE slot 1 (the damaged one): first press only arms it.
	var del: Button = _find("DELETE")[0]
	del.emit_signal("pressed")
	_check(_gs.slot_exists(1) and del.text == "SURE?", "first DELETE press asks")
	del.emit_signal("pressed")
	_check(not _gs.slot_exists(1), "second DELETE press deletes")


func _test_menu_after_delete() -> void:
	_check(_find("NEW GAME").size() == 2 and _find("PLAY").size() == 1, "menu rebuilt: slots 1 and 3 empty")
	# NEW GAME in slot 1 (the first NEW GAME button).
	var start: Button = _find("NEW GAME")[0]
	start.emit_signal("pressed")
	_check(_gs.slot == 1 and _gs.slot_exists(1) and _gs.xmr == _gs.START_XMR, "NEW GAME starts slot 1")
	_check(_gs.slot_info(2).get("xmr") == 555, "slot 2 kept")


func _finish() -> void:
	for p in _paths():
		_remove(p)
	for p in _backups:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(_backups[p])
	print("\nsave slots: %s" % ("ALL PASSED" if _failures.is_empty() else "%d FAILED: %s" % [_failures.size(), ", ".join(_failures)]))
