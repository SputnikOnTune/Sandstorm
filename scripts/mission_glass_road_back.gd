class_name MissionGlassRoadBack
extends MissionGlassRoad
## Zone 2, "The Lockdown" (docs/zone2.md): the Glass Road driven the other way,
## from Lumen Vault back to Holdfast Dam. The twist: as you roll out of the
## Vault, the relay net goes into lockdown. A magenta pulse sweeps up the road
## behind you (PULSE_SPEED, from PULSE_DELAY s after GO), and every pylon it
## passes wakes up: its wasps come at you from behind, as long as you're within
## LOCKDOWN_RANGE of it. The net surges to stay close behind you. If the pulse catches you, the net
## has you: it zaps you (PULSE_DAMAGE per second) until you get ahead of it again.
## Win: reach Holdfast Dam. Lose: wrecked. Stars by time.

## The pulse leaves the Vault door PULSE_DELAY s after GO and sweeps the road
## at PULSE_SPEED m/s (plus PACE_PULSE per zone 2 Heat pace step). The net is
## faster than any car: more than SURGE_GAP m behind you, it surges at your
## speed plus SURGE_EXTRA. So it's never far behind, and every second you lose
## (glass, a crash, a wasp-shaken line) brings it closer.
const PULSE_DELAY := 2.5
const PULSE_SPEED := 33.0
const PACE_PULSE := 1.0
const SURGE_GAP := 50.0
## In lockdown a pylon sends its swarms after you this far up the road.
const LOCKDOWN_RANGE := 400.0
## ...and its swarms are LOCKDOWN_SWARM wasps bigger.
const LOCKDOWN_SWARM := 2
const SURGE_EXTRA := 6.0
## While it has you, the front slows to CAUGHT_SPEED, so a stall costs seconds, not the run.
const CAUGHT_SPEED := 20.0
## Behind the pulse front: damage per second (times zone 2 Heat's damage).
const PULSE_DAMAGE := 9.0
const PULSE_WARN_GAP := 40.0
## The magenta glow at the bottom of the screen starts this far behind you
## and grows as the pulse closes in (the camera can't show it behind you).
const GLOW_GAP := 60.0
const STAR_2_TIME_BACK := 63.0
const STAR_3_TIME_BACK := 58.0

var pulse: float = 0.0
var pulse_speed: float = PULSE_SPEED
## Seconds spent behind the pulse front.
var time_caught: float = 0.0
var caught: bool = false

var _pulse_node: Node3D
var _was_caught: bool = false


func _build_level() -> void:
	favour_run = false   # Lumen Vault's favour is the way out's
	_build_track()
	World.add_ground(self, Vector3(-10, 0, -1200), 3200.0)
	_glass_sky()
	_decorate()
	_build_glass()
	MissionGlassRoad.build_lumen_vault(self, track, true)
	MissionSpillway.build_holdfast_dam(self, track)
	_build_pulse()
	pulse_speed = PULSE_SPEED + PACE_PULSE * pace()
	music = "storm"


func _go_text() -> String:
	return "GO! Lockdown! Outrun the pulse to Holdfast Dam!"


## Out of Lumen Vault: the Glass Road's points the other way round, turned so
## the road still starts at the origin heading -Z.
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
	super()
	for p in pylons:
		p.armed = false
		p.range_after = LOCKDOWN_RANGE
		p.swarm_size += LOCKDOWN_SWARM


func _update_running(delta: float) -> void:
	var s := player_progress()
	_update_glass(s)
	_drone_waves(s)
	wasps = wasps.filter(func(w: SwarmDrone) -> bool: return is_instance_valid(w) and w.is_alive())
	if s >= track.length - ARRIVE_MARGIN:
		_finish(true, "You outran the lockdown to Holdfast Dam. The relay net goes back to sleep.")
		return
	if elapsed >= PULSE_DELAY:
		var v := pulse_speed
		if s < pulse:
			v = CAUGHT_SPEED   # the net holds you: it lingers, so you can break out
		elif s - pulse > SURGE_GAP:
			v = maxf(v, car.get_speed() + SURGE_EXTRA)
		pulse = minf(pulse + v * delta, track.length)
	for p in pylons:
		if not p.armed and pulse >= p.progress:
			p.armed = true
	_place_pulse()
	caught = elapsed >= PULSE_DELAY and s < pulse
	if caught:
		time_caught += delta
		car.take_damage(PULSE_DAMAGE * delta, "pulse")
		if not _was_caught:
			banner.emit("The pulse caught you! Get ahead of it!", MAGENTA)
	elif _was_caught:
		banner.emit("Clear of the pulse!", NEON)
	_was_caught = caught


func pulse_gap() -> float:
	return player_progress() - pulse


func _compute_rewards() -> void:
	stars = 1
	if elapsed < STAR_2_TIME_BACK:
		stars = 2
	if elapsed < STAR_3_TIME_BACK:
		stars = 3
	xmr_bonus = BONUS_XMR + int(STAR_XMR.get(stars, 0)) + PYLON_XMR * pylons_broken


# --- The pulse ------------------------------------------------------------------

## A sheet of magenta light across the road, with a bright top edge and a
## glowing line on the ground.
func _build_pulse() -> void:
	_pulse_node = Node3D.new()
	_pulse_node.name = "LockdownPulse"
	add_child(_pulse_node)
	var sheet := StandardMaterial3D.new()
	sheet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet.albedo_color = Color(MAGENTA.r, MAGENTA.g, MAGENTA.b, 0.22)
	var width := 36.0
	var face := Art.box(_pulse_node, Vector3(width, 7.0, 0.1), Vector3(0, 3.5, 0), sheet)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y: float in [0.1, 7.0]:
		var edge := Art.box(_pulse_node, Vector3(width, 0.25, 0.25), Vector3(0, y, 0), Art.neon(MAGENTA, 4.0))
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place_pulse()


func _place_pulse() -> void:
	if _pulse_node == null:
		return
	_pulse_node.visible = elapsed >= PULSE_DELAY - 0.5
	_pulse_node.global_transform = track.transform_at(maxf(pulse, 0.5), 0.0, 0.0)


# --- HUD ----------------------------------------------------------------------

func hud_markers() -> Array[Dictionary]:
	var markers := super()
	markers.append({"t": clampf(pulse / track.length, 0.0, 1.0), "color": MAGENTA, "r": 8.0, "ring": false})
	return markers


func hud_info() -> String:
	return "Holdfast Dam in %d m   ·   the pulse %d m behind" % [int(maxf(track.length - player_progress(), 0.0)), int(maxf(pulse_gap(), 0.0))]


func hud_timer_text() -> String:
	return MissionHud.format_time(elapsed) + "   (2 stars: under %s · 3: under %s)" % [MissionHud.format_time(STAR_2_TIME_BACK), MissionHud.format_time(STAR_3_TIME_BACK)] + heat_text()


func hud_alert() -> String:
	if state == State.RUNNING and caught:
		return "THE NET HAS YOU! OUTRUN THE PULSE!"
	return super()


func hud_edge_glow() -> Dictionary:
	if state != State.RUNNING or elapsed < PULSE_DELAY:
		return {}
	if caught:
		return {"color": MAGENTA, "strength": 1.0, "sides": true}
	return {"color": MAGENTA, "strength": 1.0 - clampf(pulse_gap() / GLOW_GAP, 0.0, 1.0), "sides": false}


func hud_warning() -> String:
	var w := super()
	if w != "":
		return w
	if state == State.RUNNING and elapsed >= PULSE_DELAY and pulse_gap() >= 0.0 and pulse_gap() < PULSE_WARN_GAP:
		return "PULSE CLOSING IN!"
	return ""


func star_rules() -> String:
	return "1 star: reach Holdfast Dam  ·  2: under %s  ·  3: under %s" % [MissionHud.format_time(STAR_2_TIME_BACK), MissionHud.format_time(STAR_3_TIME_BACK)] + heat_text()
