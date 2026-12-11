class_name MissionChromeScarBack
extends MissionChromeScar
## Zone 2, "The Custody Run" (docs/zone2.md): Chrome Scar driven the other way,
## from Rustcradle back to Lumen Vault. The twist: the board hires the driver
## who robbed it. The Remnant's hauler (the Strongbox, sealed again) waits at
## the custody checkpoint; when you pull up it rolls for the Vault, and the
## clans want its coolant. Clan cutters (ClanCutter) come up from behind, clamp
## a torch to its hull and burn through it: shoot them, or ram them off. Clan
## buggies harass you. The hauler waits if you fall behind.
## Win: the hauler reaches Lumen Vault. Lose: the hauler is burnt out, or
## you're wrecked.
## Stars by the hauler's hull on arrival: ★ arrives · ★★ above STAR_2_HULL · ★★★ above STAR_3_HULL.

const ESCORT_SPEED := 25.0
const HAULER_HEALTH := 400.0
## The hauler waits this far past the checkpoint and rolls when you're within PICKUP_DISTANCE.
const HAULER_WAIT_PAST := 15.0
const PICKUP_DISTANCE := 45.0
const STAR_2_HULL := 0.5
const STAR_3_HULL := 0.8
## XMR: every win, plus the stars, plus the board's fee for the hull that arrives.
const FEE_BASE := 60
const FEE_PER_HULL := 120
const HEALTH_BACK := {"cutter": 100.0, "buggy": 45.0}
const SCRAP_BACK := {"cutter": 8, "buggy": 6}
const CUTTER_GUN_DAMAGE_FACTOR := 0.6
const BUGGY_GUN_DAMAGE_FACTOR := 0.6
## A cutter's torch: hull per second while clamped on (times zone 2 Heat's damage).
const CUTTER_DRAIN := 11.0
## Waves, by how far the hauler has come from the checkpoint to the Vault (0..1).
## Heat: the last `pace` cutter waves bring one more cutter each.
const WAVES_BACK := [
	{"at": 0.04, "cutters": 1},
	{"at": 0.14, "cutters": 1, "buggies": 2},
	{"at": 0.25, "cutters": 2},
	{"at": 0.38, "cutters": 2, "buggies": 1},
	{"at": 0.51, "cutters": 3},
	{"at": 0.64, "cutters": 2, "buggies": 2},
	{"at": 0.76, "cutters": 3},
	{"at": 0.88, "cutters": 2},
]
const CLAN := Color("d8862a")

var cutters: Array[ClanCutter] = []
var buggies: Array[ClanBuggy] = []
var picked_up_at: float = -1.0

var _next_wave_back: int = 0
var _cutter_side: float = 1.0
var _arrival_warning_given: bool = false


func _build_level() -> void:
	favour_run = false   # Lumen Vault's favour is the Glass Road's
	_build_track()
	checkpoint = CHECKPOINT_BEFORE_END
	World.add_ground(self, Vector3(0, 0, -1250), 3300.0)
	_dusk_sky()
	_decorate()
	_build_checkpoint()
	MissionSlagRun.build_rustcradle_gate(self, track, _rng, true)
	MissionGlassRoad.build_lumen_vault(self, track)
	music = "tanker"


func _go_text() -> String:
	return "GO! Pick up the hauler at the checkpoint!"


## Out of Rustcradle: Chrome Scar's points the other way round, turned so the
## road still starts at the origin heading -Z.
func _track_points() -> PackedVector3Array:
	var out := super()
	var last := out[out.size() - 1]
	var points := PackedVector3Array()
	for i in range(out.size() - 1, -1, -1):
		var p := out[i] - last
		points.append(Vector3(-p.x, p.y, -p.z))
	return points


## The same sections in the other order; "until" counted from the new start.
func _track_sections() -> Array[Dictionary]:
	var out := super()
	var last_index := int(out[out.size() - 1]["until"])
	var starts: Array[int] = []
	var start_index := 0
	for sec in out:
		starts.append(start_index)
		start_index = int(sec["until"])
	var back: Array[Dictionary] = []
	for i in range(out.size() - 1, -1, -1):
		var sec: Dictionary = out[i].duplicate()
		sec["until"] = last_index - starts[i]
		back.append(sec)
	return back


func _spawn_enemies() -> void:
	for o in _wrecks:
		o.car = car
	strongbox = Strongbox.new()
	strongbox.name = "Hauler"
	strongbox.track = track
	strongbox.car = car
	strongbox.escort = true
	strongbox.held = true
	strongbox.max_health = HAULER_HEALTH
	strongbox.health = HAULER_HEALTH
	strongbox.progress = checkpoint + HAULER_WAIT_PAST
	strongbox.speed = ESCORT_SPEED
	add_child(strongbox)


func _set_running(running: bool) -> void:
	super(running)
	for c in cutters:
		c.active = running
	for b in buggies:
		b.active = running


func _update_running(_delta: float) -> void:
	var s := player_progress()
	if strongbox.held and strongbox.progress - s < PICKUP_DISTANCE:
		strongbox.held = false
		picked_up_at = elapsed
		banner.emit("The hauler rolls for the Vault. Keep the clans off it!", NEON)
	_run_waves()
	if not strongbox.is_alive():
		_finish(false, "The clans burnt through the hauler. The board will not be renewing your contract.")
	elif strongbox.progress >= track.length - ARRIVE_MARGIN:
		_finish(true, "The hauler rolled into Lumen Vault. The board notes your conduct with approval.")
	elif not _arrival_warning_given and track.length - strongbox.progress < 300.0:
		_arrival_warning_given = true
		banner.emit("Lumen Vault ahead!", MAGENTA)


## How far the hauler has come from the checkpoint to the Vault (0..1).
func escort_fraction() -> float:
	var span := track.length - ARRIVE_MARGIN - checkpoint
	return clampf((strongbox.progress - checkpoint) / span, 0.0, 1.0)


func _run_waves() -> void:
	if strongbox.held or _next_wave_back >= WAVES_BACK.size():
		return
	var wave: Dictionary = WAVES_BACK[_next_wave_back]
	if escort_fraction() < float(wave["at"]):
		return
	_next_wave_back += 1
	var count: int = wave.get("cutters", 0)
	if count > 0 and _cutter_waves_left() < pace():
		count += 1
	for i in count:
		_spawn_cutter(i)
	if count > 0:
		banner.emit("Clan cutters coming for the hauler!" if count > 1 else "A clan cutter is coming for the hauler!", CLAN.lightened(0.2))
	var n: int = wave.get("buggies", 0)
	for i in n:
		_spawn_buggy(i)
	if n > 0:
		banner.emit("Clan buggies on your tail!", CLAN.lightened(0.2))


## Cutter waves still to come after the one just started.
func _cutter_waves_left() -> int:
	var n := 0
	for i in range(_next_wave_back, WAVES_BACK.size()):
		if int(WAVES_BACK[i].get("cutters", 0)) > 0:
			n += 1
	return n


## Cutters come from behind you, a pair splitting left and right.
func _spawn_cutter(index: int) -> void:
	var c := ClanCutter.new()
	c.track = track
	c.tanker = strongbox
	c.side = (-1.0 if randf() < 0.5 else 1.0) if index == 0 else -_cutter_side
	_cutter_side = c.side
	c.progress = maxf(player_progress() - 50.0 - index * 12.0, 0.0)
	c.lane = c.side * (Track.WIDTH * 0.5 - 3.0)
	c.max_health = HEALTH_BACK["cutter"]
	c.scrap_value = SCRAP_BACK["cutter"]
	c.gun_damage_factor = CUTTER_GUN_DAMAGE_FACTOR
	c.drain_per_sec = CUTTER_DRAIN * float(heat_row["damage"])
	c.active = true
	_add_enemy(c)
	c.latched.connect(func() -> void:
		if state == State.RUNNING:
			banner.emit("A cutter's torch is on the hull!", MAGENTA))
	c.knocked_off.connect(func() -> void:
		if state == State.RUNNING:
			banner.emit("Knocked it off!", Art.NEON_CYAN))
	cutters.append(c)


func _spawn_buggy(index: int) -> void:
	var b := ClanBuggy.new()
	b.track = track
	b.car = car
	b.progress = maxf(player_progress() - 45.0 - 8.0 * index, 0.0)
	b.lane = -6.0 if index % 2 == 0 else 6.0
	b.convoy_speed = 30.0
	b.max_health = HEALTH_BACK["buggy"]
	b.scrap_value = SCRAP_BACK["buggy"]
	b.gun_damage_factor = BUGGY_GUN_DAMAGE_FACTOR
	_add_enemy(b)
	b.active = true
	b.release()
	buggies.append(b)


func clamped_cutters() -> int:
	var n := 0
	for c in cutters:
		if is_instance_valid(c) and c.is_alive() and c.state == SiphonRaider.State.LATCHED:
			n += 1
	return n


func _enemy_destroyed(_enemy: Enemy) -> void:
	pass


func _compute_rewards() -> void:
	var h := strongbox.health_fraction()
	stars = 1
	if h > STAR_2_HULL:
		stars = 2
	if h > STAR_3_HULL:
		stars = 3
	xmr_bonus = BONUS_XMR + int(STAR_XMR.get(stars, 0)) + FEE_BASE + int(round(FEE_PER_HULL * h))


# --- HUD ----------------------------------------------------------------------

func hud_markers() -> Array[Dictionary]:
	var markers: Array[Dictionary] = []
	for c in cutters:
		if is_instance_valid(c) and c.is_alive():
			var col := MAGENTA if c.state == SiphonRaider.State.LATCHED else CLAN
			markers.append({"t": clampf(c.progress / track.length, 0.0, 1.0), "color": col, "r": 5.0, "ring": false})
	markers.append({"t": clampf(strongbox.progress / track.length, 0.0, 1.0), "color": NEON if strongbox.is_alive() else Color(0.3, 0.3, 0.3), "r": 9.0, "ring": true})
	return markers


func hud_info() -> String:
	if strongbox.held:
		return "The hauler waits at the checkpoint, %d m ahead" % int(maxf(strongbox.progress - player_progress(), 0.0))
	return "Lumen Vault in %d m   ·   hauler %d%%" % [int(maxf(track.length - strongbox.progress, 0.0)), int(round(strongbox.health_fraction() * 100.0))]


func hud_timer_text() -> String:
	return MissionHud.format_time(elapsed) + heat_text()


func hud_health_bar() -> Dictionary:
	return {"label": "HAULER HULL", "value": strongbox.health_fraction(), "color": NEON}


func hud_alert() -> String:
	return ""


func hud_warning() -> String:
	var n := clamped_cutters()
	if n > 0:
		return "CUTTER ON THE HAULER - RAM IT OFF!" if n == 1 else "%d CUTTERS ON THE HAULER - RAM THEM OFF!" % n
	if strongbox.waiting_for == "behind":
		return "THE HAULER IS WAITING - CATCH UP!"
	return ""


func star_rules() -> String:
	return "1 star: the hauler reaches Lumen Vault  ·  2: hull above %d%%  ·  3: above %d%%" % [int(STAR_2_HULL * 100), int(STAR_3_HULL * 100)] + heat_text()


func result_stats() -> String:
	var line := "Hauler %d%%     Time %s     %s" % [int(round(strongbox.health_fraction() * 100.0)), MissionHud.format_time(elapsed), scrap_text()]
	if state == State.WON:
		line += "     XMR +%d" % xmr_bonus
	return line
