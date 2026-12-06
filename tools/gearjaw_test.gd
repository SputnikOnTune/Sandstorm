extends SceneTree
## Headless autopilot run of Mission 4 (Breaking Gearjaw). From the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/gearjaw_test.gd
## A bot drives through the Killing Floor (dodging mortar rings and wrecks), times
## the flame gates in the fortress, and hunts Old Mother's train: it sits behind
## the rear-most car, rams with nitro, breaks free of the harpoon, gets out from
## behind the locomotive when its brake lights flash, and uses the special weapon.
## Prints a timeline, the result and damage per source. Exit code 0 = it ran to an
## end without script errors (winning is not required). Environment variables:
##   SEED=<n>             random seed (default 1)
##   UPGRADES=max|<n>     every upgrade at its top level, or at level n (default none)
##   SPECIAL=rockets      rocket launcher instead of the steam blast
##   SCREENSHOTS=<dir>    save a screenshot every SHOT_EVERY frames (default 600)
##                        (needs a renderer: xvfb-run godot --rendering-driver opengl3 …)

const MAX_SECONDS := 400.0

var _mission
var _input: Node
var _gs: Node
var _save_backup := ""
var _frame := 0
var _shot_dir := ""
var _shot_every := 600
var _part_times: Array[String] = []
var _last_part := 0


func _initialize() -> void:
	_gs = root.get_node("GameState")
	if FileAccess.file_exists(_gs.save_path()):
		_save_backup = FileAccess.get_file_as_string(_gs.save_path())


## Set up on the first frame: GameState loads the save in its _ready, after _initialize.
func _setup() -> void:
	var seed_text := OS.get_environment("SEED")
	seed(int(seed_text) if seed_text != "" else 1)
	_gs.new_game(false)
	_gs.town = "cinder_cross"
	_gs.heat = 1                       # Gearjaw opens after the first lap
	_gs.cargo = {"jerky": 4}
	if OS.get_environment("SPECIAL") == "rockets":
		_gs.owned_specials.append("rockets")
		_gs.equipped_special = "rockets"
	var up_text := OS.get_environment("UPGRADES")
	if up_text != "":
		for id in TradeData.UPGRADES:
			_gs.upgrades[id] = _gs.upgrade_max_level(id) if up_text == "max" else mini(int(up_text), _gs.upgrade_max_level(id))
		_gs.cargo_slots = _gs.CARGO_SLOTS + _gs.upgrade_level("racks")
		_gs.car_health = _gs.max_health()
	_gs.selected_road = "gearjaw"
	_mission = load("res://scenes/mission_gearjaw.tscn").instantiate()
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
	print("time %.1f s, stars %d, car health %.0f / %.0f, scrap %d, xmr bonus %d, mortars left %d, train health %.0f%%" % [
		_mission.elapsed, _mission.stars, car.health, car.max_health, _mission.scrap, _mission.xmr_bonus,
		_mission.mortars_left(), _mission.train_health() * 100.0])
	print("parts: %s" % ", ".join(_part_times))
	print("damage by source: %s" % car.damage_by_source)
	if state == 2:
		print("arrived in: %s, heat %d, trophies %s" % [_gs.town, _gs.heat, _gs.trophies])
	if _shot_dir != "":
		await process_frame
		_screenshot("result")
	_end(0)


func _process(delta: float) -> bool:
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
	if _mission.part != _last_part:
		_last_part = _mission.part
		_part_times.append("part %d at %.1f s (%.0f hp)" % [_mission.part + 1, _mission.elapsed, car.health])

	var lane := 0.0
	var gas := true
	var brake := false
	var boost: bool = car.boost_meter > 40.0
	var half: float = 9.0 if _mission.part != 1 else 5.5

	# --- Part 3: hunt the train --------------------------------------------------
	var om = _mission.old_mother
	var chase = null
	var gap := 999.0
	if _mission.train_started and om.is_alive():
		for truck in [_mission.flak_car, _mission.hook_car, om]:
			if truck.is_alive() and truck.progress - s > -6.0 and (chase == null or truck.progress < chase.progress):
				chase = truck
		if chase != null:
			gap = chase.progress - s
			if gap < 60.0:
				gas = gap > 16.0 or speed < om.speed - 1.0
				brake = gap < 11.0 and speed > om.speed + 2.0
				boost = gap > 40.0 or (gap < 28.0 and car.boost_meter > 80.0 and chase != om)
			# Weave a little so turret bursts and the harpoon miss.
			lane = 3.0 * sin(_mission.elapsed * 0.9)
			if chase == om and not om.shielded:
				if om.brake_warning() or om.is_braking():
					lane = 8.0 if my_lane >= 0.0 else -8.0     # out from behind her
					boost = false
					gas = gap > 25.0
				elif om.vent_warning():
					lane = 0.0                                   # stay right behind, away from the side vents
					gas = gap > 18.0
					boost = false
		elif s > om.progress + 4.0:
			gas = false                                          # overtook: let her come past
			brake = speed > 12.0
			boost = false
	if _mission.hook_car.harpoon_attached:
		boost = true
		gas = true

	# --- Dodge rings, wrecks and spikes ----------------------------------------------
	for o in get_nodes_in_group("obstacles") + get_nodes_in_group("charges"):
		if o.has_method("is_armed") and not o.is_armed():
			continue
		var os: float = track.closest_offset(o.global_position)
		var ahead := os - s
		var reach: float = 6.5 if o.has_method("is_armed") else 5.0
		if ahead > -4.0 and ahead < 35.0:
			var olane: float = track.lane_of(o.global_position, os)
			if absf(olane - lane) < reach:
				lane = olane + (reach + 1.5 if olane <= my_lane else -reach - 1.5)
	lane = clampf(lane, -half, half)

	# --- Part 2: time the flame gates ----------------------------------------------
	if _mission.part == 1:
		for g in _mission.flame_gates:
			var d: float = track.closest_offset(g.global_position) - s
			if d < -3.0 or d > 60.0:
				continue
			var t_arrive: float = d / maxf(speed, 6.0)
			if _flame_on_during(g, t_arrive - 0.25, t_arrive + 0.35):
				gas = false
				brake = d < 30.0 and speed > 8.0
				boost = false
			else:
				boost = boost and (_mission.smoke_gap() < 40.0 or d > 45.0)
			break

	var aim_s := s + 22.0
	var target: Vector3 = track.point_at(aim_s) + track.right_at(aim_s) * lane
	var fwd: Vector3 = car.get_forward()
	fwd.y = 0.0
	var to := target - pos
	to.y = 0.0
	var angle := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	_input.set("touch_steer", clampf(-angle * 2.5, -1.0, 1.0))
	var sharp: bool = absf(angle) > 0.5 and speed > 18.0
	_input.set("touch_gas", gas and not sharp)
	_input.set("touch_brake", brake or sharp)
	_input.set("touch_boost", boost and absf(angle) < 0.15 and car.boost_meter > 5.0)

	# --- Special weapon -------------------------------------------------------
	if car.weapons.special_remaining <= 0.0:
		if car.weapons.special_kind == "rockets":
			var t = car.weapons.current_target
			if t != null and t.global_position.distance_to(pos) < 55.0:
				_input.call("queue_special")
		else:
			for e in get_nodes_in_group("enemies"):
				if e.is_alive() and not (e == om and om.shielded) and e.global_position.distance_to(pos) < 13.0:
					_input.call("queue_special")
					break

	if _frame % (120 if OS.get_environment("VERBOSE") != "" else 600) == 0:
		print("[%6.1fs] part %d, progress %.0f m, speed %.0f m/s, car %.0f hp, gate %.0f s, smoke gap %.0f, train %.0f%% at %.0f m" % [
			_mission.elapsed, _mission.part + 1, s, speed, car.health, _mission.gate_time_left(),
			_mission.smoke_gap() if _mission.part > 0 else 0.0, _mission.train_health() * 100.0, om.progress])
	return false


## Will the flame gate be burning at any time in [a, b] seconds from now?
func _flame_on_during(g, a: float, b: float) -> bool:
	var period: float = g.OFF_TIME + g.ON_TIME
	var on_start: float = g.time_left_on() - g.ON_TIME if g.is_on() else g.time_to_on()
	var on_end: float = on_start + g.ON_TIME
	for k in 3:
		var s0 := on_start + k * period
		var s1 := on_end + k * period
		if a < s1 and b > s0:
			return true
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
