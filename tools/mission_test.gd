extends SceneTree
## Headless autopilot run of Mission 1. Run from the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/mission_test.gd
## A simple bot steers along the track, boosts, uses the steam blast and breaks
## free from the harpoon. Prints a timeline and the result, so balance changes
## can be checked quickly. Exit code 0 = the mission ran to an end without
## script errors (winning is not required). Optional environment variables:
##   HEAT=<0-3>      Heat level (harder laps: tougher enemies, more of them)
##   UPGRADES=max|<n> every upgrade at its top level, or at level n
##   SEED=<n>        random seed (default 1)
##   BOT_SKILL=<0-1> 1 = perfect lines, lower = sloppier steering (default 1);
##                   below 0.5 the bot also stops dodging attacks
##   WAIT_RESULTS=1  keep running after the end until the result screen shows
##   SCREENSHOTS=<dir> save a screenshot every 10 s and of the result screen
##   SHOT_EVERY=<frames> screenshot interval instead (e.g. 30 = twice a second)
##                   (needs a real renderer, e.g. on Linux without a screen:
##                   xvfb-run godot --rendering-driver opengl3 --path . -s tools/mission_test.gd)

const MAX_SECONDS := 300.0

var _mission
var _input: Node
var _frame := 0
var _last_health := 100.0
var _skill := 1.0
var _wobble := 0.0
var _events: Array[String] = []
var _shot_dir := ""
var _result_frame := -1
var _shot_every := 600
var _bike_deaths: Array[String] = []
var _hooked := false
var _save_backup := ""
var _gs: Node


func _initialize() -> void:
	var seed_text := OS.get_environment("SEED")
	seed(int(seed_text) if seed_text != "" else 1)
	var skill_text := OS.get_environment("BOT_SKILL")
	_skill = float(skill_text) if skill_text != "" else 1.0
	# Start as a new game in Cinder Cross with 4 crates of jerky; restore the real save afterwards.
	_gs = root.get_node("GameState")
	if FileAccess.file_exists(_gs.save_path()):
		_save_backup = FileAccess.get_file_as_string(_gs.save_path())


## Set up on the first frame: GameState loads the save in its _ready, after _initialize.
func _setup() -> void:
	_gs.new_game(false)
	_gs.cargo = {"jerky": 4}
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
		_gs.cargo = {"jerky": _gs.cargo_slots}   # a full load: 10 crates
		_gs.car_health = _gs.max_health()
	_mission = load("res://scenes/mission1.tscn").instantiate()
	root.add_child(_mission)
	current_scene = _mission
	_input = root.get_node("PlayerInput")
	_shot_dir = OS.get_environment("SCREENSHOTS")
	if OS.get_environment("SHOT_EVERY") != "":
		_shot_every = int(OS.get_environment("SHOT_EVERY"))
	_mission.banner.connect(func(text: String, _c: Color) -> void: _log("banner: " + text))
	_mission.state_changed.connect(_on_state)


func _log(text: String) -> void:
	var line := "[%6.1fs] %s" % [_mission.elapsed, text]
	_events.append(line)
	print(line)


func _on_state(state: int) -> void:
	if state == 2 or state == 3:
		var car = _mission.car
		print("")
		print("RESULT: %s – %s" % ["WON" if state == 2 else "LOST", _mission.result_reason])
		print("time %.1f s, stars %d, scrap %d, xmr bonus %d, car health %.0f" % [
			_mission.elapsed, _mission.stars, _mission.scrap, _mission.xmr_bonus, car.health])
		var alive := 0
		for b in _mission.bikes:
			if b.is_alive():
				alive += 1
		var escorts_alive := 0
		for t in _mission.escorts:
			if t.is_alive():
				escorts_alive += 1
		print("damage taken by source: ", car.damage_by_source)
		print("put back on track: %d times" % _mission.track_resets)
		print("bikes destroyed at: ", _bike_deaths)
		print("crates broken: %d of 4 %s" % [_mission.crates_lost.size(), _mission.crates_lost])
		if state == 2:
			print("arrived in: %s with cargo %s, scrap %d, xmr %d" % [_gs.town, _gs.cargo, _gs.scrap, _gs.xmr])
		print("bikes alive %d/%d, escort trucks alive %d/2, cargo health %.0f" % [
			alive, _mission.bikes.size(), escorts_alive, _mission.cargo.health])
		if OS.get_environment("WAIT_RESULTS") == "" and _shot_dir == "":
			_end(0)
		_result_frame = _frame


func _process(delta: float) -> bool:
	_frame += 1
	if _mission == null:
		_setup()
		return false
	if _result_frame >= 0:
		# Result screen appears after a short delay; capture it, then stop.
		if _frame == _result_frame + 120:
			_screenshot("result")
			_end(0)
		return false
	if _shot_dir != "" and _frame % _shot_every == 0:
		_screenshot("f%05d_t%05.1f" % [_frame, _mission.elapsed])
	if _shot_dir != "" and _mission.elapsed > 22.0:
		if OS.get_environment("SHOT_UNTIL") != "" and _mission.elapsed > float(OS.get_environment("SHOT_UNTIL")):
			_end(0)
	if _mission.state != 1:   # only drive while RUNNING
		return false
	if not _hooked:   # the mission builds its enemies in _ready, after _initialize
		_hooked = true
		for b in _mission.bikes:
			b.destroyed.connect(func(_e) -> void: _bike_deaths.append("%.0fs" % _mission.elapsed))
	if _mission.elapsed > MAX_SECONDS:
		print("TIMEOUT")
		_end(1)
		return false
	var car = _mission.car
	var track = _mission.track
	var pos: Vector3 = car.model.global_position
	var s: float = track.closest_offset(pos)

	# Chase the rear-most living truck: sit behind it, match its speed, ram with boost.
	var cargo = _mission.cargo
	var chase = null
	for truck in _mission.escorts + [cargo]:
		if truck.is_alive() and truck.progress - s > -5.0 and (chase == null or truck.progress < chase.progress):
			chase = truck
	var lane := 0.0
	var gap := 999.0
	if chase != null:
		gap = chase.progress - s
		if gap < 80.0:
			lane = track.lane_of(chase.global_position, chase.progress)
	# A decent player steers around dropped obstacles in its path.
	if _skill >= 0.5:
		for o in get_nodes_in_group("obstacles"):
			var os: float = track.closest_offset(o.global_position)
			var ahead := os - s
			if ahead > 0.0 and ahead < 30.0:
				var olane: float = track.lane_of(o.global_position, os)
				if absf(olane - lane) < 4.5:
					lane = olane + (6.0 if olane < 0.0 else -6.0)
	# A decent player swerves when a turret charges or the harpoon aims.
	if _skill >= 0.5:
		var threat := false
		for truck in _mission.escorts + [cargo]:
			if truck.is_alive() and truck.attack_state != 0:
				threat = true
		if threat:
			lane += 7.0 if int(_mission.elapsed / 2.0) % 2 == 0 else -7.0
	_wobble += (randf() - 0.5) * delta * 8.0
	_wobble = clampf(_wobble, -1.0, 1.0)
	var target: Vector3 = track.point_at(s + 22.0) + track.right_at(s + 22.0) * (lane + _wobble * (1.0 - _skill) * 8.0)
	var fwd: Vector3 = car.get_forward()
	fwd.y = 0.0
	var to := target - pos
	to.y = 0.0
	var angle := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	_input.set("touch_steer", clampf(-angle * 2.5, -1.0, 1.0))
	var sharp: bool = absf(angle) > 0.5 and car.get_speed() > 18.0
	var too_close: bool = gap < 14.0 and car.get_speed() > 20.0
	var harpooned: bool = cargo.harpoon_attached
	var ram: bool = gap < 30.0 and car.boost_meter > 80.0 and absf(angle) < 0.2
	# Overtook the cargo truck (e.g. boosting free of the harpoon): brake and let it pass,
	# since the gun only fires ahead.
	var overtook: bool = chase == null and cargo.is_alive() and not harpooned
	_input.set("touch_gas", not sharp and not too_close and not overtook)
	_input.set("touch_brake", sharp or (overtook and car.get_speed() > 12.0))
	_input.set("touch_boost", not overtook and (harpooned or ram or (gap > 80.0 and car.boost_meter > 50.0 and absf(angle) < 0.15)))
	if car.weapons.special_remaining <= 0.0:
		var near := 0
		for b in _mission.bikes:
			if b.is_alive() and b.global_position.distance_to(pos) < 10.0:
				near += 1
		var t = car.weapons.current_target
		if car.weapons.special_kind == "rockets":
			# Rockets: fire at range, at whatever the auto-gun is aiming at.
			if t != null and t.global_position.distance_to(pos) < 50.0:
				_input.call("queue_special")
		elif near > 0 or (t != null and t.global_position.distance_to(pos) < 12.0):
			_input.call("queue_special")

	if car.health < _last_health - 0.5 and _frame % 30 == 0:
		_log("car health %.0f" % car.health)
		_last_health = car.health
	if _frame % 600 == 0:
		_log("progress %.0f m, cargo at %.0f m (gap %.0f), speed %.0f m/s" % [s, cargo.progress, cargo.progress - s, car.get_speed()])
	return false


func _screenshot(name: String) -> void:
	if _shot_dir == "":
		return
	var image := root.get_texture().get_image()
	var path := _shot_dir.path_join("%s.png" % name)
	image.save_png(path)
	print("screenshot ", path, " ", image.get_size())


func _end(code: int) -> void:
	if _save_backup != "":
		var f := FileAccess.open(_gs.save_path(), FileAccess.WRITE)
		f.store_string(_save_backup)
		f.close()
	elif FileAccess.file_exists(_gs.save_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_gs.save_path()))
	quit(code)
