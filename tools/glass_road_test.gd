extends SceneTree
## Headless autopilot run of the Glass Road (zone 2, docs/zone2.md). From the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/glass_road_test.gd
## A bot drives from Holdfast Dam to Lumen Vault: full throttle, nitro when it's
## full, steering round glass sheets, charge rings and pylons; steam blast when
## the swarm is close (or a pylon is in reach), rockets at pylons and drones.
## Prints a timeline, the result and damage per source. Exit code 0 = it ran to
## an end without script errors (winning is not required). Environment variables:
##   SEED=<n>             random seed (default 1)
##   UPGRADES=max|<n>     every upgrade at its top level, or at level n (default max:
##   CAR=boilerback       drive the Boilerback (UPGRADES=start: as Gristle hands it over;
##                        UPGRADES=<n>: spikes n-2, boiler n-3)
##   HEAT=<n>             zone 2 Heat n (0-3)
##                        zone 2 is tuned for the maxed zone 1 car)
##   SPECIAL=rockets      rocket launcher instead of the steam blast
##   NO_NITRO=1           never use the nitro
##   STALL=<s>            brake for 4 s from s seconds in (BACK=1: let the pulse catch you)
##   NO_SPECIAL=1         never use the special weapon (how much does it matter?)
## The bot fires the special REACTION s after it's worth it, like a person would.
##   BACK=1               drive the way back instead (The Lockdown, Lumen Vault to
##                        Holdfast Dam, the pulse behind you)
##   SCREENSHOTS=<dir>    save a screenshot every SHOT_EVERY frames (default 600)

const MAX_SECONDS := 240.0

var _mission
var _input: Node
var _gs: Node
var _save_backup := ""
var _frame := 0
var _shot_dir := ""
var _shot_every := 600
var _blasts := 0
var _want_since := -1.0   # a person needs a moment: fire REACTION s after it's worth it
const REACTION := 0.5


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
	_gs.town = "lumen_vault" if OS.get_environment("BACK") != "" else "holdfast_dam"
	_gs.select_map_road("glass_road", _gs.town)
	_mission = load(_gs.current_road()["scene"]).instantiate()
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
	print("time %.1f s, stars %d, car health %.0f / %.0f, scrap %d, xmr bonus %d, pylons broken %d / %d, specials used %d, track resets %d" % [
		_mission.elapsed, _mission.stars, car.health, car.max_health, _mission.scrap, _mission.xmr_bonus, _mission.pylons_broken, _mission.pylons.size(), _blasts, _mission.track_resets])
	print("damage by source: %s, dealt: %s" % [car.damage_by_source, car.damage_dealt])
	if OS.get_environment("BACK") != "":
		print("pulse: caught for %.1f s, %.0f m behind at the end" % [_mission.time_caught, _mission.pulse_gap()])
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
	var lane := 0.0
	var boost: bool = car.boost_meter > 30.0
	# Dodge glass and charge rings ahead; brush past live pylons on the far side.
	var hazards: Array = []
	for g in get_nodes_in_group("glass"):
		hazards.append([g, g.half_width + 2.0, g.half_length])
	for c in get_nodes_in_group("charges"):
		if c.is_armed():
			hazards.append([c, c.radius + 2.0, c.radius])
	for p in _mission.pylons:
		hazards.append([p, 4.0, 3.0])
	for h in hazards:
		var o = h[0]
		var os: float = track.closest_offset(o.global_position)
		var ahead := os - s
		var reach: float = h[1]
		var look := 70.0 if o.is_in_group("charges") else 45.0
		if ahead > -float(h[2]) and ahead < look:
			var olane: float = track.lane_of(o.global_position, os)
			if absf(olane - lane) < reach:
				lane = olane + (reach + 1.0 if olane <= my_lane else -reach - 1.0)
	var half: float = track.width_at(s) * 0.5 - 2.5
	lane = clampf(lane, -half, half)
	if _mission.on_glass:
		boost = false
	var aim_s := s + 24.0
	var target: Vector3 = track.point_at(aim_s) + track.right_at(aim_s) * lane
	var fwd: Vector3 = car.get_forward()
	fwd.y = 0.0
	var to := target - pos
	to.y = 0.0
	var angle := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	_input.set("touch_steer", clampf(-angle * 2.5, -1.0, 1.0))
	var sharp: bool = absf(angle) > 0.5 and speed > 18.0
	var stall: bool = OS.get_environment("STALL") != "" and _mission.elapsed >= float(OS.get_environment("STALL")) and _mission.elapsed < float(OS.get_environment("STALL")) + 4.0
	_input.set("touch_gas", not sharp and not stall)
	_input.set("touch_brake", sharp or stall)
	if OS.get_environment("NO_NITRO") != "":
		boost = false
	_input.set("touch_boost", boost and absf(angle) < 0.15 and car.boost_meter > 5.0)

	if car.weapons.special_remaining <= 0.0 and OS.get_environment("NO_SPECIAL") == "":
		var fire := false
		if car.weapons.special_kind == "rockets":
			var t = car.weapons.current_target
			# Pylons first (a rocket locks onto one ahead before it wakes up), then a crowded swarm.
			var pylon_ahead := false
			for p in _mission.pylons:
				if p.is_alive() and p.progress - s > 15.0 and p.progress - s < 85.0 and absf(track.lane_of(p.global_position, p.progress) - my_lane) < 40.0:
					pylon_ahead = true
			var pylon_soon := false
			for p in _mission.pylons:
				if p.is_alive() and p.progress - s > 0.0 and p.progress - s < 140.0:
					pylon_soon = true
			fire = pylon_ahead or (not pylon_soon and t != null and t.is_alive() and t.global_position.distance_to(pos) < 55.0 and (_kind(t) == "GhostDrone" or _mission.wasps_near() >= 3))
		else:
			var r: float = car.weapons.special_radius - 1.0
			var close := 0
			for e in get_nodes_in_group("enemies"):
				if e.is_alive() and e.global_position.distance_to(pos) < r:
					close += 3 if _kind(e) == "RelayPylon" else 1
			fire = close >= 3
		if not fire:
			_want_since = -1.0
		elif _want_since < 0.0:
			_want_since = _mission.elapsed
		elif _mission.elapsed - _want_since >= REACTION:
			_want_since = -1.0
			_blasts += 1
			_input.call("queue_special")

	if _frame % (120 if OS.get_environment("VERBOSE") != "" else 600) == 0:
		print("[%6.1fs] progress %.0f / %.0f m, speed %.0f m/s, car %.0f hp, wasps %d (near %d), pylons broken %d, nitro %.0f" % [
			_mission.elapsed, s, track.length, speed, car.health, _mission.wasps.size(), _mission.wasps_near(), _mission.pylons_broken, car.boost_meter])
		if OS.get_environment("VERBOSE") != "" and not _mission.wasps.is_empty():
			var w = _mission.wasps[0]
			print("   wasp0 at %s mode %d, car at %s" % [w.global_position, w.mode, pos])
	return false


func _kind(e: Object) -> String:
	return String(e.get_script().get_global_name())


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
