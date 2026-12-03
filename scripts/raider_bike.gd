class_name RaiderBike
extends Enemy
## Rustborn escort bike. Rides behind the convoy until released, then drops
## back to harass the player: it weaves just ahead of the car and now and then
## swerves into it (contact damage). The auto-gun or a ram takes it out.

enum State { WITH_CONVOY, ATTACKING }

const HEIGHT := 0.9
const MAX_SPEED := 38.0
const CONTACT_DAMAGE := 6.0

var track: Track
var car: Car
var progress: float = 0.0
var lane: float = 0.0
var convoy_speed: float = 18.0
var active: bool = false
var state: int = State.WITH_CONVOY

var _speed: float = 18.0
var _ahead: float = 10.0
var _lane_target: float = 0.0
var _retarget: float = 0.0
var _contact_cooldown: float = 0.0


func _build() -> void:
	_build_bike_visual()
	if track != null:
		global_transform = track.transform_at(progress, lane, HEIGHT)


func release() -> void:
	state = State.ATTACKING
	_speed = convoy_speed


func _physics_process(delta: float) -> void:
	super(delta)
	if track == null or not _alive:
		velocity = Vector3.ZERO
		return
	var old := global_position
	_contact_cooldown -= delta
	if state == State.WITH_CONVOY:
		if active:
			progress += convoy_speed * delta
	elif car != null:
		var player_pos := car.model.global_position
		var player_s := track.closest_offset(player_pos)
		var player_lane := track.lane_of(player_pos, player_s)
		_retarget -= delta
		if _retarget <= 0.0:
			_retarget = randf_range(1.5, 3.0)
			_ahead = randf_range(4.0, 14.0)
			# Sometimes swerve right into the player's lane, otherwise weave beside it.
			_lane_target = player_lane if randf() < 0.35 else player_lane + randf_range(-7.0, 7.0)
		var want := clampf(car.get_speed() + (player_s + _ahead - progress) * 1.5, 0.0, MAX_SPEED)
		_speed = move_toward(_speed, want, 25.0 * delta)
		progress += _speed * delta
		var edge := Track.WIDTH * 0.5 - 2.0
		lane = move_toward(lane, clampf(_lane_target, -edge, edge), 6.0 * delta)
		if not car.is_wrecked and _contact_cooldown <= 0.0 and global_position.distance_to(player_pos) < 2.6:
			car.take_damage(CONTACT_DAMAGE, "bike")
			_contact_cooldown = 1.2
	global_transform = track.transform_at(progress, lane, HEIGHT)
	velocity = (global_position - old) / delta if delta > 0.0 else Vector3.ZERO
