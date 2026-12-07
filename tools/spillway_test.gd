extends SceneTree
## Headless autopilot run of the Spillway (zone 2, docs/zone2.md). From the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/spillway_test.gd
## A bot races the flood from the Sunrise Gate to Holdfast Dam: full throttle,
## nitro on the straights and when the water gets close, steering round wrecks
## and mud (or burning through it), special weapon at the Mudlark bikes.
## Prints a timeline, the result and damage per source. Exit code 0 = it ran to
## an end without script errors (winning is not required). Environment variables:
##   SEED=<n>             random seed (default 1)
##   UPGRADES=max|<n>     every upgrade at its top level, or at level n (default max:
##   CAR=boilerback       drive the Boilerback (UPGRADES=start: as Gristle hands it over;
##                        UPGRADES=<n>: spikes n-2, boiler n-3)
##   HEAT=<n>             zone 2 Heat n (0-3)
##                        zone 2 is tuned for the maxed zone 1 car)
##   SPECIAL=rockets      rocket launcher instead of the steam blast
##   NO_NITRO=1           never use the nitro (can a caught car still get out?)
##   SCREENSHOTS=<dir>    save a screenshot every SHOT_EVERY frames (default 600)

const MAX_SECONDS := 240.0

var _mission
var _input: Node
var _gs: Node
var _save_backup := ""
var _frame := 0
var _shot_dir := ""
var _shot_every := 600
var _min_gap := 999.0


func _initialize() -> void:
	_gs = root.get_node("GameState")
	if FileAccess.file_exists(_gs.save_path()):
		_save_backup = FileAccess.get_file_as_string(_gs.save_path())


## Set up on the first frame: GameState loads the save in its _ready, after _initialize.
func _setup() -> void:
	var seed_text := OS.get_environment("SEED")
	seed(int(seed_text) if seed_text != "" else 1)
	_gs.new_game(false)
	_gs.trophies.append("old_mother")
	_gs.cargo = {"glowchips": 4}
	if OS.get_environment("SPECIAL") == "rockets":
		_gs.owned_specials.append("rockets")
		_gs.equipped_special = "rockets"
	if OS.get_environment("CAR") == "boilerback":
		_gs.car_model = "boilerback"
	var up_text := OS.get_environment("UPGRADES")
	if up_text == "":
		up_text = "max"
	if up_text == "start":
		# The Boilerback as Gristle hands it over (or the old car maxed).
		for id in ["armour", "engine", "gun", "steam"]:
			_gs.upgrades[id] = 3
		if _gs.is_boilerback():
			_gs.upgrades["spikes"] = 1
	elif up_text != "0":
		for id in TradeData.UPGRADES:
			_gs.upgrades[id] = _gs.upgrade_max_level(id) if up_text == "max" else mini(int(up_text), _gs.upgrade_max_level(id))
		if _gs.is_boilerback() and up_text != "max":
			# Spikes and the boiler come later than the four main lines.
			_gs.upgrades["spikes"] = clampi(int(up_text) - 2, 1, 3)
			_gs.upgrades["boiler"] = clampi(int(up_text) - 3, 0, 3)
	_gs.cargo_slots = _gs.CARGO_SLOTS + _gs.upgrade_level("racks")
	_gs.car_health = _gs.max_health()
	if OS.get_environment("HEAT") != "":
		_gs.zone2_heat = int(OS.get_environment("HEAT"))
	_gs.select_map_road("spillway", TradeData.ENTRY_NODE)
	_mission = load("res://scenes/mission_spillway.tscn").instantiate()
	root.add_child(_mission)
	current_scene = _mission
	_input = root.get_node("PlayerInput")
	_shot_dir = OS.get_environment("SCREENSHOTS")
	if OS.get_environment("SHOT_EVERY") != "":
		_shot_every = int(OS.get_environment("SHOT_EVERY"))
	_mission.banner.connect(func(text: String, _c: Color) -> void: print("[%6.1fs] banner: %s" % [_mission.elapsed, text]))
	_mission.state_changed.connect(_on_state)


func _on_state(state: int) -> void:
	if state != 2 and state != 3:
		return
	var car = _mission.car
	print("")
	print("RESULT: %s – %s" % ["WON" if state == 2 else "LOST", _mission.result_reason])
	print("time %.1f s, stars %d, car health %.0f / %.0f, scrap %d, xmr bonus %d, closest flood gap %.0f m, track resets %d" % [
		_mission.elapsed, _mission.stars, car.health, car.max_health, _mission.scrap, _mission.xmr_bonus, _min_gap, _mission.track_resets])
	print("damage by source: %s, dealt: %s" % [car.damage_by_source, car.damage_dealt])
	if _shot_dir != "":
		await process_frame
		_screenshot("result")
	_end(0)


func _process(_delta: float) -> bool:
	_frame += 1
	if _mission == null:
		_setup()
		return false
	if _shot_dir != "" and _frame % _shot_every == 0:
		_screenshot("t%05.1f" % _mission.elapsed)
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
	var my_lane: float = track.lane_of(pos, s)
	var speed: float = car.get_speed()
	var gap: float = _mission.flood_gap()
	_min_gap = minf(_min_gap, gap)

	var lane := 0.0
	var boost: bool = car.boost_meter > 30.0 and (gap < 70.0 or car.boost_meter > 85.0)
	# Dodge wrecks and mud ahead; burn through mud if there's no room.
	for o in get_nodes_in_group("obstacles") + get_nodes_in_group("mud"):
		var os: float = track.closest_offset(o.global_position)
		var ahead := os - s
		var reach: float = o.half_width + 2.0 if o is MudPatch else 5.0
		var depth: float = o.half_length if o is MudPatch else 4.0
		if ahead > -depth and ahead < 45.0:
			var olane: float = track.lane_of(o.global_position, os)
			if absf(olane - lane) < reach:
				lane = olane + (reach + 1.0 if olane <= my_lane else -reach - 1.0)
	lane = clampf(lane, -9.5, 9.5)
	if _mission.in_mud:
		boost = car.boost_meter > 5.0

	var aim_s := s + 24.0
	var target: Vector3 = track.point_at(aim_s) + track.right_at(aim_s) * lane
	var fwd: Vector3 = car.get_forward()
	fwd.y = 0.0
	var to := target - pos
	to.y = 0.0
	var angle := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	_input.set("touch_steer", clampf(-angle * 2.5, -1.0, 1.0))
	var sharp: bool = absf(angle) > 0.5 and speed > 18.0
	_input.set("touch_gas", not sharp)
	_input.set("touch_brake", sharp)
	if OS.get_environment("NO_NITRO") != "":
		boost = false
	_input.set("touch_boost", boost and absf(angle) < 0.15 and car.boost_meter > 5.0)

	if car.weapons.special_remaining <= 0.0:
		if car.weapons.special_kind == "rockets":
			var t = car.weapons.current_target
			if t != null and t.global_position.distance_to(pos) < 55.0:
				_input.call("queue_special")
		else:
			for e in get_nodes_in_group("enemies"):
				if e.is_alive() and e.global_position.distance_to(pos) < 13.0:
					_input.call("queue_special")
					break

	if _frame % (120 if OS.get_environment("VERBOSE") != "" else 600) == 0:
		print("[%6.1fs] progress %.0f / %.0f m, speed %.0f m/s, car %.0f hp, flood gap %.0f m (%.1f m/s), nitro %.0f" % [
			_mission.elapsed, s, track.length, speed, car.health, gap, _mission.flood_speed, car.boost_meter])
	return false


func _screenshot(name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s.png" % [_shot_dir, name])


func _end(code: int) -> void:
	if _save_backup != "":
		var f := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		f.store_string(_save_backup)
		f.close()
	elif FileAccess.file_exists(_gs.save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_gs.save_path()))
	quit(code)
