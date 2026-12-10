class_name MissionSlagRunBack
extends MissionSlagRun
## Zone 2, "The Smelter's Grudge" (docs/zone2.md): the Slag Run driven the
## other way, from Rustcradle back to Holdfast Dam: out of the clans' gate,
## through the old foundry, the vents and the slag field, up to the dam.
## The twist: this time you're the hunted. The Smelter wants its rematch. It
## rolls out of the gate RIG_DELAY s after you, hunts you (WarRig's hunt speed
## catches a car the slag and the buggies slow down) and swings into you when
## it's alongside. While it's behind you it lobs slag from its crucible onto
## your line (orange rings: steer out).
## Win: reach Holdfast Dam. Lose: wrecked, or the Smelter gets there first
## (if it passes you). Wrecking it pays extra. Stars by time, as on the way out.

## The Smelter waits at the gate, beside the start line, and rolls out this long
## after GO, already at hunting speed. On its grudge it hunts GRUDGE_HUNT m/s
## faster than on the way out (on top of zone 2 Heat's pace).
const RIG_DELAY := 1.5
const GRUDGE_HUNT := 1.0
const RIG_GATE_PROGRESS := 1.0
const RIG_GATE_LANE := -7.0
## Slag lobbed ahead of you from behind: when it's between LOB_MIN and LOB_MAX
## metres behind, every LOB_INTERVAL s, aimed where you'll be after LOB_FUSE.
const LOB_MIN := 15.0
const LOB_MAX := 140.0
const LOB_INTERVAL := 4.5
const LOB_FUSE := 1.5
const LOB_RADIUS := 4.0
const LOB_DAMAGE := 14.0
const LOB_WARN_TIME := 1.5
const STAR_2_TIME_BACK := 66.0
const STAR_3_TIME_BACK := 61.0

var lobs: int = 0
var _rig_released: bool = false
var _lob_timer: float = 2.0
var _lob_warn: float = 0.0


func _build_level() -> void:
	super()
	favour_run = false   # Holdfast's favour is the Spillway's


func _go_text() -> String:
	return "GO! The Smelter's coming: get to Holdfast Dam!"


## Out of Rustcradle: the Slag Run's points the other way round, turned so the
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
## The last stretch is the road up to the dam.
func _track_sections() -> Array[Dictionary]:
	var out := super()
	var last_index := int(out[out.size() - 1]["until"])
	var back: Array[Dictionary] = []
	var start_index := 0
	var starts: Array[int] = []
	for sec in out:
		starts.append(start_index)
		start_index = int(sec["until"])
	for i in range(out.size() - 1, -1, -1):
		var sec: Dictionary = out[i].duplicate()
		sec["until"] = last_index - starts[i]
		if sec["name"] == "start":
			sec["name"] = "dam_road"
		back.append(sec)
	return back


func _build_camp_gate() -> void:
	build_rustcradle_gate(self, track, _rng, true)
	MissionSpillway.build_holdfast_dam(self, track)


func _set_running(running: bool) -> void:
	super(running)
	if rig != null and not _rig_released:
		rig.active = false


func _update_running(delta: float) -> void:
	var s := player_progress()
	_update_slag(s)
	_update_gantries(s)
	_buggy_waves(s)
	if not _rig_released and elapsed >= RIG_DELAY:
		_rig_released = true
		rig.active = true
		rig.current_speed = WarRig.HUNT_SPEED
		banner.emit("The Smelter is out of the gate!", CLAN.lightened(0.2))
	if rig.is_alive():
		rig.home_lane = sin(rig.progress / 90.0) * 5.0
		if _rig_released:
			_lob_slag(delta, s)
	_lob_warn = maxf(_lob_warn - delta, 0.0)
	if s >= track.length - ARRIVE_MARGIN:
		if rig_wrecked:
			_finish(true, "You wrecked the Smelter and reached Holdfast Dam. The clans will tell it for years.")
		else:
			_finish(true, "You reached Holdfast Dam ahead of the Smelter. It turns back, grudge unsettled.")
	elif rig.is_alive() and rig.progress >= track.length - ARRIVE_MARGIN:
		_finish(false, "The Smelter reached Holdfast Dam first. The clans won't let you forget it.")


## From behind, the Smelter tips crucible slag in a high arc onto your line.
func _lob_slag(delta: float, s: float) -> void:
	var behind := s - rig.progress
	if behind < LOB_MIN or behind > LOB_MAX:
		return
	_lob_timer -= delta
	if _lob_timer > 0.0:
		return
	_lob_timer = LOB_INTERVAL
	var ahead := s + maxf(car.get_speed(), 15.0) * LOB_FUSE
	if ahead > track.length - ARRIVE_MARGIN:
		return
	var half := track.width_at(ahead) * 0.5 - 2.0
	var lane := clampf(track.lane_of(car.model.global_position, s) + randf_range(-1.5, 1.5), -half, half)
	var charge := DroneCharge.new()
	charge.car = car
	charge.fuse = LOB_FUSE
	charge.radius = LOB_RADIUS
	charge.damage = LOB_DAMAGE
	charge.source = "lob"
	charge.ring_color = SLAG_GLOW
	add_child(charge)
	charge.arm(track.point_at(ahead) + track.right_at(ahead) * lane, rig.global_position + Vector3.UP * 4.0)
	lobs += 1
	_lob_warn = LOB_WARN_TIME


func _compute_rewards() -> void:
	stars = 1
	if elapsed < STAR_2_TIME_BACK:
		stars = 2
	if elapsed < STAR_3_TIME_BACK:
		stars = 3
	xmr_bonus = BONUS_XMR + int(STAR_XMR.get(stars, 0)) + (WRECK_XMR if rig_wrecked else 0)


func hud_info() -> String:
	var left := "Holdfast Dam in %d m" % int(maxf(track.length - player_progress(), 0.0))
	if not rig.is_alive():
		return left + "   ·   the Smelter is wrecked"
	if not _rig_released:
		return left + "   ·   the Smelter is at the gate"
	var lead := rig_lead()
	if lead > 0.0:
		return left + "   ·   the Smelter %d m ahead" % int(lead)
	return left + "   ·   the Smelter %d m behind" % int(-lead)


func hud_timer_text() -> String:
	return MissionHud.format_time(elapsed) + "   (2 stars: under %s · 3: under %s)" % [MissionHud.format_time(STAR_2_TIME_BACK), MissionHud.format_time(STAR_3_TIME_BACK)] + heat_text()


func hud_warning() -> String:
	if _lob_warn > 0.0:
		return "SLAG INCOMING! STEER OUT OF THE RING"
	if in_slag:
		return "SLAG! IT BURNS"
	for g in geysers:
		if g.is_warning() and g.global_position.distance_to(car.model.global_position) < 30.0:
			return "GEYSER ABOUT TO BLOW!"
	if rig.is_alive() and _rig_released and rig_lead() < 0.0 and rig_lead() > -25.0:
		return "THE SMELTER IS ON YOUR TAIL!"
	return ""


func star_rules() -> String:
	return "1 star: reach Holdfast Dam ahead of the Smelter  ·  2: under %s  ·  3: under %s" % [MissionHud.format_time(STAR_2_TIME_BACK), MissionHud.format_time(STAR_3_TIME_BACK)] + heat_text()


func _spawn_enemies() -> void:
	super()
	rig.progress = RIG_GATE_PROGRESS
	rig.lane = RIG_GATE_LANE
	rig.home_lane = RIG_GATE_LANE
	rig.transform = track.transform_at(rig.progress, rig.lane, WarRig.HEIGHT)
	rig.hunt_bonus += GRUDGE_HUNT
