class_name RaiderBike
extends Enemy
## Rustborn escort bike. Rides behind the convoy until released, then drops
## back past the player and attacks from the side and behind, where the
## forward-firing auto-gun can't reach. It rides beside the car and now and
## then lunges in (a "swipe": damage plus a sideways shove).
## Counters: ram it sideways (bikes are fragile against rams), the steam
## blast, or brake so it overshoots into the gun's cone.

enum State { WITH_CONVOY, APPROACH, FLANK, SWIPE, RECOVER }

const HEIGHT := 0.9
const MAX_SPEED := 40.0
const SIDE_OFFSET := 4.5        ## Lane distance from the player while flanking.
const SWIPE_DAMAGE := 6.0
const SWIPE_SHOVE := 7.0        ## Sideways speed change for the car (m/s).
const SWIPE_LANE_SPEED := 10.0
const SWIPE_MAX_TIME := 0.9
const RECOVER_TIME := 1.2

var track: Track
var car: Car
var progress: float = 0.0
var lane: float = 0.0
var convoy_speed: float = 18.0
var active: bool = false
var state: int = State.WITH_CONVOY

var _speed: float = 18.0
var _side: float = 1.0           # -1 = left of the player, 1 = right
var _offset: float = -2.0        # Track metres relative to the player (negative = behind).
var _retarget: float = 0.0
var _swipe_timer: float = 3.0
var _state_time: float = 0.0
var _weave_target: float = 0.0
var _lane_velocity: float = 0.0


func _build() -> void:
	_build_bike_visual()
	Sfx.loop("engine_high", self, -6.0, 1.35)
	ram_threshold = 3.0          # A light side-swipe from the car is enough.
	ram_damage_factor = 3.0      # Bikes are fragile against rams.
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func release() -> void:
	state = State.APPROACH
	_speed = convoy_speed
	_weave_target = lane


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null or not _alive:
		velocity = Vector3.ZERO
		return
	var old_pos := global_position
	var old_lane := lane
	_state_time += delta
	if state == State.WITH_CONVOY:
		if active:
			progress += convoy_speed * delta
	elif car != null:
		_attack(delta)
	_lane_velocity = (lane - old_lane) / delta if delta > 0.0 else 0.0

	# Face where it's going and lean into sideways moves.
	var xf := track.transform_at(progress, lane, HEIGHT)
	var yaw := atan2(-_lane_velocity, maxf(_speed, 4.0))
	var roll := clampf(-_lane_velocity * 0.06, -0.5, 0.5)
	xf.basis = xf.basis * Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, roll)
	global_transform = xf
	velocity = (global_position - old_pos) / delta if delta > 0.0 else Vector3.ZERO


func _attack(delta: float) -> void:
	var player_pos := car.model.global_position
	var player_s := track.closest_offset(player_pos)
	var player_lane := track.lane_of(player_pos, player_s)
	var player_speed := car.get_speed()
	var edge := track.width_at(progress) * 0.5 - 1.5

	match state:
		State.APPROACH:
			# Drop back fast, weaving, until level with the player.
			_retarget -= delta
			if _retarget <= 0.0:
				_retarget = randf_range(0.6, 1.2)
				_weave_target = randf_range(-edge, edge)
			_drive_to(player_s - 4.0, player_speed - 22.0, delta)
			lane = move_toward(lane, _weave_target, 7.0 * delta)
			if progress - player_s < 4.0:
				_side = 1.0 if lane >= player_lane else -1.0
				_set_state(State.FLANK)
		State.FLANK:
			_retarget -= delta
			if _retarget <= 0.0:
				_retarget = randf_range(2.0, 3.5)
				_offset = randf_range(-4.0, 2.0)   # Beside the car, where the player (and camera) can see it.
			var want_lane := player_lane + _side * SIDE_OFFSET
			if absf(want_lane) > edge:
				_side = -_side   # No room on this side: switch sides.
				want_lane = player_lane + _side * SIDE_OFFSET
			_drive_to(player_s + _offset, player_speed, delta)
			lane = move_toward(lane, clampf(want_lane, -edge, edge), 7.0 * delta)
			_swipe_timer -= delta
			if _swipe_timer <= 0.0 and absf(progress - player_s) < 3.5 and not car.is_wrecked:
				_set_state(State.SWIPE)
		State.SWIPE:
			_drive_to(player_s, player_speed, delta)
			lane = move_toward(lane, player_lane, SWIPE_LANE_SPEED * delta)
			if global_position.distance_to(player_pos) < 2.6:
				car.take_damage(SWIPE_DAMAGE, "bike")
				car.shove(track.right_at(player_s) * -_side * SWIPE_SHOVE)
				_set_state(State.RECOVER)
			elif _state_time > SWIPE_MAX_TIME:
				_set_state(State.RECOVER)
		State.RECOVER:
			_drive_to(player_s + _offset, player_speed, delta)
			lane = move_toward(lane, clampf(player_lane + _side * (SIDE_OFFSET + 2.0), -edge, edge), 8.0 * delta)
			if _state_time > RECOVER_TIME:
				_swipe_timer = randf_range(2.5, 4.0)
				_set_state(State.FLANK)


func _set_state(new_state: int) -> void:
	state = new_state
	_state_time = 0.0


## Match a target position along the track, never faster than MAX_SPEED or backwards.
func _drive_to(target_s: float, base_speed: float, delta: float) -> void:
	var want := clampf(base_speed + (target_s - progress) * 1.5, 0.0, MAX_SPEED)
	_speed = move_toward(_speed, want, 30.0 * delta)
	progress += _speed * delta
