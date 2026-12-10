extends SceneTree
## Headless autopilot run of Chrome Scar (zone 2, docs/zone2.md). From the repo root:
##   godot --headless --path . --fixed-fps 60 -s tools/chrome_scar_test.gd
## A bot robs the Strongbox from Lumen Vault to Rustcradle: catches up, sits
## 18-28 m behind it, off to the side of a flank lock that's still on (so the
## auto-gun can reach it), steers round the wrecks, special weapon at Sentinels,
## jinks sideways when a Sentinel's emitter glows, then races in. Prints a timeline, the result and damage per source.
## Exit code 0 = it ran to an end without script errors (winning is not required).
## Environment variables:
##   SEED=<n>             random seed (default 1)
##   UPGRADES=max|<n>     every upgrade at its top level, or at level n (default max)
##   CAR=boilerback       drive the Boilerback (UPGRADES=start: as Gristle hands it over;
##                        UPGRADES=<n>: spikes n-2, boiler n-3)
##   HEAT=<n>             zone 2 Heat n (0-3)
##   SPECIAL=rockets      rocket launcher instead of the steam blast
##   GUN=<n>              the auto-gun at level n (after UPGRADES)
##   NO_NITRO=1           never use the nitro
##   BACK=1               drive the way back instead (The Custody Run, Rustcradle to
##                        Lumen Vault): the bot picks up the hauler, sits behind it,
##                        rams clamped cutters off and lets the auto-gun work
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
var _back := false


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
	if OS.get_environment("GUN") != "":
		_gs.upgrades["gun"] = int(OS.get_environment("GUN"))
	_gs.cargo_slots = _gs.CARGO_SLOTS + _gs.upgrade_level("racks")
	_gs.car_health = _gs.max_health()
	if OS.get_environment("HEAT") != "":
		_gs.zone2_heat = int(OS.get_environment("HEAT"))
	_back = OS.get_environment("BACK") != ""
	_gs.town = "rustcradle" if _back else "lumen_vault"
	_gs.select_map_road("chrome_scar", _gs.town)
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
	if _back:
		print("")
		print("RESULT: %s – %s" % ["WON" if state == 2 else "LOST", _mission.result_reason])
		print("time %.1f s, stars %d, hauler %.0f / %.0f, picked up at %.1f s, car health %.0f / %.0f, scrap %d, xmr bonus %d, cutters %d, track resets %d" % [
			_mission.elapsed, _mission.stars, _mission.strongbox.health, _mission.strongbox.max_health, _mission.picked_up_at, car.health, car.max_health, _mission.scrap, _mission.xmr_bonus, _mission.cutters.size(), _mission.track_resets])
		print("damage by source: %s, dealt: %s" % [car.damage_by_source, car.damage_dealt])
		if _shot_dir != "":
			await process_frame
			_screenshot("result")
		_end(0)
		return
	print("")
	print("RESULT: %s – %s" % ["WON" if state == 2 else "LOST", _mission.result_reason])
	print("time %.1f s, stars %d, cracked at %.1f s (%d m before the checkpoint), car health %.0f / %.0f, scrap %d, xmr bonus %d, loot crates %d, locks left %d, track resets %d" % [
		_mission.elapsed, _mission.stars, _mission.cracked_at, int(_mission.box_to_checkpoint()), car.health, car.max_health, _mission.scrap, _mission.xmr_bonus, _mission.loot_crates, _mission.strongbox.locks_left(), _mission.track_resets])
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
	var box = _mission.strongbox
	var gap: float = box.progress - s
	var lane := 0.0
	var boost: bool = car.boost_meter > 30.0
	var lift := false
	if _back:
		# Sit behind the hauler; a cutter clamped on: drive up its side and ram it off.
		var ram = null
		for c in _mission.cutters:
			if is_instance_valid(c) and c.is_alive() and c.state == 1:
				ram = c
				break
		if ram != null:
			var rs: float = track.closest_offset(ram.global_position)
			lane = ram.lane
			if rs - s < 4.0:
				boost = false
		elif not box.held:
			lane = box.lane + (6.0 if my_lane >= box.lane else -6.0)
			if gap < 22.0:
				boost = false
			if gap < 12.0:
				lift = true
		if ram == null and gap > -2.0 and gap < 9.0 and absf(box.lane - my_lane) < 4.5:
			lane = box.lane + (7.0 if my_lane >= box.lane else -7.0)
	elif not box.is_cracked:
		# Sit behind it, off to the side of a flank lock that's still on.
		var side := 0.0
		for l in box.locks:
			if l.is_alive() and l.offset.x > 2.0:
				side = 1.0
			elif l.is_alive() and l.offset.x < -2.0 and side == 0.0:
				side = -1.0
		lane = box.lane + side * 6.0
		if gap < 28.0:
			boost = false
		if gap < 18.0:
			lift = true
		if gap < 6.0 and absf(box.lane - my_lane) < 4.5:
			lane = box.lane + (8.0 if my_lane >= box.lane else -8.0)
	# A Sentinel winding up: jink sideways (its bolts fly at where you were).
	var jink := false
	for e in ([] if _back else _mission.sentinels):
		if is_instance_valid(e) and e.is_alive() and e.is_winding_up() and e._windup < 0.5:
			jink = true
	if jink:
		lane = my_lane + (5.0 if my_lane < 0.0 else -5.0)
	# Steer round wrecks ahead.
	for o in get_nodes_in_group("obstacles"):
		var os: float = track.closest_offset(o.global_position)
		var ahead := os - s
		if ahead > -3.0 and ahead < 45.0:
			var olane: float = track.lane_of(o.global_position, os)
			if absf(olane - lane) < 4.5:
				lane = olane + (5.5 if olane <= my_lane else -5.5)
	lane = clampf(lane, -10.0, 10.0)

	var aim_s := s + 24.0
	var target: Vector3 = track.point_at(aim_s) + track.right_at(aim_s) * lane
	var fwd: Vector3 = car.get_forward()
	fwd.y = 0.0
	var to := target - pos
	to.y = 0.0
	var angle := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
	_input.set("touch_steer", clampf(-angle * 2.5, -1.0, 1.0))
	var sharp: bool = absf(angle) > 0.5 and speed > 18.0
	_input.set("touch_gas", not sharp and not lift)
	_input.set("touch_brake", sharp)
	if OS.get_environment("NO_NITRO") != "":
		boost = false
	_input.set("touch_boost", boost and absf(angle) < 0.15 and car.boost_meter > 5.0)

	if car.weapons.special_remaining <= 0.0:
		if car.weapons.special_kind == "rockets":
			var t = car.weapons.current_target
			if t != null and t.is_alive() and t.global_position.distance_to(pos) < 55.0:
				_input.call("queue_special")
		else:
			for e in get_nodes_in_group("enemies"):
				if e.is_alive() and e.global_position.distance_to(pos) < 13.0:
					_input.call("queue_special")
					break

	if _back and _frame % (120 if OS.get_environment("VERBOSE") != "" else 600) == 0:
		print("[%6.1fs] progress %.0f / %.0f m, speed %.0f m/s, car %.0f hp, hauler gap %.0f m (%.1f m/s, hull %.0f), clamped %d, target %s" % [
			_mission.elapsed, s, track.length, speed, car.health, gap, box.current_speed, box.health, _mission.clamped_cutters(),
			car.weapons.current_target.get_script().get_global_name() if car.weapons.current_target != null else "-"])
	elif _frame % (120 if OS.get_environment("VERBOSE") != "" else 600) == 0:
		print("[%6.1fs] progress %.0f / %.0f m, speed %.0f m/s, car %.0f hp, box gap %.0f m (%.1f m/s, locks %d, %.0f m to checkpoint), sentinels %d, target %s" % [
			_mission.elapsed, s, track.length, speed, car.health, gap, box.current_speed, box.locks_left(), _mission.box_to_checkpoint(), _mission._alive_sentinels(),
			car.weapons.current_target.get_script().get_global_name() if car.weapons.current_target != null else "-"])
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
