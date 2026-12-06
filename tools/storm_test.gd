extends SceneTree
## Headless autopilot run of Mission 3 (the sandstorm). From the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/storm_test.gd
## A simple bot races along the road, steers around wrecks and drone-charge
## rings, boosts on straights and uses the steam blast on nearby drones.
## Prints the result, time, closest storm gap and damage per source.
## SEED=<n> random seed. NO_DODGE=1: don't steer around charges and wrecks.
## NO_BOOST=1: only boost when the storm is about to catch up (a cautious driver).

const MAX_SECONDS := 300.0

var _mission
var _input: Node
var _gs: Node
var _save_backup := ""
var _frame := 0
var _min_gap := 1.0e9
var _storm_time := 0.0


func _initialize() -> void:
	var seed_text := OS.get_environment("SEED")
	seed(int(seed_text) if seed_text != "" else 1)
	_gs = root.get_node("GameState")
	if FileAccess.file_exists(_gs.save_path()):
		_save_backup = FileAccess.get_file_as_string(_gs.save_path())


## Set up on the first frame: GameState loads the save in its _ready, after _initialize.
func _setup() -> void:
	_gs.new_game(false)
	_gs.town = "static_mile"
	_gs.cargo = {"glowchips": 4}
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
		_gs.cargo = {"glowchips": _gs.cargo_slots}   # a full load: 10 crates
		_gs.car_health = _gs.max_health()
	_mission = load("res://scenes/mission_storm.tscn").instantiate()
	root.add_child(_mission)
	current_scene = _mission
	_input = root.get_node("PlayerInput")
	_mission.banner.connect(func(text: String, _c: Color) -> void: print("[%6.1fs] banner: %s" % [_mission.elapsed, text]))
	_mission.state_changed.connect(_on_state)


func _on_state(state: int) -> void:
	if state == 2 or state == 3:
		var car = _mission.car
		var drones_down := 0
		for d in _mission.drones:
			if not d.is_alive():
				drones_down += 1
		print("")
		print("RESULT: %s – %s" % ["WON" if state == 2 else "LOST", _mission.result_reason])
		print("time %.1f s, stars %d, car health %.0f, closest storm gap %.0f m, %.1f s in the storm" % [
			_mission.elapsed, _mission.stars, car.health, _min_gap, _storm_time])
		print("drones down %d/%d, crates broken %d, damage by source: %s" % [
			drones_down, _mission.drones.size(), _mission.crates_lost.size(), car.damage_by_source])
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
	var pos: Vector3 = car.model.global_position
	var s: float = track.closest_offset(pos)
	_min_gap = minf(_min_gap, _mission.storm_gap())
	if _mission.in_storm:
		_storm_time += delta

	var lane := 0.0
	if OS.get_environment("NO_DODGE") == "":
		var my_lane: float = track.lane_of(pos, s)
		for o in get_nodes_in_group("obstacles") + get_nodes_in_group("charges"):
			if o.has_method("is_armed") and not o.is_armed():
				continue
			var os: float = track.closest_offset(o.global_position)
			var ahead := os - s
			if ahead > -2.0 and ahead < 35.0:
				var olane: float = track.lane_of(o.global_position, os)
				if absf(olane - lane) < 6.0:
					lane = olane + (7.0 if olane <= my_lane else -7.0)
		lane = clampf(lane, -9.0, 9.0)
	var aim_s := s + 22.0
	var target: Vector3 = track.point_at(aim_s) + track.right_at(aim_s) * lane
	var fwd: Vector3 = car.get_forward()
	fwd.y = 0.0
	var to := target - pos
	to.y = 0.0
	var angle := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	_input.set("touch_steer", clampf(-angle * 2.5, -1.0, 1.0))
	var sharp: bool = absf(angle) > 0.5 and car.get_speed() > 18.0
	_input.set("touch_gas", not sharp)
	_input.set("touch_brake", sharp)
	var boost_ok: bool = OS.get_environment("NO_BOOST") == "" or _mission.storm_gap() < 25.0   # NO_BOOST: only boosts in an emergency
	_input.set("touch_boost", boost_ok and car.boost_meter > 40.0 and absf(angle) < 0.12)
	if car.weapons.special_remaining <= 0.0:
		if car.weapons.special_kind == "rockets":
			var t = car.weapons.current_target
			if t != null and t.global_position.distance_to(pos) < 50.0:
				_input.call("queue_special")
		else:
			for d in _mission.drones:
				if d.is_alive() and d.global_position.distance_to(pos) < 13.0:
					_input.call("queue_special")
					break
	if _frame % 600 == 0:
		print("[%6.1fs] progress %.0f m, storm gap %.0f m, speed %.0f m/s, car %.0f hp" % [
			_mission.elapsed, s, _mission.storm_gap(), car.get_speed(), car.health])
	return false


func _end(code: int) -> void:
	if _save_backup != "":
		var f := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		f.store_string(_save_backup)
		f.close()
	elif FileAccess.file_exists(_gs.save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_gs.save_path()))
	quit(code)
