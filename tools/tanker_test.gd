extends SceneTree
## Headless autopilot run of Mission 2 (the water tanker). From the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/tanker_test.gd
## A simple bot escorts the tanker, rams latched siphon raiders off, and uses
## the steam blast on nearby raiders. Prints a timeline and the result.
## Exit code 0 = the mission ran to an end without script errors.
## SEED=<n> sets the random seed. NO_RAM=1: never ram (only gun and steam).

const MAX_SECONDS := 300.0

var _mission
var _input: Node
var _gs: Node
var _save_backup := ""
var _frame := 0
var _ram_target = null


func _initialize() -> void:
	var seed_text := OS.get_environment("SEED")
	seed(int(seed_text) if seed_text != "" else 1)
	_gs = root.get_node("GameState")
	if FileAccess.file_exists(_gs.save_path()):
		_save_backup = FileAccess.get_file_as_string(_gs.save_path())


## Set up on the first frame: GameState loads the save in its _ready, after _initialize.
func _setup() -> void:
	_gs.new_game(false)
	_gs.town = "sump_city"
	_gs.cargo = {"water": 4}
	if OS.get_environment("SPECIAL") == "rockets":   # rocket launcher instead of the steam blast
		_gs.owned_specials.append("rockets")
		_gs.equipped_special = "rockets"
	if OS.get_environment("HEAT") != "":   # Heat level 0-3 (harder laps)
		_gs.heat = int(OS.get_environment("HEAT"))
	var up_text := OS.get_environment("UPGRADES")   # "max" = every upgrade at its top level, "1" = all at level 1, …
	if up_text != "":
		for id in TradeData.UPGRADES:
			_gs.upgrades[id] = _gs.upgrade_max_level(id) if up_text == "max" else mini(int(up_text), _gs.upgrade_max_level(id))
		_gs.cargo_slots = _gs.CARGO_SLOTS + _gs.upgrade_level("racks")
		_gs.cargo = {"water": _gs.cargo_slots}   # a full load: 10 crates
		_gs.car_health = _gs.max_health()
	_mission = load("res://scenes/mission_tanker.tscn").instantiate()
	root.add_child(_mission)
	current_scene = _mission
	_input = root.get_node("PlayerInput")
	_mission.banner.connect(func(text: String, _c: Color) -> void: _log("banner: " + text))
	_mission.state_changed.connect(_on_state)


func _log(text: String) -> void:
	print("[%6.1fs] %s" % [_mission.elapsed, text])


func _on_state(state: int) -> void:
	if state == 2 or state == 3:
		var car = _mission.car
		var wrecked := 0
		for s in _mission.siphons:
			if not s.is_alive():
				wrecked += 1
		print("")
		print("RESULT: %s – %s" % ["WON" if state == 2 else "LOST", _mission.result_reason])
		print("time %.1f s, stars %d, tanker %d%%, car health %.0f, scrap %d, fee %d" % [
			_mission.elapsed, _mission.stars, int(_mission.tanker.health_fraction() * 100.0), car.health, _mission.scrap, _mission.xmr_bonus])
		print("siphons wrecked %d/%d, crates broken %d, damage taken by source: %s" % [
			wrecked, _mission.siphons.size(), _mission.crates_lost.size(), car.damage_by_source])
		if state == 2:
			print("arrived in: %s" % _gs.town)
		_end(0)


func _process(delta: float) -> bool:
	_frame += 1
	if _mission == null:
		_setup()
		return false
	if _mission.state != 1:
		return false
	if _mission.elapsed > MAX_SECONDS:
		print("TIMEOUT")
		_end(1)
		return false
	var car = _mission.car
	var track = _mission.track
	var tanker = _mission.tanker
	var pos: Vector3 = car.model.global_position
	var s: float = track.closest_offset(pos)

	# Default: ride just behind the tanker, a little to the left.
	var target_s: float = tanker.progress - 10.0
	var target_lane: float = tanker.lane - 6.0
	var ramming := false
	# A latched siphon: go and ram it off from the outside.
	if _ram_target == null or not _ram_target.is_alive() or _ram_target.state != 1:
		_ram_target = null
		for sr in _mission.siphons:
			if sr.is_alive() and sr.state == 1:
				_ram_target = sr
				break
	if _ram_target != null and OS.get_environment("NO_RAM") == "":
		# Rear-end it: line up in its lane behind it, then drive into it.
		target_s = _ram_target.progress
		target_lane = _ram_target.lane
		ramming = true
	var aim_s := s + 18.0
	if ramming:
		aim_s = maxf(s + 8.0, target_s + 2.0)
	var target: Vector3 = track.point_at(aim_s) + track.right_at(aim_s) * target_lane
	var fwd: Vector3 = car.get_forward()
	fwd.y = 0.0
	var to := target - pos
	to.y = 0.0
	var angle := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	_input.set("touch_steer", clampf(-angle * 2.5, -1.0, 1.0))
	var gap: float = target_s - s
	var fast: bool = car.get_speed() > tanker.speed + 4.0
	# Hold position behind the tanker (or behind the siphon when ramming).
	var gas: bool = gap > 0.0
	var brake: bool = gap < -5.0 or (ramming and gap < -3.0)
	_input.set("touch_gas", gas and not brake)
	_input.set("touch_brake", brake)
	_input.set("touch_boost", ramming and gap > 6.0 and absf(angle) < 0.25 and car.boost_meter > 20.0)
	if car.weapons.special_remaining <= 0.0:
		if car.weapons.special_kind == "rockets":
			var t = car.weapons.current_target
			if t != null and t.global_position.distance_to(pos) < 50.0:
				_input.call("queue_special")
		else:
			for e in _mission.siphons + _mission.bikes:
				if e.is_alive() and e.global_position.distance_to(pos) < 10.0:
					_input.call("queue_special")
					break
	if _frame % 600 == 0:
		_log("tanker %d%% at %.0f m (%s), car %.0f hp, latched %d" % [
			int(tanker.health_fraction() * 100.0), tanker.progress, tanker.waiting_for if tanker.waiting_for != "" else "driving", car.health, _mission.latched_siphons()])
	return false


func _end(code: int) -> void:
	if _save_backup != "":
		var f := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		f.store_string(_save_backup)
		f.close()
	elif FileAccess.file_exists(_gs.save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_gs.save_path()))
	quit(code)
